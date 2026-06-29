import 'dart:io';

import 'package:hesapca/src/app/app_metadata.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('app metadata matches pubspec version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*([^+\s]+)\+(\d+)\s*$', multiLine: true)
        .firstMatch(pubspec);

    expect(match, isNotNull);
    expect(match!.group(1), AppMetadata.version);
    expect(int.parse(match.group(2)!), AppMetadata.buildNumber);
    expect(AppMetadata.versionLabel, 'Hesapça v0.2.7');
  });
}
