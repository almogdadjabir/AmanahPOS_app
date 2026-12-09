import 'package:amana_pos/common/services/image/app_image_picker.dart';

class EditBusinessRequestDto {
  final String name;
  final String? address;
  final String? phone;
  final String? email;
  final bool? taxEnabled;
  final String? taxName;
  final double? taxRate;
  final bool? taxInclusive;

  /// New logo picked on this phone; sent as the multipart field `logo`.
  final PickedAppImage? logo;

  const EditBusinessRequestDto({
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

  Map<String, dynamic> toJson() => {
    'name': name,
    if (address != null) 'address': address,
    if (phone != null) 'phone': phone,
    if (email != null) 'email': email,
    if (taxEnabled != null) 'tax_enabled': taxEnabled,
    if (taxName != null) 'tax_name': taxName,
    if (taxRate != null) 'tax_rate': taxRate,
    if (taxInclusive != null) 'tax_inclusive': taxInclusive,
  };
}
