import 'package:amana_pos/common/services/device/device_name.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('android: brand already in model is not duplicated, capitalised', () {
    expect(
      composeDeviceName(
        platform: 'android',
        manufacturer: 'samsung',
        model: 'Samsung Galaxy S22',
      ),
      'Samsung Galaxy S22',
    );
  });
  test('android: manufacturer prefixed and capitalised', () {
    expect(
      composeDeviceName(
        platform: 'android',
        manufacturer: 'xiaomi',
        model: 'M2101K9G',
      ),
      'Xiaomi M2101K9G',
    );
    expect(
      composeDeviceName(
        platform: 'android',
        manufacturer: 'Google',
        model: 'Pixel 8',
      ),
      'Google Pixel 8',
    );
  });
  test('android: nothing known', () {
    expect(composeDeviceName(platform: 'android'), 'Android device');
  });
  test('ios: old and new models map to marketing names', () {
    expect(
      composeDeviceName(platform: 'ios', machine: 'iPhone17,1'),
      'iPhone 16 Pro',
    );
    expect(
      composeDeviceName(platform: 'ios', machine: 'iPhone8,1'),
      'iPhone 6s',
    );
    expect(
      composeDeviceName(platform: 'ios', machine: 'iPhone14,6'),
      'iPhone SE (3rd generation)',
    );
  });
  test('ios: unknown / simulator / ipad fall back sensibly', () {
    expect(composeDeviceName(platform: 'ios', machine: 'iPhone99,9'), 'iPhone');
    expect(composeDeviceName(platform: 'ios', machine: 'arm64'), 'iPhone');
    expect(composeDeviceName(platform: 'ios', machine: 'iPad13,1'), 'iPad');
    expect(composeDeviceName(platform: 'ios'), 'iPhone');
  });
}
