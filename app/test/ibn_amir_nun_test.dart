import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Ibn 'Amir's «نُؤۡتِيهِمۡ» and «فَنُوَفِّيهِمۡ» «بالنون» alone, as Shu'ba
/// and those reading with him: the ha's kasra is Hafs's too (the user,
/// 2026-12-02).
void main() {
  List<List> rows(String id) =>
      ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                  as Map)['variants']
              as List)
          .cast<List>();
  final shubah = rows('shubah');
  for (final id in ['hisham', 'ibn_dhakwan']) {
    test(id, () {
      for (final (s, a, w) in const [(3, 57, 5), (4, 152, 11)]) {
        bool at(List v) => v[0] == s && v[1] == a && v[2] == w && v[5] == 'f';
        final v = rows(id).firstWhere(at);
        final sh = shubah.firstWhere(at);
        expect(v[6], 'بالنون');
        expect(v[4], sh[4]);
      }
    });
  }
}
