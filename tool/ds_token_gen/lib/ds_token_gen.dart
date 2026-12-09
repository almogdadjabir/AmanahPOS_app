import 'dart:convert';
import 'dart:io';

import 'package:ds_token_gen/src/emitter.dart';
import 'package:ds_token_gen/src/parser.dart';
import 'package:ds_token_gen/src/resolver.dart';
import 'package:ds_token_gen/src/validator.dart';

export 'package:ds_token_gen/src/model.dart' show DsError;

Map<String, String> generateAll(String jsonPath) {
  final json = jsonDecode(File(jsonPath).readAsStringSync()) as Map<String, Object?>;
  final index = DsIndex(parseExport(json));
  validate(index);

  return {
    'ds_palette.g.dart': emitPalette(index),
    'ds_semantic.g.dart': emitSemantic(index),
    'ds_typography.g.dart': emitTypography(index),
    'ds_brand.g.dart': emitBrand(index),
    'ds_primitives.g.dart': emitPrimitives(index),
    'ds_font.g.dart': emitFont(index),
  };
}
