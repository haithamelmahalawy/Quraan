import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Abu 'Amr (the user, 2026-12-02): «إِنَّهُۥ» after two hamzas with the
/// ha's damma and silah, al-Susi's big idgham into «هُوَ» of يوسف ١٠٠; and
/// «وَكَأَيِّن» stopped on its ya as Ya'qub's.
void main() {
  List<List> rows(String id) =>
      ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                  as Map)['variants']
              as List)
          .cast<List>();
  for (final id in ['susi', 'duri_abuamr']) {
    test(id, () {
      final r = rows(id);
      for (final (s, a, w) in const [
        (12, 24, 15),
        (12, 100, 42),
        (42, 27, 13),
        (42, 51, 19),
      ]) {
        // The ibdal of «يَشَآءُ إِلَىٰ» and its like Warsh's wording, its rule
        // «ibdal_waw» (the user, 2026-12-16).
        final row = r.firstWhere(
          (v) =>
              v[0] == s &&
              v[1] == a &&
              v[2] == w &&
              v.length > 7 &&
              const {'tasheel_pair', 'ibdal_waw'}.contains(v[7]),
        );
        expect('${row[4]}', endsWith('هُۥ'));
      }
      expect(
        r.any(
          (v) =>
              v[0] == 12 &&
              v[1] == 100 &&
              v[2] == 42 &&
              v.length > 7 &&
              v[7] == 'idgham_kabir',
        ),
        id == 'susi',
      );
      // «يُوحَىٰٓ إِلَيۡهِمۡ» with no imala.
      expect(
        r.where(
          (v) =>
              v[6] == 'بإمالة الألف' &&
              const {
                '12:109:6',
                '16:43:6',
                '21:7:5',
              }.contains('${v[0]}:${v[1]}:${v[2]}'),
        ),
        isEmpty,
      );
      final stops = r.where(
        (v) =>
            v.length > 8 &&
            v[7] == 'rasm_stop' &&
            '${(v[8] as Map)['stopText']}'.contains('كَأَي'),
      );
      expect(stops, hasLength(7));
      for (final v in stops) {
        expect(
          v[6],
          'الوقف على الياء الساكنة دون تنوين (عند الوقف اختبارًا أو اضطرارًا)',
        );
      }
    });
  }
}
