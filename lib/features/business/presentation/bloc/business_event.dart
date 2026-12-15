part of 'business_bloc.dart';

abstract class BusinessEvent extends Equatable {
  const BusinessEvent();
}

class OnBusinessInitial extends BusinessEvent {
  const OnBusinessInitial();
  @override
  List<Object?> get props => [];
}

class OnEditBusiness extends BusinessEvent {
  final String businessId;
  final String name;
  final String? address;
  final String? phone;
  final String? email;
  final bool? taxEnabled;
  final String? taxName;
  final double? taxRate;
  final bool? taxInclusive;
  final PickedAppImage? logo;

  const OnEditBusiness({
    required this.businessId,
    required this.name,
    this.address,
    this.phone,
    this.email,
    this.taxEnabled,
    this.taxName,
    this.taxRate,
    this.taxInclusive,
    this.logo,
  });

  @override
  List<Object?> get props => [
    logo?.path,
    businessId,
    name,
    address,
    phone,
    email,
    taxEnabled,
    taxName,
    taxRate,
    taxInclusive,
  ];
}

class OnAddBusiness extends BusinessEvent {
  final String name;
  final String? address;
  final String? phone;
  final String? email;

  const OnAddBusiness({
    required this.name,
    this.address,
    this.phone,
    this.email,
  });

  @override
  List<Object?> get props => [name, address, phone, email];
}

class OnDeactivateBusiness extends BusinessEvent {
  final String businessId;
  const OnDeactivateBusiness({required this.businessId});

  @override
  List<Object?> get props => [businessId];
}

class OnAddShop extends BusinessEvent {
  final String businessId;
  final String name;
  final String? address;
  final String? phone;

  const OnAddShop({
    required this.businessId,
    required this.name,
    this.address,
    this.phone,
  });

  @override
  List<Object?> get props => [businessId, name, address, phone];
}

class OnEditShop extends BusinessEvent {
  final String businessId;
  final String shopId;
  final String name;
  final String? address;
  final String? phone;
  final bool? isActive;

  const OnEditShop({
    required this.businessId,
    required this.shopId,
    required this.name,
    this.address,
    this.phone,
    this.isActive,
  });

  @override
  List<Object?> get props => [
    businessId,
    shopId,
    name,
    address,
    phone,
    isActive,
  ];
}

class OnBusinessReset extends BusinessEvent {
  /// False on sign-out: clear the state, call no API (there is no session).
  const OnBusinessReset({this.reload = true});

  final bool reload;

  @override
  List<Object?> get props => [reload];
}
