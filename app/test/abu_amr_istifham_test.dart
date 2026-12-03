import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Abu 'Amr asks in both words of the repeated question: one way, «في الأولى
/// والثانية», the same at both (one row in the band); his «أَءِنَّا» on
/// Hafs's seat, not a nabra (the user, 2026-12-03).
void main() {
  for (final id in ['duri_abuamr', 'susi']) {
    test(id, () {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>()
              .where(
                (v) =>
                    v[0] == 13 &&
                    v[1] == 5 &&
                    (v[2] == 4 || v[2] == 7) &&
                    v[7] == 'tasheel_word',
              )
              .toList();
      expect(rows, hasLength(2));
      for (final v in rows) {
        expect((v[8] as Map)['ways'], [
          'الاستفهام في الأولى والثانية بتسهيل الهمزة الثانية مع الإدخال في «أءذا» و«أءنا»',
        ]);
      }
      expect('${rows.last[4]}', contains('ءِ'));
      expect('${rows.last[4]}', isNot(contains('ئ')));
    });
  }
}
