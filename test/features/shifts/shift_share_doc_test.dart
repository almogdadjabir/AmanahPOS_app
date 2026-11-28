import 'package:amana_pos/features/shifts/domain/cash_expectation.dart';
import 'package:amana_pos/features/shifts/domain/shift.dart';
import 'package:amana_pos/features/shifts/presentation/shift_share_doc.dart';
import 'package:amana_pos/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  final shift = ShiftInfo(
    id: 's1',
    shopId: 'shop',
    openedAt: DateTime.utc(2026, 11, 26, 8),
    openedByName: 'Sara',
    origin: ShiftOrigin.manual,
    openingCash: BigInt.from(50000),
    closedAt: DateTime.utc(2026, 11, 26, 20),
    counted: BigInt.from(95000),
    expected: BigInt.from(100000),
  );
  final figures = ShiftFigures(
    parts: CashParts.openingOnly(BigInt.from(50000)),
    salesCount: 3,
    salesTotal: BigInt.from(70000),
  );

  test('drawer on: the sheet rows and the counted cash as the headline', () {
    final d = buildShiftShareDoc(
      tr: AppLocalizationsEn(),
      locale: 'en',
      isRtl: false,
      businessName: 'Al Noor',
      shift: shift,
      figures: figures,
      drawer: true,
      offset: Duration.zero,
      now: DateTime(2026, 11, 26, 21),
    );
    expect(d.title, 'Shifts');
    expect(d.headlineValue, '950.00');
    expect(d.sections.single.rows.length, 7);
    expect(d.rangeLabel, '26/11 08:00 – 20:00');
    expect(d.fileSlug, 'shift_summary');
  });

  test('drawer off: cash sales and the total', () {
    final d = buildShiftShareDoc(
      tr: AppLocalizationsEn(),
      locale: 'en',
      isRtl: false,
      businessName: '',
      shift: shift,
      figures: figures,
      drawer: false,
      offset: Duration.zero,
      now: DateTime(2026, 11, 26, 21),
    );
    expect(d.headlineValue, '700.00');
    expect(d.sections.single.rows.last.value, '700.00');
  });
}
