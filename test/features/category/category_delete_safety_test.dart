import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/category/presentation/bloc/category_bloc.dart';
import 'package:amana_pos/features/category/presentation/category_form_screen.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockCategoryBloc extends MockBloc<CategoryEvent, CategoryState>
    implements CategoryBloc {}

class _FakeEvent extends Fake implements CategoryEvent {}

void main() {
  setUpAll(() => registerFallbackValue(_FakeEvent()));
  late _MockCategoryBloc bloc;
  bool? result;

  setUp(() {
    result = null;
    bloc = _MockCategoryBloc();
    whenListen(
      bloc,
      const Stream<CategoryState>.empty(),
      initialState: const CategoryState(
        categoryList: [
          CategoryData(id: 'c1', name: 'Drinks'),
          CategoryData(id: 'c2', name: 'Snacks'),
        ],
      ),
    );
  });

  Future<void> open(
    WidgetTester t,
    Future<List<ProductData>> Function({String? categoryId}) load,
  ) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      BlocProvider<CategoryBloc>.value(
        value: bloc,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await confirmDeleteCategory(
                    context,
                    const CategoryData(id: 'c1', name: 'Drinks'),
                    loadProducts: load,
                  );
                },
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
  }

  testWidgets('a failed membership lookup never reaches the delete', (t) async {
    var calls = 0;
    await open(t, ({String? categoryId}) async {
      calls++;
      throw StateError('db busy');
    });

    expect(find.text("Couldn't check this category"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();

    expect(result, isFalse);
    expect(calls, 1);
    verifyNever(() => bloc.add(any(that: isA<OnDeleteCategory>())));
  });

  testWidgets('retry reads again and then asks where the products go', (
    t,
  ) async {
    var calls = 0;
    await open(t, ({String? categoryId}) async {
      calls++;
      if (calls == 1) throw StateError('db busy');
      return [const ProductData(id: 'p1', name: 'Cola')];
    });

    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();

    expect(calls, 2);
    // The sheet that asks where the products go, not the plain confirm.
    expect(find.text('Snacks'), findsWidgets);
    verifyNever(() => bloc.add(any(that: isA<OnDeleteCategory>())));
  });
}
