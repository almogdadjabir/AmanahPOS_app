import 'package:amana_pos/common/services/app_lock_observer.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/common/services/notifications/device_registrar.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRegistrar extends Mock implements DeviceRegistrar {}

class _MockCache extends Mock implements CacheStorage {}

void main() {
  testWidgets('coming back to the app retries the push registration', (
    tester,
  ) async {
    final registrar = _MockRegistrar();
    when(() => registrar.registerIfSignedIn()).thenAnswer((_) async {});
    getIt.registerSingleton<DeviceRegistrar>(registrar);
    // The same resume also refreshes the session; its failures are ignored.
    final cache = _MockCache();
    when(() => cache.getValue(any())).thenAnswer((_) async => null);
    getIt.registerSingleton<Dio>(Dio());
    getIt.registerSingleton<CacheStorage>(cache);
    addTearDown(getIt.reset);

    await tester.pumpWidget(const AppLockObserver(child: SizedBox()));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    verify(() => registrar.registerIfSignedIn()).called(1);
  });
}
