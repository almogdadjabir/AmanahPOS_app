/// Human label for the device list / "New device login" alert
/// (`"iPhone 16 Pro"`, `"Samsung Galaxy S22"`). Pure so it is unit-testable;
/// the native layers only hand over the raw hardware fields.
String composeDeviceName({
  required String platform,
  String manufacturer = '',
  String model = '',
  String machine = '',
  String marketName = '',
}) {
  if (platform == 'ios') return _iosName(machine.trim());
  final market = marketName.trim();
  // The OEM's own marketing name ("Redmi Note 12", "HUAWEI P40") beats the
  // build code ("23021RAAEG"); the brand is still put in front.
  return _androidName(
    manufacturer.trim(),
    market.isNotEmpty ? market : model.trim(),
  );
}

String _androidName(String manufacturer, String model) {
  if (manufacturer.isEmpty && model.isEmpty) return 'Android device';
  final brand = manufacturer.isEmpty
      ? ''
      : manufacturer[0].toUpperCase() + manufacturer.substring(1);
  if (model.isEmpty) return brand;
  if (brand.isEmpty) return model;
  // Many models already start with the brand ("Samsung Galaxy S22").
  if (model.toLowerCase().startsWith(manufacturer.toLowerCase())) {
    return brand + model.substring(manufacturer.length);
  }
  return '$brand $model';
}

String _iosName(String machine) {
  final known = _iosMarketingNames[machine];
  if (known != null) return known;
  if (machine.startsWith('iPad')) return 'iPad';
  if (machine.startsWith('iPod')) return 'iPod touch';
  // Simulator ("arm64"/"x86_64"), a model newer than this table, or no native
  // answer: never show the raw identifier.
  return 'iPhone';
}

const Map<String, String> _iosMarketingNames = {
  'iPhone7,2': 'iPhone 6',
  'iPhone7,1': 'iPhone 6 Plus',
  'iPhone8,1': 'iPhone 6s',
  'iPhone8,2': 'iPhone 6s Plus',
  'iPhone8,4': 'iPhone SE',
  'iPhone9,1': 'iPhone 7',
  'iPhone9,3': 'iPhone 7',
  'iPhone9,2': 'iPhone 7 Plus',
  'iPhone9,4': 'iPhone 7 Plus',
  'iPhone10,1': 'iPhone 8',
  'iPhone10,4': 'iPhone 8',
  'iPhone10,2': 'iPhone 8 Plus',
  'iPhone10,5': 'iPhone 8 Plus',
  'iPhone10,3': 'iPhone X',
  'iPhone10,6': 'iPhone X',
  'iPhone11,2': 'iPhone XS',
  'iPhone11,4': 'iPhone XS Max',
  'iPhone11,6': 'iPhone XS Max',
  'iPhone11,8': 'iPhone XR',
  'iPhone12,1': 'iPhone 11',
  'iPhone12,3': 'iPhone 11 Pro',
  'iPhone12,5': 'iPhone 11 Pro Max',
  'iPhone12,8': 'iPhone SE (2nd generation)',
  'iPhone13,1': 'iPhone 12 mini',
  'iPhone13,2': 'iPhone 12',
  'iPhone13,3': 'iPhone 12 Pro',
  'iPhone13,4': 'iPhone 12 Pro Max',
  'iPhone14,4': 'iPhone 13 mini',
  'iPhone14,5': 'iPhone 13',
  'iPhone14,2': 'iPhone 13 Pro',
  'iPhone14,3': 'iPhone 13 Pro Max',
  'iPhone14,6': 'iPhone SE (3rd generation)',
  'iPhone14,7': 'iPhone 14',
  'iPhone14,8': 'iPhone 14 Plus',
  'iPhone15,2': 'iPhone 14 Pro',
  'iPhone15,3': 'iPhone 14 Pro Max',
  'iPhone15,4': 'iPhone 15',
  'iPhone15,5': 'iPhone 15 Plus',
  'iPhone16,1': 'iPhone 15 Pro',
  'iPhone16,2': 'iPhone 15 Pro Max',
  'iPhone17,1': 'iPhone 16 Pro',
  'iPhone17,2': 'iPhone 16 Pro Max',
  'iPhone17,3': 'iPhone 16',
  'iPhone17,4': 'iPhone 16 Plus',
  'iPhone17,5': 'iPhone 16e',
  'iPhone18,1': 'iPhone 17 Pro',
  'iPhone18,2': 'iPhone 17 Pro Max',
  'iPhone18,3': 'iPhone 17',
  'iPhone18,4': 'iPhone Air',
  'iPhone18,5': 'iPhone 17e',
  // 2026 line-up. 19,2 / 19,3 are matched to Pro / Pro Max by model-number
  // order in appledb + Wikipedia (not stated per model); 19,7 is listed in
  // the Pro group but unassigned, so it falls back to plain "iPhone".
  'iPhone19,2': 'iPhone 18 Pro',
  'iPhone19,3': 'iPhone 18 Pro Max',
  'iPhone19,4': 'iPhone Duo',
};
