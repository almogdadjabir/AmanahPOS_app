import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: DsScaleScope(child: Scaffold(body: child)),
);

void main() {
  testWidgets('renders the message', (tester) async {
    await tester.pumpWidget(_host(const DsInlineAlert.negative(message: 'User already exists')));

    expect(find.text('User already exists'), findsOneWidget);
  });

  testWidgets('renders a title above the message when given one', (tester) async {
    await tester.pumpWidget(
      _host(const DsInlineAlert.negative(title: 'Could not continue', message: 'Try again')),
    );

    expect(find.text('Could not continue'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  // Each tone carries its own glyph so the alert reads before it is read.
  testWidgets('each tone has its own glyph', (tester) async {
    for (final (alert, glyph) in <(Widget, IconData)>[
      (const DsInlineAlert.negative(message: 'm'), PhosphorIconsFill.info),
      (const DsInlineAlert.positive(message: 'm'), PhosphorIconsFill.checkCircle),
      (const DsInlineAlert.warning(message: 'm'), PhosphorIconsFill.warning),
      (const DsInlineAlert.info(message: 'm'), PhosphorIconsFill.info),
    ]) {
      await tester.pumpWidget(_host(alert));
      expect(find.byIcon(glyph), findsOneWidget);
    }
  });

  group('dismissal', () {
    // An alert stating something the person cannot change has nothing to dismiss to, so the
    // close button is opt-in rather than always present.
    testWidgets('offers no close button without a handler', (tester) async {
      await tester.pumpWidget(_host(const DsInlineAlert.negative(message: 'm')));

      expect(find.byIcon(PhosphorIconsBold.x), findsNothing);
    });

    testWidgets('closes through the handler it was given', (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(
        _host(DsInlineAlert.negative(message: 'm', onDismiss: () => dismissed++)),
      );

      await tester.tap(find.byIcon(PhosphorIconsBold.x));
      await tester.pump();

      expect(dismissed, 1);
    });

    testWidgets('the close button is a named button for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(DsInlineAlert.negative(message: 'm', onDismiss: () {}, semanticLabel: 'Dismiss')),
      );

      expect(
        find.bySemanticsLabel('Dismiss'),
        findsOneWidget,
        reason: 'the close button needs a label of its own; the icon says nothing',
      );
      handle.dispose();
    });
  });

  // Announced when it appears: the alert is usually the answer to something the person just
  // did, and a screen reader user gets no other signal that it arrived.
  testWidgets('announces itself as a live region', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const DsInlineAlert.negative(message: 'User already exists')));

    final node = tester.getSemantics(find.text('User already exists'));
    expect(node.flagsCollection.isLiveRegion, isTrue);
    expect(node.label, contains('Error'));
    expect(node.label, contains('User already exists'));
    handle.dispose();
  });

  testWidgets('a long message wraps instead of overflowing', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 320,
          child: DsInlineAlert.negative(
            message:
                'This document is already registered to an account. Log in with it instead, '
                'or check the number you entered.',
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  // Every content shape has to hold its own geometry: one line, wrapped lines, a title with
  // a description, and a description on its own. Asserted as relationships, not pixels, so
  // they hold at every type scale.
  group('layout', () {
    const _wrapping =
        'This document is already registered to an account. Log in with it instead, '
        'or check the number you entered.';

    Future<Size> sizeOf(WidgetTester tester, Widget alert) async {
      await tester.pumpWidget(_host(SizedBox(width: 340, child: alert)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      return tester.getSize(find.byType(DsInlineAlert));
    }

    testWidgets('a one-line message is a single row the height of a tap target', (tester) async {
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 340,
            child: DsInlineAlert.negative(message: 'Short', onDismiss: () {}),
          ),
        ),
      );

      final alert = tester.getSize(find.byType(DsInlineAlert));
      final target = tester.getSize(
        find.ancestor(of: find.byIcon(PhosphorIconsBold.x), matching: find.byType(SizedBox)).first,
      );

      expect(alert.height, target.height);
    });

    // The close column (4pt inset + glyph) sets the minimum height, as in Figma.
    testWidgets('dismissible is never shorter than non-dismissible', (tester) async {
      final plain = await sizeOf(tester, const DsInlineAlert.negative(message: 'Short'));
      final dismissible = await sizeOf(
        tester,
        DsInlineAlert.negative(message: 'Short', onDismiss: () {}),
      );

      expect(dismissible.height, greaterThanOrEqualTo(plain.height));
    });

    testWidgets('a wrapped message is taller than a single line', (tester) async {
      final oneLine = await sizeOf(tester, const DsInlineAlert.negative(message: 'Short'));
      final wrapped = await sizeOf(tester, const DsInlineAlert.negative(message: _wrapping));

      expect(wrapped.height, greaterThan(oneLine.height));
    });

    testWidgets('a title adds its own line above the message', (tester) async {
      final plain = await sizeOf(tester, const DsInlineAlert.negative(message: 'Short'));
      final titled = await sizeOf(
        tester,
        const DsInlineAlert.negative(title: 'Could not continue', message: 'Short'),
      );

      expect(titled.height, greaterThan(plain.height));
    });

    testWidgets('a title and a description both render, in order', (tester) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 340,
            child: DsInlineAlert.negative(title: 'Could not continue', message: 'Check the number'),
          ),
        ),
      );

      expect(
        tester.getTopLeft(find.text('Could not continue')).dy,
        lessThan(tester.getTopLeft(find.text('Check the number')).dy),
      );
    });

    // The glyph centres on the text block; the close button stays pinned to the top.
    testWidgets('the glyph centres on wrapped text while close stays at the top', (tester) async {
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 340,
            child: DsInlineAlert.negative(message: 'Short', onDismiss: () {}),
          ),
        ),
      );
      final alertTop = tester.getTopLeft(find.byType(DsInlineAlert)).dy;
      final oneLineClose = tester.getCenter(find.byIcon(PhosphorIconsBold.x)).dy - alertTop;

      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 340,
            child: DsInlineAlert.negative(message: _wrapping, onDismiss: () {}),
          ),
        ),
      );
      final wrappedTop = tester.getTopLeft(find.byType(DsInlineAlert)).dy;
      final glyph = tester.getCenter(find.byIcon(PhosphorIconsFill.info)).dy;
      final text = tester.getCenter(find.text(_wrapping)).dy;
      final wrappedClose = tester.getCenter(find.byIcon(PhosphorIconsBold.x)).dy - wrappedTop;

      expect(glyph, moreOrLessEquals(text, epsilon: 0.5));
      expect(wrappedClose, oneLineClose, reason: 'the close button does not drift as text wraps');
    });

    testWidgets('the close button keeps a full tap target', (tester) async {
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 340,
            child: DsInlineAlert.negative(message: 'Short', onDismiss: () {}),
          ),
        ),
      );

      final target = tester.getSize(
        find.ancestor(of: find.byIcon(PhosphorIconsBold.x), matching: find.byType(SizedBox)).first,
      );
      expect(target.width, greaterThanOrEqualTo(44));
      expect(target.height, greaterThanOrEqualTo(44));
    });
  });

  group('action', () {
    testWidgets('renders no button by default', (tester) async {
      await tester.pumpWidget(_host(const DsInlineAlert.info(message: 'm')));

      expect(find.byType(DsButton), findsNothing);
    });

    testWidgets('renders a medium button that calls its handler', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(DsInlineAlert.info(message: 'm', actionLabel: 'Unfreeze', onAction: () => taps++)),
      );

      final button = tester.widget<DsButton>(find.byType(DsButton));
      expect(button.size, DsButtonSize.md);
      expect(button.label, 'Unfreeze');
      await tester.tap(find.text('Unfreeze'));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('a null handler renders the button disabled', (tester) async {
      await tester.pumpWidget(
        _host(const DsInlineAlert.negative(message: 'm', actionLabel: 'Reissue')),
      );

      expect(tester.widget<DsButton>(find.byType(DsButton)).onPressed, isNull);
    });

    testWidgets('negative tone uses a destructive button', (tester) async {
      await tester.pumpWidget(
        _host(DsInlineAlert.negative(message: 'm', actionLabel: 'Reissue', onAction: () {})),
      );

      expect(tester.widget<DsButton>(find.byType(DsButton)).isDestructive, isTrue);
    });

    testWidgets('a long message with an action does not overflow', (tester) async {
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 320,
            child: DsInlineAlert.info(
              message: 'Card is frozen. Pay and send are paused until you unfreeze it.',
              actionLabel: 'Unfreeze card',
              onAction: () {},
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
