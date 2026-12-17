import 'dart:async';

import 'package:amana_pos/common/app_progress/app_progress_cubit.dart';
import 'package:amana_pos/features/pos/data/model/pos_cart_item.dart';
import 'package:amana_pos/features/pos/data/model/pos_submit_result.dart';
import 'package:amana_pos/features/pos/domain/tax_config.dart';
import 'package:amana_pos/features/pos/domain/usecases/pos_usecase.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _UseCase extends Mock implements PosUseCase {}

class _FakeTax extends Fake implements TaxConfig {}

void main() {
  late _UseCase useCase;

  setUpAll(() {
    registerFallbackValue(_FakeTax());
    registerFallbackValue(<PosCartItem>[]);
    if (!getIt.isRegistered<AppProgressCubit>()) {
      getIt.registerLazySingleton<AppProgressCubit>(() => AppProgressCubit());
    }
  });

  setUp(() => useCase = _UseCase());

  final product = ProductData.fromJson(const {
    'id': 'p1',
    'name': 'Widget',
    'price': '100.00',
    'track_inventory': false,
  });

  When<Future<Either<String?, PosSubmitResult>>> submit() => when(
    () => useCase.submitSale(
      shopId: any(named: 'shopId'),
      customerId: any(named: 'customerId'),
      paymentMethod: any(named: 'paymentMethod'),
      items: any(named: 'items'),
      discountAmount: any(named: 'discountAmount'),
      taxConfig: any(named: 'taxConfig'),
      payments: any(named: 'payments'),
    ),
  );

  Future<PosBloc> cart() async {
    final bloc = PosBloc(useCase: useCase);
    addTearDown(bloc.close);
    bloc.add(PosAddProduct(product, ignoreStockLimit: true));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return bloc;
  }

  test('a double tap on Charge saves one sale, not two', () async {
    final gate = Completer<Either<String?, PosSubmitResult>>();
    submit().thenAnswer((_) => gate.future);
    final bloc = await cart();

    bloc
      ..add(const PosCheckoutSubmitted(shopId: 'shop1'))
      ..add(const PosCheckoutSubmitted(shopId: 'shop1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    gate.complete(
      Right(PosSubmitResult.synced(clientSaleId: 'c1', saleId: 's1')),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    verify(
      () => useCase.submitSale(
        shopId: any(named: 'shopId'),
        customerId: any(named: 'customerId'),
        paymentMethod: any(named: 'paymentMethod'),
        items: any(named: 'items'),
        discountAmount: any(named: 'discountAmount'),
        taxConfig: any(named: 'taxConfig'),
        payments: any(named: 'payments'),
      ),
    ).called(1);
    expect(bloc.state.submitStatus, PosSubmitStatus.success);
  });

  test('a failed save without a message carries no text', () async {
    submit().thenAnswer((_) async => const Left(null));
    final bloc = await cart();
    bloc.add(const PosCheckoutSubmitted(shopId: 'shop1'));
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(bloc.state.submitStatus, PosSubmitStatus.failure);
    expect(bloc.state.submitError, isNull);
  });

  test('a thrown error never reaches the screen as text', () async {
    submit().thenThrow(StateError('SqliteException(5): database is locked'));
    final bloc = await cart();
    bloc.add(const PosCheckoutSubmitted(shopId: 'shop1'));
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(bloc.state.submitStatus, PosSubmitStatus.failure);
    expect(bloc.state.submitError, isNull);
  });

  test('on account without a customer raises a localizable issue', () async {
    final bloc = await cart();
    bloc.add(const PosPaymentMethodChanged('credit'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    bloc.add(const PosCheckoutSubmitted(shopId: 'shop1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state.submitStatus, PosSubmitStatus.failure);
    expect(bloc.state.submitIssue?.kind, PosIssueKind.accountNeedsCustomer);
    expect(bloc.state.submitError, isNull);
  });

  test('the stock limit is an issue with the name and the count', () async {
    final limited = ProductData.fromJson(const {
      'id': 'p2',
      'name': 'Milk',
      'price': '5.00',
      'track_inventory': true,
      'stock_level': 3,
    });
    final bloc = PosBloc(useCase: useCase);
    addTearDown(bloc.close);
    for (var i = 0; i < 4; i++) {
      bloc.add(PosAddProduct(limited));
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final issue = bloc.state.submitIssue;
    expect(issue?.kind, PosIssueKind.stockLimit);
    expect(issue?.name, 'Milk');
    expect(issue?.count, '3');
  });

  test(
    'a sale saved offline is a savedOffline issue, not English text',
    () async {
      submit().thenAnswer(
        (_) async => Right(PosSubmitResult.offlineQueued('c1')),
      );
      final bloc = await cart();
      bloc.add(const PosCheckoutSubmitted(shopId: 'shop1'));
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(bloc.state.submitStatus, PosSubmitStatus.success);
      expect(bloc.state.submitIssue?.kind, PosIssueKind.savedOffline);
      expect(bloc.state.submitError, isNull);
    },
  );

  test(
    'a finished sale clears the search and category for the next one',
    () async {
      submit().thenAnswer(
        (_) async =>
            Right(PosSubmitResult.synced(clientSaleId: 'c1', saleId: 's1')),
      );
      final bloc = await cart();
      bloc
        ..add(const PosSearchChanged('economy'))
        ..add(const PosCategoryChanged('cat1'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.searchQuery, 'economy');
      expect(bloc.state.selectedCategoryId, 'cat1');

      bloc.add(const PosCheckoutSubmitted(shopId: 'shop1'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.submitStatus, PosSubmitStatus.success);
      expect(bloc.state.searchQuery, isEmpty);
      expect(bloc.state.selectedCategoryId, isNull);
    },
  );
}
