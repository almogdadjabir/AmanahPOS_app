import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/settings/presentation/widgets/account_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester, {
  required String? business,
  VoidCallback? onProfile,
  VoidCallback? onBusiness,
  TextDirection direction = TextDirection.ltr,
}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: AccountCard(
            name: 'Abdelrahman Mohamed Al Tayeb Osman',
            phone: '+249912345678',
            role: 'Owner',
            businessName: business,
            onProfileTap: onProfile ?? () {},
            onBusinessTap: onBusiness,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the person and the business, each with its own tap', (
    tester,
  ) async {
    var profile = 0, shop = 0;
    await _pump(
      tester,
      business: 'Al Salam Market',
      onProfile: () => profile++,
      onBusiness: () => shop++,
    );
    expect(find.text('Owner'), findsOneWidget);
    await tester.tap(find.textContaining('Abdelrahman'));
    await tester.tap(find.text('Al Salam Market'));
    expect((profile, shop), (1, 1));
  });

  testWidgets('without a business the role stays under the person', (
    tester,
  ) async {
    await _pump(tester, business: null, direction: TextDirection.rtl);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.byType(DsListItem), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
