import 'dart:async';

import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

/// Runs every test in this package with Flutter's leak tracker: a test fails
/// when an object such as an AnimationController, a notifier or a route is
/// not disposed, or stays reachable after it was disposed.
FutureOr<void> testExecutable(FutureOr<void> Function() testMain) async {
  LeakTesting.enable();
  LeakTracking.warnForUnsupportedPlatforms = false;
  // Objects created by the test helpers themselves (finders, gestures) are
  // not the package's responsibility.
  LeakTesting.settings =
      LeakTesting.settings.withIgnored(createdByTestHelpers: true);
  await testMain();
}
