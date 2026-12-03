import 'dart:convert';
import 'dart:io';

import 'package:qiraat_mushaf/data/waqf_hamza.dart';
import 'package:qiraat_mushaf/data/ya_idafa_hamza.dart';

import 'repeated_istifham.dart';

/// Rows told as farsh that are not a reading of their own (the user,
/// 2026-12-01), in Warsh's and Qalun's files:
/// - a vowel the source left out read as a sukun (فنَجۡعَل «بإسكان الفاء»);
/// - a surah's last word, its tanween as Hafs's but written without the
///   iqlab of the basmala after it (تَوَّابًا «بإسكان الباء وتنوين الألف»);
/// - Warsh's usul set down as farsh: the lam of «فَطَالَ» (told in تغليظ
///   اللام already), «رَءَا» leaned at the stop, and the two ways of the ra
///   of «حَيۡرَانَ». «يسٓ وَٱلۡقُرۡءَانِ» stays one farsh (the user's).
/// Run again, it changes nothing.
void main() {
  final quran =
      jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
  // Al-Ashab's built by tool/build_ashab_usul.dart, which moves their ya.
  const ashab = {
    'khalaf_hamzah',
    'khallad',
    'abul_harith',
    'duri_kisai',
    'idris',
    'ishaq',
  };
  for (final f in Directory(
    'assets/data/qiraat',
  ).listSync().whereType<File>()) {
    final id = f.uri.pathSegments.last.replaceAll('.json', '');
    if (!f.path.endsWith('.json') || ashab.contains(id)) continue;
    final file = f;
    final data = jsonDecode(file.readAsStringSync()) as Map;
    final counts = {
      if (const {'warsh', 'qalun', 'ibn_wardan', 'ibn_jammaz'}.contains(id))
        ...correctFalseFarsh(quran, data['variants'] as List),
      ...moveYaIdafa(quran, data['variants'] as List),
      if (id == 'hisham') ...hishamRasmWaw(quran, data['variants'] as List),
      ...huzuwanFarsh(quran, data['variants'] as List, id),
      ...jazaaKaffara(data['variants'] as List, id),
      ...nuwallihiQasr(data['variants'] as List, id),
      ...abuJafarNuwallih(data['variants'] as List, id),
      ...inniOpenOnly(data['variants'] as List),
      ...kufuwanFarsh(data['variants'] as List, id),
      ...istifhamWays(quran, data['variants'] as List),
      if (const {'duri_abuamr', 'susi'}.contains(id)) ...{
        ...quietYaBeforeDamma(quran, data['variants'] as List),
        ...abuAmrBadia(data['variants'] as List),
        ...idghamIntoDropped(data['variants'] as List),
        ...abuAmrYusuf(
          data['variants'] as List,
          (jsonDecode(File('assets/data/qiraat/qalun.json').readAsStringSync())
                  as Map)['variants']
              as List,
          id,
        ),
        ...abuAmrKaayyin(
          data['variants'] as List,
          (jsonDecode(File('assets/data/qiraat/rawh.json').readAsStringSync())
                  as Map)['variants']
              as List,
        ),
        ...abuAmrBihiSihr(
          data['variants'] as List,
          (jsonDecode(
                File('assets/data/qiraat/ibn_wardan.json').readAsStringSync(),
              ) as Map)['variants']
              as List,
        ),
      },
    };
    file.writeAsStringSync(jsonEncode(data));
    stdout.writeln('$id: $counts');
  }
}

final _marks = RegExp('[ً-ٰٟۖ-ۭ]');

String _bare(String s) => s
    .replaceAll(_marks, '')
    .replaceAll(RegExp('[ٱأإآ]'), 'ا')
    .replaceAll('ـ', '');

/// The kind of a word's last tanween: «u» damma, «i» kasra, «a» fatha.
String? _tanween(String s) {
  if (RegExp('[ٌٞ]|ُۢ').hasMatch(s)) return 'u';
  if (RegExp('[ٍٖ]|ِۭ').hasMatch(s)) return 'i';
  if (RegExp('[ًٗ]|َۢ').hasMatch(s)) return 'a';
  return null;
}

Map<String, int> correctFalseFarsh(Map quran, List variants) {
  final words = {
    for (final a in quran['ayahs'] as List)
      '${a[0]}:${a[1]}': (a[4] as String).split(' '),
  };
  final last = {
    for (final s in quran['surahs'] as List) s['n'] as int: s['ayahs'] as int,
  };
  const letter = {'الواو': 'و', 'الفاء': 'ف', 'الهاء': 'ه'};
  final rows = variants.cast<List>();
  bool taghliz(List v) => rows.any(
    (r) =>
        r[0] == v[0] &&
        r[1] == v[1] &&
        r[2] == v[2] &&
        r[5] == 'u' &&
        r.length > 7 &&
        r[7] == 'taghliz',
  );
  final counts = <String, int>{};
  void count(String k) => counts[k] = (counts[k] ?? 0) + 1;
  variants.removeWhere((raw) {
    final v = raw as List;
    if (v[5] != 'f') return false;
    final text = '${v[4]}', how = '${v[6]}';
    final ws = words['${v[0]}:${v[1]}'];
    if (ws == null || (v[2] as int) + (v[3] as int) > ws.length) return false;
    final hafs = ws
        .sublist(v[2] as int, (v[2] as int) + (v[3] as int))
        .join(' ');
    final same = text.isNotEmpty && _bare(text) == _bare(hafs);
    final quiet = RegExp(r'^بإسكان (الواو|الفاء|الهاء)$').firstMatch(how);
    if (same && quiet != null) {
      final l = letter[quiet[1]]!;
      for (var i = 0; i < text.length; i++) {
        if (text[i] == l &&
            (i + 1 == text.length || !_marks.hasMatch(text[i + 1]))) {
          count('vowel left out');
          return true;
        }
      }
    }
    if (same &&
        v[1] == last[v[0]] &&
        how.contains('تنوين') &&
        _tanween(text) != null &&
        _tanween(text) == _tanween(hafs)) {
      count("a surah's last tanween");
      return true;
    }
    if (text.isEmpty &&
        how.startsWith('وله التفخيم والترقيق للام') &&
        taghliz(v)) {
      count('lam in its usul');
      return true;
    }
    // «ٱهۡتَدَىٰ» (طه ١٣٥): its leaning told in the usul, no farsh.
    if (v[0] == 20 && v[1] == 135 && how == 'بإسكان الياء وحذف الألف') {
      count('اهتدى');
      return true;
    }
    return false;
  });
  // «أُذُنُ خَيۡرٖ» (التوبة ٦١), the second: Nafi''s sukun as the first, not
  // the book's «معاً» (the user, 2026-12-01).
  if (rows.any((v) => v[0] == 9 && v[1] == 61 && v[2] == 6 && v[5] == 'f') &&
      !rows.any((v) => v[0] == 9 && v[1] == 61 && v[2] == 8 && v[5] == 'f')) {
    final at = rows.indexWhere(
      (v) => v[0] == 9 && v[1] == 61 && v[2] == 6 && v[5] == 'f',
    );
    variants.insert(at + 1, [
      9,
      61,
      8,
      1,
      words['9:61']![8].replaceFirst('ذُ', 'ذۡ'),
      'f',
      'بإسكان الذال',
      '',
    ]);
    count('أذن the second');
  }
  for (final v in rows) {
    if (v[5] != 'f' || '${v[4]}'.isNotEmpty) continue;
    if (v[6] == 'بتقليل الراء والهمزة وقفًا') {
      v
        ..[5] = 'u'
        ..[7] = 'taqlil_stop';
      count('taqlil at the stop');
    }
  }
  // Ya' al-idafa told in its chapter alone, never in the farsh (the user,
  // 2026-12-01): the farsh keeps what else the word reads otherwise (إِنِّيَ
  // «بكسر الهمزة»), or goes when nothing is left (أَنصَارِيَ، أَرَىٰنِيَ).
  const idafa = <String, (String?, String, bool)>{
    // key: (what the farsh keeps, the ya's wording, with its taqlil)
    '3:49:10': ('بكسر الهمزة', 'بفتح الياء', false),
    '3:52:7': (null, 'بفتح الياء', false),
    '61:14:13': (null, 'بفتح الياء', false),
    '6:162:4': (null, 'بإسكان الياء', true),
    '12:13:2': ('بضم الياء وكسر الزاي', 'بفتح الياء', false),
    '12:36:7': (null, 'بفتح الياء', true),
    '12:36:13': (null, 'بفتح الياء', true),
    '39:64:3': ('بتخفيف النون', 'بفتح الياء', false),
  };
  for (final MapEntry(:key, value: (keep, ya, taqlil)) in idafa.entries) {
    final at = rows.where((v) => '${v[0]}:${v[1]}:${v[2]}' == key).toList();
    final farsh = at
        .where((v) => v[5] == 'f' && RegExp('ياء').hasMatch('${v[6]}'))
        .firstOrNull;
    if (farsh == null || at.any((v) => v.length > 7 && v[7] == 'ya_idafa')) {
      continue;
    }
    final text = '${farsh[4]}';
    final i = variants.indexOf(farsh);
    final usul = [
      [farsh[0], farsh[1], farsh[2], 1, text, 'u', ya, 'ya_idafa'],
      if (taqlil && text.contains('۪'))
        [farsh[0], farsh[1], farsh[2], 1, text, 'u', 'بالتقليل'],
    ];
    if (keep == null) {
      variants.removeAt(i);
      variants.insertAll(i, usul);
    } else {
      farsh[6] = keep;
      variants.insertAll(i + 1, usul);
    }
    count('ya al-idafa in its usul');
  }
  // «حَيۡرَانَ» (الأنعام ٧١): its two ways in ترقيق الراء, not a farsh.
  final hayran = rows
      .where((v) => v[0] == 6 && v[1] == 71 && v[2] == 22)
      .toList();
  final farsh = hayran.where((v) => v[5] == 'f' && '${v[4]}'.isEmpty);
  final tarqiq = hayran.where((v) => v.length > 7 && v[7] == 'tarqiq');
  if (farsh.isNotEmpty && tarqiq.isNotEmpty) {
    final t = tarqiq.first;
    t[6] = 'بوجهين: ترقيق الراء وتفخيمها';
    if (t.length < 9) t.add(<String, Object>{});
    (t[8] as Map)['ways'] = ['ترقيق الراء', 'تفخيم الراء'];
    variants.remove(farsh.first);
    count('حيران in its usul');
  }
  return counts;
}

/// Words whose last ya is their own, not the speaker's (نُودِيَ، أَمَانِيُّ).
const _ownYa = {'نودي', 'اماني', 'الاماني'};

/// Ya' al-idafa told in its chapter alone in every riwaya, never in the farsh
/// (the user, 2026-12-01): a farsh of the speaker's ya alone
/// (بَيۡتِي «بإسكان الياء») becomes the usul's row, or goes where the usul
/// tells it already; a farsh of the ya and more keeps the rest («أَنِّيَ»
/// «بفتح الهمزة»). Run again, it changes nothing.
Map<String, int> moveYaIdafa(Map quran, List variants) {
  final words = {
    for (final a in quran['ayahs'] as List)
      '${a[0]}:${a[1]}': (a[4] as String).split(' '),
  };
  final rows = variants.cast<List>();
  final counts = <String, int>{};
  void count(String k) => counts[k] = (counts[k] ?? 0) + 1;
  bool told(List v) => rows.any(
    (r) =>
        r[0] == v[0] &&
        r[1] == v[1] &&
        r[2] == v[2] &&
        r.length > 7 &&
        r[7] == 'ya_idafa',
  );
  const alone = {
    'بفتح الياء': 'بفتح الياء',
    'بإسكان الياء': 'بإسكان الياء',
    'إسكان الياء': 'بإسكان الياء',
    'بفتح ياء الإضافة': 'بفتح الياء',
    'بإسكان ياء الإضافة': 'بإسكان الياء',
    'باسكان ياء الإضافة': 'بإسكان الياء',
  };
  // The ya and more: what the farsh keeps.
  const mixed = {
    'بفتح الهمزة وفتح الياء': 'بفتح الهمزة',
    'بكسر همزة (أنى) وفتح ياء الإضافة': 'بكسر الهمزة',
    'بتخفيف النون وفتح الياء': 'بتخفيف النون',
    'بإسكان الياء مع المد المشبع': '',
    'بفتح الياء وفتح الراء والألف': '',
    'بالتقليل وفتح الياء': '',
  };
  for (var i = 0; i < variants.length; i++) {
    final v = variants[i] as List;
    if (v[5] != 'f' || v[3] != 1) continue;
    final ws = words['${v[0]}:${v[1]}'];
    if (ws == null || (v[2] as int) >= ws.length) continue;
    final hafs = _bare(ws[v[2] as int]).replaceAll('ى', 'ي');
    if (!hafs.endsWith('ي') || _ownYa.contains(hafs)) continue;
    final how = '${v[6]}';
    final ya =
        alone[how] ??
        (mixed.containsKey(how)
            ? (how.contains('إسكان') ? 'بإسكان الياء' : 'بفتح الياء')
            : null);
    if (ya == null) continue;
    final keep = mixed[how];
    final text = '${v[4]}';
    final usul = [
      if (!told(v)) [v[0], v[1], v[2], 1, text, 'u', ya, 'ya_idafa'],
      if (how.startsWith('بالتقليل') && text.contains('۪'))
        [v[0], v[1], v[2], 1, text, 'u', 'بالتقليل'],
    ];
    if (keep == null || keep.isEmpty) {
      variants.removeAt(i);
      variants.insertAll(i, usul);
      i += usul.length - 1;
    } else {
      v[6] = keep;
      variants.insertAll(i + 1, usul);
      i += usul.length;
    }
    count('ya al-idafa');
  }
  return counts;
}

/// The ten of the speaker's ya before a hamza with a damma (وَإِنِّيٓ أُعِيذُهَا),
/// opened by Nafi' alone: Abu 'Amr's quiet ya told in ياءات الإضافة, its
/// bayts «وَعَشْرٌ يَلِيهَا الْهَمْزُ بِالضَّمِّ مُشْكَلَا فَعَنْ نَافِعٍ فَافْتَحْ»
/// beside it (the user, 2026-12-02).

Map<String, int> quietYaBeforeDamma(Map quran, List variants) {
  final words = {
    for (final a in quran['ayahs'] as List)
      '${a[0]}:${a[1]}': (a[4] as String).split(' '),
  };
  final rows = variants.cast<List>();
  var n = 0;
  for (final key in yaBeforeRaisedHamza) {
    final [s, a, w] = key.split(':').map(int.parse).toList();
    // «إِنِّيٓ أُمِرۡتُ» (الأنعام ١٤): its stilling not told (the user,
    // 2026-12-02).
    if (key == '6:14:13') continue;
    if (rows.any(
      (v) =>
          v[0] == s &&
          v[1] == a &&
          v[2] == w &&
          v.length > 7 &&
          v[7] == 'ya_idafa',
    )) {
      continue;
    }
    final at = rows.indexWhere(
      (v) =>
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
          s * 1000000 + a * 1000 + w,
    );
    variants.insert(at < 0 ? variants.length : at, [
      s,
      a,
      w,
      1,
      words['$s:$a']![w],
      'u',
      'بإسكان الياء',
      'ya_idafa',
      {'source': 'abuamr_book'},
    ]);
    n++;
  }
  return n == 0 ? {} : {'quiet ya before a damma': n};
}

/// Abu 'Amr's «بِهِ ءَآلسِّحۡرُ» (يونس ٨١) as Abu Ja'far's: the ha's silah in
/// هاء الكناية, and the question's two faces in الهمزتان من كلمة (مد الفرق),
/// not «بزيادة الهمزة» (the user, 2026-12-02).
Map<String, int> abuAmrBihiSihr(List variants, List abuJafar) {
  final rows = variants.cast<List>();
  final theirs = abuJafar.cast<List>().where(
    (v) =>
        v[0] == 10 &&
        v[1] == 81 &&
        (v[2] == 6 && v[7] == 'ha_kinaya' || v[2] == 7 && v[7] == 'hamza_wasl'),
  );
  if (theirs.length != 2) return {};
  final ours = rows
      .where((v) => v[0] == 10 && v[1] == 81 && v[2] == 7)
      .toList();
  if (ours.any((v) => v.length > 7 && v[7] == 'hamza_wasl')) return {};
  final at = variants.indexOf(ours.firstWhere((v) => v[5] == 'h'));
  variants
    ..removeWhere(
      (v) =>
          (v as List)[0] == 10 &&
          v[1] == 81 &&
          v[2] == 7 &&
          '${v[6]}'.startsWith('بزيادة الهمزة'),
    )
    ..insertAll(at, [
      for (final v in theirs)
        [
          ...v.take(8),
          {
            'source': 'abuamr_book',
            'farshFrom': 'ibn_wardan',
            ...?(v.length > 8 ? v[8] as Map : null),
          },
        ],
    ]);
  return {'بِهِ ءَآلسِّحۡرُ': 1};
}

/// Abu 'Amr's «بَادِئَ ٱلرَّأۡيِ» (هود ٢٧): a farsh «بإبدال الياء همزة», not the
/// usul's زيادة الهمز (the user, 2026-12-02).
Map<String, int> abuAmrBadia(List variants) {
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] == 11 &&
        v[1] == 27 &&
        v[2] == 18 &&
        v[5] == 'h' &&
        v[6] == 'بالهمز') {
      v[5] = 'f';
      v[6] = 'بإبدال الياء همزة';
      n++;
    }
  }
  return n == 0 ? {} : {'بادئ': n};
}

/// An idgham into a word whose first of two hamzas the reader drops
/// (قَد جَّا أَمۡرُ، هود ٧٦، for Abu 'Amr): the second word as he reads it,
/// not the idgham's source's «جَّآءَ» with its hamza (the user, 2026-12-02).
Map<String, int> idghamIntoDropped(List variants) {
  final rows = variants.cast<List>();
  var n = 0;
  for (final v in rows) {
    if (!'${v.length > 7 ? v[7] : ''}'.startsWith('idgham') ||
        v[3] != 2 ||
        '${v[4]}'.isEmpty) {
      continue;
    }
    final dropped = rows
        .where(
          (o) =>
              o[0] == v[0] &&
              o[1] == v[1] &&
              o[2] == (v[2] as int) + 1 &&
              o.length > 7 &&
              '${o[7]}'.startsWith('tasheel_pair_first') &&
              '${o[4]}'.isNotEmpty,
        )
        .firstOrNull;
    if (dropped == null) continue;
    final [first, second] = '${v[4]}'.split(' ');
    final own = '${dropped[4]}';
    // Its first letter doubled by the idgham, the rest the reader's.
    final doubled = RegExp(r'^(.)([ًٌٍَُِّْ]*)').firstMatch(second)!;
    final text =
        '$first ${own[0]}${doubled[2]}${own.substring(1).replaceFirst(RegExp(r'^[ًٌٍَُِْ]+'), '')}';
    if (text == v[4]) continue;
    v[4] = text;
    n++;
  }
  return n == 0 ? {} : {'idgham into a dropped hamza': n};
}

/// Abu 'Amr in هود and يوسف (the user, 2026-12-02): «أَصَلَوَٰتُكَ» as Qalun's
/// plural; «غَيَٰبَهۡ» stopped on by the rasm with its ha; «حَٰشَٰ» with the
/// alif after the shin's fatha; al-Duri's three ways of «يَٰبُشۡرَٰيَ» and
/// al-Susi's ikhtilas of «نَحۡنُ نَقُصُّ» told beside them.
Map<String, int> abuAmrYusuf(List variants, List qalun, String id) {
  final rows = variants.cast<List>();
  var n = 0;
  List? at(int s, int a, int w, bool Function(List) test) => rows
      .where((v) => v[0] == s && v[1] == a && v[2] == w && test(v))
      .firstOrNull;
  void insert(List row) {
    final key =
        (row[0] as int) * 1000000 + (row[1] as int) * 1000 + (row[2] as int);
    final i = rows.indexWhere(
      (v) =>
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) > key,
    );
    variants.insert(i < 0 ? variants.length : i, row);
    n++;
  }

  if (at(11, 87, 2, (v) => v[5] == 'f') == null) {
    final q = qalun.cast<List>().firstWhere(
      (v) => v[0] == 11 && v[1] == 87 && v[2] == 2 && v[5] == 'f',
    );
    insert([
      ...q.take(7),
      '',
      {'source': 'abuamr_book', 'farshFrom': 'qalun'},
    ]);
  }
  if (at(12, 10, 8, (v) => v.length > 7 && v[7] == 'rasm_stop') == null) {
    insert([
      12,
      10,
      8,
      1,
      '',
      'u',
      'بالوقف بالهاء على تاء التأنيث المرسومة تاء مفتوحة',
      'rasm_stop',
      {'source': 'abuamr_book', 'stopOnly': true, 'stopText': 'غَيَٰبَهۡ'},
    ]);
  }
  for (final a in const [31, 51]) {
    final w = a == 31 ? 22 : 9;
    final v = at(12, a, w, (v) => v[5] == 'f' && '${v[4]}'.startsWith('حَٰ'));
    if (v != null && v[4] != 'حَٰشَٰ') {
      v[4] = 'حَٰشَٰ';
      v[6] = 'بإثبات الألف بعد الشين';
      n++;
    }
  }
  if (id == 'duri_abuamr') {
    final v = at(12, 19, 7, (v) => v[5] == 'u' && v[6] == 'بالتقليل');
    if (v != null) {
      if (v.length < 9) v.addAll([if (v.length < 8) '', <String, Object>{}]);
      final meta = v[8] as Map;
      const note = 'له فيها ثلاثة أوجه: الفتح والإمالة والتقليل';
      if (meta['bandNote'] != note) {
        meta['bandNote'] = note;
        n++;
      }
    }
  }
  if (id == 'susi') {
    final v = at(
      12,
      3,
      0,
      (v) => v[3] == 2 && v.length > 7 && v[7] == 'idgham_kabir',
    );
    if (v != null) {
      final meta = v[8] as Map;
      const note = 'وله فيها الإختلاس';
      if (meta['bandNote'] != note) {
        meta['bandNote'] = note;
        n++;
      }
    }
  }
  // «إِنَّهُۥ» after «يَشَآءُ» and «ٱلۡفَحۡشَآءَ»: the ha with its damma and
  // silah, as Hafs's, not stilled; al-Susi's big idgham into «هُوَ» of يوسف
  // ١٠٠ beside it (the user, 2026-12-02).
  for (final (s, a, w) in const [
    (12, 24, 15),
    (12, 100, 42),
    (42, 27, 13),
    (42, 51, 19),
  ]) {
    final v = at(s, a, w, (v) => v.length > 7 && v[7] == 'tasheel_pair');
    final t = '${v?[4]}';
    if (v != null && t.endsWith('هۡ')) {
      v[4] = '${t.substring(0, t.length - 1)}ُۥ';
      n++;
    }
  }
  if (id == 'susi' &&
      at(12, 100, 42, (v) => v.length > 7 && v[7] == 'idgham_kabir') == null) {
    insert([
      12,
      100,
      42,
      2,
      '',
      'u',
      'بالإدغام الكبير وصلاً',
      'idgham_kabir',
      {'source': 'abuamr_book', 'context': 'إِنَّهُۥ هُوَ'},
    ]);
  }
  // «يُوحَىٰٓ إِلَيۡهِمۡ» with no imala for Abu 'Amr: the row of al-Ashab's
  // imala left out (the user, 2026-12-02).
  final before = variants.length;
  variants.removeWhere(
    (v) =>
        v is List &&
        v[6] == 'بإمالة الألف' &&
        const {
          '12:109:6',
          '16:43:6',
          '21:7:5',
        }.contains('${v[0]}:${v[1]}:${v[2]}'),
  );
  n += before - variants.length;
  return n == 0 ? {} : {'هود ويوسف': n};
}

/// «وَكَأَيِّن» stopped on its ya by the rasm, as Ya'qub's, for Abu 'Amr
/// (the user, 2026-12-02): the stop by need or by test.
Map<String, int> abuAmrKaayyin(List variants, List rawh) {
  final rows = variants.cast<List>();
  var n = 0;
  for (final y in rawh.cast<List>()) {
    if (y.length < 9 || y[7] != 'rasm_stop') continue;
    final stopText = '${(y[8] as Map)['stopText']}';
    if (!stopText.replaceAll(RegExp('[ً-ٰ]'), '').contains('كأي')) continue;
    final had = rows.where(
      (v) =>
          v[0] == y[0] &&
          v[1] == y[1] &&
          v[2] == y[2] &&
          v.length > 7 &&
          v[7] == 'rasm_stop',
    );
    final row = [
      ...y.take(8),
      {
        'source': 'abuamr_book',
        'farshFrom': 'rawh',
        'stopOnly': true,
        'stopText': stopText,
      },
    ];
    if (had.isNotEmpty) {
      final v = had.first;
      if (jsonEncode(v) == jsonEncode(row)) continue;
      v
        ..clear()
        ..addAll(row);
      n++;
      continue;
    }
    final key = (y[0] as int) * 1000000 + (y[1] as int) * 1000 + (y[2] as int);
    final i = rows.indexWhere(
      (v) =>
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) > key,
    );
    variants.insert(i < 0 ? variants.length : i, row);
    n++;
  }
  return n == 0 ? {} : {'وكأين': n};
}

/// Hisham's final hamza on a waw after an alif (أَبۡنَٰٓؤُاْ، جَزَٰٓؤُاْ): the
/// five of the qiyas and the seven of the rasm, as Hamza's, the rawm's madd
/// by his own joined madd (the user, 2026-12-02).
Map<String, int> hishamRasmWaw(Map quran, List variants) {
  final words = {
    for (final a in (quran['ayahs'] as List).cast<List>())
      for (final (i, w) in '${a[4]}'.split(' ').indexed)
        '${a[0]}:${a[1]}:$i': w.replaceAll(RegExp('[ۖ-ۜ]'), ''),
  };
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v.length < 9 || v[7] != 'hisham_waqf') continue;
    final word = words['${v[0]}:${v[1]}:${v[2]}'] ?? '';
    // And «بَلَٰٓؤٞاْ» (الدخان ٣٣), its tanween.
    if (!RegExp('[اٰ]ٓ?ؤ[ُٞ]اْ\$').hasMatch(word)) continue;
    final meta = v[8] as Map;
    final had = ((meta['ways'] as List?) ?? const []).cast<String>();
    if (!had.contains('إبدالها ألفًا مع القصر')) continue;
    const ways = [...qiyasFive, ...rasmSevenWaw];
    final how = 'وقفًا: ${waqfWaysText(ways)}';
    if (v[6] == how && jsonEncode(had) == jsonEncode(ways)) continue;
    v[6] = how;
    meta['ways'] = ways;
    n++;
  }
  return n == 0 ? {} : {'الهمز على واو بعد ألف': n};
}

/// «هُزُوٗا»'s hamza a farsh of every reader, out of the ibdal and the added
/// hamza: «بالهمز», and for Hamza and Khalaf «بإسكان الزاي وبالهمز»; Hamza's
/// stop on it kept in its chapter (the user, 2026-12-02).
Map<String, int> huzuwanFarsh(Map quran, List variants, String id) {
  final at = <String>{
    for (final a in (quran['ayahs'] as List).cast<List>())
      for (final (i, w) in '${a[4]}'.split(' ').indexed)
        if (w.replaceAll(_marks, '').contains('هزوا')) '${a[0]}:${a[1]}:$i',
  };
  const hamza = {'khalaf_hamzah', 'khallad', 'idris', 'ishaq'};
  final how = hamza.contains(id) ? 'بإسكان الزاي وبالهمز' : 'بالهمز';
  var n = 0;
  final rows = variants.cast<List>();
  for (final v in rows) {
    if (!at.contains('${v[0]}:${v[1]}:${v[2]}')) continue;
    final rule = v.length > 7 ? '${v[7]}' : '';
    // Its reading: the hamza in its text.
    if (!'${v[4]}'.contains('ؤ') ||
        (rule.isNotEmpty && rule != 'hamza_zaida')) {
      continue;
    }
    if (v[5] == 'f' && v[6] == how && rule.isEmpty) continue;
    v[5] = 'f';
    v[6] = how;
    if (v.length > 7) v[7] = '';
    n++;
  }
  return n == 0 ? {} : {'هزوا': n};
}

/// «فَجَزَآءُ مِثۡلِ» and «كَفَّٰرَةُ طَعَامِ» (المائدة ٩٥) told as one farsh
/// of their two words, as Ibn 'Amir's, for every reader of each (the user,
/// 2026-12-02).
Map<String, int> jazaaKaffara(List variants, String id) {
  const jazaa = (
    12,
    'فَجَزَآءُ مِثۡلِ',
    'بلا تنوين في الأولى وكسر اللام في الثانية',
  );
  const kaffara = (
    27,
    'كَفَّٰرَةُ طَعَامِ',
    'بلا تنوين في الأولى وكسر الميم في الثانية',
  );
  final rows = variants.cast<List>();
  var n = 0;
  for (final (w, text, how) in [jazaa, kaffara]) {
    final mine = [
      for (final v in rows)
        if (v[0] == 5 &&
            v[1] == 95 &&
            (v[2] == w || v[2] == w + 1) &&
            v[5] == 'f')
          v,
    ];
    if (mine.isEmpty) continue;
    // Read with the tanween (Hafs's), not this reading: left alone.
    if (!mine.any((v) => '${v[4]}'.contains(w == 12 ? 'ءُ' : 'رَةُ'))) {
      continue;
    }
    final first = mine.first;
    final meta = first.length > 8 ? first[8] : null;
    final row = [5, 95, w, 2, text, 'f', how, '', ?meta];
    if (mine.length == 1 && jsonEncode(first) == jsonEncode(row)) continue;
    final at = rows.indexOf(first);
    variants.removeWhere(mine.contains);
    variants.insert(at, row);
    n++;
  }
  return n == 0 ? {} : {'المائدة ٩٥': n};
}

/// «نُوَلِّهِۦ ... وَنُصۡلِهِۦ» (النساء ١١٥): Qalun's and Ya'qub's kasra of
/// the ha without its silah, a farsh beside Hafs's silah and Abu Ja'far's
/// sukun (the user, 2026-12-02).
Map<String, int> nuwallihiQasr(List variants, String id) {
  if (!const {'qalun', 'rawh', 'ruways'}.contains(id)) return {};
  const how = 'بكسر الهاء من غير صلة';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 4 || v[1] != 115 || (v[2] != 13 && v[2] != 16)) continue;
    final rule = v.length > 7 ? '${v[7]}' : '';
    if (rule.isNotEmpty && rule != 'ha_silah') continue;
    final text = v[2] == 13 ? 'نُوَلِّهِ' : 'وَنُصۡلِهِ';
    if (v[5] == 'f' && v[6] == how && rule.isEmpty && v[4] == text) continue;
    v[4] = text;
    v[5] = 'f';
    v[6] = how;
    if (v.length > 7) v[7] = '';
    n++;
  }
  return n == 0 ? {} : {'نوله ونصله': n};
}

/// Abu Ja'far's «ٱلۡمُومِنِينَ نُوَلِّهۡ» (النساء ١١٥) told apart: the
/// ibdal of the first under its chapter, the ha's sukun of the second a
/// farsh as «وَنُصۡلِهۡ» after it (the user, 2026-12-02).
Map<String, int> abuJafarNuwallih(List variants, String id) {
  if (!const {'ibn_wardan', 'ibn_jammaz'}.contains(id)) return {};
  final rows = variants.cast<List>();
  final i = rows.indexWhere(
    (v) => v[0] == 4 && v[1] == 115 && v[2] == 12 && v[3] == 2,
  );
  if (i < 0) return {};
  variants
    ..removeAt(i)
    ..insertAll(i, [
      [
        4,
        115,
        12,
        1,
        'ٱلۡمُومِنِينَ',
        'h',
        'بإبدال الهمزة واوًا',
        'ibdal_single',
        {'source': 'ashab_silah_pdf'},
      ],
      [4, 115, 13, 1, 'نُوَلِّهۡ', 'f', 'بإسكان الهاء', ''],
    ]);
  return {'نوله': 1};
}

/// «إِنِّيٓ أُمِرۡتُ» and «إِنِّيٓ أَخَافُ» (الأنعام ١٤، ١٥): only those who
/// open the ya told, those who still it as Hafs not (the user, 2026-12-02).
Map<String, int> inniOpenOnly(List variants) {
  final before = variants.length;
  variants.removeWhere(
    (v) =>
        v is List &&
        v[0] == 6 &&
        ((v[1] == 14 && v[2] == 13) || (v[1] == 15 && v[2] == 1)) &&
        v.length > 7 &&
        v[7] == 'ya_idafa' &&
        '${v[6]}'.contains('إسكان'),
  );
  final n = before - variants.length;
  return n == 0 ? {} : {'إني أمرت، إني أخاف': n};
}

/// «كُفُوًا» (الإخلاص ٤) with its hamza a farsh alone, «بالهمز», out of the
/// ibdal and the added hamza, for those who read it with the damma (the
/// user, 2026-12-02).
Map<String, int> kufuwanFarsh(List variants, String id) {
  const readers = {
    'qalun',
    'warsh',
    'bazzi',
    'qunbul',
    'ibn_wardan',
    'ibn_jammaz',
    'duri_kisai',
    'abul_harith',
    'shubah',
    'duri_abuamr',
    'susi',
  };
  if (!readers.contains(id)) return {};
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 112 || v[1] != 4 || v[2] != 3) continue;
    if (!'${v[4]}'.contains('ؤ')) continue;
    final rule = v.length > 7 ? '${v[7]}' : '';
    if (rule.isNotEmpty && rule != 'hamza_zaida') continue;
    if (v[5] == 'f' && v[6] == 'بالهمز' && rule.isEmpty) continue;
    v[5] = 'f';
    v[6] = 'بالهمز';
    if (v.length > 7) v[7] = '';
    n++;
  }
  return n == 0 ? {} : {'كفوا': n};
}

/// The repeated question (أَءِذَا ... أَءِنَّا) told in the usul by which of the
/// two each reader asks: «الاستفهام في الأولى ...» or «الإخبار في الثانية ...»,
/// each word by name. One who asks in both (Abu 'Amr, Ibn Kathir) told once,
/// «في الأولى والثانية», his two words in one row (the user, 2026-12-03).
/// The asked word's hamza on Hafs's seat: «أَٰءِ۬نَّا» as Hafs's «أَءِنَّا», not
/// on a nabra.
Map<String, int> istifhamWays(Map quran, List variants) {
  final hafs = <String, String>{
    for (final a in (quran['ayahs'] as List).cast<List>())
      for (final (i, w) in '${a[4]}'.split(' ').indexed)
        '${a[0]}:${a[1]}:$i': w,
  };
  String bare(String t) =>
      t.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '');
  var n = 0;
  for (final (s, a1, w1, a2, w2, _, _, _) in repeatedIstifhamPairs) {
    List? rowAt(int a, int w) => variants.cast<List>().where(
      (v) =>
          v[0] == s &&
          v[1] == a &&
          v[2] == w &&
          v.length > 8 &&
          v[7] == 'tasheel_word' &&
          (v[8] as Map)['stopOnly'] != true,
    ).firstOrNull;
    final rows = [rowAt(a1, w1), rowAt(a2, w2)];
    if (rows.every((r) => r == null)) continue;
    final words = [hafs['$s:$a1:$w1']!, hafs['$s:$a2:$w2']!];
    const order = ['الأولى', 'الثانية'];
    String? told(List? r) =>
        r != null && '${r[6]}'.contains('الإخبار') ? '${r[6]}' : null;
    String manner(List r) {
      final d = '${r[6]}';
      // Warsh's «بتحقيق الأولى وتسهيل الثانية»: its «الأولى» the hamza, not
      // the word; the first hamza's tahqiq his as Hafs's.
      if (d == 'بتحقيق الأولى وتسهيل الثانية بلا إدخال') {
        return 'بتسهيل الهمزة الثانية بلا إدخال';
      }
      return d.startsWith('بالاستفهام مع ')
          ? 'ب${d.substring('بالاستفهام مع '.length)}'
          : d;
    }

    final ways = <String>[];
    final asked = [
      for (var i = 0; i < 2; i++)
        if (rows[i] != null && told(rows[i]) == null) i,
    ];
    if (asked.length == 2 && manner(rows[0]!) == manner(rows[1]!)) {
      ways.add(
        'الاستفهام في الأولى والثانية ${manner(rows[0]!)} في '
        '«${bare(words[0])}» و«${bare(words[1])}»',
      );
    } else {
      for (var i = 0; i < 2; i++) {
        final r = rows[i];
        if (r == null) continue;
        final t = told(r);
        if (t == null) {
          ways.add(
            'الاستفهام في ${order[i]} ${manner(r)} في «${bare(words[i])}»',
          );
        } else {
          // Its hamza kept in the name when the reading moves its vowel
          // (Warsh's «اِنَّا» after a quiet letter): «إنا».
          final name = '${r[4]}'.isEmpty
              ? bare(words[i])
              : bare('${r[4]}').replaceFirst(RegExp('^[اٱ]'), 'إ');
          ways.add(
            'الإخبار في ${order[i]} '
            '${t.replaceFirst(RegExp('^بالإخبار '), '')} في «$name»',
          );
        }
      }
    }
    for (var i = 0; i < 2; i++) {
      final r = rows[i];
      if (r == null) continue;
      final meta = r[8] as Map;
      final seat = told(r) == null && words[i].startsWith('أَءِ')
          ? '${r[4]}'.replaceFirst('ئِ', 'ءِ')
          : '${r[4]}';
      if (jsonEncode(meta['ways']) == jsonEncode(ways) && seat == r[4]) {
        continue;
      }
      meta['ways'] = ways;
      r[4] = seat;
      n++;
    }
  }
  return n == 0 ? {} : {'الاستفهام المكرر': n};
}
