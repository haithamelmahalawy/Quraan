import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Abu Ja'far in al-Jinn: the hamza opened as Hafs's in 3, 4, 6 and 19,
/// broken in 5 and 7 to 14 (the user, 2026-12-01).
void main() {
  test("Abu Ja'far's «وَإِنَّا» of al-Jinn", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final rows =
          ((jsonDecode(
                        File('assets/data/qiraat/$id.json').readAsStringSync(),
                      )
                      as Map)['variants']
                  as List)
              .where((v) => v[0] == 72 && v[2] == 0 && v[5] == 'f')
              .toList();
      final broken = {for (final v in rows) v[1] as int};
      expect(broken, {5, 7, 8, 9, 10, 11, 12, 13, 14}, reason: id);
      for (final v in rows) {
        expect(v[6], 'بكسر الهمزة', reason: '$id ${v[1]}');
        expect('${v[4]}'.startsWith('وَإِ'), isTrue, reason: '$id ${v[1]}');
      }
    }
  });
}
