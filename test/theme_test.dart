import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every colour comes from lib/theme', () {
    final raw = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.startsWith('lib/theme/') &&
            file.readAsStringSync().contains('Color(0x'))
          file.path,
    ];
    expect(raw, isEmpty);
  });
}
