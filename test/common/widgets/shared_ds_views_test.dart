import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/widgets/empty_view.dart';
import 'package:amana_pos/common/widgets/error_view.dart';
import 'package:amana_pos/common/widgets/product_list_loading.dart';
import 'package:amana_pos/common/widgets/products_not_found_view.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget home, {Locale locale = const Locale('en')}) => MaterialApp(
  theme: AppTheme.light,
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: home),
);

void main() {
  testWidgets('AppEmptyView renders on the design-system empty view and '
      'fires its action', (t) async {
    var taps = 0;
    await t.pumpWidget(
      host(
        AppEmptyView(
          icon: PhosphorIconsRegular.package,
          title: 'No products',
          subtitle: 'Add your first one',
          ctaLabel: 'Add',
          onCta: () => taps++,
        ),
      ),
    );
    expect(find.byType(DsEmptyView), findsOneWidget);
    expect(find.text('No products'), findsOneWidget);
    await t.tap(find.text('Add'));
    expect(taps, 1);
  });

  testWidgets('AppEmptyView hides the action without a callback', (t) async {
    await t.pumpWidget(
      host(
        const AppEmptyView(
          icon: PhosphorIconsRegular.package,
          title: 'T',
          subtitle: 'S',
          ctaLabel: 'Add',
        ),
      ),
    );
    expect(find.text('Add'), findsNothing);
  });

  testWidgets('AppErrorView uses DsErrorView with a retry', (t) async {
    var taps = 0;
    await t.pumpWidget(
      host(AppErrorView(message: 'Boom', onRetry: () => taps++)),
    );
    expect(find.byType(DsErrorView), findsOneWidget);
    expect(find.text('Boom'), findsOneWidget);
    await t.tap(find.text('Retry'));
    expect(taps, 1);
  });

  testWidgets('ProductsNotFoundView shows the query', (t) async {
    await t.pumpWidget(host(const ProductsNotFoundView(query: ' milk ')));
    expect(find.byType(DsEmptyView), findsOneWidget);
    expect(find.textContaining('milk'), findsOneWidget);
  });

  testWidgets('ProductListLoading shows skeleton rows', (t) async {
    await t.pumpWidget(host(const ProductListLoading(itemCount: 3)));
    expect(find.byType(DsSkeleton), findsWidgets);
  });

  testWidgets('showAdaptivePanel opens a design-system sheet card', (t) async {
    await t.pumpWidget(
      host(
        Builder(
          builder: (context) => GestureDetector(
            onTap: () => showAdaptivePanel<void>(
              context,
              builder: (_) => const Text('panel body'),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('panel body'), findsOneWidget);
  });

  testWidgets('layout is RTL-safe: AppErrorView in Arabic', (t) async {
    await t.pumpWidget(
      host(AppErrorView(onRetry: () {}), locale: const Locale('ar')),
    );
    expect(find.byType(DsErrorView), findsOneWidget);
  });
}
