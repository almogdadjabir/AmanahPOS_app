import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/features/stockcount/data/stock_count_draft_store.dart';
import 'package:amana_pos/features/stockcount/presentation/bloc/stock_count_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../inventory/stock_test_db.dart';

class _Service extends Fake implements StockService {
  List<CountLine>? applied;

  @override
  Future<CountOutcome> applyCount({
    required String shopId,
    required List<CountLine> lines,
    String reason = 'Stock count',
  }) async {
    applied = lines;
    return CountOutcome(
      changed: lines.length,
      matched: 0,
      added: BigInt.zero,
      taken: BigInt.zero,
    );
  }
}

void main() {
  late StockListStore store;
  late Database db;
  late StockCountDraftStore drafts;
  late _Service service;

  StockCountCubit open({String? scope = 'u1:b1:shop1'}) => StockCountCubit(
    store: store,
    service: () => service,
    shopId: 'shop1',
    drafts: drafts,
    draftScope: scope,
    draftDelay: const Duration(milliseconds: 10),
  );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 80));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final (odb, d) = await openStockDb(30);
    db = d;
    store = StockListStore(db: odb);
    drafts = StockCountDraftStore();
    service = _Service();
  });
  tearDown(() => db.close());

  test('an empty field is not a count of zero', () async {
    final c = open();
    final row = (await store.productRow('shop1', 'p1'))!;
    c.typed(row, '');
    expect(c.state.counted, 0);
    expect(c.entry('p1'), isNull);
    c.typed(row, '0');
    expect(c.entry('p1')!.counted, BigInt.zero);
    expect(c.state.changing, 1);
    await c.close();
  });

  test(
    'typing is saved; a new cubit resumes it with the same baseline',
    () async {
      var c = open();
      final row = (await store.productRow('shop1', 'p1'))!; // 50 in stock
      c.typed(row, '48');
      await settle();
      await c.close();

      // 5 are sold while the count sits unfinished.
      await db.update('stock', {'quantity': 45}, where: "product_id = 'p1'");

      c = open();
      final draft = (await c.peekDraft())!;
      expect(draft.counted, 1);
      expect(await c.resumeDraft(draft), 1);
      final e = c.entry('p1')!;
      expect(e.text, '48');
      // Compared with what the shelf had when it was counted (50), so the
      // sale since is never undone: the change is -2, not +3.
      expect(e.diff, BigInt.from(-2000));
      expect(e.moved, isTrue);
      expect(e.current, BigInt.from(45000));
      await c.close();
    },
  );

  test(
    'retyping a resumed count counts again against today\'s stock',
    () async {
      var c = open();
      final row = (await store.productRow('shop1', 'p1'))!; // 50
      c.typed(row, '48');
      await settle();
      await c.close();
      await db.update('stock', {'quantity': 45}, where: "product_id = 'p1'");
      c = open();
      await c.resumeDraft((await c.peekDraft())!);
      expect(c.entry('p1')!.moved, isTrue);
      final now = (await store.productRow('shop1', 'p1'))!; // 45
      c.typed(now, '44');
      final e = c.entry('p1')!;
      expect(e.moved, isFalse);
      expect(e.diff, BigInt.from(-1000)); // 44 against today's 45
      await c.close();
    },
  );

  test('a draft never changes stock, and applying clears it', () async {
    final c = open();
    final row = (await store.productRow('shop1', 'p2'))!;
    c.typed(row, '40');
    await settle();
    final q = await db.query('stock', where: "product_id = 'p2'");
    expect(q.first['quantity'], 50);
    final out = await c.save(errorText: 'x');
    expect(out, isNotNull);
    expect(service.applied!.single.counted, BigInt.from(40000));
    expect(await drafts.load('u1:b1:shop1'), isNull);
    await c.close();
  });

  test('drafts are scoped: another user or shop sees nothing', () async {
    final a = open();
    a.typed((await store.productRow('shop1', 'p1'))!, '10');
    await settle();
    await a.close();
    expect(await open(scope: 'u2:b1:shop1').peekDraft(), isNull);
    expect(await open(scope: 'u1:b1:shop2').peekDraft(), isNull);
    expect(await open().peekDraft(), isNotNull);
  });

  test('a product removed since is left out of the resume', () async {
    final a = open();
    a.typed((await store.productRow('shop1', 'p1'))!, '10');
    a.typed((await store.productRow('shop1', 'p2'))!, '11');
    await settle();
    await a.close();
    await db.update('products', {'is_active': 0}, where: "id = 'p2'");
    final c = open();
    final restored = await c.resumeDraft((await c.peekDraft())!);
    expect(restored, 1);
    expect(c.entry('p2'), isNull);
    await c.close();
  });

  test('discard removes the draft', () async {
    final a = open();
    a.typed((await store.productRow('shop1', 'p1'))!, '10');
    await settle();
    await a.discardDraft();
    expect(await open().peekDraft(), isNull);
    await a.close();
  });

  test('no scope (no signed-in user) keeps no draft', () async {
    final a = open(scope: null);
    a.typed((await store.productRow('shop1', 'p1'))!, '10');
    await settle();
    expect(a.keepsDraft, isFalse);
    await a.close();
  });
}
