// test/common/theme_bloc/theme_bloc_animations_test.dart
import 'package:amana_pos/common/motion/device_memory_probe.dart';
import 'package:amana_pos/common/motion/motion.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/common/theme_bloc/theme_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockCacheStorage extends Mock implements CacheStorage {}

class _FakeMemoryProbe implements DeviceMemoryProbe {
  _FakeMemoryProbe(this.value);
  final int? value;
  @override
  Future<int?> totalMemoryMb() async => value;
}

void main() {
  late _MockCacheStorage cache;

  setUp(() {
    cache = _MockCacheStorage();
    // Defaults so the constructor's _loadAccessibilitySettings resolves cleanly.
    when(() => cache.getBool(any())).thenAnswer((_) async => false);
    when(() => cache.getValue(any())).thenAnswer((_) async => null);
    when(() => cache.setBool(any(), any())).thenAnswer((_) async => true);
    when(() => cache.save(any(), any())).thenAnswer((_) async => true);
    Motion.animationsEnabled.value = true;
  });

  ThemeBloc build({int? memMb = 4096}) =>
      ThemeBloc(cacheStorage: cache, memoryProbe: _FakeMemoryProbe(memMb));

  group('animations follow the phone, not a setting', () {
    for (final (memMb, expected) in [
      (1024, false),
      (4096, true),
      (null, true),
    ]) {
      blocTest<ThemeBloc, ThemeState>(
        'a phone with $memMb MB animates: $expected',
        build: () => build(memMb: memMb),
        wait: const Duration(milliseconds: 10),
        verify: (bloc) {
          expect(bloc.state.animationsEnabled, expected);
          expect(Motion.on, expected);
        },
      );
    }
  });
}
