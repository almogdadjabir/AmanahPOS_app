import 'package:amana_pos/common/app_progress/app_progress_cubit.dart';
import 'package:amana_pos/features/pos/data/model/pos_cart_item.dart';
import 'package:amana_pos/features/pos/data/repository_impl/pos_repo_impl.dart';
import 'package:amana_pos/features/pos/domain/loose_sale_math.dart';
import 'package:amana_pos/features/pos/domain/usecases/pos_usecase.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _UseCase extends Mock implements PosUseCase {}

ProductData _milk({bool track = true, double stock = 48.2}) =>
    ProductData.fromJson({
      'id': 'milk',
      'name': 'Milk',
      'price': '3600.00',
      'cost_price': '3000.00',
      'unit': 'kg',
      'track_inventory': track,
      'stock_level': stock,
    });

LooseSale get _s2000 =>
    LooseSaleMath.fromMoney(pricePerKg: '3600.00', money: '2000')!;

void main() {
  setUpAll(() {
    if (!getIt.isRegistered<AppProgressCubit>()) {
      getIt.registerLazySingleton<AppProgressCubit>(() => AppProgressCubit());
    }
  });

  Future<PosBloc> bloc() async {
    final b = PosBloc(useCase: _UseCase());
    addTearDown(b.close);
    return b;
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  test('a loose line totals exactly what the customer pays', () async {
    final b = await bloc();
    b.add(PosAddLoose(_milk(), _s2000));
    await settle();
    final item = b.state.items.single;
    expect(item.isLoose, isTrue);
    expect(item.grossCents, BigInt.from(200000));
    expect(item.lineTotal, 2000.0);
    expect(b.state.subtotal, 2000.0);
    expect(b.state.itemCount, 1);
  });

  test('adding the same loose product again replaces the line', () async {
    final b = await bloc();
    b.add(PosAddLoose(_milk(), _s2000));
    await settle();
    b.add(
      PosAddLoose(
        _milk(),
        LooseSaleMath.fromGrams(pricePerKg: '3600.00', grams: 1000)!,
      ),
    );
    await settle();
    expect(b.state.items, hasLength(1));
    expect(b.state.items.single.looseKg, '1.000');
  });

  test('more than the stock raises the stock-limit notice', () async {
    final b = await bloc();
    b.add(PosAddLoose(_milk(stock: 0.3), _s2000));
    await settle();
    expect(b.state.items, isEmpty);
    expect(b.state.submitIssue?.kind, PosIssueKind.stockLimit);
  });

  test('untracked stock has no cap', () async {
    final b = await bloc();
    b.add(PosAddLoose(_milk(track: false, stock: 0), _s2000));
    await settle();
    expect(b.state.items, hasLength(1));
  });

  test('increment does nothing, decrement removes a loose line', () async {
    final b = await bloc();
    b.add(PosAddLoose(_milk(), _s2000));
    await settle();
    b.add(const PosIncrementItem('milk'));
    await settle();
    expect(b.state.items.single.looseKg, '0.555');
    b.add(const PosDecrementItem('milk'));
    await settle();
    expect(b.state.items, isEmpty);
  });

  test('sold quantity for stock is the kg, not 1', () async {
    final b = await bloc();
    b.add(PosAddLoose(_milk(), _s2000));
    await settle();
    expect(b.state.currentSoldQuantities['milk'], closeTo(0.555, 1e-9));
  });

  test('draft line sends kg as quantity and the effective unit price', () {
    final item = PosCartItem(
      product: _milk(),
      quantity: 1,
      looseKg: '0.555',
      looseUnitPrice: '3603.60',
    );
    final line = PosRepoImpl.draftLineForTest(item);
    expect(line.quantity, '0.555');
    expect(line.unitPrice, '3603.60');
    expect(line.snapshot['price'], '3600.00');
  });

  test('a normal item is unchanged', () {
    final item = PosCartItem(
      product: ProductData.fromJson(const {'id': 'a', 'price': '10.00'}),
      quantity: 3,
    );
    expect(item.isLoose, isFalse);
    expect(item.lineTotal, 30.0);
    expect(PosRepoImpl.draftLineForTest(item).quantity, '3');
  });
}
