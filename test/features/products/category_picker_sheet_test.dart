import 'package:amana_design_system/amana_design_system.dart';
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

  Future<void> open(
    WidgetTester t, {
    required bool allowGeneral,
    Size size = const Size(800, 1600),
  }) async {
    t.view.physicalSize = size;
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

  testWidgets('long list: the header and name field stay, the list scrolls', (
    t,
  ) async {
    whenListen(
      bloc,
      const Stream<ProductState>.empty(),
      initialState: ProductState(
        categories: [
          for (var i = 0; i < 40; i++)
            CategoryData(id: '$i', name: 'Category $i'),
        ],
      ),
    );
    await open(t, allowGeneral: true, size: const Size(400, 800));

    final title = find.text('Category');
    final field = find.byType(TextField);
    // Grabber and title row together stay compact above the name field.
    expect(
      t.getTopLeft(find.byType(DsSearchField)).dy -
          t.getTopLeft(find.byType(DsOverlay)).dy,
      lessThan(80),
    );
    // Opens part way up, leaving the product form visible behind.
    expect(t.getTopLeft(title).dy, greaterThan(240));

    // Dragging up first grows the sheet, then scrolls; the field stays.
    await t.drag(find.text('Category 2'), const Offset(0, -900));
    await t.pumpAndSettle();
    final raised = t.getTopLeft(field).dy;
    await t.drag(find.byType(ListView), const Offset(0, -300));
    await t.pumpAndSettle();
    expect(t.getTopLeft(field).dy, raised);
    expect(field.hitTestable(), findsOneWidget);
  });

  testWidgets('pulling the list down from the top closes the sheet', (t) async {
    await open(t, allowGeneral: true, size: const Size(400, 800));

    await t.fling(find.text('Drinks'), const Offset(0, 500), 2000);
    await t.pumpAndSettle();

    expect(find.text('Drinks'), findsNothing);
    expect(picked, isNull);
  });

  testWidgets('a small scroll up never closes the sheet', (t) async {
    whenListen(
      bloc,
      const Stream<ProductState>.empty(),
      initialState: ProductState(
        categories: [
          for (var i = 0; i < 40; i++)
            CategoryData(id: '$i', name: 'Category $i'),
        ],
      ),
    );
    await open(t, allowGeneral: true, size: const Size(400, 800));
    final start = t.getTopLeft(find.text('Category')).dy;

    await t.drag(find.text('Category 2'), const Offset(0, -60));
    await t.pumpAndSettle();

    expect(find.text('Category'), findsOneWidget);
    expect(t.getTopLeft(find.text('Category')).dy, closeTo(start, 1));
  });

  testWidgets('the keyboard opens on a short phone without overflow', (
    t,
  ) async {
    await open(t, allowGeneral: true, size: const Size(360, 640));

    t.view.viewInsets = const FakeViewPadding(bottom: 320);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 50));
      expect(t.takeException(), isNull);
    }
    await t.pumpAndSettle();

    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    expect(find.text('Drinks').hitTestable(), findsOneWidget);
  });
}
