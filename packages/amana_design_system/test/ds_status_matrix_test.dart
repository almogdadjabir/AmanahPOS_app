// Every status configuration, in every theme mode and both type scales, at
// the widths and heights the host actually uses. A 135pt badge plus an amount,
// a party row, a list card and a button on one non-scrolling screen is the
// likeliest thing here to overflow at the large accessibility scale.
import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _amount() => const Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    DsText.callout('Send'),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: DsText.title1('5 000 000')),
        DsText.caption2('UZS'),
      ],
    ),
  ],
);

// Deliberately long, to stand in for a Russian or Karakalpak translation.
Widget _longAmount() => const Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    DsText.callout('Переведено получателю'),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: DsText.title1('123 456 789 000')),
        DsText.caption2('UZS'),
      ],
    ),
  ],
);

Widget _party(String header, String name) => DsList(
  header: DsListHeader(title: header),
  children: [
    DsListItem(
      leading: DsAvatar(name),
      child: DsListText.twoLine(
        name,
        twoLineType: DsListTextTwoLineType.labelText,
        subtitle: '*0070',
      ),
    ),
  ],
);

Widget _actions(List<String> labels) => DsList(
  hasBackground: true,
  hasDivider: true,
  children: [
    for (final label in labels) DsListItem(onTap: _noop, child: DsListText.oneLine(label)),
  ],
);

Widget _close() => const DsButton.primary(onPressed: _noop, label: 'Close', isElevated: true);

Map<String, Widget> configurations() => {
  'loading': const DsStatusView.loading(semanticLabel: 'Processing'),
  'success — send': DsStatusView.success(
    semanticLabel: 'Sent',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _amount(),
        _party('To', 'Nail Y.'),
        _actions(const ['Details and reciept', 'Add to Favorites']),
      ],
    ),
    action: _close(),
  ),
  'success — received, single action': DsStatusView.success(
    semanticLabel: 'Received',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _amount(),
        _party('From', 'Nail Y.'),
        _actions(const ['Details and reciept']),
      ],
    ),
    action: _close(),
  ),
  'success — no action': DsStatusView.success(
    semanticLabel: 'Paid',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _amount(),
        _actions(const ['Details and reciept']),
      ],
    ),
  ),
  'success — long copy': DsStatusView.success(
    semanticLabel: 'Оплачено',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _longAmount(),
        _party('Получателю', 'Наиль Ярмухаметов'),
        _actions(const ['Подробности и квитанция', 'Добавить в избранное']),
      ],
    ),
    action: _close(),
  ),
  'success — bare content': const DsStatusView.success(
    semanticLabel: 'Done',
    content: SizedBox.shrink(),
  ),
  'pending — two actions': DsStatusView.pending(
    semanticLabel: 'Processing',
    content: const Padding(
      padding: EdgeInsets.symmetric(horizontal: DsSpace.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsText.title1('Payment is processing', align: TextAlign.center),
          DsText.body(
            'Money is on the way. Check the status in a few minutes.',
            align: TextAlign.center,
          ),
        ],
      ),
    ),
    action: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DsButton.secondary(onPressed: _noop, label: 'Check status'),
        const DsGap.v(DsSpace.xs),
        _close(),
      ],
    ),
  ),
  'pending — long copy': const DsStatusView.pending(
    semanticLabel: 'Обрабатывается',
    content: Padding(
      padding: EdgeInsets.symmetric(horizontal: DsSpace.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsText.title1('Платёж обрабатывается', align: TextAlign.center),
          DsText.body(
            'Деньги уже в пути, проверьте статус через несколько минут.',
            align: TextAlign.center,
          ),
        ],
      ),
    ),
  ),
  // A caller may show only an action.
  'failure — action only': DsStatusView.failure(semanticLabel: 'Failed', action: _close()),
  'failure — nothing at all': const DsStatusView.failure(semanticLabel: 'Failed'),
  'failure — with content': DsStatusView.failure(
    semanticLabel: 'Не удалось',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _longAmount(),
        _actions(const ['Подробности и квитанция', 'Повторить платёж']),
      ],
    ),
    action: _close(),
  ),
};

void main() {
  // 320 = the narrowest phone we support. 358 = a 390pt phone less the page
  // gutters. 768 = tablet-ish. 874 is the design height; 640 is a small phone
  // in landscape-ish vertical space, where the content has least room.
  for (final size in const [Size(320, 874), Size(358, 874), Size(768, 874), Size(320, 640)]) {
    for (final mode in DsThemeMode.values) {
      for (final scale in DsTypeScale.values) {
        testWidgets(
          'status lays out at ${size.width.toInt()}x${size.height.toInt()} / $mode / $scale',
          (tester) async {
            for (final entry in configurations().entries) {
              await tester.pumpWidget(
                MaterialApp(
                  theme: dsThemeData(mode: mode, scale: scale),
                  home: Scaffold(
                    body: Center(
                      child: SizedBox(width: size.width, height: size.height, child: entry.value),
                    ),
                  ),
                ),
              );
              // The glyph field loops forever, so never pumpAndSettle here.
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 700));

              expect(
                tester.takeException(),
                isNull,
                reason: '${entry.key} overflows at $size / $mode / $scale',
              );
            }
          },
        );
      }
    }
  }

  testWidgets('every brand renders the status view', (tester) async {
    for (final brand in DsBrand.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: dsThemeData(mode: DsThemeMode.dark, scale: DsTypeScale.regular),
          home: DsBrandScope(
            brand: brand,
            child: Scaffold(
              body: SizedBox(
                width: 402,
                height: 874,
                child: DsStatusView.success(
                  semanticLabel: 'Sent',
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _amount(),
                      _actions(const ['Details and reciept']),
                    ],
                  ),
                  action: _close(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'status view fails under $brand');
    }
  });
}

void _noop() {}
