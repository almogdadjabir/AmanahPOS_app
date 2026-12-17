import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart';
import 'package:amana_pos/features/debts/domain/debt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool phone(String q, String stored) =>
      customerMatches(q, name: 'Sara', phone: stored);

  group('phone search', () {
    test('Sudanese formats and Arabic-Indic digits find one number', () {
      for (final q in [
        '0912776979',
        '912776979',
        '+249912776979',
        '٠٩١٢٧٧٦٩٧٩',
        '۰۹۱۲۷۷۶۹۷۹',
        '0912 776 979',
        '91277',
      ]) {
        expect(phone(q, '0912776979'), isTrue, reason: q);
        expect(phone(q, '+249912776979'), isTrue, reason: q);
      }
    });

    test('UAE formats', () {
      for (final q in ['0544097335', '544097335', '+971544097335']) {
        expect(phone(q, '0544097335'), isTrue, reason: q);
        expect(phone(q, '+971544097335'), isTrue, reason: q);
      }
    });

    test('a different number does not match', () {
      expect(phone('0912776978', '0912776979'), isFalse);
    });
  });

  test('names match as typed, mixed language, case-insensitive', () {
    expect(customerMatches('ahm', name: 'Ahmed Ali'), isTrue);
    expect(customerMatches('أحمد', name: 'أحمد Store'), isTrue);
    expect(customerMatches('zzz', name: 'Ahmed'), isFalse);
    expect(customerMatches('', name: 'x'), isTrue);
  });

  test('whatsappNumber reads Arabic digits', () {
    expect(whatsappNumber('٠٩١٢٧٧٦٩٧٩'), '249912776979');
  });

  test('debt age buckets', () {
    expect(DebtAge.ofDays(0), DebtAge.under7);
    expect(DebtAge.ofDays(6), DebtAge.under7);
    expect(DebtAge.ofDays(7), DebtAge.from7to30);
    expect(DebtAge.ofDays(30), DebtAge.from7to30);
    expect(DebtAge.ofDays(31), DebtAge.from31to60);
    expect(DebtAge.ofDays(60), DebtAge.from31to60);
    expect(DebtAge.ofDays(61), DebtAge.over60);
  });
}
