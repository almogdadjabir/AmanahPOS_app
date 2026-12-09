import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Russian labels outgrow one line beside a trailing button; titleMaxLines lets them wrap.
void main() {
  const long = 'Создана заявка на печать карты и передана в отделение банка';

  Widget host(Widget text) => MaterialApp(
    theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
    home: DsScaleScope.fixed(
      scale: 1,
      child: Scaffold(
        body: SizedBox(
          width: 320,
          child: DsListItem(
            trailing: DsButton.primary(label: 'Оплатить', size: DsButtonSize.md, onPressed: () {}),
            child: text,
          ),
        ),
      ),
    ),
  );

  double lineHeightOf(WidgetTester tester) {
    final text = tester.widget<Text>(find.text(long));
    return text.style!.fontSize! * text.style!.height!;
  }

  testWidgets('the title stays on one line by default', (tester) async {
    await tester.pumpWidget(host(const DsListText.oneLine(long)));

    expect(tester.widget<Text>(find.text(long)).maxLines, 1);
    expect(tester.getSize(find.text(long)).height, lessThan(lineHeightOf(tester) * 1.5));
  });

  testWidgets('a one-line title wraps when titleMaxLines allows it', (tester) async {
    await tester.pumpWidget(host(const DsListText.oneLine(long, titleMaxLines: 3)));

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text(long)).height, greaterThan(lineHeightOf(tester) * 1.5));
  });

  testWidgets('a two-line title wraps above its subtitle', (tester) async {
    await tester.pumpWidget(
      host(
        const DsListText.twoLine(
          long,
          twoLineType: DsListTextTwoLineType.labelText,
          subtitle: 'Банк принял заявку',
          titleMaxLines: 3,
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text(long)).height, greaterThan(lineHeightOf(tester) * 1.5));
    expect(
      tester.getTopLeft(find.text('Банк принял заявку')).dy,
      greaterThan(tester.getBottomLeft(find.text(long)).dy - 1),
    );
  });

  testWidgets('a big list header wraps when titleMaxLines allows it', (tester) async {
    const header = 'Ko‘rishda qiynalsangiz, sizga yordam beramiz, tanlang:';
    await tester.pumpWidget(
      MaterialApp(
        theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
        home: const DsScaleScope.fixed(
          scale: 1,
          child: Scaffold(
            body: SizedBox(
              width: 320,
              child: DsListHeader(title: header, size: DsListHeaderSize.big, titleMaxLines: 3),
            ),
          ),
        ),
      ),
    );

    final text = tester.widget<Text>(find.text(header));
    expect(text.maxLines, 3);
    expect(
      tester.getSize(find.text(header)).height,
      greaterThan(text.style!.fontSize! * text.style!.height! * 1.5),
    );
  });
}
