import 'package:amana_pos/core/sync/sync_scope.dart';
import 'package:amana_pos/features/customers/data/customer_profile_reader.dart';
import 'package:amana_pos/features/customers/data/models/requests/customer_request_dto.dart';
import 'package:amana_pos/features/customers/data/repository_impl/customer_repo_impl.dart';
import 'package:amana_pos/features/customers/domain/customer_service.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart';
import 'package:amana_pos/features/debts/data/debt_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';

void main() {
  late SaleFixture f;
  late CustomerRepoImpl repo;
  late CustomerProfileReader reader;

  setUp(() async {
    f = await SaleFixture.on(await openTestDb());
    final svc = CustomerService(writer: f.writer, now: () => f.clock);
    repo = CustomerRepoImpl(writer: f.writer, service: () => svc);
    reader = CustomerProfileReader(
      db: f.odb,
      notifier: f.notifier,
      outbox: f.outbox,
      tenantId: () => 'b1',
    );
    SyncScope.current = kScope;
    await f.seedShop(kShop, businessId: 'b1');
    await f.seedShop('other-shop', businessId: 'b2');
  });
  tearDown(() async {
    SyncScope.current = null;
    f.notifier.dispose();
    await f.db.close();
  });

  Future<String> ahmed() async => (await repo.createCustomer(
    request: const CustomerRequestDto(
      name: 'Ahmed',
      phone: '0912345678',
      email: 'a@x.sd',
      address: 'Omdurman',
      notes: 'Pays monthly',
    ),
  )).getOrElse((_) => throw StateError('create')).data!.id!;

  Future<void> sale(
    String id,
    String customer,
    String amount,
    String at, {
    String method = 'cash',
    String status = 'completed',
    String sync = 'synced',
    String shop = kShop,
  }) => f.db.insert('sales', {
    'id': id,
    'shop_id': shop,
    'customer_id': customer,
    'status': status,
    'payment_method': method,
    'subtotal': amount,
    'discount': '0',
    'tax_amount': '0',
    'net_amount': amount,
    'occurred_at': at,
    'sync_state': sync,
  });

  test('an update that names only some fields keeps the others', () async {
    final id = await ahmed();
    await repo.updateCustomer(
      customerId: id,
      request: const CustomerRequestDto(name: 'Ahmed Hassan'),
    );
    final c = (await reader.customer(id))!;
    expect(c.name, 'Ahmed Hassan');
    expect(c.phone, '0912345678');
    expect(c.email, 'a@x.sd');
    expect(c.address, 'Omdurman');
    expect(c.notes, 'Pays monthly');
  });

  test('an empty field in an update clears it', () async {
    final id = await ahmed();
    await repo.updateCustomer(
      customerId: id,
      request: const CustomerRequestDto(name: 'Ahmed', notes: ''),
    );
    final c = (await reader.customer(id))!;
    expect(c.notes ?? '', '');
    expect(c.phone, '0912345678');
  });

  test('purchases: totals come from this phone\'s live sales', () async {
    final id = await ahmed();
    await sale('s1', id, '100', '2026-11-01T10:00:00.000Z');
    await sale('s2', id, '50', '2026-11-05T10:00:00.000Z', sync: 'pending');
    await sale(
      's3',
      id,
      '999',
      '2026-11-06T10:00:00.000Z',
      status: 'cancelled',
    );
    await sale('s4', id, '999', '2026-11-07T10:00:00.000Z', sync: 'rejected');
    await sale('s5', id, '999', '2026-11-08T10:00:00.000Z', shop: 'other-shop');
    await f.db.insert('sale_refunds', {
      'id': 'r1',
      'sale_id': 's1',
      'total': '30',
      'occurred_at': '2026-11-02T10:00:00.000Z',
      'sync_state': 'synced',
    });
    final p = await reader.purchases(id);
    expect(p.sales.map((s) => s.id), ['s2', 's1']);
    expect(p.bought, 120);
    expect(p.lastVisit, DateTime.utc(2026, 11, 5, 10));
  });

  test('debt age is the oldest sale payments have not covered', () async {
    final id = await ahmed();
    await sale('s1', id, '100', '2026-11-01T10:00:00.000Z', method: 'credit');
    await sale('s2', id, '50', '2026-11-05T10:00:00.000Z', method: 'credit');
    await f.db.insert('debt_entries', {
      'id': 'd1',
      'customer_id': id,
      'kind': 'payment',
      'amount': '120',
      'method': 'cash',
      'occurred_at': '2026-11-06T10:00:00.000Z',
      'sync_state': 'synced',
    });
    final d = (await const DebtStore().debtors(f.db)).single;
    expect(d.since, DateTime.utc(2026, 11, 5, 10));
    expect(d.phone, '0912345678');
    expect(d.inactive, isFalse);
  });

  test('a phone number is matched however it was typed', () async {
    final id = await ahmed();
    expect((await reader.withPhone('+249 91 234 5678'))?.id, id);
    expect(await reader.withPhone('0912345678', excludeId: id), isNull);
    expect(await reader.withPhone('0999'), isNull);
  });

  test('WhatsApp numbers carry the country code', () {
    expect(whatsappNumber('0912 345 678'), '249912345678');
    expect(whatsappNumber('912345678'), '249912345678');
    expect(whatsappNumber('+249912345678'), '249912345678');
    expect(whatsappNumber('00249912345678'), '249912345678');
    expect(whatsappNumber('0544097335'), '971544097335');
    expect(whatsappNumber(''), '');
  });
}
