import 'package:amana_pos/features/receipt/presentation/receipt_format.dart';
import 'package:amana_pos/l10n/app_localizations_ar.dart';
import 'package:amana_pos/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every sale payment method has an Arabic label, none is English', () {
    final ar = AppLocalizationsAr();
    for (final m in ['cash', 'bankak', 'card', 'split', 'credit']) {
      final label = receiptMethod(ar, m);
      expect(
        RegExp(r'[A-Za-z]').hasMatch(label),
        isFalse,
        reason: '$m -> $label',
      );
    }
  });

  test('split allocation wording says allocated, not paid', () {
    expect(AppLocalizationsEn().spPaid, 'Full amount allocated');
    expect(AppLocalizationsAr().spPaid, 'تم توزيع المبلغ بالكامل');
  });
}
