import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/correct_false_farsh.dart';

/// No farsh that is not a reading of its own in Warsh's and Qalun's files:
/// a vowel left out, a surah's last tanween, the usul set down as farsh
/// (the user, 2026-12-01).
void main() {
  test('Warsh and Qalun have no false farsh', () {
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    for (final id in ['warsh', 'qalun']) {
      final data = jsonDecode(
        File('assets/data/qiraat/$id.json').readAsStringSync(),
      ) as Map;
      expect(
        correctFalseFarsh(quran, data['variants'] as List),
        isEmpty,
        reason: id,
      );
    }
  });

  test('ya al-idafa is told in its chapter alone, in no farsh', () {
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    for (final f in Directory(
      'assets/data/qiraat',
    ).listSync().whereType<File>()) {
      if (!f.path.endsWith('.json')) continue;
      final data = jsonDecode(f.readAsStringSync()) as Map;
      expect(
        moveYaIdafa(quran, data['variants'] as List),
        isEmpty,
        reason: f.path,
      );
    }
  });
}
