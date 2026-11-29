import 'package:amana_pos/features/cart/presentation/discount_preset_chips.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/widgets/app_filter_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final dir in TextDirection.values) {
    testWidgets('tapping a chip reports it and marks it selected ($dir)', (
      t,
    ) async {
      final typed = ValueNotifier<String>('');
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Directionality(
            textDirection: dir,
            child: Scaffold(
              body: ValueListenableBuilder<String>(
                valueListenable: typed,
                builder: (_, v, _) => DiscountPresetChips(
                  typed: v,
                  onPick: (p) => typed.value = '$p',
                ),
              ),
            ),
          ),
        ),
      );
      bool selected(String label) => t
          .widget<AppFilterChip>(find.widgetWithText(AppFilterChip, label))
          .selected;

      expect(selected('10%'), isFalse);
      await t.tap(find.text('10%'));
      await t.pump();
      expect(typed.value, '10');
      expect(selected('10%'), isTrue);
      expect(selected('5%'), isFalse);

      typed.value = '12';
      await t.pump();
      expect(selected('10%'), isFalse);
    });
  }

  testWidgets('chips above the cap are not shown', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: DiscountPresetChips(typed: '', maxPercent: 20, onPick: (_) {}),
        ),
      ),
    );
    expect(find.text('20%'), findsOneWidget);
    expect(find.text('25%'), findsNothing);
  });
}
