// Suggests a legacy -> semantic-token mapping for the lib/theme compat shim.
//
// For every legacy colour field in `buildLightThemeColors` (lib/theme/light_theme.dart)
// it finds the nearest Light-mode Semantic token by CIE76 distance in Lab space and
// prints `legacyField -> tokenIdentifier  (dE, legacyHex, tokenHex)`, worst first.
//
// Rows with dE > 5 are NOT the same colour and need a deliberate, semantic choice.
//
// Usage: dart run tool/ds_token_gen/bin/suggest_shim_map.dart > /tmp/shim_map.txt
//
// `--review` instead scores the reviewed mapping that now lives in
// lib/theme/ds_shim_map.dart: it checks every legacy field is bound exactly once
// to a real token, and prints the dE each deliberate choice actually costs.
//
// Both modes need the PRE-shim legacy tables, which the shim itself replaced, so
// they read `light_theme.dart` and `app_colors.dart` out of git rather than off
// disk. `--rev <ref>` picks the revision; it defaults to the commit before the
// shim landed. Pass the pre-shim SHA once this work is committed.

import 'dart:io';
import 'dart:math' as math;

void main(List<String> args) {
  final root = _repoRoot();
  final i = args.indexOf('--rev');
  final rev = i >= 0 && i + 1 < args.length ? args[i + 1] : 'HEAD';
  if (args.contains('--review')) {
    _review(root, rev);
    return;
  }

  final palette = _parsePalette(_read(root, 'ds_palette.g.dart'));
  final tokens = _parseSemanticMode(_read(root, 'ds_semantic.g.dart'), 'light', palette);
  final appColors = _parseAppColors(_gitShow(root, rev, 'lib/theme/app_colors.dart'));
  final legacy = _parseLegacyGroups(_gitShow(root, rev, 'lib/theme/light_theme.dart'), appColors);

  // Overlay/scrim/shadow/state tokens are compositing helpers, not colours a
  // surface or a glyph should be painted with. `stateDisabled` in particular is
  // white-at-50%, whose RGB ties with every opaque white and would otherwise win
  // the argmin for a dozen fields. Keep them out of the candidate set.
  final candidates = Map<String, int>.from(tokens)
    ..removeWhere(
      (name, _) =>
          name == 'shadowDefault' ||
          name == 'stateDisabled' ||
          name == 'strokeHcOnlyDefault' ||
          name.startsWith('overlay'),
    );

  final rows = <_Row>[];
  for (final entry in legacy.entries) {
    final argb = entry.value;
    final ranked =
        candidates.entries
            .map((c) => (name: c.key, argb: c.value, d: _deltaE76(argb, c.value)))
            .toList()
          ..sort((a, b) => a.d.compareTo(b.d));
    final best = ranked.first;
    // Anything within 2 dE of the winner is a perceptual tie, so the choice
    // between them is semantic, not numeric — show them for review.
    final ties = ranked
        .skip(1)
        .where((c) => c.d - best.d < 2.0)
        .take(3)
        .map((c) => '${c.name}(${c.d.toStringAsFixed(2)})')
        .toList();
    rows.add(_Row(entry.key, argb, best.name, best.argb, best.d, ties));
  }

  rows.sort((a, b) => b.deltaE.compareTo(a.deltaE));

  stdout.writeln('# legacy fields: ${rows.length}   candidate tokens: ${candidates.length}');
  stdout.writeln('# legacyField -> token  (dE, legacyHex, tokenHex) [alpha] ties: ...');
  stdout.writeln('# --- dE > 5 : review by hand ---');
  var printedCut = false;
  for (final r in rows) {
    if (!printedCut && r.deltaE <= 5) {
      stdout.writeln('# --- dE <= 5 : perceptually equivalent ---');
      printedCut = true;
    }
    final alpha = (r.legacyArgb >> 24) & 0xFF;
    stdout.writeln(
      '${r.field.padRight(52)} -> ${r.token.padRight(36)} '
      '(${r.deltaE.toStringAsFixed(2).padLeft(7)}, ${_hex(r.legacyArgb)}, ${_hex(r.tokenArgb)})'
      '${alpha < 250 ? '  [alpha=$alpha]' : ''}'
      '${r.ties.isEmpty ? '' : '  ties: ${r.ties.join(' ')}'}',
    );
  }
  if (!printedCut) {
    stdout.writeln('# --- dE <= 5 : none ---');
  }
}

/// Scores lib/theme/ds_shim_map.dart, the hand-reviewed result.
void _review(String root, String rev) {
  final palette = _parsePalette(_read(root, 'ds_palette.g.dart'));
  final tokens = _parseSemanticMode(_read(root, 'ds_semantic.g.dart'), 'light', palette);
  final brandTokens = _parseBrandCitizenLight(_read(root, 'ds_brand.g.dart'), tokens);
  final appColors = _parseAppColors(_gitShow(root, rev, 'lib/theme/app_colors.dart'));
  final legacy = _parseLegacyGroups(_gitShow(root, rev, 'lib/theme/light_theme.dart'), appColors);
  final chosen = _parseShimMap(File('$root/lib/theme/ds_shim_map.dart').readAsStringSync());

  final rows = <_Row>[];
  final unresolved = <String>[];
  for (final field in legacy.keys) {
    if (_nonColour.contains(field)) continue;
    final token = chosen[field];
    if (token == null) {
      unresolved.add('MISSING BINDING  $field');
      continue;
    }
    final argb = token.startsWith('b.')
        ? brandTokens[token.substring(2)]
        : tokens[token.substring(2)];
    if (argb == null) {
      unresolved.add('UNKNOWN TOKEN    $field -> $token');
      continue;
    }
    rows.add(_Row(field, legacy[field]!, token, argb, _deltaE76(legacy[field]!, argb), const []));
  }
  for (final field in chosen.keys) {
    if (!legacy.containsKey(field) && !_nonColour.contains(field)) {
      unresolved.add('UNKNOWN FIELD    $field');
    }
  }

  rows.sort((a, b) => b.deltaE.compareTo(a.deltaE));
  stdout.writeln('# reviewed mapping: ${rows.length} scored, ${unresolved.length} problems');
  for (final r in rows) {
    stdout.writeln(
      '${r.deltaE > 5 ? '!' : ' '} ${r.field.padRight(52)} -> ${r.token.padRight(38)} '
      '(${r.deltaE.toStringAsFixed(2).padLeft(7)}, ${_hex(r.legacyArgb)}, ${_hex(r.tokenArgb)})',
    );
  }
  stdout.writeln('# dE > 5 rows: ${rows.where((r) => r.deltaE > 5).length}');
  for (final u in unresolved) {
    stdout.writeln('# $u');
  }
}

/// Fields the shim deliberately does not bind to a colour token.
const _nonColour = {
  'iconColors.submittedAppIconTint',
  'cardColors.topSectionFill',
  'cardColors.topSectionGradient',
  'cardColors.appBarOverlayBg',
  'dialogColors.dialogBorderColor',
};

/// `field -> 'c.token'` or `field -> 'b.token'` as written in the shim.
Map<String, String> _parseShimMap(String src) {
  final body = src.substring(src.indexOf('ThemeColors _build('));
  final group = RegExp(r'^\s{4}(\w+):\s*(?:const )?\w*Colors\($');
  final field = RegExp(r'^\s{6}(\w+):\s*([cb])\.(\w+)\b');
  final topLevel = RegExp(r'^\s{4}(\w+):\s*([cb])\.(\w+)\b');

  final out = <String, String>{};
  var current = '';
  for (final line in body.split('\n')) {
    final g = group.firstMatch(line);
    if (g != null) {
      current = g.group(1)!;
      continue;
    }
    if (line.trimRight() == '    ),') {
      current = '';
      continue;
    }
    final m = (current.isEmpty ? topLevel : field).firstMatch(line);
    if (m == null) continue;
    final key = current.isEmpty ? m.group(1)! : '$current.${m.group(1)!}';
    out[key] = '${m.group(2)!}.${m.group(3)!}';
  }
  return out;
}

/// Citizen/light brand tokens, which alias Semantic tokens.
Map<String, int> _parseBrandCitizenLight(String src, Map<String, int> tokens) {
  final start = src.indexOf('DsBrand.citizen:');
  final body = src.substring(start, src.indexOf('DsThemeMode.dark:', start));
  final out = <String, int>{};
  for (final m in RegExp(r'(\w+):\s*DsColors\.light\.(\w+),').allMatches(body)) {
    final v = tokens[m.group(2)!];
    if (v != null) out[m.group(1)!] = v;
  }
  return out;
}

/// A generated token file, off disk.
String _read(String root, String name) =>
    File('$root/packages/amana_design_system/lib/src/generated/$name').readAsStringSync();

/// A legacy file as it was at [rev]. The shim overwrote the working copy.
String _gitShow(String root, String rev, String path) {
  final r = Process.runSync('git', ['show', '$rev:$path'], workingDirectory: root);
  if (r.exitCode != 0) {
    throw StateError('git show $rev:$path failed: ${r.stderr}');
  }
  return r.stdout as String;
}

String _repoRoot() {
  // <root>/tool/ds_token_gen/bin/suggest_shim_map.dart
  var dir = File.fromUri(Platform.script).parent;
  for (var i = 0; i < 3; i++) {
    dir = dir.parent;
  }
  return dir.path;
}

class _Row {
  _Row(this.field, this.legacyArgb, this.token, this.tokenArgb, this.deltaE, this.ties);

  final String field;
  final int legacyArgb;
  final String token;
  final int tokenArgb;
  final double deltaE;
  final List<String> ties;
}

// ---------------------------------------------------------------------------
// Parsing
// ---------------------------------------------------------------------------

final _constColor = RegExp(r'static const Color\s+(\w+)\s*=\s*(.+?);', dotAll: true);

Map<String, int> _parsePalette(String src) {
  final out = <String, int>{};
  for (final m in _constColor.allMatches(src)) {
    final v = _literal(m.group(2)!, out);
    if (v != null) out[m.group(1)!] = v;
  }
  return out;
}

/// `AppColors` self-references earlier constants, so resolve in source order.
Map<String, int> _parseAppColors(String src) {
  final out = <String, int>{};
  for (final m in _constColor.allMatches(src)) {
    final v = _literal(m.group(2)!, out);
    if (v != null) out[m.group(1)!] = v;
  }
  return out;
}

/// Pulls the `static const DsColors <mode> = DsColors( ... );` block.
Map<String, int> _parseSemanticMode(String src, String mode, Map<String, int> palette) {
  final start = src.indexOf('static const DsColors $mode = DsColors(');
  if (start < 0) throw StateError('semantic mode $mode not found');
  final end = src.indexOf('\n  );', start);
  final body = src.substring(start, end);

  final out = <String, int>{};
  for (final m in RegExp(r'^\s{4}(\w+):\s*(.+?),$', multiLine: true).allMatches(body)) {
    final v = _literal(m.group(2)!, palette, prefix: 'DsPalette.');
    if (v != null) out[m.group(1)!] = v;
  }
  return out;
}

/// Walks `buildLightThemeColors`, tracking the enclosing group so field names
/// come out as `fontColors.primaryFontColor`.
Map<String, int> _parseLegacyGroups(String src, Map<String, int> appColors) {
  final start = src.indexOf('ThemeColors buildLightThemeColors(');
  if (start < 0) {
    throw StateError(
      'buildLightThemeColors has no literal colour table at this revision — '
      'pass --rev <pre-shim SHA>.',
    );
  }
  final body = src.substring(start);

  final group = RegExp(r'^\s{4}(\w+):\s*\w*Colors\($');
  final inlineGroup = RegExp(r'^\s{4}(\w+):\s*\w*Colors\((.+)\),$');
  final field = RegExp(r'^\s{6}(\w+):\s*(.+?),$');
  final topLevel = RegExp(r'^\s{4}(\w+):\s*(.+?),$');

  final out = <String, int>{};
  var current = '';
  for (final line in body.split('\n')) {
    // Small groups are written on one line, e.g. `logoColors: LogoColors(a: x, b: y),`.
    final inline = inlineGroup.firstMatch(line);
    if (inline != null) {
      for (final pair in inline.group(2)!.split(',')) {
        final kv = RegExp(r'^\s*(\w+):\s*(.+)$').firstMatch(pair);
        if (kv == null) continue;
        final v = _literal(kv.group(2)!, appColors, prefix: 'AppColors.');
        if (v != null) out['${inline.group(1)!}.${kv.group(1)!}'] = v;
      }
      continue;
    }
    final g = group.firstMatch(line);
    if (g != null) {
      current = g.group(1)!;
      continue;
    }
    if (line.trimRight() == '    ),') {
      current = '';
      continue;
    }
    if (current.isNotEmpty) {
      final f = field.firstMatch(line);
      if (f != null) {
        final v = _literal(f.group(2)!, appColors, prefix: 'AppColors.');
        if (v != null) out['$current.${f.group(1)!}'] = v;
      }
      continue;
    }
    final t = topLevel.firstMatch(line);
    if (t != null) {
      final v = _literal(t.group(2)!, appColors, prefix: 'AppColors.');
      if (v != null) out[t.group(1)!] = v;
    }
  }
  return out;
}

/// Resolves a colour expression to ARGB, or null when it is not a plain colour
/// (gradients, `null`, multi-line constructors).
int? _literal(String raw, Map<String, int> named, {String prefix = ''}) {
  final v = raw.trim();
  if (v == 'null') return null;

  final hex = RegExp(r'^Color\(\s*0x([0-9a-fA-F]{8})\s*\)$').firstMatch(v);
  if (hex != null) return int.parse(hex.group(1)!, radix: 16);

  final rgbo = RegExp(
    r'^Color\.fromRGBO\(\s*(\d+),\s*(\d+),\s*(\d+),\s*([\d.]+)\s*\)$',
  ).firstMatch(v);
  if (rgbo != null) {
    final a = (double.parse(rgbo.group(4)!) * 255).round().clamp(0, 255);
    return (a << 24) |
        (int.parse(rgbo.group(1)!) << 16) |
        (int.parse(rgbo.group(2)!) << 8) |
        int.parse(rgbo.group(3)!);
  }

  final argb = RegExp(r'^Color\.fromARGB\(\s*(\d+),\s*(\d+),\s*(\d+),\s*(\d+)\s*\)$').firstMatch(v);
  if (argb != null) {
    return (int.parse(argb.group(1)!) << 24) |
        (int.parse(argb.group(2)!) << 16) |
        (int.parse(argb.group(3)!) << 8) |
        int.parse(argb.group(4)!);
  }

  if (v == 'Colors.transparent') return 0x00000000;
  if (v == 'Colors.white') return 0xFFFFFFFF;
  if (v == 'Colors.black') return 0xFF000000;

  if (prefix.isNotEmpty && v.startsWith(prefix)) {
    return named[v.substring(prefix.length)];
  }
  return named[v];
}

// ---------------------------------------------------------------------------
// Colour maths
// ---------------------------------------------------------------------------

String _hex(int argb) => '#${argb.toRadixString(16).padLeft(8, '0').toUpperCase()}';

double _deltaE76(int a, int b) {
  final la = _lab(a);
  final lb = _lab(b);
  return math.sqrt(
    math.pow(la[0] - lb[0], 2) + math.pow(la[1] - lb[1], 2) + math.pow(la[2] - lb[2], 2),
  );
}

List<double> _lab(int argb) {
  final r = _linear(((argb >> 16) & 0xFF) / 255);
  final g = _linear(((argb >> 8) & 0xFF) / 255);
  final b = _linear((argb & 0xFF) / 255);

  // sRGB -> CIE XYZ (D65)
  final x = (r * 0.4124564 + g * 0.3575761 + b * 0.1804375) / 0.95047;
  final y = r * 0.2126729 + g * 0.7151522 + b * 0.0721750;
  final z = (r * 0.0193339 + g * 0.1191920 + b * 0.9503041) / 1.08883;

  final fx = _f(x);
  final fy = _f(y);
  final fz = _f(z);
  return [116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)];
}

double _linear(double c) => c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4) as double;

double _f(double t) => t > 0.008856 ? math.pow(t, 1 / 3) as double : 7.787 * t + 16 / 116;
