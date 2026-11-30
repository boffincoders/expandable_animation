import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

/// Writes the frame timing summaries reported by
/// `integration_test/perf_test.dart` to `build/benchmark/<name>.json`.
Future<void> main() {
  return integrationDriver(
    responseDataCallback: (Map<String, dynamic>? data) async {
      if (data == null) {
        return;
      }
      final Directory out = Directory('build/benchmark')
        ..createSync(recursive: true);
      for (final MapEntry<String, dynamic> entry in data.entries) {
        File('${out.path}/${entry.key}.json').writeAsStringSync(
          const JsonEncoder.withIndent('  ').convert(entry.value),
        );
      }
    },
  );
}
