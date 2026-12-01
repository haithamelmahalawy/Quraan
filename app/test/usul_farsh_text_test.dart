import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A sakt drawn on a word read otherwise in its farsh is the farsh's word
/// with the sakt: Khalaf's «وَٱلۡۜأَرۡضِ» (إبراهيم ١٩), not Hafs's fatha (the
/// user, 2026-12-01).
void main() {
  test('a sakt row writes its farsh word as the farsh does', () {
    String plain(String s) =>
        s.replaceAll('ۜ', '').replaceAll('\u0652', '\u06E1');
    final wrong = <String>[];
    for (final f in Directory('assets/data/qiraat').listSync()) {
      if (!f.path.endsWith('.json')) continue;
      final variants =
          (jsonDecode(File(f.path).readAsStringSync()) as Map)['variants']
              as List;
      final farsh = <String, String>{
        for (final v in variants)
          if (v[5] == 'f' && v[3] == 1 && (v[4] as String).isNotEmpty)
            '${v[0]}:${v[1]}:${v[2]}': v[4] as String,
      };
      for (final v in variants) {
        if (v.length < 8 || v[7] != 'sakt' || v[3] != 1) continue;
        final own = farsh['${v[0]}:${v[1]}:${v[2]}'];
        if (own != null && plain(own) != plain(v[4] as String)) {
          wrong.add('${f.path} ${v[0]}:${v[1]}:${v[2]} ${v[4]} / $own');
        }
      }
    }
    expect(wrong, isEmpty);
  });
}
