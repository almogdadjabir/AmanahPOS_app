import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope.fixed(
    scale: 1,
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 240, child: Center(child: child)),
      ),
    ),
  ),
);

const _long = 'This card is not supported for adding right now, try another card';

void main() {
  testWidgets('a large badge stays on one line by default', (t) async {
    await t.pumpWidget(_wrap(const DsBadge.large(_long, type: DsBadgeType.negative)));
    final text = t.widget<Text>(find.text(_long));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
  });

  testWidgets('maxLines null wraps the label and grows the badge', (t) async {
    await t.pumpWidget(
      _wrap(
        const DsBadge.large(
          _long,
          type: DsBadgeType.negative,
          icon: PhosphorIconsFill.info,
          maxLines: null,
          textAlign: TextAlign.center,
        ),
      ),
    );
    final text = t.widget<Text>(find.text(_long));
    expect(text.maxLines, isNull);
    expect(text.textAlign, TextAlign.center);
    final single = t.getSize(find.byType(DsBadge));
    await t.pumpWidget(_wrap(const DsBadge.large('Short', type: DsBadgeType.negative)));
    expect(single.height, greaterThan(t.getSize(find.byType(DsBadge)).height * 1.5));
    expect(single.width, lessThanOrEqualTo(240));
    expect(t.takeException(), isNull);
  });

  testWidgets('a short wrapping badge hugs its label like the one-line pill', (t) async {
    await t.pumpWidget(_wrap(const DsBadge.large('Short', type: DsBadgeType.negative)));
    final pill = t.getSize(find.byType(DsBadge));
    await t.pumpWidget(
      _wrap(const DsBadge.large('Short', type: DsBadgeType.negative, maxLines: null)),
    );
    expect(t.getSize(find.byType(DsBadge)), pill);
  });

  testWidgets('a wrapped label hugs its longest line so the icon stays beside it', (t) async {
    await t.pumpWidget(
      _wrap(
        const DsBadge.large(
          _long,
          type: DsBadgeType.negative,
          icon: PhosphorIconsFill.info,
          maxLines: null,
          textAlign: TextAlign.center,
        ),
      ),
    );
    final icon = t.getRect(find.byType(Icon));
    final text = t.getRect(find.text(_long));
    expect(t.widget<Text>(find.text(_long)).textWidthBasis, TextWidthBasis.longestLine);
    expect(text.left - icon.right, 8);
  });
}
