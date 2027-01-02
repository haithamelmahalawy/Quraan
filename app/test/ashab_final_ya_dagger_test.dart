import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// al-Ashab's words keep the small alif over a final ya where Hafs writes
/// it (تَسَوَّىٰ، سَكۡرَىٰ، يَخۡفَىٰ), the book's quotation without it (the
/// user, 2026-11-14).
void main() {
  test('al-Ashab keep the small alif over a final ya as Hafs', () {
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    final words = <String, String>{
      for (final x in quran['ayahs'] as List)
        for (final (i, w) in (x[4] as String).split(' ').indexed)
          '${x[0]}:${x[1]}:$i': w,
    };
    final finalYa = RegExp(r'ى([ً-ٰٟۖ-ۭ]*)$');
    // Every riwaya's, not al-Ashab's alone (Hisham's «وَأَوْصَىٰ», Abu Ja'far's
    // «أُسَٰرَىٰ» without the madd, Warsh's «ٱهۡتَدَىٰ») (the user, 2026-11-14).
    for (final id in [
      for (final f in Directory('assets/data/qiraat').listSync())
        if (f.path.endsWith('.json'))
          f.uri.pathSegments.last.replaceFirst('.json', ''),
    ]) {
      final rows =
          (jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                  as Map)['variants']
              as List;
      final missing = [
        for (final v in rows.cast<List>())
          if (v[5] != 'u' && v[3] == 1)
            if (finalYa.firstMatch('${v[4]}') case final m?)
              if (finalYa.firstMatch(words['${v[0]}:${v[1]}:${v[2]}'] ?? '')
                  case final h?)
                if (h[1]!.contains('ٰ') && !m[1]!.contains('ٰ'))
                  '${v[0]}:${v[1]}:${v[2]} ${v[4]}',
      ];
      expect(missing, isEmpty, reason: id);
    }
    // تسوى in the four riwayat of al-Kisa'i and Khalaf al-'Ashir: its ta
    // opened and its waw leaned, no more (the user, 2026-11-14).
    for (final id in const ['abul_harith', 'duri_kisai', 'ishaq', 'idris']) {
      expect(
        File('assets/data/qiraat/$id.json').readAsStringSync(),
        contains('[4,42,7,1,"تَسَوَّىٰ","f","بفتح التاء وبإمالة الألف"'),
      );
    }
  });

  // «لَمَسۡتُمُ» النساء ٤٣ and المائدة ٦: al-Kisa'i's as Khalaf al-'Ashir's,
  // in letters and hamesh (the user, 2026-11-14).
  test('al-Kisai reads lamastum as Khalaf al-Ashir in both places', () {
    List<List> at(String id, int s, int a, int w) => [
      for (final v
          in ((jsonDecode(
                    File('assets/data/qiraat/$id.json').readAsStringSync(),
                  ) as Map)['variants']
                  as List)
              .cast<List>())
        if (v[0] == s && v[1] == a && v[2] == w && v[5] == 'f') v,
    ];
    for (final (s, a, w) in const [(4, 43, 32), (5, 6, 34)]) {
      final his = at('ishaq', s, a, w).single;
      for (final id in const ['abul_harith', 'duri_kisai']) {
        final mine = at(id, s, a, w).single;
        expect(mine[4], his[4], reason: '$id $s:$a');
        expect(mine[6], his[6], reason: '$id $s:$a');
      }
    }
  });

  // «كَفَىٰ» leaned in all its places, where the book's section leaves it out
  // too (النساء ٤٥، ٥٠، الإسراء ١٤); at the stop alone where its alif falls
  // joined (الأحزاب ٢٥) (the user, 2026-11-14).
  test('al-Ashab lean kafa in all its places', () {
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    final places = [
      for (final x in quran['ayahs'] as List)
        for (final (i, w) in (x[4] as String).split(' ').indexed)
          if (RegExp(r'^[وف]?كفى$')
              .hasMatch(w.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '')))
            '${x[0]}:${x[1]}:$i',
    ];
    expect(places, hasLength(27));
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'abul_harith',
      'duri_kisai',
      'ishaq',
      'idris',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      final imala = {
        for (final v in rows)
          if (v[5] == 'u' && '${v[6]}'.startsWith('بإمالة الألف'))
            '${v[0]}:${v[1]}:${v[2]}': '${v[6]}',
      };
      for (final p in places) {
        expect(imala[p], isNotNull, reason: '$id $p');
      }
      expect(imala['4:45:3'], 'بإمالة الألف', reason: id);
      expect(imala['33:25:8'], 'بإمالة الألف وقفًا', reason: id);
    }
  });

  // «فَتَثَبَّتُواْ» for «فَتَبَيَّنُواْ» in its three places, Hamza's, al-Kisa'i's
  // and Khalaf al-'Ashir's, as the user words it (2026-11-14).
  test('al-Ashab read fatathabbatu in its three places', () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'abul_harith',
      'duri_kisai',
      'ishaq',
      'idris',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      for (final (s, a, w) in const [(4, 94, 8), (4, 94, 32), (49, 6, 7)]) {
        final row = rows
            .where((v) => v[0] == s && v[1] == a && v[2] == w && v[5] == 'f')
            .single;
        expect('${row[4]}', contains('تَثَبَّتُو'), reason: '$id $s:$a');
        expect(
          row[6],
          'بفاء ثم تاء ثم ثاء ثم باء مفتوحة مشددة ثم تاء مضمومة ثم واو',
          reason: '$id $s:$a',
        );
      }
    }
  });

  // al-Duri's «ٱلۡكَٰفِرِينَ» leaned in all its 93 places, the second of
  // النساء ١٤١ too; Abu al-Harith's and Khalaf al-'Ashir's not (the user,
  // 2026-11-14).
  test('al-Duri leans al-kafirin in all its places', () {
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    final places = [
      for (final x in quran['ayahs'] as List)
        for (final (i, w) in (x[4] as String).split(' ').indexed)
          if (RegExp(r'^[وفبل]*([اٱ]ل)?كفرين$')
              .hasMatch(w.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '')))
            '${x[0]}:${x[1]}:$i',
    ];
    expect(places, hasLength(93));
    Set<String> leaned(String id) => {
      for (final v
          in ((jsonDecode(
                    File('assets/data/qiraat/$id.json').readAsStringSync(),
                  ) as Map)['variants']
                  as List)
              .cast<List>())
        if ('${v[6]}'.contains('مال')) '${v[0]}:${v[1]}:${v[2]}',
    };
    final duri = leaned('duri_kisai');
    expect(places.where((p) => !duri.contains(p)), isEmpty);
    expect(duri, contains('4:141:32'));
    for (final id in const ['abul_harith', 'ishaq', 'idris']) {
      expect(places.where(leaned(id).contains), isEmpty, reason: id);
    }
  });

  // «نُؤۡتِيهِمۡ» النساء ١٥٢ with the nun for Hamza as for al-Kisa'i, his sakt
  // drawn on it with the nun too (2026-11-14).
  test('Hamza reads nu-tihim with the nun', () {
    for (final id in const ['khalaf_hamzah', 'khallad']) {
      final rows = [
        for (final v
            in ((jsonDecode(
                      File('assets/data/qiraat/$id.json').readAsStringSync(),
                    ) as Map)['variants']
                    as List)
                .cast<List>())
          if (v[0] == 4 && v[1] == 152 && v[2] == 11) v,
      ];
      final farsh = rows.where((v) => v[5] == 'f').single;
      expect(farsh[4], 'نُؤۡتِيهِمۡ', reason: id);
      expect(farsh[6], 'بالنون', reason: id);
      for (final v in rows) {
        expect('${v[4]}', isNot(contains('يُؤۡتِيهِمۡ')), reason: id);
      }
    }
  });

  // «وَقَتۡلِهُمُ ٱلۡأَنۢبِيَآءَ» النساء ١٥٥: the ha's damma on «وَقَتۡلِهُمُ» in
  // the usul; «ٱلۡأَنۢبِيَآءَ» no farsh of its own (the user, 2026-11-14).
  test('al-Ashab read waqatlihumu with the damma, al-anbiya as Hafs', () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'abul_harith',
      'duri_kisai',
      'ishaq',
      'idris',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      bool at(int w, bool Function(List) test) =>
          rows.any((v) => v[0] == 4 && v[1] == 155 && v[2] == w && test(v));
      expect(
        at(6, (v) => v[7] == 'ha_damir' && v[4] == 'وَقَتۡلِهُمُ'),
        isTrue,
        reason: id,
      );
      expect(at(7, (v) => v[5] == 'f'), isFalse, reason: id);
    }
  });

  // Hamza's «إِلَيۡهُمۡ» النساء ٦: no farsh of the book's broken quotation, the
  // ha's damma in the usul (the user, 2026-11-14); Abu Ja'far's «أُسَٰرَىٰ»
  // without the madd, as he reads it short.
  test('Hamza has no broken farsh on ilayhim; Abu Jafar no madd', () {
    List<List> rows(String id) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>();
    for (final id in const ['khalaf_hamzah', 'khallad']) {
      for (final w in const [11, 30]) {
        final at = rows(id).where((v) => v[0] == 4 && v[1] == 6 && v[2] == w);
        expect(at.where((v) => v[5] == 'f'), isEmpty, reason: '$id $w');
        expect(at.any((v) => v[7] == 'ha_damir'), isTrue, reason: '$id $w');
      }
    }
    for (final id in const ['ibn_wardan', 'ibn_jammaz']) {
      final text = rows(id)
          .where((v) => v[0] == 8 && v[1] == 70 && v[2] == 7)
          .single[4];
      expect(text, 'ٱلۡأُسَٰرَىٰ', reason: id);
    }
  });

  // A ya of idafa read quiet before a hamza (يَدِيٓ إِلَيۡكَ، المائدة ٢٨): the
  // separated madd over it, al-Ashab reading it long (the user, 2026-11-14).
  test('al-Ashab put the separated madd over a quiet ya before a hamza', () {
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    final words = <String, String>{
      for (final x in quran['ayahs'] as List)
        for (final (i, w) in (x[4] as String).split(' ').indexed)
          '${x[0]}:${x[1]}:$i': w,
    };
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'abul_harith',
      'duri_kisai',
      'ishaq',
      'idris',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      final quiet = [
        for (final v in rows)
          if (v[7] == 'ya_idafa' &&
              v[3] == 1 &&
              RegExp(
                '^[أإءآ]',
              ).hasMatch(words['${v[0]}:${v[1]}:${(v[2] as int) + 1}'] ?? '') &&
              RegExp(r'ي[ٓ]?$').hasMatch('${v[4]}'))
            v,
      ];
      expect(quiet, isNotEmpty, reason: id);
      for (final v in quiet) {
        expect('${v[4]}', endsWith('يٓ'), reason: '$id ${v[0]}:${v[1]}');
      }
      expect(
        quiet.where((v) => v[0] == 5 && v[1] == 28).single[4],
        'يَدِيٓ',
        reason: id,
      );
    }
  });

  // A word the book's section names once and that comes again in the ayah
  // (هُدٗى ... وَهُدٗى، المائدة ٤٦): leaned again as the first; not where it is
  // leaned already (أَوۡلَىٰ لَكَ فَأَوۡلَىٰ، القيامة ٣٤) (the user, 2026-11-14).
  test('al-Ashab lean a word again where it comes again in the ayah', () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'abul_harith',
      'duri_kisai',
      'ishaq',
      'idris',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      List<String> at(int s, int a, int w) => [
        for (final v in rows)
          if (v[0] == s && v[1] == a && v[2] == w && '${v[6]}'.contains('مال'))
            '${v[6]}',
      ];
      expect(at(5, 46, 15), ['بإمالة الألف وقفًا'], reason: id);
      expect(at(5, 46, 23), ['بإمالة الألف وقفًا'], reason: id);
      expect(at(75, 34, 0), hasLength(1), reason: id);
      expect(at(75, 34, 2), hasLength(1), reason: id);
    }
  });

  // «ٱلۡأَوَّلِينَ» (المائدة ١٠٧) its ya quiet, not opened, for Khalaf
  // al-'Ashir, Hamza and Ya'qub; Hamza's sakt on its article over his own
  // word (the user, 2026-11-14).
  test('al-awwalin with its ya quiet, the sakt on its own word', () {
    List<List> at(String id) => [
      for (final v
          in ((jsonDecode(
                    File('assets/data/qiraat/$id.json').readAsStringSync(),
                  ) as Map)['variants']
                  as List)
              .cast<List>())
        if (v[0] == 5 && v[1] == 107 && v[2] == 13) v,
    ];
    for (final id in const [
      'ishaq',
      'idris',
      'khalaf_hamzah',
      'khallad',
      'ruways',
      'rawh',
    ]) {
      final farsh = at(id).where((v) => v[5] == 'f').single;
      // Its ya quiet: no fatha over it.
      expect('${farsh[4]}', endsWith('ينَ'), reason: id);
      expect('${farsh[4]}', isNot(contains('يَ')), reason: id);
    }
    for (final id in const ['khalaf_hamzah', 'khallad']) {
      final sakt = at(id).where((v) => '${v[4]}'.contains('ۜ')).single;
      expect('${sakt[4]}', startsWith('ٱلۡۜأَ'), reason: id);
      expect('${sakt[4]}', endsWith('ينَ'), reason: id);
      expect('${sakt[4]}', isNot(contains('يَ')), reason: id);
    }
  });

  // al-Kisa'i's «وَهۡوَ، فَهۡوَ» its ha quiet in all the places, as Qalun's
  // (الأنعام ١٧، ١٨ were left out) (the user, 2026-11-14).
  test('al-Kisai reads every wahwa and fahwa with the ha quiet', () {
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    final places = [
      for (final x in quran['ayahs'] as List)
        for (final (i, w) in (x[4] as String).split(' ').indexed)
          if (RegExp(r'^[وفل]ه[وي]$')
                  .hasMatch(w.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '')) &&
              // «لَهۡوٞ» the noun, not the pronoun.
              !w.contains('ۡ'))
            '${x[0]}:${x[1]}:$i',
    ];
    for (final id in const ['abul_harith', 'duri_kisai']) {
      final quiet = {
        for (final v
            in ((jsonDecode(
                      File('assets/data/qiraat/$id.json').readAsStringSync(),
                    ) as Map)['variants']
                    as List)
                .cast<List>())
          if ('${v[6]}'.contains('إسكان الهاء')) '${v[0]}:${v[1]}:${v[2]}',
      };
      expect(places.where((p) => !quiet.contains(p)), isEmpty, reason: id);
      expect(quiet, containsAll(['6:17:12', '6:18:0', '6:18:4']), reason: id);
    }
  });

  // al-Kisa'i's «أَرَيۡتُمۡ، أَرَيۡتَكُمۡ، أَفَرَيۡتَ» in every place, the second
  // hamza gone (the user, 2026-11-14).
  test("al-Kisai drops the second hamza of every ara'aytum", () {
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    final places = {
      for (final x in quran['ayahs'] as List)
        for (final (i, w) in (x[4] as String).split(' ').indexed)
          if (RegExp('^أَ(?:فَ)?رَءَيۡت').hasMatch(w))
            '${x[0]}:${x[1]}:$i': w.replaceFirst('رَءَ', 'رَ'),
    };
    expect(places, hasLength(34));
    for (final id in const ['abul_harith', 'duri_kisai']) {
      final farsh = {
        for (final v
            in ((jsonDecode(
                      File('assets/data/qiraat/$id.json').readAsStringSync(),
                    ) as Map)['variants']
                    as List)
                .cast<List>())
          if (v[5] == 'f') '${v[0]}:${v[1]}:${v[2]}': v,
      };
      for (final MapEntry(:key, :value) in places.entries) {
        expect(farsh[key]?[4], value, reason: '$id $key');
        expect(farsh[key]?[6], 'بحذف الهمزة الثانية', reason: '$id $key');
      }
    }
  });

  // «إِلَى ٱلۡهُدَى ٱئۡتِنَا»: before a quiescent leaned at the stop alone, the
  // plain row gone; «أَهۡدَىٰ مِنۡهُمۡ» leaned in both (the user, 2026-11-14).
  test('a leaned alif before a quiescent is leaned at the stop alone', () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'abul_harith',
      'duri_kisai',
      'ishaq',
      'idris',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      List<String> at(String k) => [
        for (final v in rows)
          if ('${v[0]}:${v[1]}:${v[2]}' == k && '${v[6]}'.contains('إمالة'))
            '${v[6]}',
      ];
      expect(at('6:71:27'), ['بإمالة الألف وقفًا'], reason: id);
      expect(at('28:44:7'), ['بإمالة الألف وقفًا'], reason: id);
      expect(at('6:157:8'), ['بإمالة الألف'], reason: id);
    }
  });

  // «رَءَا» before a quiescent: Hamza and Khalaf al-'Ashir lean its ra in
  // joining, al-Kisa'i not; at the stop all the ra and the hamza (the user,
  // 2026-11-14).
  test(
    "ra'a before a quiescent: its ra leaned in joining by Hamza and Khalaf",
    () {
      const places = [
        '6:77:1',
        '6:78:1',
        '16:85:1',
        '16:86:1',
        '18:53:0',
        '26:61:1',
        '33:22:1',
      ];
      for (final id in const [
        'khalaf_hamzah',
        'khallad',
        'ishaq',
        'idris',
        'abul_harith',
        'duri_kisai',
      ]) {
        final rows =
            ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                        as Map)['variants']
                    as List)
                .cast<List>();
        final wasl = {
          for (final v in rows)
            if (v[6] == 'بإمالة الراء فقط وصلًا')
              '${v[0]}:${v[1]}:${v[2]}': '${v[4]}',
        };
        if (id.contains('kisai') || id == 'abul_harith') {
          expect(wasl, isEmpty, reason: id);
        } else {
          expect(wasl.keys, places, reason: id);
          expect(wasl['6:78:1'], 'رَ۪ءَا', reason: id);
        }
        expect(
          rows.any(
            (v) =>
                '${v[0]}:${v[1]}:${v[2]}' == '6:78:1' &&
                '${v[6]}'.startsWith('بإمالة الراء والهمزة وقفًا'),
          ),
          isTrue,
          reason: id,
        );
      }
    },
  );

  // «وَٱلَّيۡسَعَ» (الأنعام ٨٦، ص ٤٨): its lam doubled, its ya quiet (the user,
  // 2026-11-14).
  test("al-laysa' with the lam doubled and the ya quiet", () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      for (final k in const ['6:86:1', '38:48:2']) {
        final v = rows
            .where((v) => '${v[0]}:${v[1]}:${v[2]}' == k && v[5] == 'f')
            .single;
        expect(v[4], 'وَٱلَّيۡسَعَ', reason: '$id $k');
        expect(v[6], 'بتشديد اللام وإسكان الياء', reason: '$id $k');
      }
    }
  });

  // The ha of silence in the usul, as Ya'qub's (the user, 2026-11-14).
  test('the ha of silence of al-Ashab told in the usul as Ya\'qub\'s', () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      final ha = {
        for (final v in rows)
          if (v[7] == 'ha_sakt') '${v[0]}:${v[1]}:${v[2]}': v,
      };
      final hamza = id == 'khalaf_hamzah' || id == 'khallad';
      expect(ha.keys, [
        '2:259:41',
        if (hamza) ...['69:28:3', '69:29:2', '101:10:3'],
      ], reason: id);
      for (final v in ha.values) {
        expect(v[5], 'u', reason: id);
        expect(v[6], 'بحذف هاء السكت وصلاً وإثباتها وقفًا', reason: id);
      }
      expect(
        rows.where(
          // «ٱقۡتَدِهۡ» (الأنعام ٩٠) a farsh (the user, 2027-01-01).
          (v) =>
              v[5] == 'f' &&
              '${v[0]}:${v[1]}:${v[2]}' != '6:90:5' &&
              '${v[6]}'.contains('الهاء وصلًا وإثباتها'),
        ),
        isEmpty,
        reason: id,
      );
    }
  });

  // «مُوسَىٰ ثَلَٰثِينَ، مُوسَىٰ لِمِيقَٰتِنَا»: no quiescent after the alif, leaned
  // joined too; «هُدٗى» and «ٱلۡأَعۡلَى / ٱلَّذِي» at the stop alone (the user,
  // 2026-11-14).
  test('an alif before a moving letter is leaned joined too', () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      List<String> at(String k) => [
        for (final v in rows)
          if ('${v[0]}:${v[1]}:${v[2]}' == k &&
              '${v[6]}'.startsWith('بإمالة الألف'))
            '${v[6]}',
      ];
      for (final k in ['7:142:1', '7:143:2', '2:260:12', '75:31:3']) {
        expect(at(k), ['بإمالة الألف'], reason: '$id $k');
      }
      for (final k in ['87:1:3', '6:71:27']) {
        expect(at(k), ['بإمالة الألف وقفًا'], reason: '$id $k');
      }
      expect(at('6:157:8'), ['بإمالة الألف'], reason: id);
    }
  });

  // «وَلَٰكِنِ ٱللَّهُ» (الأنفال ١٧): the dagger alif kept, the nun light and
  // broken (the user, 2026-11-14).
  test('wa-lakini allahu keeps its dagger alif', () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      for (final w in const [2, 9]) {
        final v = rows
            .where((v) => v[0] == 8 && v[1] == 17 && v[2] == w && v[5] == 'f')
            .single;
        expect(v[4], 'وَلَٰكِنِ ٱللَّهُ', reason: '$id $w');
        expect(v[6], 'بتخفيف النون وكسرها وضم الهاء', reason: '$id $w');
      }
    }
  });

  // Khalaf al-'Ashir's «حَـِۧيَ» (الأنفال ٤٢) as the verified readers'; «ٱلۡتَقَى
  // ٱلۡجَمۡعَانِ» (الأنفال ٤١) leaned at the stop (the user, 2026-11-14).
  test("Khalaf's hayiya and al-Ashab's iltaqa at the stop", () {
    List<List> rows(String id) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>();
    for (final id in const ['ishaq', 'idris']) {
      expect(
        rows(id)
            .where((v) => v[0] == 8 && v[1] == 42 && v[2] == 28 && v[5] == 'f')
            .single[4],
        'حَـِۧيَ',
        reason: id,
      );
    }
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      expect(
        rows(id).where(
          (v) =>
              v[0] == 8 &&
              v[1] == 41 &&
              v[2] == 26 &&
              v[6] == 'بإمالة الألف وقفًا',
        ),
        hasLength(1),
        reason: id,
      );
    }
  });

  // The verb «يَحۡيَىٰ» (الأنفال ٤٢، طه ٧٤) leaned; al-Kisa'i's «ضُعۡفٗا» with
  // nothing gone, and al-Rum's three with the damma (the user, 2026-11-14).
  test("yahya leaned and al-Kisai's du'fan", () {
    List<List> rows(String id) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>();
    for (final id in const ['khalaf_hamzah', 'ishaq', 'duri_kisai']) {
      for (final k in const ['8:42:26', '20:74:12']) {
        expect(
          rows(id).where(
            (v) => '${v[0]}:${v[1]}:${v[2]}' == k && v[6] == 'بإمالة الألف',
          ),
          hasLength(1),
          reason: '$id $k',
        );
      }
    }
    for (final id in const ['abul_harith', 'duri_kisai']) {
      final farsh = {
        for (final v in rows(id))
          if (v[5] == 'f') '${v[0]}:${v[1]}:${v[2]}': '${v[4]}|${v[6]}',
      };
      expect(
        farsh['8:66:7'],
        'ضُعۡفٗاۚ|بضم الضاد وإسكان العين وتنوين الفاء بالفتح',
        reason: id,
      );
      expect(farsh['30:54:4'], 'ضُعۡفٖ|بضم الضاد', reason: id);
      expect(farsh['30:54:16'], 'ضُعۡفٗا|بضم الضاد', reason: id);
    }
  });

  // «مَعِي عَدُوًّا» (التوبة ٨٣): no farsh, the ya of idafa bare; «وَجَآءَ» leaned
  // with its waw for Hamza and Khalaf al-'Ashir (the user, 2026-11-14).
  test("ma'iya 'aduwwan and wa-ja'a", () {
    List<List> rows(String id) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>();
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      final here = rows(id)
          .where((v) => v[0] == 9 && v[1] == 83 && v[2] >= 15)
          .where((v) => v[5] != 'u' || v[7] == 'ya_idafa');
      expect(here.map((v) => '${v[4]}|${v[7]}'), [
        'مَعِي|ya_idafa',
      ], reason: id);
      final kisai = id == 'abul_harith' || id == 'duri_kisai';
      for (final k in ['9:90:0', '12:16:0', '10:74:7']) {
        expect(
          rows(id).where(
            (v) => '${v[0]}:${v[1]}:${v[2]}' == k && v[6] == 'بإمالة الألف',
          ),
          hasLength(kisai ? 0 : 1),
          reason: '$id $k',
        );
      }
    }
  });

  // «تَتۡلُواْ» (يونس ٣٠) with Hafs's alif and its round sukun; a farsh word
  // ending in a madd letter before a hamza with the madd (يَهۡدِيٓ إِلَّآ) (the
  // user, 2026-11-14).
  test('tatlu with its alif, yahdi with the madd', () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      final farsh = {
        for (final v
            in ((jsonDecode(
                      File('assets/data/qiraat/$id.json').readAsStringSync(),
                    ) as Map)['variants']
                    as List)
                .cast<List>())
          if (v[5] == 'f') '${v[0]}:${v[1]}:${v[2]}': '${v[4]}|${v[6]}',
      };
      expect(farsh['10:30:1'], 'تَتۡلُواْ|بالتاء بدل الباء', reason: id);
      expect(farsh['10:35:21'], startsWith('يَهۡدِيٓ|'), reason: id);
      expect(farsh['33:31:7'], endsWith('هَآ|بالياء'), reason: id);
    }
  });

  // «سَحَّٰرٍ» told as read; Khalaf al-'Ashir's «مُوسَىٰ» (يونس ٧٥، ٧٧) leaned
  // (the user, 2026-11-14).
  test("sahhar's description and Khalaf's Musa", () {
    List<List> rows(String id) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>();
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      for (final k in const ['7:112:2', '10:79:4']) {
        expect(
          rows(id)
              .where((v) => '${v[0]}:${v[1]}:${v[2]}' == k && v[5] == 'f')
              .single[6],
          'بتشديد الحاء ونقل الألف بعد الحاء',
          reason: '$id $k',
        );
      }
      for (final k in const ['10:75:4', '10:77:1']) {
        expect(
          rows(id).where(
            (v) => '${v[0]}:${v[1]}:${v[2]}' == k && v[6] == 'بإمالة الألف',
          ),
          hasLength(1),
          reason: '$id $k',
        );
      }
    }
  });

  // «أَنِّي لَكُمۡ» (هود ٢٥); «نَرَىٰكَ ... نَرَىٰكَ ... نَرَىٰ» (هود ٢٧) leaned, not
  // «مَا» before each (the user, 2026-11-14).
  test("anni lakum and nara's imala on its own word", () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      expect(
        rows
            .where((v) => v[0] == 11 && v[1] == 25 && v[2] == 5 && v[5] == 'f')
            .single[4],
        'أَنِّي',
        reason: id,
      );
      expect(
        [
          for (final v in rows)
            if (v[0] == 11 && v[1] == 27 && v[6] == 'بإمالة الألف') v[2],
        ],
        [7, 12, 21],
        reason: id,
      );
    }
  });

  // al-Kisa'i's «غَيَٰبَتِ» (يوسف ١٠، ١٥): stopped on with the ha and leaned
  // (the user, 2026-11-14).
  test("al-Kisai's ghayabat at the stop", () {
    for (final id in const ['abul_harith', 'duri_kisai']) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      for (final k in const ['12:10:8', '12:15:7']) {
        expect(
          {
            for (final v in rows)
              if ('${v[0]}:${v[1]}:${v[2]}' == k) v[7],
          },
          {'rasm_stop', 'imala_ha'},
          reason: '$id $k',
        );
      }
    }
  });

  // «ٱلذِّيبُ» with a ya for al-Kisa'i and Khalaf al-'Ashir; «رَءَا» before a
  // moving letter its ra and hamza leaned (فَلَمَّا رَءَا قَمِيصَهُۥ) (the user,
  // 2026-11-14).
  test("al-dhib and ra'a qamisahu", () {
    List<List> rows(String id) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>();
    for (final id in const ['abul_harith', 'duri_kisai', 'ishaq', 'idris']) {
      for (final k in const ['12:13:9', '12:14:3', '12:17:10']) {
        expect(
          rows(id)
              .where((v) => '${v[0]}:${v[1]}:${v[2]}' == k && v[5] == 'h')
              .single[7],
          'ibdal_single',
          reason: '$id $k',
        );
      }
    }
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      for (final k in const ['12:28:1', '11:70:1', '27:40:15']) {
        expect(
          rows(id).where(
            (v) =>
                '${v[0]}:${v[1]}:${v[2]}' == k &&
                v[6] == 'بإمالة الراء والهمزة',
          ),
          hasLength(1),
          reason: '$id $k',
        );
      }
    }
  });

  // «يُوحَىٰٓ إِلَيۡهِمۡ» (يوسف ١٠٩، النحل ٤٣، الأنبياء ٧): told as read, its madd
  // and its imala (the user, 2026-11-14).
  test('yuha ilayhim told, its madd and its imala', () {
    for (final id in const [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'abul_harith',
      'duri_kisai',
    ]) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      for (final k in const ['12:109:6', '16:43:6', '21:7:5']) {
        final here = rows.where((v) => '${v[0]}:${v[1]}:${v[2]}' == k);
        final farsh = here.where((v) => v[5] == 'f').single;
        expect(farsh[4], endsWith('ىٰٓ'), reason: '$id $k');
        expect(
          farsh[6],
          'بضم الياء وإسكان الواو وفتح الحاء وألف مقصورة على الياء',
          reason: '$id $k',
        );
        expect(
          here.where((v) => v[6] == 'بإمالة الألف'),
          hasLength(1),
          reason: '$id $k',
        );
      }
    }
  });

  // النحل ٢٨، ٣٢، ٣٣، ٦٣ (the user, 2026-11-15): Hamza's and Khalaf
  // al-'Ashir's «يَتَوَفَّىٰهُمُ» with the ya, the dagger alif and leaned; theirs
  // and al-Kisa'i's «يَأۡتِيَهُمُ» with the ya, opened; al-Kisa'i's «فَهۡوَ» as
  // «وَهۡوَ».
  test('yatawaffahum, ya\'tiyahum and fahwa in al-Nahl', () {
    List<List> rows(String id) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>();
    List? at(String id, int a, int w) =>
        rows(id)
            .where((v) => v[0] == 16 && v[1] == a && v[2] == w && v[5] == 'f')
            .firstOrNull;
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    String hafsWord(int a, int w) =>
        ((quran['ayahs'] as List).firstWhere((x) => x[0] == 16 && x[1] == a)[4]
                as String)
            .split(' ')[w];
    for (final id in ['khalaf_hamzah', 'khallad', 'ishaq', 'idris']) {
      for (final a in [28, 32]) {
        final v = at(id, a, 1)!;
        final hafs = hafsWord(a, 1);
        expect(
          (v[4] as String).replaceAll('۪', ''),
          'ي${hafs.substring(1)}',
          reason: '$id $a',
        );
        expect(v[4], contains('۪'), reason: '$id $a');
        expect(v[6], 'بالياء بدل التاء مع الإمالة', reason: '$id $a');
      }
    }
    for (final id in [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'duri_kisai',
      'abul_harith',
    ]) {
      final v = at(id, 33, 4)!;
      expect(v[4], 'يَأۡتِيَهُمُ', reason: id);
      expect(v[6], 'بالياء', reason: id);
    }
    for (final id in [
      'duri_kisai',
      'abul_harith',
      'ibn_wardan',
      'ibn_jammaz',
    ]) {
      expect(at(id, 63, 11)![6], 'بإسكان الهاء', reason: id);
    }
  });

  // النحل ٧٨-٨٠ (the user, 2026-11-15).
  test('ummahatikum, taraw, biyutan and ash\'ariha in al-Nahl', () {
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    String hafs(int s, int a, int w) =>
        ((quran['ayahs'] as List).firstWhere((x) => x[0] == s && x[1] == a)[4]
                as String)
            .split(' ')[w];
    List<List> rows(String id) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>();
    List? at(String id, int s, int a, int w, String kind) =>
        rows(id)
            .where((v) => v[0] == s && v[1] == a && v[2] == w && v[5] == kind)
            .firstOrNull;
    for (final (s, a, w) in const [
      (16, 78, 4),
      (24, 61, 24),
      (39, 6, 17),
      (53, 32, 23),
    ]) {
      for (final id in ['duri_kisai', 'abul_harith']) {
        final v = at(id, s, a, w, 'f')!;
        expect(
          '${v[4]}',
          'إِ${hafs(s, a, w).substring(2)}',
          reason: '$id $s:$a',
        );
        expect(
          v[6],
          'بكسر الهمزة وفتح الميم المشددة وصلًا، وفي حالة الابتداء بها تقرأ كحفص '
          '«أُمَّهَٰتِكُمۡ» بضم الهمزة وفتح الميم',
          reason: id,
        );
      }
      for (final id in ['khalaf_hamzah', 'khallad']) {
        final v = at(id, s, a, w, 'f')!;
        expect('${v[4]}'.startsWith('إِ'), isTrue, reason: '$id $s:$a');
        expect('${v[4]}'.substring(2, 3), 'م', reason: '$id $s:$a');
        expect(
          '${v[4]}'.substring(3, 5).split('')..sort(),
          (['ِ', 'ّ'])..sort(),
          reason: '$id $s:$a',
        );
        expect(
          v[6],
          'بكسر الهمزة وكسر الميم المشددة وصلًا، وفي حالة الابتداء بها تقرأ كحفص '
          '«أُمَّهَٰتِكُمۡ» بضم الهمزة وفتح الميم',
          reason: id,
        );
      }
      for (final id in ['ishaq', 'idris']) {
        expect(at(id, s, a, w, 'f'), isNull, reason: '$id $s:$a');
      }
    }
    for (final id in [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'hisham',
      'ibn_dhakwan',
      'rawh',
      'ruways',
    ]) {
      final v = at(id, 16, 79, 1, 'f')!;
      expect(v[4], 'تَرَوۡاْ', reason: id);
      expect('${v[6]}', isNot(contains('همزة')), reason: id);
      expect('${v[6]}', equals('بالتاء'), reason: id);
    }
    for (final id in [
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
      'duri_kisai',
      'abul_harith',
      'shubah',
      'hisham',
    ]) {
      final v = at(id, 16, 80, 11, 'f')!;
      expect(v[4], 'بِيُوتٗا', reason: id);
      expect(v[6], 'بكسر الباء', reason: id);
    }
    expect(at('duri_kisai', 16, 80, 20, 'u')![6], 'بإمالة الألف');
    expect(at('abul_harith', 16, 80, 20, 'u'), isNull);
  });

  // الإسراء ٧، ٩، ٢٣ (the user, 2026-11-15).
  test('li-nasu\'a, yabshuru and yablughanni in al-Isra', () {
    List? at(String id, int a, int w) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>()
            .where((v) => v[0] == 17 && v[1] == a && v[2] == w && v[5] == 'f')
            .firstOrNull;
    for (final id in ['duri_kisai', 'abul_harith']) {
      expect(at(id, 7, 11)![4], 'لِنَسُوٓأَ', reason: id);
      expect(at(id, 7, 11)![6], 'بالنون وبهمزة مفتوحة بعد المد المتصل');
    }
    for (final id in [
      'duri_kisai',
      'abul_harith',
      'khalaf_hamzah',
      'khallad',
    ]) {
      expect(at(id, 9, 7)![4], 'وَيَبۡشُرُ', reason: id);
      expect(
        at(id, 9, 7)![6],
        'بفتح الياء وإسكان الباء وتخفيف الشين وضم الشين',
        reason: id,
      );
    }
    for (final id in [
      'duri_kisai',
      'abul_harith',
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
    ]) {
      expect(
        at(id, 23, 9)![6],
        'بإثبات الألف والمد المشبع وكسر النون مع التشديد',
        reason: id,
      );
    }
  });

  // الكهف ١٨-٢٥ (the user, 2026-11-15).
  test('ru\'uban, the second labithtum and mi\'ati in al-Kahf', () {
    List<List> at(String id, int a, int w) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>()
            .where((v) => v[0] == 18 && v[1] == a && v[2] == w)
            .toList();
    for (final id in ['duri_kisai', 'abul_harith', 'ibn_wardan', 'rawh']) {
      final v = at(id, 18, 21).singleWhere((v) => v[5] == 'f');
      expect(v[4], 'رُعُبٗا', reason: id);
      expect(v[6], 'بضم العين', reason: id);
    }
    for (final id in [
      'duri_kisai',
      'abul_harith',
      'khalaf_hamzah',
      'khallad',
      'hisham',
      'ibn_dhakwan',
      'ibn_wardan',
      'ibn_jammaz',
    ]) {
      final first = at(id, 19, 8).singleWhere((v) => v[7] == 'idgham_saghir');
      final second = at(id, 19, 19).singleWhere((v) => v[5] == 'u');
      expect(second[7], 'idgham_saghir', reason: id);
      expect(second[6], first[6], reason: id);
      expect('${second[4]}', allOf(contains('ثت'), contains('ّ')), reason: id);
    }
    for (final id in ['ishaq', 'idris', 'qalun']) {
      expect(
        at(id, 19, 19).where((v) => v.length > 7 && v[7] == 'idgham_saghir'),
        isEmpty,
        reason: id,
      );
    }
    for (final id in [
      'duri_kisai',
      'abul_harith',
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
    ]) {
      final v = at(id, 25, 4).singleWhere((v) => v[5] == 'f');
      expect(v[4], 'مِاْئَةِ', reason: id);
      expect(v[6], 'بكسر التاء دون التنوين', reason: id);
    }
  });

  // al-Kisa'i's «هُزُؤٗا» in the hamesh as Shu'ba's (the user, 2026-11-15).
  test('al-Kisa\'i\'s huzu\'an told as Shu\'ba\'s', () {
    Map<String, List> rows(String id) => {
      for (final v
          in ((jsonDecode(
                    File('assets/data/qiraat/$id.json').readAsStringSync(),
                  ) as Map)['variants']
                  as List)
              .cast<List>())
        if (v[5] == 'f' && '${v[4]}'.startsWith('هُزُؤ'))
          '${v[0]}:${v[1]}:${v[2]}': v,
    };
    final shubah = rows('shubah');
    for (final id in ['duri_kisai', 'abul_harith']) {
      final mine = rows(id);
      expect(mine, hasLength(11), reason: id);
      for (final MapEntry(:key, :value) in mine.entries) {
        expect(value[6], 'بالهمز', reason: '$id $key');
        if (shubah[key] case final s?) {
          expect(value[6], s[6], reason: '$id $key');
        }
      }
    }
  });

  // «كٓهيعٓصٓ ذِكۡرُ» (مريم ١-٢) merged by Abu 'Amr, Ibn 'Amir, Hamza,
  // al-Kisa'i and Khalaf al-'Ashir: both words in the idgham, «ذِّكۡرُ» with
  // the shadda on its dhal (the user, 2026-11-15).
  test('kaf-ha-ya-ayn-sad dhikru merged, the dhal doubled', () {
    List<List> idgham(String id, int a) =>
        ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                    as Map)['variants']
                as List)
            .cast<List>()
            .where(
              (v) =>
                  v[0] == 19 &&
                  v[1] == a &&
                  v[2] == 0 &&
                  v.length > 7 &&
                  v[7] == 'idgham_saghir',
            )
            .toList();
    for (final id in [
      'duri_abuamr',
      'susi',
      'hisham',
      'ibn_dhakwan',
      'khalaf_hamzah',
      'khallad',
      'duri_kisai',
      'abul_harith',
      'ishaq',
      'idris',
    ]) {
      expect(idgham(id, 1), hasLength(1), reason: id);
      final dhikr = idgham(id, 2).single;
      expect('${dhikr[4]}', allOf(startsWith('ذ'), contains('ّ')), reason: id);
      expect(dhikr[6], idgham(id, 1).single[6], reason: id);
    }
    for (final id in ['qalun', 'warsh', 'bazzi', 'qunbul', 'shubah', 'rawh']) {
      expect(idgham(id, 2), isEmpty, reason: id);
    }
  });

  // رؤوس الآي of طه and النجم leaned for Hamza, al-Kisa'i and Khalaf
  // al-'Ashir: at the stop alone before a quiescent or with the tanween
  // (the user, 2026-11-15).
  test('the ayah ends of Ta-Ha and al-Najm leaned', () {
    final quran =
        jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
    final ends = <String, String>{};
    for (final x in quran['ayahs'] as List) {
      if (x[0] != 20 && x[0] != 53) continue;
      final words = (x[4] as String).split(' ');
      ends['${x[0]}:${x[1]}:${words.length - 1}'] = words.last;
    }
    final leaning = {
      for (final MapEntry(:key, :value) in ends.entries)
        if (value.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '').endsWith('ى')) key,
    };
    expect(leaning.length, greaterThan(90));
    for (final id in ['duri_kisai', 'khalaf_hamzah', 'ishaq']) {
      final rows =
          ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                      as Map)['variants']
                  as List)
              .cast<List>();
      final leaned = {
        for (final r in rows)
          if (r[5] == 'u' && '${r[6]}'.contains('إمالة'))
            '${r[0]}:${r[1]}:${r[2]}': r,
      };
      expect(leaning.difference(leaned.keys.toSet()), isEmpty, reason: id);
      expect(leaned['20:2:4']![6], 'بإمالة الألف', reason: id);
      for (final stop in ['20:7:6', '20:10:17', '20:12:8']) {
        expect(leaned[stop]![6], 'بإمالة الألف وقفًا', reason: '$id $stop');
      }
      expect(
        '${leaned['20:12:8']![4]}',
        matches(RegExp('و[ً-ٰ]*۪')),
        reason: id,
      );
      expect(
        '${leaned['20:10:17']![4]}',
        matches(RegExp('د[ً-ٰ]*۪')),
        reason: id,
      );
    }
  });
}
