import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/settings/presentation/widgets/option_sheet.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a tap above the sheet closes it', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDsSheet<void>(
              context,
              builder: (_) => OptionSheet<int>(
                title: 'Pick',
                actionLabel: 'Add',
                onAction: () {},
                options: const [],
                selected: null,
                onSelect: (_) {},
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.text('Pick')).dy, greaterThan(400));
    await t.tapAt(const Offset(195, 200));
    await t.pumpAndSettle();

    expect(find.text('Pick'), findsNothing);
  });
}
