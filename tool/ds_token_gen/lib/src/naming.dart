import 'package:ds_token_gen/src/model.dart';

final RegExp _legal = RegExp(r'^[a-z][A-Za-z0-9]*$');
final RegExp _separators = RegExp(r'[/ ]+');
final RegExp _illegal = RegExp('[^A-Za-z0-9]');
final RegExp _leadingDigits = RegExp(r'^(\d+)(.*)$');

// Figma path -> Dart identifier, preserving the designer's vocabulary.
// `Global/Foreground/Primary` -> `globalForegroundPrimary`.
String dartIdentifier(String figmaPath) {
  final segments = figmaPath
      .split(_separators)
      .map((s) => s.replaceAll(_illegal, ''))
      .where((s) => s.isNotEmpty)
      .toList();

  if (segments.isEmpty) {
    throw DsError('Token name "$figmaPath" has no usable characters.');
  }

  final words = <String>[];
  for (final segment in segments) {
    // "2XL" is not a legal identifier start; "XL2" reads the same to a human.
    final match = _leadingDigits.firstMatch(segment);
    words.add(
      match == null || match.group(2)!.isEmpty ? segment : '${match.group(2)}${match.group(1)}',
    );
  }

  // An all-caps token ("XS", "HC") should read as a word, not shout.
  final normalised = [
    for (final w in words) w.toUpperCase() == w && w.length <= 3 ? w.toLowerCase() : w,
  ];

  final buffer = StringBuffer();
  for (var i = 0; i < normalised.length; i++) {
    final w = normalised[i];
    buffer.write(
      i == 0 ? w[0].toLowerCase() + w.substring(1) : w[0].toUpperCase() + w.substring(1),
    );
  }

  var identifier = buffer.toString();
  identifier = identifier[0].toLowerCase() + identifier.substring(1);
  // Opacity tokens are bare numbers ("50"); prefix so they parse.
  if (RegExp(r'^\d').hasMatch(identifier)) identifier = 'o$identifier';

  if (!_legal.hasMatch(identifier)) {
    throw DsError('Token name "$figmaPath" produced illegal identifier "$identifier".');
  }
  return identifier;
}
