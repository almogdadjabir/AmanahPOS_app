import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) => MediaQuery(
  data: const MediaQueryData(size: Size(402, 874)),
  child: MaterialApp(
    theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
    builder: (context, app) => Directionality(textDirection: direction, child: app!),
    home: DsScaleScope.fixed(
      scale: 1,
      child: Material(type: MaterialType.transparency, child: child),
    ),
  ),
);

void main() {
  group('DsPhoneField', () {
    testWidgets('shows flag + dial code, forwards taps and submit, stays LTR in RTL', (t) async {
      final controller = TextEditingController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      var countryTaps = 0;
      var submitted = 0;

      await t.pumpWidget(
        _host(
          direction: TextDirection.rtl,
          Center(
            child: DsPhoneField(
              controller: controller,
              focusNode: focus,
              flag: 'SD',
              dialCode: '+249',
              hint: '912 345 678',
              onCountryTap: () => countryTaps++,
              onSubmitted: () => submitted++,
            ),
          ),
        ),
      );

      expect(find.text('+249'), findsOneWidget);
      expect(find.text('912 345 678'), findsOneWidget);

      await t.tap(find.text('+249'));
      expect(countryTaps, 1);

      await t.enterText(find.byType(TextField), '912345678');
      await t.testTextInput.receiveAction(TextInputAction.done);
      expect(submitted, 1);

      // The row keeps number order even in an RTL app: country chip on the left.
      expect(t.getTopLeft(find.text('+249')).dx, lessThan(t.getTopLeft(find.byType(TextField)).dx));
    });

    testWidgets('shows the error text in the frame', (t) async {
      final controller = TextEditingController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await t.pumpWidget(
        _host(
          Center(
            child: DsPhoneField(
              controller: controller,
              focusNode: focus,
              flag: 'SD',
              dialCode: '+249',
              hint: '9',
              errorText: 'Invalid number',
              onCountryTap: () {},
            ),
          ),
        ),
      );
      expect(find.text('Invalid number'), findsOneWidget);
    });
  });

  group('DsRichText', () {
    testWidgets('a link span fires its tap and plain spans do not', (t) async {
      var taps = 0;
      await t.pumpWidget(
        _host(
          Center(
            child: DsRichText(
              spans: [
                const DsTextSpan('Wrong number? '),
                DsTextSpan('Change it', onTap: () => taps++),
              ],
            ),
          ),
        ),
      );

      final rich = find.byType(RichText).last;
      final box = t.getRect(rich);
      // The link is the trailing part of the sentence.
      await t.tapAt(Offset(box.right - 10, box.center.dy));
      expect(taps, 1);
    });
  });

  group('DsScreen and DsAmanaMark', () {
    testWidgets('DsScreen paints the base background and DsAmanaMark builds in light and dark', (
      t,
    ) async {
      await t.pumpWidget(_host(const DsScreen(child: Center(child: DsAmanaMark(size: 44)))));
      expect(find.byType(DsAmanaMark), findsOneWidget);
      expect(t.getSize(find.byType(DsAmanaMark)), const Size(44, 44));
      expect(tester(t).backgroundColor, DsColors.light.globalBackgroundBase);

      await t.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(402, 874)),
          child: MaterialApp(
            theme: dsThemeData(mode: DsThemeMode.dark, scale: DsTypeScale.regular),
            home: const DsScreen(child: Center(child: DsAmanaMark())),
          ),
        ),
      );
      expect(find.byType(DsAmanaMark), findsOneWidget);
    });
  });
}

Scaffold tester(WidgetTester t) => t.widget<Scaffold>(find.byType(Scaffold));
