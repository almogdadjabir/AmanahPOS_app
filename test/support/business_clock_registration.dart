import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// Registers a [BusinessClock] in the service locator for widget tests whose
/// screens format dates through it, and removes it after each test.
void useBusinessClock([BusinessClock? clock]) {
  setUp(() {
    getIt.registerSingleton<BusinessClock>(
      clock ?? BusinessClock(timezone: () => null),
    );
  });
  tearDown(() => getIt.unregister<BusinessClock>());
}
