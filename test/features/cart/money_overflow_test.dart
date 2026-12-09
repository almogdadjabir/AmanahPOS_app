import 'package:amana_pos/common/app_progress/app_progress_cubit.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/features/cart/presentation/cart_line.dart';
import 'package:amana_pos/features/cart/presentation/totals_section.dart';
import 'package:amana_pos/features/pos/domain/usecases/pos_usecase.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _AuthState extends Mock implements AuthState {}

class _UseCase extends Mock implements PosUseCase {}

void main() {
  const big = '12,345,678';
  const longAr = 'مشروب غازي بنكهة الليمون والنعناع حجم عائلي كبير جدا للعروض';
  late SaleFixture f;
  late PosBloc pos;

  Future<void> boot(
    WidgetTester t, {
    required AppUserRole role,
    Locale locale = const Locale('en'),
    bool saleOn = true,
  }) async {
    t.view.physicalSize = const Size(320, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      f = await SaleFixture.on(await openTestDb());
      await f.db.insert('synced_entities', {
        'entity': 'business',
        'id': 'b1',
        'json': '{"sale_discount_enabled":$saleOn}',
      });
      final features = BusinessFeaturesService(db: f.odb, notifier: f.notifier);
      await features.load();
      await getIt.reset();
      getIt.registerSingleton<BusinessFeaturesService>(features);
      getIt.registerSingleton<AppProgressCubit>(AppProgressCubit());
    });
    addTearDown(() async {
      await t.runAsync(() async {
        await getIt.reset();
        f.notifier.dispose();
        await f.db.close();
      });
    });
    final authState = _AuthState();
    when(() => authState.permissions).thenReturn(
      AppPermissions(
        businessType: AppBusinessType.shop,
        role: role,
        enabledFeatures: const {},
      ),
    );
    final auth = _Auth();
    when(() => auth.state).thenReturn(authState);
    pos = PosBloc(useCase: _UseCase());
    addTearDown(pos.close);
    pos.add(
      PosAddProduct(
        ProductData.fromJson(const {
          'id': 'p1',
          'name': longAr,
          'price': '12345678.00',
          'track_inventory': false,
        }),
        ignoreStockLimit: true,
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: locale,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<PosBloc>.value(value: pos),
          ],
          child: Scaffold(
            body: BlocBuilder<PosBloc, PosState>(
              builder: (_, s) => SingleChildScrollView(
                child: Column(
                  children: [
                    for (final i in s.items) CartLine(item: i),
                    TotalsSection(state: s),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await t.pump(const Duration(milliseconds: 120));
  }

  String plain(WidgetTester t) => t
      .widgetList<RichText>(find.byType(RichText))
      .map((r) => r.text.toPlainText())
      .join('|');

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
      'huge amounts stay whole on a 320px cart (${locale.languageCode})',
      (t) async {
        await boot(t, role: AppUserRole.owner, locale: locale);
        expect(t.takeException(), isNull);
        expect(plain(t), contains(big));
        expect(find.text(longAr), findsOneWidget);
        for (final r in t.widgetList<RichText>(find.byType(RichText))) {
          if (r.text.toPlainText().contains(big) ||
              r.text.toPlainText().contains(longAr)) {
            expect(r.overflow, isNot(TextOverflow.ellipsis));
          }
        }
        // Every amount the cart renders is on screen, not clipped away.
        final w = t.view.physicalSize.width;
        for (final r in t.widgetList<RichText>(find.byType(RichText))) {
          if (r.text.toPlainText().contains(big)) {
            final box = t.getRect(find.byWidget(r));
            expect(box.left, greaterThanOrEqualTo(0));
            expect(box.right, lessThanOrEqualTo(w));
          }
        }
      },
    );
  }
}
