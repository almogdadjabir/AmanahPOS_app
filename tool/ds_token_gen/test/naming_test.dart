import 'package:ds_token_gen/src/model.dart';
import 'package:ds_token_gen/src/naming.dart';
import 'package:test/test.dart';

void main() {
  test('camel-cases a slash path', () {
    expect(dartIdentifier('Global/Foreground/Primary'), 'globalForegroundPrimary');
    expect(
      dartIdentifier('System/Negative/Background/Secondary'),
      'systemNegativeBackgroundSecondary',
    );
    expect(dartIdentifier('Global/Foreground/On Accent'), 'globalForegroundOnAccent');
    expect(dartIdentifier('Overlay/Scrim Fade'), 'overlayScrimFade');
    expect(dartIdentifier('Stroke/HC Only/Default'), 'strokeHcOnlyDefault');
  });

  test('palette and typography names', () {
    expect(dartIdentifier('Gray/25'), 'gray25');
    expect(dartIdentifier('Base/White50'), 'baseWhite50');
    expect(dartIdentifier('Large Title'), 'largeTitle');
    expect(dartIdentifier('Title 1'), 'title1');
    expect(dartIdentifier('Caption 2'), 'caption2');
  });

  test('lowercases size abbreviations', () {
    expect(dartIdentifier('XS'), 'xs');
    expect(dartIdentifier('SM'), 'sm');
    expect(dartIdentifier('MD'), 'md');
    expect(dartIdentifier('LG'), 'lg');
    expect(dartIdentifier('XL'), 'xl');
    expect(dartIdentifier('None'), 'none');
    expect(dartIdentifier('Full'), 'full');
    expect(dartIdentifier('Zero'), 'zero');
  });

  test('moves a leading digit to the end', () {
    expect(dartIdentifier('2XS'), 'xs2');
    expect(dartIdentifier('2XL'), 'xl2');
    expect(dartIdentifier('3XL'), 'xl3');
    expect(dartIdentifier('4XL'), 'xl4');
  });

  test('prefixes a bare number', () {
    expect(dartIdentifier('0'), 'o0');
    expect(dartIdentifier('50'), 'o50');
    expect(dartIdentifier('100'), 'o100');
  });

  test('every produced identifier is a legal Dart name', () {
    const legal = r'^[a-z][A-Za-z0-9]*$';
    for (final path in [
      'Global/Foreground/Primary',
      'Gray/25',
      '2XL',
      '50',
      'Caption 2',
      'Stroke/HC Only/Default',
    ]) {
      expect(dartIdentifier(path), matches(legal), reason: path);
    }
  });

  test('rejects a path with no usable characters', () {
    expect(() => dartIdentifier('///'), throwsA(isA<DsError>()));
  });
}
