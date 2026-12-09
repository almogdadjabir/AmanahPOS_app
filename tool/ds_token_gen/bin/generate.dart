import 'dart:io';

import 'package:ds_token_gen/ds_token_gen.dart';

const String _json = 'packages/amana_design_system/design/variables.json';
const String _outDir = 'packages/amana_design_system/lib/src/generated';

// Run from the repository root.
// `--check` verifies committed output matches, without writing.
//
// The emitter's raw string output is not `dart format`-clean, so both the
// write path and the check path stage their candidate files in a directory
// and run them through `dart format` before writing or comparing. That way
// what ends up on disk and what `--check` compares against are formatted
// identically, and a fresh generation always agrees with committed output.
void main(List<String> args) {
  final check = args.contains('--check');

  final Map<String, String> files;
  try {
    files = generateAll(_json);
  } on DsError catch (error) {
    stderr.writeln(error.message);
    exit(1);
  }

  final stagingDir = check
      ? Directory.systemTemp.createTempSync('ds_token_gen_')
      : Directory(_outDir);
  stagingDir.createSync(recursive: true);

  for (final entry in files.entries) {
    File('${stagingDir.path}/${entry.key}').writeAsStringSync(entry.value);
  }

  // `dart format` picks up page_width from the nearest analysis_options.yaml,
  // which the real output dir has (100) but a --check staging dir (outside
  // the package) does not. Pass it explicitly so both paths format alike.
  final format = Process.runSync('dart', ['format', '--line-length=100', stagingDir.path]);
  if (format.exitCode != 0) {
    stderr.writeln('dart format failed:\n${format.stdout}\n${format.stderr}');
    if (check) stagingDir.deleteSync(recursive: true);
    exit(1);
  }

  if (!check) {
    stdout.writeln('Wrote ${files.length} files.');
    return;
  }

  final stale = <String>[];
  for (final name in files.keys) {
    final committed = File('$_outDir/$name');
    final generated = File('${stagingDir.path}/$name');
    if (!committed.existsSync() || committed.readAsStringSync() != generated.readAsStringSync()) {
      stale.add(name);
    }
  }
  stagingDir.deleteSync(recursive: true);

  // Content parity above only covers the filenames `generateAll` still
  // produces. A file the generator no longer emits (renamed emitter output,
  // a dropped collection, a stray hand-added file) would otherwise sit in
  // the output directory forever, compiled into the package, with `--check`
  // none the wiser.
  final orphans = <String>[];
  final outDir = Directory(_outDir);
  if (outDir.existsSync()) {
    for (final entry in outDir.listSync()) {
      if (entry is! File || !entry.path.endsWith('.dart')) continue;
      final name = entry.uri.pathSegments.last;
      if (!files.containsKey(name)) orphans.add(name);
    }
  }
  orphans.sort();

  if (stale.isNotEmpty || orphans.isNotEmpty) {
    if (stale.isNotEmpty) {
      stderr.writeln('Generated output is stale: ${stale.join(', ')}');
    }
    if (orphans.isNotEmpty) {
      stderr.writeln(
        'Orphan generated file(s) no longer produced by the generator: '
        '${orphans.join(', ')}\n'
        'Delete them from $_outDir or restore the emitter that produces them.',
      );
    }
    stderr.writeln('Run: dart run tool/ds_token_gen/bin/generate.dart');
    exit(1);
  }

  stdout.writeln('Generated output is current.');
}
