// Host side of the on-device tests: saves each screenshot the test takes into
// .local-native/flutter-qa/shots in the project root.
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => integrationDriver(
  onScreenshot: (String name, List<int> bytes, [Map<String, Object?>? args]) async {
    final file = File('../../../../.local-native/flutter-qa/shots/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(bytes);
    return true;
  },
);
