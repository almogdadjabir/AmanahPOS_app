import 'package:amana_pos/common/app_progress/app_progress_cubit.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/pos/domain/usecases/pos_usecase.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/pos/presentation/widgets/category_bar.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _UseCase extends Mock implements PosUseCase {}

class _ProductBloc extends MockBloc<ProductEvent, ProductState>
    implements ProductBloc {}

const _longAr =
    'مشروبات غازية ومياه معدنية ومنتجات الألبان والعصائر الطبيعية المستوردة';
const _longEn = 'Imported sparkling beverages, mineral water and dairy';

void main() {
  setUpAll(() {
    if (!getIt.isRegistered<AppProgressCubit>()) {
      getIt.registerLazySingleton<AppProgressCubit>(() => AppProgressCubit());
    }
  });

  late PosBloc pos;

  Future<void> pump(WidgetTester t, {required Locale locale}) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    pos = PosBloc(useCase: _UseCase());
    addTearDown(pos.close);
    final products = _ProductBloc();
    final state = ProductState(
      categories: const [
        CategoryData(id: 'a', name: _longAr),
        CategoryData(id: 'b', name: _longEn),
        CategoryData(id: 'c', name: 'Tea'),
      ],
    );
    when(() => products.state).thenReturn(state);
    whenListen(
      products,
      const Stream<ProductState>.empty(),
      initialState: state,
    );
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<PosBloc>.value(value: pos),
            BlocProvider<ProductBloc>.value(value: products),
          ],
          child: const Scaffold(body: CategoryBar()),
        ),
      ),
    );
    await t.pump();
  }

  bool anyEllipsis(WidgetTester t) => t
      .widgetList<RichText>(find.byType(RichText))
      .where((r) {
        final text = r.text.toPlainText();
        return text.contains(_longAr) || text.contains(_longEn);
      })
      .any((r) => r.overflow == TextOverflow.ellipsis);

  for (final locale in const [Locale('en'), Locale('ar')]) {
    group('CategoryBar (${locale.languageCode})', () {
      testWidgets('compact bar never ellipsizes a long name', (t) async {
        await pump(t, locale: locale);
        expect(t.takeException(), isNull);
        expect(find.text(_longAr), findsOneWidget);
        expect(anyEllipsis(t), isFalse);
      });

      testWidgets('expand shows every full name wrapped, in a grid that fits '
          'the screen; picking one selects it and collapses', (t) async {
        await pump(t, locale: locale);
        await t.tap(find.byKey(const ValueKey('pos_category_expand')));
        await t.pumpAndSettle();

        expect(t.takeException(), isNull);
        expect(find.text(_longAr), findsOneWidget);
        expect(find.text(_longEn), findsOneWidget);
        expect(anyEllipsis(t), isFalse);
        for (final f in [find.text(_longAr), find.text(_longEn)]) {
          final r = t.getRect(f);
          expect(r.left, greaterThanOrEqualTo(0));
          expect(r.right, lessThanOrEqualTo(320));
        }

        await t.tap(find.text(_longAr));
        await t.pumpAndSettle();
        expect(pos.state.selectedCategoryId, 'a');
        expect(
          find.byKey(const ValueKey('pos_category_expand')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('pos_category_grid')), findsNothing);
      });
    });
  }
}
