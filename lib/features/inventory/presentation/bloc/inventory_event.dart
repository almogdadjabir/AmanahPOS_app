part of 'inventory_bloc.dart';

abstract class InventoryEvent extends Equatable {
  const InventoryEvent();
}

class OnInventoryInitial extends InventoryEvent {
  const OnInventoryInitial();
  @override
  List<Object?> get props => [];
}

/// The stock / product tables changed (sync pull, local write): re-read.
class OnInventoryChanged extends InventoryEvent {
  const OnInventoryChanged();
  @override
  List<Object?> get props => [];
}

class OnLoadMoreStock extends InventoryEvent {
  const OnLoadMoreStock();
  @override
  List<Object?> get props => [];
}

class OnInventoryFilterChanged extends InventoryEvent {
  final StockFilter filter;
  const OnInventoryFilterChanged({required this.filter});
  @override
  List<Object?> get props => [filter];
}

class OnAdjustStock extends InventoryEvent {
  final String productId;
  final String shopId;
  final String newQuantity;
  final String? notes;

  const OnAdjustStock({
    required this.productId,
    required this.shopId,
    required this.newQuantity,
    this.notes,
  });
  @override
  List<Object?> get props => [productId, shopId, newQuantity, notes];
}

/// Sync engine path: remove exactly [quantity] (raw entered text) with
/// `stock.remove`, independent of what the screen last displayed.
class OnRemoveStock extends InventoryEvent {
  final String productId;
  final String shopId;
  final String quantity;
  final String? reason;

  const OnRemoveStock({
    required this.productId,
    required this.shopId,
    required this.quantity,
    this.reason,
  });

  @override
  List<Object?> get props => [productId, shopId, quantity, reason];
}

class OnTransferStock extends InventoryEvent {
  final String productId;
  final String fromShopId;
  final String toShopId;
  final String quantity;

  const OnTransferStock({
    required this.productId,
    required this.fromShopId,
    required this.toShopId,
    required this.quantity,
  });
  @override
  List<Object?> get props => [productId, fromShopId, toShopId, quantity];
}

class OnInventoryReset extends InventoryEvent {
  const OnInventoryReset();
  @override
  List<Object?> get props => [];
}

class OnAddStock extends InventoryEvent {
  final String productId;
  final String shopId;
  final String quantity;
  final MovementType movementType;
  final String? reference;

  /// ISO date-only "YYYY-MM-DD". Null if not tracked. Shop only.
  final String? expiryDate;

  const OnAddStock({
    required this.productId,
    required this.shopId,
    required this.quantity,
    this.movementType = MovementType.in_,
    this.reference,
    this.expiryDate,
  });

  @override
  List<Object?> get props => [
    productId,
    shopId,
    quantity,
    movementType,
    reference,
    expiryDate,
  ];
}

class OnCreateInboundTransaction extends InventoryEvent {
  final CreateInboundRequestDto request;

  const OnCreateInboundTransaction({required this.request});

  @override
  List<Object?> get props => [request];
}

class OnAcknowledgeInventorySubmit extends InventoryEvent {
  const OnAcknowledgeInventorySubmit();

  @override
  List<Object?> get props => [];
}
