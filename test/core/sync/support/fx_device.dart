import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:amana_pos/core/fx/fx_service.dart';
import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/core/offline/stock_index_schema.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/core/sync/catalog_support.dart';
import 'package:amana_pos/core/sync/contract/sync_contract.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/core/sync/images/pending_upload_store.dart';
import 'package:amana_pos/core/sync/local_writer.dart';
import 'package:amana_pos/core/sync/outbox/outbox_entry.dart';
import 'package:amana_pos/core/sync/outbox/outbox_store.dart';
import 'package:amana_pos/core/sync/reachability.dart';
import 'package:amana_pos/core/sync/sync_appliers.dart';
import 'package:amana_pos/core/sync/sync_engine.dart';
import 'package:amana_pos/core/sync/sync_state_store.dart';
import 'package:amana_pos/core/sync/transport/sync_transport.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/category/domain/category_service.dart';
import 'package:amana_pos/features/products/domain/product_service.dart';
import 'package:sqflite/sqflite.dart';

import 'engine_harness.dart';
import 'test_db.dart';

const fxScope = 'u1|t1';
const fxBizId = 't1';

/// A transport the test scripts completely: capabilities, push answers,
/// pull pages and bootstrap pages. Records every call.
class FxScriptTransport implements SyncTransport {
  Set<String> capabilities = {'fx_pricing'};

  /// Answer for a pushed mutation (default: plain applied).
  PushResult Function(OutboxEntry m)? onPush;

  /// Pages handed out by pull, in order; then empty pages.
  final List<List<PullChange>> pullPages = [];

  /// entity -> items served by bootstrapPage; an entity in [bootstrap400]
  /// answers HTTP 400 instead.
  final Map<String, List<Map<String, dynamic>>> bootstrapItems = {};
  final Set<String> bootstrap400 = {};

  final List<OutboxEntry> pushed = [];
  final List<List<String>?> pullEntities = [];
  final List<String> bootstrapAsked = [];

  @override
  Future<PingResponse> ping() async => PingResponse(
    ok: true,
    serverTime: DateTime.utc(2026, 12, 11, 10),
    capabilities: capabilities,
  );

  @override
  Future<PushResponse> push({
    required String deviceId,
    required String appVersion,
    required List<OutboxEntry> mutations,
    required String scope,
  }) async {
    pushed.addAll(mutations);
    return PushResponse(
      serverTime: DateTime.utc(2026, 12, 11, 10),
      results: [
        for (final m in mutations)
          onPush?.call(m) ??
              PushResult(
                mutationId: m.mutationId,
                status: PushStatus.applied,
                entityId: m.entityId,
              ),
      ],
    );
  }

  @override
  Future<PullResponse> pull({
    String? cursor,
    int limit = 500,
    List<String>? entities,
    required String scope,
  }) async {
    pullEntities.add(entities);
    final changes = pullPages.isEmpty ? <PullChange>[] : pullPages.removeAt(0);
    return PullResponse(
      serverTime: DateTime.utc(2026, 12, 11, 10),
      changes: changes,
      nextCursor: 'c${pullEntities.length}',
      hasMore: false,
    );
  }

  @override
  Future<BootstrapManifest> bootstrapManifest({required String scope}) =>
      throw UnimplementedError();

  @override
  Future<BootstrapPage> bootstrapPage({
    required String entity,
    String? pageCursor,
    int limit = 500,
    String? snapshotCursor,
    int salesSinceDays = 90,
    required String scope,
  }) async {
    bootstrapAsked.add(entity);
    if (bootstrap400.contains(entity)) {
      throw SyncTransportException(
        kind: SyncTransportKind.server,
        httpStatus: 400,
      );
    }
    return BootstrapPage(
      entity: entity,
      snapshotCursor: 'snap',
      items: bootstrapItems[entity] ?? const [],
    );
  }

  @override
  Future<ChecksumResponse> checksum({
    required String entity,
    int sinceDays = 7,
    required String scope,
  }) => throw UnimplementedError();
}

class MemoryNotNow implements FxNotNowStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String v) async => value = v;
}

/// One device with the REAL appliers, services and engine, plus a seeded
/// dollar-pricing catalog.
class FxDevice {
  FxDevice._();

  late OfflineDb odb;
  late Database db;
  final transport = FxScriptTransport();
  late OutboxStore outbox;
  late SyncStateStore state;
  late LocalWriter writer;
  late SyncEngine engine;
  late CategoryService categories;
  late ProductService products;
  late FxService fx;
  late Directory base;
  final notifier = DbChangeNotifier();
  final notNow = MemoryNotNow();
  AppUserRole role = AppUserRole.owner;
  DateTime clock = DateTime.utc(2026, 12, 11, 10);

  DateTime now() => clock;

  static Future<FxDevice> create({AppUserRole role = AppUserRole.owner}) async {
    final d = FxDevice._()..role = role;
    d.odb = await openTestDb();
    d.db = await d.odb.database;
    d.base = await Directory.systemTemp.createTemp('fx_device');
    d.outbox = OutboxStore(d.odb, now: d.now);
    d.state = SyncStateStore(d.odb, now: d.now, scope: fxScope);
    d.writer = LocalWriter(
      d.odb,
      d.outbox,
      d.notifier,
      scopeProvider: () => fxScope,
    );
    d.engine = SyncEngine(
      db: d.odb,
      transport: d.transport,
      outbox: d.outbox,
      state: d.state,
      scopeProvider: () => fxScope,
      reachability: ServerReachability(d.transport, now: d.now),
      appliers: buildSyncAppliers(scopeProvider: () => fxScope),
      notifier: d.notifier,
      appVersion: '1.0.0',
      backoff: Backoff(random: Random(1)),
      now: d.now,
    );
    CatalogActor actor() =>
        CatalogActor(businessType: AppBusinessType.shop, role: d.role);
    d.categories = CategoryService(writer: d.writer, actor: actor, now: d.now);
    d.products = ProductService(
      writer: d.writer,
      actor: actor,
      uploads: PendingUploadStore(baseDir: () async => d.base.path),
      categories: d.categories,
      now: d.now,
    );
    d.fx = FxService(
      writer: d.writer,
      actor: actor,
      clock: BusinessClock(timezone: () => 'Africa/Khartoum', now: d.now),
      deviceId: () async => 'dev-1',
      notNow: d.notNow,
      now: d.now,
    );
    await d.db.insert('sync_state', {
      'key': 'device_id',
      'value': 'abcd1234-0000-4000-8000-000000000000',
      'updated_at': '2026-01-01T00:00:00Z',
    });
    await d.db.transaction((t) async {
      await d.state.setCursor(t, EngineHarness.seedCursor);
      await d.state.setBootstrapped(t, true);
    });
    return d;
  }

  Future<void> dispose() async {
    await engine.dispose();
    notifier.dispose();
    await db.close();
    if (base.existsSync()) await base.delete(recursive: true);
  }

  Future<SyncOutcome> sync() {
    clock = clock.add(const Duration(minutes: 5));
    return engine.syncNow();
  }

  // ------------------------------------------------------------ seeding

  Future<void> seedBusiness({
    bool enabled = true,
    String? rate,
    String? rateEventId,
    String? rateConfirmedAt,
    String margin = '15',
    String step = '1000',
    String mode = 'nearest',
    int version = 3,
  }) => db.insert('synced_entities', {
    'entity': 'business',
    'id': fxBizId,
    'version': version,
    'json': jsonEncode({
      'id': fxBizId,
      'name': 'Shop',
      'currency': 'SDG',
      'timezone': 'Africa/Khartoum',
      'fx_enabled': enabled,
      'fx_currency': 'USD',
      'fx_default_margin_pct': margin,
      'fx_rounding_step': step,
      'fx_rounding_mode': mode,
      'fx_rate': rate,
      'fx_rate_event_id': rateEventId,
      'fx_rate_confirmed_at': rateConfirmedAt,
      'fx_local_decimals': 2,
    }),
    'updated_at': '2026-12-01T00:00:00Z',
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> seedCategory(
    String id, {
    String? parent,
    String? margin,
    bool excluded = false,
    int? version = 1,
  }) => db.insert('categories', {
    'id': id,
    'tenant_id': 't1',
    'parent_id': parent,
    'name': id,
    'json': jsonEncode({
      'id': id,
      'name': id,
      'parent': parent,
      'is_active': true,
      'fx_margin_pct': margin,
      'fx_excluded': excluded,
      'product_count': 0,
    }),
    'updated_at': '2026-12-01T00:00:00Z',
    'version': version,
  });

  Future<void> seedProduct(
    String id, {
    required String category,
    String price = '1.00',
    String costPrice = '1.00',
    bool linked = false,
    String? costForeign,
    String? margin,
    int? version = 1,
  }) {
    final j = <String, dynamic>{
      'id': id,
      'name': id,
      'category': category,
      'category_name': category,
      'price': price,
      'cost_price': costPrice,
      'unit': 'piece',
      'is_active': true,
      'track_inventory': false,
      'stock_level': 0.0,
      'fx_linked': linked,
      'cost_foreign': costForeign,
      'fx_margin_pct': margin,
    };
    return db.insert('products', {
      'id': id,
      'category_id': category,
      'name': id,
      'price': price,
      'stock_level': 0.0,
      ...ProductDerived.columnsOf(j),
      'json': jsonEncode(j),
      'updated_at': '2026-12-01T00:00:00Z',
      'version': version,
      'server_json': jsonEncode({...j, 'version': version}),
    });
  }

  /// The default catalog of the brief: shop default 15 %, step 1000.
  ///  - p1 linked, cost 100, category phones (10 %)
  ///  - p2 linked, cost 900, own 15 %
  ///  - p3 not linked
  ///  - p4 linked but in the permanently excluded category "food"
  ///  - p5 linked, cost 10, default margin (excluded by the event)
  Future<void> seedCatalog({String? rate, String? rateEventId}) async {
    await seedBusiness(rate: rate, rateEventId: rateEventId);
    await seedCategory('elec', margin: '20');
    await seedCategory('phones', parent: 'elec', margin: '10');
    await seedCategory('food', excluded: true);
    await seedCategory('misc');
    await seedProduct(
      'p1',
      category: 'phones',
      linked: true,
      costForeign: '100',
    );
    await seedProduct(
      'p2',
      category: 'elec',
      linked: true,
      costForeign: '900',
      margin: '15',
    );
    await seedProduct('p3', category: 'misc', price: '50.00');
    await seedProduct('p4', category: 'food', linked: true, costForeign: '5');
    await seedProduct('p5', category: 'misc', linked: true, costForeign: '10');
  }

  // ------------------------------------------------------------ reading

  Future<Map<String, dynamic>> productJson(String id) async =>
      jsonDecode(
            (await db.query(
                  'products',
                  where: 'id = ?',
                  whereArgs: [id],
                )).single['json']
                as String,
          )
          as Map<String, dynamic>;

  Future<Object?> productColumn(String id, String col) async => (await db.query(
    'products',
    where: 'id = ?',
    whereArgs: [id],
  )).single[col];

  Future<String> priceOf(String id) async =>
      (await productJson(id))['price'] as String;

  Future<Map<String, dynamic>> businessJson() async =>
      jsonDecode(
            (await db.query(
                  'synced_entities',
                  where: 'entity = ? AND id = ?',
                  whereArgs: ['business', fxBizId],
                )).single['json']
                as String,
          )
          as Map<String, dynamic>;

  Future<Map<String, dynamic>?> entityJson(String entity, String id) async {
    final r = await db.query(
      'synced_entities',
      where: 'entity = ? AND id = ?',
      whereArgs: [entity, id],
    );
    return r.isEmpty
        ? null
        : jsonDecode(r.single['json'] as String) as Map<String, dynamic>;
  }

  Future<List<OutboxEntry>> outboxRows() async => (await db.query(
    'outbox',
    orderBy: 'seq',
  )).map(OutboxEntry.fromRow).toList();
}
