import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/widgets/business_avatar.dart';
import 'package:amana_pos/widgets/business_cover_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  testWidgets('without a logo the avatar shows the initials', (tester) async {
    await tester.pumpWidget(
      _host(const BusinessAvatar(name: 'Nile Mart', logoUrl: null, size: 80)),
    );
    await tester.pump();
    expect(find.text('NM'), findsOneWidget);
  });

  testWidgets('the cover header shows the name and follows the pull', (
    tester,
  ) async {
    final pull = ValueNotifier<double>(0);
    await tester.pumpWidget(
      _host(
        BusinessCoverHeader(
          name: 'Nile Mart',
          logoUrl: null,
          subtitle: 'Owner',
          pull: pull,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Nile Mart'), findsWidgets);
    expect(find.text('Owner'), findsOneWidget);
    final before = tester.getSize(find.byType(BusinessCoverHeader)).height;

    pull.value = 80;
    await tester.pump();
    final after = tester.getSize(find.byType(BusinessCoverHeader)).height;
    expect(after, before + 80);
  });
}
