import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all 55 locales contain the same translation keys', () {
    final file = File('assets/i18n/translations.json');
    final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    expect(decoded.length, 55);
    final english = (decoded['en'] as Map).keys.toSet();
    for (final entry in decoded.entries) {
      expect((entry.value as Map).keys.toSet(), english, reason: entry.key);
    }
  });
}
