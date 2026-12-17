import 'package:amana_pos/features/business/presentation/widgets/home/home_format.dart';
import 'package:amana_pos/utilities/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppFormat.money keeps cents and drops empty ones', () {
    expect(AppFormat.money(100), '100');
    expect(AppFormat.money(175.31), '175.31');
    expect(AppFormat.money(1597.69), '1,597.69');
    expect(AppFormat.money(2000), '2,000');
    expect(AppFormat.money(1000000.5), '1,000,000.50');
    expect(AppFormat.money(0), '0');
  });

  test('Home follows the same policy, so it agrees with Reports', () {
    expect(homeMoney(1597.69), '1,597.69');
    expect(homeMoney(1351.46), '1,351.46');
    expect(homeMoney(246.23), '246.23');
    expect(homeMoney(1598), '1,598');
  });

  test('a NaN or infinite value shows 0 instead of throwing', () {
    expect(AppFormat.money(double.nan), '0');
    expect(AppFormat.money(double.infinity), '0');
  });
}
