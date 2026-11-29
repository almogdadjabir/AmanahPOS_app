import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/features/products/presentation/widgets/category_picker_sheet.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockProductBloc extends MockBloc<ProductEvent, ProductState>
    implements ProductBloc {}

void main() {
  late _MockProductBloc bloc;
  CategoryChoice? picked;
  var dismissed = false;

  setUp(() {
    picked = null;
    dismissed = false;
    bloc = _MockProductBloc();
    whenListen(
      bloc,
      const Stream<ProductState>.empty(),
      initialState: const ProductState(
        categories: [
          CategoryData(id: 'c1', name: 'Drinks'),
          CategoryData(id: 'c2', name: 'Snacks'),
        ],
      ),
    );
  });

  Future<void> open(WidgetTester t, {required bool allowGeneral}) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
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
                picked = await showProductCategoryPicker(
                  context,
                  bloc: bloc,
                  selectedId: 'c1',
                  allowGeneral: allowGeneral,
                );
                dismissed = picked == null;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  testWidgets('typing narrows the categories (type-ahead)', (t) async {
    await open(t, allowGeneral: true);
    expect(find.text('Drinks'), findsOneWidget);
    expect(find.text('Snacks'), findsOneWidget);

    await t.enterText(find.byType(TextField), 'sna');
    await t.pumpAndSettle();
    expect(find.text('Drinks'), findsNothing);
    expect(find.text('Snacks'), findsOneWidget);

    await t.tap(find.text('Snacks'));
    await t.pumpAndSettle();
    expect(picked?.category?.id, 'c2');
    expect(dismissed, isFalse);
  });

  testWidgets('General is offered only when allowed', (t) async {
    await open(t, allowGeneral: true);
    expect(find.text('General'), findsOneWidget);
  });

  testWidgets('editing a product: no General option', (t) async {
    await open(t, allowGeneral: false);
    expect(find.text('General'), findsNothing);
    expect(find.text('Drinks'), findsOneWidget);
  });
}
