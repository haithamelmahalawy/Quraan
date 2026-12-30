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
      ...nutihiQasr(data['variants'] as List, id),
      ...abuJafarNuwallih(data['variants'] as List, id),
      ...inniOpenOnly(data['variants'] as List),
      ...kufuwanFarsh(data['variants'] as List, id),
      ...istifhamWays(quran, data['variants'] as List),
      ...alKafirSingular(data['variants'] as List, id),
      ...yashaAlam(data['variants'] as List, id),
      ...tanazzalu(data['variants'] as List, id),
      ...yunzilu(data['variants'] as List),
      ...abuAmrNujuma(data['variants'] as List, id),
      ...susiFahuwa(data['variants'] as List, id),
      ...abuAmrBuyut(data['variants'] as List, id),
      ...zaAnikum(data['variants'] as List),
      ...abuAmrYattakhidhu(data['variants'] as List, id),
      ...abuAmrNaa(data['variants'] as List, id),
      ...abuAmrIwajan(data['variants'] as List, id),
      ...tahsibuhum(data['variants'] as List),
      ...yaZaidaWasl(data['variants'] as List, id),
      ...abuAmrThumr(data['variants'] as List, id),
      ...susiWaslKhulf(data['variants'] as List, id),
      ...ittabaa(data['variants'] as List, id),
      ...abuAmrLiahaba(data['variants'] as List, id),
      ...abuAmrKaf(data['variants'] as List, id),
      ...manTahtaha(data['variants'] as List),
      ...susiJiTa(data['variants'] as List, id),
      ...susiLiibadatihi(data['variants'] as List, id),
      ...abuAmrAfaraayta(data['variants'] as List, id),
      ...abuAmrTaha(data['variants'] as List, id),
      ...tuwaTaqlil(data['variants'] as List, id),
      ...yaIdafaInPair(data['variants'] as List, id),
      ...abuAmrPairQasr(data['variants'] as List, id),
      ...waadnakum(data['variants'] as List, id),
      ...susiBirasi(data['variants'] as List, id),
      ...abuAmrHudaTaha(data['variants'] as List, id),
      ...susiLulu(data['variants'] as List, id),
      ...abuAmrTatra(data['variants'] as List, id),
      ...allahuMuminun(data['variants'] as List, id),
      ...durriyyunFarsh(data['variants'] as List, id),
      ...yaqturuKasr(data['variants'] as List, id),
      ...arjihi(data['variants'] as List, id),
      ...susiHudhud(data['variants'] as List, id),
      ...fazaiYawmiidh(data['variants'] as List, id),
      ...yasduru(data['variants'] as List, id),
      ...abuAmrWayka(data['variants'] as List, id),
      ...susiMaddAfterWasl(data['variants'] as List, id),
      ...abuAmrAyatAnkabut(data['variants'] as List, id),
      ...abuAmrLibnihi(data['variants'] as List, id),
      ...tazzahharuna(data['variants'] as List, id),
      ...abuAmrNabiyyuInna(data['variants'] as List, id),
      ...turjiu(data['variants'] as List, id),
      ...susiMinsatahu(data['variants'] as List, id),
      ...abuAmrQadSadaqa(data['variants'] as List, id),
      ...abuAmrMunfasilQasr(data['variants'] as List, id),
      ...tanaush(data['variants'] as List, id),
      ...abuAmrYujza(data['variants'] as List, id),
      ...yakhissimuna(data['variants'] as List, id),
      ...ruwaysFathamma(data['variants'] as List, id),
      ...yaqubFalima(data['variants'] as List, id),
      ...ruwaysLightNun(data['variants'] as List, id),
      ...yaqubFitnatahum(data['variants'] as List, id),
      ...rawhLiibadi(data['variants'] as List, id),
      ...kilta(data['variants'] as List, id),
      ...warshUdhn(data['variants'] as List, id),
      ...abuAmrJibril(data['variants'] as List, id),
      ...susiSaffat(data['variants'] as List, id),
      ...abuAmrBillayl(data['variants'] as List, id),
      ...abuAmrIsm(data['variants'] as List, id),
      ...yalitkum(data['variants'] as List, id),
      ...taathim(data['variants'] as List, id),
      ...atakum(data['variants'] as List, id),
      ...jidar(data['variants'] as List, id),
      ...abuAmrNar(data['variants'] as List, id),
      ...mutimmun(data['variants'] as List, id),
      ...ansaran(data['variants'] as List),
      ...abuAmrAkuna(data['variants'] as List, id),
      ...abuAmrHalTara(data['variants'] as List, id),
      ...abuAmrAbsarihim(data['variants'] as List, id),
      ...susiFahiya(data['variants'] as List, id),
      ...maliyah(data['variants'] as List, id),
      ...abuAmrAnLaw(data['variants'] as List, id),
      ...naslukhu(data['variants'] as List),
      ...wita(data['variants'] as List),
      ...nisfihi(data['variants'] as List),
      ...abuAmrAnLan(data['variants'] as List, id),
      ...abuAmrQiyamaTaqlil(data['variants'] as List, id),
      ...salasila(data['variants'] as List, id),
      ...istabraqin(data['variants'] as List, id),
      ...abuAmrUqqitat(data['variants'] as List, id),
      ...abuAmrTuwa(data['variants'] as List, id),
      ...abuAmrYara(data['variants'] as List, id),
      ...duriNasNotMajrur(data['variants'] as List, id, quran),
      ...abuAmrStopTaqlil(data['variants'] as List, id),
      ...abuAmrAkramani(data['variants'] as List, id),
      ...susiFajrLam(data['variants'] as List, id),
      ...falHaqq(data['variants'] as List),
      ...abuAmrYardahu(data['variants'] as List, id),
      ...susiFabashshirIbad(data['variants'] as List, id),
      ...kashifatDurrihi(data['variants'] as List, id),
      ...abuAmrHaMim(data['variants'] as List, id),
      ...haMimImala(data['variants'] as List, id),
      ...susiWahwaWaqi(data['variants'] as List, id),
      ...aalihatuna(data['variants'] as List, id),
      ...tashtahi(data['variants'] as List),
      ...yutaqabbal(data['variants'] as List),
      ...laTara(data['variants'] as List, id),
      ...abuAmrUmliya(data['variants'] as List, id),
      ...liyuminu(data['variants'] as List),
      ...susiYunzilLakum(data['variants'] as List, id),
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
      'بالإدغام الكبير',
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

/// «نُؤۡتِهِۦ مِنۡهَا» (آل عمران ١٤٥، معًا): Ya'qub's kasra of the ha without
/// its silah a farsh with Qalun's, «بكسر الهاء دون صلة», not in the usul
/// (the user, 2026-12-29).
Map<String, int> nutihiQasr(List variants, String id) {
  if (!const {'rawh', 'ruways'}.contains(id)) return {};
  const how = 'بكسر الهاء دون صلة';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 3 || v[1] != 145 || (v[2] != 14 && v[2] != 20)) continue;
    final rule = v.length > 7 ? '${v[7]}' : '';
    if (rule.isNotEmpty && rule != 'ha_silah') continue;
    if (v[5] == 'f' && v[6] == how && rule.isEmpty) continue;
    v[4] = 'نُؤۡتِهِ';
    v[5] = 'f';
    v[6] = how;
    if (v.length > 7) v[7] = '';
    n++;
  }
  return n == 0 ? {} : {'نؤته': n};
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
  String bare(String t) => t.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '');
  var n = 0;
  for (final (s, a1, w1, a2, w2, _, _, _) in repeatedIstifhamPairs) {
    List? rowAt(int a, int w) => variants
        .cast<List>()
        .where(
          (v) =>
              v[0] == s &&
              v[1] == a &&
              v[2] == w &&
              v.length > 8 &&
              v[7] == 'tasheel_word' &&
              (v[8] as Map)['stopOnly'] != true,
        )
        .firstOrNull;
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

/// «ٱلۡكَٰفِرُ» (الرعد ٤٢) of those who read it in the singular: «بفتح الكاف
/// ونقل المد بعد الكاف ثم كسر الفاء (بالإفراد)»; al-Susi's ra bare, merged
/// into «لِّمَنۡ» by the big idgham. Al-Susi's big idgham in «تَأَذَّن
/// رَّبُّكُمۡ» (إبراهيم ٧) too (the user, 2026-12-03).
Map<String, int> alKafirSingular(List variants, String id) {
  const readers = {
    'qalun',
    'warsh',
    'bazzi',
    'qunbul',
    'ibn_wardan',
    'ibn_jammaz',
    'duri_abuamr',
    'susi',
  };
  if (!readers.contains(id)) return {};
  const how = 'بفتح الكاف ونقل المد بعد الكاف ثم كسر الفاء (بالإفراد)';
  final rows = variants.cast<List>();
  var n = 0;
  for (final v in rows) {
    if (v[0] != 13 || v[1] != 42 || v[2] != 14 || v[5] != 'f') continue;
    if (v[6] != how) {
      v[6] = how;
      n++;
    }
    if (id == 'susi' && v[4] != 'ٱلۡكَٰفِر') {
      v[4] = 'ٱلۡكَٰفِر';
      n++;
    }
  }
  if (id == 'susi') {
    for (final (s, a, w, context) in const [
      (13, 42, 14, 'ٱلۡكُفَّٰرُ لِمَنۡ'),
      (14, 7, 1, 'تَأَذَّنَ رَبُّكُمۡ'),
    ]) {
      if (rows.any(
        (v) =>
            v[0] == s &&
            v[1] == a &&
            v[2] == w &&
            v.length > 7 &&
            v[7] == 'idgham_kabir',
      )) {
        continue;
      }
      final row = [
        s,
        a,
        w,
        2,
        '',
        'u',
        'بالإدغام الكبير',
        'idgham_kabir',
        {'source': 'abuamr_book', 'context': context},
      ];
      final at = rows.indexWhere(
        (v) =>
            (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
            s * 1000000 + a * 1000 + w,
      );
      variants.insert(at < 0 ? variants.length : at, row);
      n++;
    }
  }
  return n == 0 ? {} : {'الكافر': n};
}

/// «يَشَآءُ ۝ أَلَمۡ» (إبراهيم ٢٧-٢٨): the two hamzas of two words, the first
/// with the damma, the second turned to a pure waw in the wasl, as its
/// sisters (ٱلسُّفَهَآءُ أَلَآ); not «بتخفيف الهمزة وإسكان اللام» (the user,
/// 2026-12-03).
Map<String, int> yashaAlam(List variants, String id) {
  const readers = {
    'qalun',
    'bazzi',
    'qunbul',
    'duri_abuamr',
    'susi',
    'ibn_wardan',
    'ibn_jammaz',
  };
  if (!readers.contains(id)) return {};
  const how = 'بإبدال الهمزة الثانية واوًا خالصة وصلاً';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 14 || v[1] != 28 || v[2] != 0) continue;
    if (v.length > 7 && v[7] == 'ibdal_waw' && v[6] == how) continue;
    final source = v.length > 8 ? (v[8] as Map)['source'] : null;
    v
      ..length = 9
      ..[4] = 'أَلَمۡ'
      ..[5] = 'h'
      ..[6] = how
      ..[7] = 'ibdal_waw'
      ..[8] = {
        'context': 'يَشَآءُ أَلَمۡ',
        'ways': ['إبدال الهمزة الثانية واوًا خالصة وصلاً'],
        'source': ?source,
      };
    n++;
  }
  return n == 0 ? {} : {'يشاء ألم': n};
}

/// «تَنَزَّلُ ٱلۡمَلَٰٓئِكَةُ» (الحجر ٨) of those who read it so, one farsh
/// for each word as Qalun's: «بإبدال النون الأولى تاءً مفتوحة، وفتح الزاي»,
/// then «بضم التاء» (the user, 2026-12-03). Al-Bazzi's «تَّنَزَّلُ» too, «تاءً
/// مفتوحة مشددة» (the user, 2026-12-04); not Shu'ba's «تُنَزَّلُ».
Map<String, int> tanazzalu(List variants, String id) {
  const readers = {
    'qalun',
    'warsh',
    'bazzi',
    'qunbul',
    'duri_abuamr',
    'susi',
    'hisham',
    'ibn_dhakwan',
    'ibn_wardan',
    'ibn_jammaz',
    'rawh',
    'ruways',
  };
  if (!readers.contains(id)) return {};
  final how = id == 'bazzi'
      ? 'بإبدال النون الأولى تاءً مفتوحة مشددة، وفتح الزاي'
      : 'بإبدال النون الأولى تاءً مفتوحة، وفتح الزاي';
  final rows = variants.cast<List>();
  var n = 0;
  final at = rows.indexWhere(
    (v) => v[0] == 15 && v[1] == 8 && v[2] == 1 && v[5] == 'f',
  );
  if (at < 0) return {};
  final v = rows[at];
  if (v[3] == 2) {
    v[3] = 1;
    v[4] = '${v[4]}'.split(' ')[0];
    // Its vocalised source as the row: the first word alone.
    if (v.length > 8 && (v[8] as Map)['vocalizationSource'] is String) {
      (v[8] as Map)['vocalizationSource'] =
          '${(v[8] as Map)['vocalizationSource']}'.split(' ')[0];
    }
    variants.insert(at + 1, [
      15,
      8,
      2,
      1,
      'ٱلۡمَلَٰٓئِكَةُ',
      'f',
      'بضم التاء',
      '',
      if (v.length > 8)
        {'source': (v[8] as Map)['source']}..removeWhere((_, s) => s == null),
    ]);
    n++;
  }
  if (v[6] != how) {
    v[6] = how;
    n++;
  }
  return n == 0 ? {} : {'تنزل': n};
}

/// «يُنزِلُ» (النحل ٢) told «بإسكان النون وتخفيف الزاي» alone, as Ibn
/// Kathir's, for every reader of it (the user, 2026-12-03).
Map<String, int> yunzilu(List variants) {
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] == 16 &&
        v[1] == 2 &&
        v[2] == 0 &&
        v[5] == 'f' &&
        v[4] == 'يُنزِلُ' &&
        v[6] != 'بإسكان النون وتخفيف الزاي') {
      v[6] = 'بإسكان النون وتخفيف الزاي';
      n++;
    }
  }
  return n == 0 ? {} : {'ينزل': n};
}

/// «وَٱلنُّجُومَ» (النحل ١٢) with the fatha for Abu 'Amr, both narrators in
/// one farsh «بفتح الميم»: al-Susi reads it so too, his big idgham hiding the
/// vowel, not as Hafs (the user, 2026-12-03).
Map<String, int> abuAmrNujuma(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  const text = 'وَٱلنُّجُومَ';
  final rows = variants.cast<List>();
  var n = 0;
  final own = rows.where(
    (v) => v[0] == 16 && v[1] == 12 && v[2] == 6 && v[5] == 'f',
  );
  if (own.isEmpty) {
    final at = rows.indexWhere((v) => v[0] == 16 && v[1] == 12 && v[2] == 6);
    variants.insert(at < 0 ? variants.length : at + 1, [
      16,
      12,
      6,
      1,
      text,
      'f',
      'بفتح الميم',
      '',
      {'source': 'abuamr_book'},
    ]);
    n++;
  }
  for (final v in own) {
    if (v[4] != text) {
      v[4] = text;
      n++;
    }
  }
  return n == 0 ? {} : {'والنجوم': n};
}

/// «فَهۡو وَّلِيُّهُمُ» (النحل ٦٣): al-Susi's big idgham of the waw into the
/// waw, «وله فيها الإختلاس» beside it in the band; his ha stilled as al-Duri's,
/// «بإسكان الهاء» (the user, 2026-12-03).
Map<String, int> susiFahuwa(List variants, String id) {
  if (id != 'susi') return {};
  final rows = variants.cast<List>();
  var n = 0;
  for (final v in rows) {
    if (v[0] == 16 &&
        v[1] == 63 &&
        v[2] == 11 &&
        v[5] == 'f' &&
        v[6] != 'بإسكان الهاء') {
      v[6] = 'بإسكان الهاء';
      n++;
    }
  }
  const note = 'وله فيها الإختلاس';
  final had = rows.where(
    (v) =>
        v[0] == 16 &&
        v[1] == 63 &&
        v[2] == 11 &&
        v.length > 7 &&
        v[7] == 'idgham_kabir',
  );
  if (had.isEmpty) {
    final at = rows.indexWhere((v) => v[0] == 16 && v[1] == 63 && v[2] >= 11);
    variants.insert(at < 0 ? variants.length : at, [
      16,
      63,
      11,
      2,
      '',
      'u',
      'بالإدغام الكبير',
      'idgham_kabir',
      {
        'source': 'abuamr_book',
        'context': 'فَهُوَ وَلِيُّهُمُ',
        'bandNote': note,
      },
    ]);
    n++;
  } else {
    for (final v in had) {
      final meta = v[8] as Map;
      if (meta['bandNote'] != note) {
        meta['bandNote'] = note;
        n++;
      }
    }
  }
  return n == 0 ? {} : {'فهو وليهم': n};
}

/// «بُيُوت» with the damma for Abu 'Amr, as Hafs: al-Ashab's «بكسر الباء»
/// taken into his files left out (النحل ٨٠، النور ٦١، النمل ٥٢، الحشر ٢;
/// the user, 2026-12-03).
Map<String, int> abuAmrBuyut(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final before = variants.length;
  variants.removeWhere(
    (v) =>
        v is List &&
        v[5] == 'f' &&
        v[6] == 'بكسر الباء' &&
        RegExp('^[وفل]?ِ?بِيُوت').hasMatch('${v[4]}'),
  );
  final n = before - variants.length;
  return n == 0 ? {} : {'بيوت': n};
}

/// «ظَعَنِكُمۡ» (النحل ٨٠) told «بفتح العين» alone for every reader of it,
/// the mim's sukun or silah its own chapter's (the user, 2026-12-03).
Map<String, int> zaAnikum(List variants) {
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] == 16 &&
        v[1] == 80 &&
        v[2] == 14 &&
        v[5] == 'f' &&
        v[6] != 'بفتح العين') {
      v[6] = 'بفتح العين';
      n++;
    }
  }
  return n == 0 ? {} : {'ظعنكم': n};
}

/// Abu 'Amr's «أَلَّا يَتَّخِذُواْ» (الإسراء ٢) told «بالياء» alone: Hafs reads
/// it with the ta (the user, 2026-12-03).
Map<String, int> abuAmrYattakhidhu(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] == 17 &&
        v[1] == 2 &&
        v[2] == 8 &&
        v[5] == 'f' &&
        v[6] != 'بالياء') {
      v[6] = 'بالياء';
      n++;
    }
  }
  return n == 0 ? {} : {'يتخذوا': n};
}

/// «وَنَـَٔا» (الإسراء ٨٣، فصلت ٥١) with no imala for Abu 'Amr: al-Ashab's
/// «بإمالة النون والهمزة» taken into his files left out (the user,
/// 2026-12-03).
Map<String, int> abuAmrNaa(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final before = variants.length;
  variants.removeWhere(
    (v) =>
        v is List &&
        (v[0] == 17 && v[1] == 83 || v[0] == 41 && v[1] == 51) &&
        v[2] == 5 &&
        '${v[6]}'.startsWith('بإمالة'),
  );
  final n = before - variants.length;
  return n == 0 ? {} : {'ونأى': n};
}

/// «عِوَجٗا» (الكهف ١) for Abu 'Amr in the sakt's chapter alone, «بالوصل دون
/// سكت وإخفاء التنوين»; the farsh row beside it left out (the user,
/// 2026-12-03).
Map<String, int> abuAmrIwajan(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final before = variants.length;
  variants.removeWhere(
    (v) =>
        v is List &&
        v[0] == 18 &&
        v[1] == 1 &&
        v[2] == 10 &&
        v[5] == 'f' &&
        '${v[6]}'.contains('سكت'),
  );
  final n = before - variants.length;
  return n == 0 ? {} : {'عوجا': n};
}

/// «وَتَحۡسِبُهُمۡ» (الكهف ١٨) told «بكسر السين» alone for every reader of it
/// with the kasra: the mim's silah, sukun or sakt their own chapters' (the
/// user, 2026-12-03).
Map<String, int> tahsibuhum(List variants) {
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] == 18 &&
        v[1] == 18 &&
        v[2] == 0 &&
        v[5] == 'f' &&
        RegExp('حۡ?ْ?سِب').hasMatch('${v[4]}') &&
        v[6] != 'بكسر السين') {
      v[6] = 'بكسر السين';
      n++;
    }
  }
  return n == 0 ? {} : {'وتحسبهم': n};
}

/// The added ya read in the wasl alone told so beside its word, as its
/// sisters: «بإثبات الياء الزائدة وصلاً وحذفها وقفًا» (يَهۡدِيَنِ, الكهف ٢٤; the
/// user, 2026-12-03), where it was «بإثبات الياء الزائدة» bare or «بإثبات
/// الياء وصلاً فقط». Not Abu 'Amr's «أَكۡرَمَنِ، أَهَٰنَنِ» (الفجر), read by khulf,
/// nor Abu Ja'far's «يُرِدۡنِىَ» with its fatha.
Map<String, int> yaZaidaWasl(List variants, String id) {
  const readers = {
    'qalun',
    'warsh',
    'duri_abuamr',
    'susi',
    'ibn_wardan',
    'ibn_jammaz',
  };
  if (!readers.contains(id)) return {};
  const how = 'بإثبات الياء الزائدة وصلاً وحذفها وقفًا';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v.length < 9 || v[7] != 'ya_zaida') continue;
    if (v[0] == 89 || v[0] == 36 && v[1] == 23) continue;
    if (v[6] != 'بإثبات الياء الزائدة' && v[6] != 'بإثبات الياء وصلاً فقط') {
      continue;
    }
    v[6] = how;
    (v[8] as Map)['ways'] = ['إثبات الياء وصلاً', 'حذف الياء وقفًا'];
    n++;
  }
  return n == 0 ? {} : {'ياءات الزوائد': n};
}

/// Abu 'Amr's «ثُمۡرٞ» and «بِثُمۡرِهِۦ» (الكهف ٣٤، ٤٢) with the mim quiet as his
/// description tells, «بضم الثاء وإسكان الميم», in both places (the user,
/// 2026-12-03).
Map<String, int> abuAmrThumr(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 18 || v[5] != 'f') continue;
    final (want, how) = switch ((v[1], v[2])) {
      (34, 2) => ('ثُمۡرٞ', 'بضم الثاء وإسكان الميم'),
      (42, 1) => ('بِثُمۡرِهِۦ', 'بضم الثاء وإسكان الميم'),
      _ => (null, null),
    };
    if (want == null) continue;
    if (v[4] != want || v[6] != how) {
      v[4] = want;
      v[6] = how;
      n++;
    }
  }
  return n == 0 ? {} : {'ثمر': n};
}

/// al-Susi's imala before a quiet letter in the wasl (وَتَرَى ٱلۡأَرۡضَ) told
/// his in its description, «ووصلًا (للسوسي) بخلف عنه», where it stands beside
/// Abu 'Amr's stop (the user, 2026-12-03).
Map<String, int> susiWaslKhulf(List variants, String id) {
  if (id != 'susi') return {};
  var n = 0;
  for (final v in variants.cast<List>()) {
    final d = '${v[6]}';
    if (d.startsWith('بإمالة الألف وقفًا؛ ووصلًا بخلف عنه')) {
      v[6] = d.replaceFirst('ووصلًا بخلف عنه', 'ووصلًا (للسوسي) بخلف عنه');
      n++;
    }
    // The band's note left as it was: it is told «وللسوسي وصلًا» there.
    if (v.length > 8) {
      final meta = v[8] as Map;
      final note = '${meta['bandNote'] ?? ''}';
      if (note.contains('والوصل (للسوسي) بخلف عنه')) {
        meta['bandNote'] = note.replaceFirst(
          'والوصل (للسوسي) بخلف عنه',
          'والوصل بخلف عنه',
        );
        n++;
      }
    }
  }
  return n == 0 ? {} : {'وصلًا للسوسي': n};
}

/// «فَٱتَّبَعَ، ثُمَّ ٱتَّبَعَ» (الكهف ٨٥، ٨٩، ٩٢) as Ya'qub's, the hamza a wasl
/// one, for every reader of it: a farsh «بهمزة وصل وتشديد التاء وفتحها», not
/// «بتخفيف الهمزة» (the user, 2026-12-03).
Map<String, int> ittabaa(List variants, String id) {
  const readers = {
    'qalun',
    'warsh',
    'bazzi',
    'qunbul',
    'duri_abuamr',
    'susi',
    'ibn_wardan',
    'ibn_jammaz',
    'rawh',
    'ruways',
  };
  if (!readers.contains(id)) return {};
  const how = 'بهمزة وصل وتشديد التاء وفتحها';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 18) continue;
    final text = switch ((v[1], v[2])) {
      (85, 0) => 'فَٱتَّبَعَ',
      (89, 1) || (92, 1) => 'ٱتَّبَعَ',
      _ => null,
    };
    if (text == null ||
        !'${v[4]}'.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '').contains('تبع')) {
      continue;
    }
    if (v[4] == text && v[5] == 'f' && v[6] == how) continue;
    v[4] = text;
    v[5] = 'f';
    v[6] = how;
    if (v.length > 7) v[7] = '';
    n++;
  }
  return n == 0 ? {} : {'فاتبع': n};
}

/// Abu 'Amr's «لِأَهَبَ» (مريم ١٩) as Warsh's: Hafs's alif kept, the ya a
/// circle in the hamza's place, one row «بإبدال الهمزة ياءً مفتوحة», not the
/// plain ya of «لِيَهَبَ» (the user, 2026-12-03).
Map<String, int> abuAmrLiahaba(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final rows = variants.cast<List>();
  bool at(List v) => v[0] == 19 && v[1] == 19 && v[2] == 5;
  if (rows.where(at).length == 1 && rows.firstWhere(at)[4] == 'لِأَهَبَ') {
    return {};
  }
  final i = rows.indexWhere(at);
  variants.removeWhere((v) => at(v as List));
  variants.insert(i, [
    19,
    19,
    5,
    1,
    'لِأَهَبَ',
    'h',
    'بإبدال الهمزة ياءً مفتوحة',
    'ibdal_ya',
    {'context': 'لِأَهَبَ', 'source': 'abuamr_book'},
  ]);
  return {'لأهب': 1};
}

/// Abu 'Amr's «كٓهيعٓصٓ» (مريم ١): the ha leaned, its dot under the ha alone,
/// and the ya by two faces, coloured with no dot (a combining grapheme joiner
/// marks it apart from Hafs's): «بإمالة الهاء، وله في الياء وجهان: الفتح
/// والإمالة» (the user, 2026-12-03).
Map<String, int> abuAmrKaf(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  const text = 'كٓه۪ي\u034Fعٓصٓ';
  const how = 'بإمالة الهاء، وله في الياء وجهان: الفتح والإمالة';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 19 || v[1] != 1 || v[2] != 0 || v[5] != 'u') continue;
    if (!'${v[6]}'.startsWith('بإمالة')) continue;
    if (v[4] == text && v[6] == how) continue;
    v[4] = text;
    v[6] = how;
    n++;
  }
  return n == 0 ? {} : {'كهيعص': n};
}

/// «مَن تَحۡتَهَآ» (مريم ٢٤) as Abu 'Amr's, for every reader of it: «مَن»
/// «بفتح الميم», then «تَحۡتَهَآ» «بفتح التاء الثانية» (the user, 2026-12-03).
Map<String, int> manTahtaha(List variants) {
  final rows = variants.cast<List>();
  bool at(List v, int w) =>
      v[0] == 19 && v[1] == 24 && v[2] == w && v[5] == 'f';
  final hasMan = rows.any((v) => at(v, 1) && '${v[4]}'.startsWith('مَن'));
  if (!hasMan) return {};
  var n = 0;
  final i = rows.indexWhere((v) => at(v, 1));
  final meta = rows[i].length > 8 ? rows[i][8] : null;
  final want = [
    [19, 24, 1, 1, 'مَن', 'f', 'بفتح الميم', '', ?meta],
    [19, 24, 2, 1, 'تَحۡتَهَآ', 'f', 'بفتح التاء الثانية', '', ?meta],
  ];
  final have = rows.where((v) => at(v, 1) || at(v, 2)).toList();
  if (jsonEncode(have) == jsonEncode(want)) return {};
  variants.removeWhere((v) => at(v as List, 1) || at(v, 2));
  variants.insertAll(i.clamp(0, variants.length), want);
  n++;
  return {'تحتها': n};
}

/// al-Susi's «جِيت شَّيۡـًٔا» (مريم ٢٧): the ta bare, merged by the big
/// idgham, «وجهان، والراجح الإدغام» beside it in the band (the user,
/// 2026-12-03).
Map<String, int> susiJiTa(List variants, String id) {
  if (id != 'susi') return {};
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 19 || v[1] != 27 || v[2] != 7) continue;
    if (v.length > 7 && v[7] == 'ibdal_single' && v[4] != 'جِيت') {
      v[4] = 'جِيت';
      n++;
    }
    if (v.length > 8 && v[7] == 'idgham_kabir') {
      final meta = v[8] as Map;
      const note = 'وجهان، والراجح الإدغام';
      if (meta['bandNote'] != note) {
        meta['bandNote'] = note;
        n++;
      }
    }
  }
  return n == 0 ? {} : {'جئت شيئا': n};
}

/// al-Susi's big idgham where his farsh row stilled the letter: the first
/// bare, the second doubled, in the usul: «لِّعِبَٰدَتِه هَّلۡ» (مريم ٦٥),
/// its silah gone, and «نُودِي يَّٰمُوسَىٰٓ» (طه ١١) (the user, 2026-12-03).
Map<String, int> susiLiibadatihi(List variants, String id) {
  if (id != 'susi') return {};
  final rows = variants.cast<List>();
  var n = 0;
  // «يَدۡفَع عَّنِ» (الحج ٣٨): his farsh kept, the ain doubled (the user,
  // 2026-12-03).
  for (final (s, a, w, context, farsh) in const [
    (19, 65, 7, 'لِعِبَٰدَتِهِۦ هَلۡ', false),
    (20, 11, 2, 'نُودِيَ يَٰمُوسَىٰٓ', false),
    (22, 38, 2, 'يَدۡفَعُ عَنِ', true),
    // «نَقُول لِّلۡمَلَٰٓئِكَةِ» (سبأ ٤٠) (the user, 2026-12-03).
    (34, 40, 4, 'يَقُولُ لِلۡمَلَٰٓئِكَةِ', true),
    // «غَفَر لِّي» (يس ٢٧) (the user, 2026-12-03).
    (36, 27, 1, 'غَفَرَ لِي', true),
  ]) {
    bool at(List v) => v[0] == s && v[1] == a && v[2] == w;
    final before = variants.length;
    if (!farsh) variants.removeWhere((v) => at(v as List) && v[5] == 'f');
    n += before - variants.length;
    if (rows.any((v) => at(v) && v.length > 7 && v[7] == 'idgham_kabir')) {
      continue;
    }
    final i = rows.indexWhere(
      (v) =>
          (v[0] as int) > s ||
          v[0] == s && ((v[1] as int) > a || v[1] == a && v[2] > w),
    );
    variants.insert(i < 0 ? variants.length : i, [
      s,
      a,
      w,
      2,
      '',
      'u',
      'بالإدغام الكبير',
      'idgham_kabir',
      {'source': 'abuamr_book', 'context': context},
    ]);
    n++;
  }
  // «وَٱصۡطَبِر لِّعِبَٰدَتِه»: the two words drawn by the small idgham's
  // row, its ha bare there too.
  for (final v in rows) {
    if (v[0] == 19 &&
        v[1] == 65 &&
        v[2] == 6 &&
        v.length > 7 &&
        v[7] == 'idgham_saghir' &&
        v[4] != 'وَٱصۡطَبِر لِّعِبَٰدَتِهۚ') {
      v[4] = 'وَٱصۡطَبِر لِّعِبَٰدَتِهۚ';
      n++;
    }
  }
  return n == 0 ? {} : {'إدغام كبير': n};
}

/// Abu 'Amr's «أَفَرَءَيۡتَ» as Hafs's, its two hamzas apart, out of the two
/// hamzas of a word (مريم ٧٧ and wherever it comes; the user, 2026-12-03).
Map<String, int> abuAmrAfaraayta(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final before = variants.length;
  variants.removeWhere((v) {
    final r = v as List;
    return r.length > 8 &&
        r[7] == 'tasheel_word' &&
        r[8] is Map &&
        '${(r[8] as Map)['context']}'.startsWith('أَفَرَءَيۡ');
  });
  final n = before - variants.length;
  return n == 0 ? {} : {'أفرأيت': n};
}

/// Abu 'Amr's «طه۪» (طه ١): the ha alone leaned, as Warsh's (the user,
/// 2026-12-03).
Map<String, int> abuAmrTaha(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 20 || v[1] != 1 || v[2] != 0 || v[5] != 'u') continue;
    if (v[4] == 'طه۪' && v[6] == 'بإمالة الهاء') continue;
    v[4] = 'طه۪';
    v[6] = 'بإمالة الهاء';
    n++;
  }
  return n == 0 ? {} : {'طه': n};
}

/// «طُو۪ىٰ» (طه ١٢) of Warsh and Abu 'Amr, one description: «بحذف التنوين مع
/// التقليل وإثبات الألف المقصورة»; Abu 'Amr's taqlil in it, not apart at the
/// stop, but both under التقليل in the usul as well (the user, 2026-12-03).
Map<String, int> tuwaTaqlil(List variants, String id) {
  if (!const {'warsh', 'duri_abuamr', 'susi'}.contains(id)) return {};
  const text = 'طُو۪ىٰ';
  const how = 'بحذف التنوين مع التقليل وإثبات الألف المقصورة';
  bool at(List v) => v[0] == 20 && v[1] == 12 && v[2] == 8;
  var n = 0;
  final before = variants.length;
  variants.removeWhere(
    (v) =>
        at(v as List) &&
        v[5] == 'u' &&
        v.length > 8 &&
        v[8] is Map &&
        (v[8] as Map)['stopOnly'] == true,
  );
  n += before - variants.length;
  for (final v in variants.cast<List>()) {
    if (!at(v) || v[5] != 'f') continue;
    if (v[4] == text && v[6] == how) continue;
    v[4] = text;
    v[6] = how;
    n++;
  }
  // Under التقليل too for both, wasl and stop alike.
  if (!variants.cast<List>().any(
    (v) => at(v) && v[5] == 'u' && v[6] == 'بالتقليل',
  )) {
    final i = variants.cast<List>().indexWhere((v) => at(v) && v[5] == 'f');
    variants.insert(i < 0 ? variants.length : i + 1, [
      20,
      12,
      8,
      1,
      text,
      'u',
      'بالتقليل',
      '',
      if (id != 'warsh') {'source': 'abuamr_book'},
    ]);
    n++;
  }
  return n == 0 ? {} : {'طوى': n};
}

/// A row of two words drawn with the second's ya of the idafa as Abu 'Amr
/// opens it, not with Hafs's madd sign: «وَيَسِّر لِّيَ» (طه ٢٦), «وَٱغۡفِر
/// لِّأَبِيَ» (الشعراء ٨٦) (the user, 2026-12-03).
Map<String, int> yaIdafaInPair(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  String bare(String s) => s.replaceAll(RegExp('[^ء-ي]'), '');
  final rows = variants.cast<List>();
  var n = 0;
  for (final r in rows) {
    if ((r[3] as int) < 2 || '${r[4]}'.isEmpty) continue;
    final words = '${r[4]}'.split(' ');
    var changed = false;
    for (var k = 0; k < words.length; k++) {
      final ya = rows
          .where(
            (q) =>
                q[0] == r[0] &&
                q[1] == r[1] &&
                q[2] == (r[2] as int) + k &&
                q.length > 7 &&
                q[7] == 'ya_idafa' &&
                '${q[4]}'.isNotEmpty,
          )
          .firstOrNull;
      if (ya == null || words[k] == ya[4]) continue;
      if (bare(words[k]) != bare('${ya[4]}')) continue;
      words[k] = '${ya[4]}';
      changed = true;
    }
    if (changed) {
      r[4] = words.join(' ');
      n++;
    }
  }
  return n == 0 ? {} : {'ياء الإضافة في صف كلمتين': n};
}

/// Abu 'Amr's rows of two words, taken from readers who lengthen the
/// separated madd, drawn short as he reads it: «إِذ تَّمۡشِي» (طه ٤٠), «وَيَسِّر
/// لِّيَ» (طه ٢٦) (the user, 2026-12-03).
Map<String, int> abuAmrPairQasr(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final finalMadd = RegExp('ٓ(?=[ۖ-ۜ]*\$)');
  var n = 0;
  for (final r in variants.cast<List>()) {
    if ((r[3] as int) < 2 || '${r[4]}'.isEmpty) continue;
    if (RegExp('مد|المد').hasMatch('${r[6]}')) continue;
    final text = [
      for (final w in '${r[4]}'.split(' ')) w.replaceFirst(finalMadd, ''),
    ].join(' ');
    if (text == r[4]) continue;
    r[4] = text;
    n++;
  }
  return n == 0 ? {} : {'قصر المنفصل في صف كلمتين': n};
}

/// «وَوَعَدۡنَٰكُمۡ» (طه ٨٠) of Abu 'Amr, Abu Ja'far and Ya'qub, one
/// description: «بحذف الألف الأولى بعد الواو» (the user, 2026-12-03).
Map<String, int> waadnakum(List variants, String id) {
  const readers = {
    'duri_abuamr',
    'susi',
    'ibn_wardan',
    'ibn_jammaz',
    'ruways',
    'rawh',
  };
  if (!readers.contains(id)) return {};
  const how = 'بحذف الألف الأولى بعد الواو';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 20 || v[1] != 80 || v[2] != 6 || v[5] != 'f') continue;
    // Abu Ja'far's silah of the mim kept in his text.
    final text = '${v[4]}'.endsWith('ۥ') ? v[4] : 'وَوَعَدۡنَٰكُمۡ';
    if (v[6] == how && v[4] == text) continue;
    v[4] = text;
    v[6] = how;
    n++;
  }
  return n == 0 ? {} : {'ووعدناكم': n};
}

/// al-Susi's «بِرَاسِيَ» (طه ٩٤): its ya opened as al-Duri's, under ياءات
/// الإضافة, the hamza changed to an alif under its own chapter; not a row
/// «بإبدال الهمزة والياء» taken from Abu Ja'far (the user, 2026-12-03).
Map<String, int> susiBirasi(List variants, String id) {
  if (id != 'susi') return {};
  const text = 'بِرَاسِيَۖ';
  bool at(List v) => v[0] == 20 && v[1] == 94 && v[2] == 6;
  final rows = variants.cast<List>();
  var n = 0;
  final before = variants.length;
  variants.removeWhere((v) => at(v as List) && v[6] == 'بإبدال الهمزة والياء');
  n += before - variants.length;
  for (final v in rows) {
    if (at(v) && v.length > 7 && v[7] == 'ibdal_single' && v[4] != text) {
      v[4] = text;
      n++;
    }
  }
  if (!rows.any((v) => at(v) && v.length > 7 && v[7] == 'ya_idafa')) {
    final i = rows.indexWhere((v) => at(v));
    variants.insert(i < 0 ? variants.length : i + 1, [
      20,
      94,
      6,
      1,
      text,
      'u',
      'بفتح الياء',
      'ya_idafa',
      {'source': 'abuamr_book'},
    ]);
    n++;
  }
  return n == 0 ? {} : {'برأسي': n};
}

/// Abu 'Amr's «هُدٗى» (طه ١٢٣): a head of a verse in the Basri count, the
/// Kufans not counting it, so leaned a little at the stop as «هُدٗى» of طه ١٠
/// (the user, 2026-12-03).
Map<String, int> abuAmrHudaTaha(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final rows = variants.cast<List>();
  bool at(List v) => v[0] == 20 && v[1] == 123 && v[2] == 10;
  if (rows.any((v) => at(v) && v[5] == 'u')) return {};
  final i = rows.indexWhere(
    (v) => v[0] == 20 && ((v[1] as int) > 123 || v[1] == 123 && v[2] > 10),
  );
  variants.insert(i < 0 ? variants.length : i, [
    20,
    123,
    10,
    1,
    'هُد۪ٗى',
    'u',
    'بالتقليل وقفًا',
    '',
    {'source': 'ashab_pdf', 'stopOnly': true},
  ]);
  return {'هدى طه ١٢٣': 1};
}

/// al-Susi's «وَلُولُؤٖاْ» (الحج ٢٣): the first hamza a waw, the second with
/// its tanween of the kasra, as al-Duri's; one drawing for the ibdal and the
/// farsh, not a row «وَلُولُوٕٖاْ» apart (the user, 2026-12-03).
Map<String, int> susiLulu(List variants, String id) {
  if (id != 'susi') return {};
  const text = 'وَلُولُؤٖاْۖ';
  bool at(List v) => v[0] == 22 && v[1] == 23 && v[2] == 18;
  var n = 0;
  final before = variants.length;
  variants.removeWhere(
    (v) => at(v as List) && v[5] == 'h' && (v.length < 8 || v[7] == ''),
  );
  n += before - variants.length;
  for (final v in variants.cast<List>()) {
    if (!at(v) || v[4] == text) continue;
    v[4] = text;
    n++;
  }
  return n == 0 ? {} : {'ولؤلؤا': n};
}

/// Abu 'Amr's «تَتۡر۪ا» (المؤمنون ٤٤): the alif of its tanween leaned at the
/// stop alone, «ورجّح المحققون الفتح وقفًا لأبي عمرو» beside it in the band
/// (the user, 2026-12-03).
Map<String, int> abuAmrTatra(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  const note = 'ورجّح المحققون الفتح وقفًا لأبي عمرو';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 23 || v[1] != 44 || v[2] != 3 || v[5] != 'u') continue;
    final meta = v.length > 8 ? v[8] as Map : <String, dynamic>{};
    if (v[4] == 'تَتۡر۪ا' &&
        v[6] == 'بإمالة الألف وقفًا' &&
        meta['stopOnly'] == true &&
        meta['bandNote'] == note) {
      continue;
    }
    v[4] = 'تَتۡر۪ا';
    v[6] = 'بإمالة الألف وقفًا';
    meta['stopOnly'] = true;
    meta['bandNote'] = note;
    if (v.length > 8) {
      v[8] = meta;
    } else {
      v.add(meta);
    }
    n++;
  }
  return n == 0 ? {} : {'تترا': n};
}

/// «سَيَقُولُونَ ٱللَّهُ» (المؤمنون ٨٧، ٨٩) of Abu 'Amr and Ya'qub: «همزة وصل بدل
/// اللام، وتفخيم لام اسم الجلالة، وضم الهاء» (the user, 2026-12-03, 2026-12-29).
Map<String, int> allahuMuminun(List variants, String id) {
  if (!const {'duri_abuamr', 'susi', 'ruways', 'rawh'}.contains(id)) {
    return {};
  }
  const how = 'همزة وصل بدل اللام، وتفخيم لام اسم الجلالة، وضم الهاء';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 23 || !const {87, 89}.contains(v[1]) || v[2] != 1) continue;
    if (v[5] != 'f' || v[6] == how) continue;
    v[6] = how;
    n++;
  }
  return n == 0 ? {} : {'الله': n};
}

/// «دُرِّيّٞ» (النور ٣٥) with its hamza, for every reader who reads it so: a
/// farsh as al-Kisa'i's, its description kept, never under «زيادة الهمزة» in
/// the usul (the user, 2026-12-03).
Map<String, int> durriyyunFarsh(List variants, String id) {
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 24 || v[1] != 35 || v[2] != 15 || v[5] != 'h') continue;
    if (!'${v[6]}'.contains('زيادة الهمزة')) continue;
    v[5] = 'f';
    n++;
  }
  return n == 0 ? {} : {'دري': n};
}

/// «يَقۡتُرُواْ» (الفرقان ٦٧) of Abu 'Amr and Ya'qub as Ibn Kathir's: «يَقۡتِرُواْ»
/// «بكسر التاء», never «وتفخيم الراء» (the user, 2026-12-03).
Map<String, int> yaqturuKasr(List variants, String id) {
  if (!const {'duri_abuamr', 'susi', 'ruways', 'rawh'}.contains(id)) return {};
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 25 || v[1] != 67 || v[2] != 6 || v[5] != 'f') continue;
    if (v[4] == 'يَقۡتِرُواْ' && v[6] == 'بكسر التاء') continue;
    v[4] = 'يَقۡتِرُواْ';
    v[6] = 'بكسر التاء';
    if (v.length > 8 && v[8] is Map) (v[8] as Map).remove('vocalizationSource');
    n++;
  }
  return n == 0 ? {} : {'يقتروا': n};
}

/// «أَرۡجِهۡ» (الأعراف ١١١، الشعراء ٣٦), a farsh row for every reader who reads
/// it otherwise, worded by the hamza and the ha's vowel kept short or full;
/// those who fill its kasra told under هاء الكناية too (the user, 2026-12-03).
Map<String, int> arjihi(List variants, String id) {
  const hamzaShort = 'بالهمز مع قصر ضمة الهاء دون صلة';
  final (String, String)? farsh = switch (id) {
    'duri_abuamr' || 'susi' || 'ruways' || 'rawh' => ('أَرۡجِئۡهُ', hamzaShort),
    'bazzi' || 'qunbul' => ('أَرۡجِـٔۡهُۥ', 'بالهمز مع إشباع ضمة الهاء'),
    'hisham' => ('أَرۡجِئۡهُۥ', 'بالهمز مع إشباع ضمة الهاء'),
    'ibn_dhakwan' => ('أَرۡجِئۡهِ', 'بالهمز مع قصر كسرة الهاء'),
    // Warsh's own sukun.
    'warsh' => ('أَرْجِهِۦ', 'بإشباع كسرة الهاء'),
    'abul_harith' ||
    'duri_kisai' ||
    'ibn_jammaz' ||
    'idris' ||
    'ishaq' => ('أَرۡجِهِۦ', 'بإشباع كسرة الهاء'),
    'qalun' || 'ibn_wardan' => ('أَرۡجِهِ', 'بقصر كسرة الهاء'),
    _ => null,
  };
  if (farsh == null) return {};
  final (text, how) = farsh;
  final full = how == 'بإشباع كسرة الهاء';
  var n = 0;
  for (final (s, a) in const [(7, 111), (26, 36)]) {
    bool at(List v) => v[0] == s && v[1] == a && v[2] == 1;
    // Ya'qub's row of the ha without a rule, a farsh told as usul.
    final before = variants.length;
    variants.removeWhere(
      (v) => at(v as List) && v[5] == 'u' && (v.length < 8 || v[7] == ''),
    );
    n += before - variants.length;
    final rows = variants.cast<List>().where((v) => at(v) && v[5] == 'f');
    if (rows.isEmpty) {
      final i = variants.indexWhere(
        (v) => (v as List)[0] == s && v[1] == a && v[2] >= 1,
      );
      final row = [s, a, 1, 1, text, 'f', how, ''];
      if (i < 0) {
        variants.add(row);
      } else {
        variants.insert(i, row);
      }
      n++;
    } else {
      for (final v in rows) {
        if (v[4] == text && v[6] == how) continue;
        v[4] = text;
        v[6] = how;
        if (v.length > 8 && v[8] is Map) {
          (v[8] as Map).remove('vocalizationSource');
        }
        n++;
      }
    }
    // Ibn Kathir's silah row with his own word, apart from the kasra's.
    for (final v in variants.cast<List>()) {
      if (at(v) &&
          v[5] == 'u' &&
          v.length > 7 &&
          v[7] == 'ha_kinaya' &&
          v[4] == '') {
        v[4] = text;
        n++;
      }
    }
    // Its kasra filled, under هاء الكناية as Ibn Jammaz's.
    if (full &&
        !variants.cast<List>().any(
          (v) => at(v) && v[5] == 'u' && v.length > 7 && v[7] == 'ha_kinaya',
        )) {
      final i = variants.indexWhere((v) => at(v as List) && v[5] == 'f');
      variants.insert(i + 1, [
        s,
        a,
        1,
        1,
        text,
        'u',
        'بصلة الهاء',
        'ha_kinaya',
      ]);
      n++;
    }
  }
  return n == 0 ? {} : {'أرجه': n};
}

/// «ٱلۡهُدۡهُدَ» (النمل ٢٠) read by al-Susi as Hafs: the imala of «أَرَى» before
/// it, never on it (the user, 2026-12-03).
Map<String, int> susiHudhud(List variants, String id) {
  if (id != 'susi') return {};
  final before = variants.length;
  variants.removeWhere((v) => (v as List)[0] == 27 && v[1] == 20 && v[2] == 6);
  final n = before - variants.length;
  return n == 0 ? {} : {'الهدهد': n};
}

/// «فَزَعٖ يَوۡمَئِذٍ» (النمل ٨٩) of Abu 'Amr, Ibn 'Amir and Ya'qub as Ibn
/// Kathir's: two rows, «فَزَعِ» «بكسر العين دون تنوين» and «يَوۡمِئِذٍ» «بكسر
/// الميم» (the user, 2026-12-03).
Map<String, int> fazaiYawmiidh(List variants, String id) {
  if (!const {
    'duri_abuamr',
    'susi',
    'hisham',
    'ibn_dhakwan',
    'ruways',
    'rawh',
  }.contains(id)) {
    return {};
  }
  bool at(List v, int w) =>
      v[0] == 27 && v[1] == 89 && v[2] == w && v[5] == 'f';
  final rows = variants.cast<List>();
  final fazai = rows.where((v) => at(v, 8)).firstOrNull;
  final yawm = rows.where((v) => at(v, 9)).firstOrNull;
  if (fazai != null &&
      fazai[3] == 1 &&
      fazai[4] == 'فَزَعِ' &&
      fazai[6] == 'بكسر العين دون تنوين' &&
      yawm != null &&
      yawm[4] == 'يَوۡمِئِذٍ' &&
      yawm[6] == 'بكسر الميم') {
    return {};
  }
  final i = variants.indexWhere((v) => at(v as List, 8) || at(v, 9));
  variants.removeWhere((v) => at(v as List, 8) || at(v, 9));
  final meta = id == 'duri_abuamr' || id == 'susi'
      ? {'source': 'abuamr_book', 'farshFrom': 'bazzi'}
      : null;
  variants.insertAll(i < 0 ? variants.length : i, [
    [27, 89, 8, 1, 'فَزَعِ', 'f', 'بكسر العين دون تنوين', '', ?meta],
    [27, 89, 9, 1, 'يَوۡمِئِذٍ', 'f', 'بكسر الميم', '', ?meta],
  ]);
  return {'فزع': 2};
}

/// «يُصۡدِرَ» (القصص ٢٣) of Ibn 'Amir, Abu 'Amr and Abu Ja'far: «يَصۡدُرَ» «بفتح
/// الياء وضم الدال», never «وبصاد خالصة» (the user, 2026-12-03).
Map<String, int> yasduru(List variants, String id) {
  if (!const {
    'hisham',
    'ibn_dhakwan',
    'duri_abuamr',
    'susi',
    'ibn_wardan',
    'ibn_jammaz',
  }.contains(id)) {
    return {};
  }
  const text = 'يَصۡدُرَ', how = 'بفتح الياء وضم الدال';
  bool at(List v) => v[0] == 28 && v[1] == 23 && v[2] == 22 && v[5] == 'f';
  final row = variants.cast<List>().where(at).firstOrNull;
  if (row != null) {
    if (row[4] == text && row[6] == how) return {};
    row[4] = text;
    row[6] = how;
    return {'يصدر': 1};
  }
  var i = variants.indexWhere(
    (v) =>
        (v as List)[0] > 28 ||
        v[0] == 28 && (v[1] > 23 || v[1] == 23 && v[2] > 22),
  );
  if (i < 0) i = variants.length;
  variants.insert(i, [
    28,
    23,
    22,
    1,
    text,
    'f',
    how,
    '',
    if (id == 'duri_abuamr' || id == 'susi')
      {'source': 'abuamr_book', 'farshFrom': 'ibn_wardan'},
  ]);
  return {'يصدر': 1};
}

/// Abu 'Amr's «وَيۡكَأَنَّ» and «وَيۡكَأَنَّهُۥ» (القصص ٨٢) under الوقف على مرسوم
/// الخط: his stop on the kaf, «وَيۡكَ», when tested or forced (the user,
/// 2026-12-03).
Map<String, int> abuAmrWayka(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  const how = 'بالوقف على الكاف (وَيۡكَ) اختبارًا أو اضطرارًا';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 28 || v[1] != 82 || (v[2] != 6 && v[2] != 22) || v[5] != 'u') {
      continue;
    }
    final meta = v.length > 8 ? v[8] as Map : <String, dynamic>{};
    if (v[6] == how && v[7] == 'rasm_stop') continue;
    v[4] = '';
    v[6] = how;
    if (v.length > 7) {
      v[7] = 'rasm_stop';
    } else {
      v.add('rasm_stop');
    }
    meta
      ..remove('hamesh')
      ..['stopOnly'] = true
      ..['stopText'] = 'وَيۡكَ';
    if (v.length > 8) {
      v[8] = meta;
    } else {
      v.add(meta);
    }
    n++;
  }
  return n == 0 ? {} : {'ويكأن': n};
}

/// Al-Susi's hamza after the hamzat al-wasl made a madd letter («قَالُواْ
/// ٱوتِنَا»): the waw or ya without the sukun, as Abu Ja'far's (the user,
/// 2026-12-03).
Map<String, int> susiMaddAfterWasl(List variants, String id) {
  if (id != 'susi') return {};
  var n = 0;
  for (final v in variants.cast<List>()) {
    final text = '${v[4]}';
    if (!RegExp('^ٱ[وي]ۡ').hasMatch(text)) continue;
    v[4] = text.replaceFirst('ۡ', '');
    n++;
  }
  return n == 0 ? {} : {'ٱوتنا': n};
}

/// «ءَايَٰتٞ» (العنكبوت ٥٠) read by Abu 'Amr as Hafs, the plural: no farsh
/// (the user, 2026-12-03).
Map<String, int> abuAmrAyatAnkabut(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final before = variants.length;
  variants.removeWhere((v) => (v as List)[0] == 29 && v[1] == 50 && v[2] == 4);
  final n = before - variants.length;
  return n == 0 ? {} : {'ءايت': n};
}

/// «لِٱبۡنِهِۦ» (لقمان ١٣) read by Abu 'Amr as Hafs: no farsh (the user,
/// 2026-12-03).
Map<String, int> abuAmrLibnihi(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final before = variants.length;
  variants.removeWhere((v) => (v as List)[0] == 31 && v[1] == 13 && v[2] == 3);
  final n = before - variants.length;
  return n == 0 ? {} : {'لابنه': n};
}

/// «تُظَٰهِرُونَ» (الأحزاب ٤) of Nafi', Ibn Kathir, Abu 'Amr and Ya'qub as Abu
/// Ja'far's: «تَظَّهَّرُونَ», his description (the user, 2026-12-03).
Map<String, int> tazzahharuna(List variants, String id) {
  if (!const {
    'qalun',
    'warsh',
    'bazzi',
    'qunbul',
    'duri_abuamr',
    'susi',
    'ruways',
    'rawh',
  }.contains(id)) {
    return {};
  }
  const text = 'تَظَّهَّرُونَ',
      how = 'بفتح التاء والظاء والهاء وبتشديد الظاء والهاء وحذف الألف';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 33 || v[1] != 4 || v[2] != 12 || v[5] != 'f') continue;
    if (v[4] == text && v[6] == how) continue;
    v[4] = text;
    v[6] = how;
    if (v.length > 8 && v[8] is Map) {
      (v[8] as Map)['farshFrom'] = 'ibn_wardan';
    }
    n++;
  }
  return n == 0 ? {} : {'تظهرون': n};
}

/// «ٱلنَّبِيُّ إِنَّآ» (الأحزاب ٤٥، ٥٠) of Abu 'Amr as Hafs: his «النبي» has
/// no hamza, so no two hamzas of two words (the user, 2026-12-03).
Map<String, int> abuAmrNabiyyuInna(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final before = variants.length;
  variants.removeWhere(
    (v) =>
        (v as List)[0] == 33 &&
        (v[1] == 45 || v[1] == 50) &&
        v[2] == 2 &&
        v.length > 7 &&
        v[7] == 'tasheel_pair',
  );
  final n = before - variants.length;
  return n == 0 ? {} : {'النبي إنا': n};
}

/// «تُرۡجِي» (الأحزاب ٥١) with the hamza: a farsh, Ibn Kathir's word and
/// description for Abu 'Amr, Ibn 'Amir and Ya'qub too (the user, 2026-12-03).
Map<String, int> turjiu(List variants, String id) {
  if (!const {
    'duri_abuamr',
    'susi',
    'hisham',
    'ibn_dhakwan',
    'ruways',
    'rawh',
  }.contains(id)) {
    return {};
  }
  const text = 'تُرۡجِئُ', how = 'بإبدال الياء همزة مضمومة';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 33 || v[1] != 51 || v[2] != 0 || v[5] == 'u') continue;
    if (v[4] == text && v[5] == 'f' && v[6] == how) continue;
    v[4] = text;
    v[5] = 'f';
    v[6] = how;
    n++;
  }
  return n == 0 ? {} : {'ترجئ': n};
}

/// «مِنسَأَتَهُۥ» (سبأ ١٤) with its hamza an alif for al-Susi as al-Duri: Abu
/// 'Amr's whole, «وَأَبْدِلْهُ إِذْ حَلَا» (the user, 2026-12-03).
Map<String, int> susiMinsatahu(List variants, String id) {
  if (id != 'susi') return {};
  bool at(List v) => v[0] == 34 && v[1] == 14 && v[2] == 12;
  if (variants.cast<List>().any(at)) return {};
  var i = variants.indexWhere(
    (v) =>
        (v as List)[0] > 34 ||
        v[0] == 34 && (v[1] > 14 || v[1] == 14 && v[2] > 12),
  );
  if (i < 0) i = variants.length;
  variants.insert(i, [
    34,
    14,
    12,
    1,
    'مِنسَاتَهُۥۖ',
    'h',
    'بإبدال الهمزة ألفًا',
    'ibdal_single',
    {'source': 'abuamr_book', 'farshFrom': 'ibn_wardan'},
  ]);
  return {'منساته': 1};
}

/// Abu 'Amr's «وَلَقَد صَّدَقَ» (سبأ ٢٠): the dal merged into the sad, his own
/// dal light, not al-Kisa'i's «صَّدَّقَ» (the user, 2026-12-03).
Map<String, int> abuAmrQadSadaqa(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 34 || v[1] != 20 || v[2] != 0 || v[7] != 'idgham_saghir') {
      continue;
    }
    if (v[4] == 'وَلَقَد صَّدَقَ') continue;
    v[4] = 'وَلَقَد صَّدَقَ';
    n++;
  }
  return n == 0 ? {} : {'صدق': n};
}

/// Abu 'Amr's separated madd short: no madd sign on a word's last madd letter
/// (السوسي «تَامُرُونَنَا»، سبأ ٣٣; «تَمۡشِي»، طه ٤٠), the joined letters of
/// «كٓهيعٓصٓ» kept (the user, 2026-12-03).
Map<String, int> abuAmrMunfasilQasr(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  final end = RegExp('([اىيوۥۦ][ً-ْٰ۪۬ٙ]*)ٓ([ۖ-ۜ]?)\$');
  var n = 0;
  for (final v in variants.cast<List>()) {
    final text = '${v[4]}';
    if (!end.hasMatch(text) || '${v[6]}'.contains('مد')) continue;
    v[4] = text.replaceFirstMapped(end, (m) => '${m[1]}${m[2]}');
    n++;
  }
  return n == 0 ? {} : {'المنفصل': n};
}

/// «ٱلتَّنَاوُشُ» (سبأ ٥٢) with its hamza: a farsh as Shu'ba's for Abu 'Amr,
/// Hamza, al-Kisa'i and Khalaf too, never under زيادة الهمزة (the user,
/// 2026-12-03).
Map<String, int> tanaush(List variants, String id) {
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 34 || v[1] != 52 || v[2] != 5 || v[5] != 'h') continue;
    if (!'${v[6]}'.startsWith('بالهمز')) continue;
    v[5] = 'f';
    n++;
  }
  return n == 0 ? {} : {'التناوش': n};
}

/// Abu 'Amr's «يُجۡزَىٰ» (فاطر ٣٦): «بالياء وضمها وفتح الزاي وإبدال الياء الأخيرة ألفًا
/// مقصورة» (the user, 2026-12-03).
Map<String, int> abuAmrYujza(List variants, String id) {
  if (id != 'duri_abuamr' && id != 'susi') return {};
  const how = 'بالياء وضمها وفتح الزاي وإبدال الياء الأخيرة ألفًا مقصورة';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 35 || v[1] != 36 || v[2] != 15 || v[5] != 'f') continue;
    if (v[6] == how) continue;
    v[6] = how;
    n++;
  }
  return n == 0 ? {} : {'يجزى': n};
}

/// «يَخِصِّمُونَ» (يس ٤٩) of Qalun and Abu 'Amr: Abu 'Amr's word, «باختلاس فتح
/// الخاء» (the user, 2026-12-03).
Map<String, int> yakhissimuna(List variants, String id) {
  if (!const {'qalun', 'duri_abuamr', 'susi'}.contains(id)) return {};
  const text = 'يَخ۬صِّمُونَ', how = 'باختلاس فتح الخاء';
  var n = 0;
  for (final v in variants.cast<List>()) {
    if (v[0] != 36 || v[1] != 49 || v[2] != 7 || v[5] != 'f') continue;
    if (v[4] == text && v[6] == how) continue;
    v[4] = text;
    v[6] = how;
    n++;
  }
  return n == 0 ? {} : {'يخصمون': n};
}

/// Ruways's «فَثَمَّهۡ» (البقرة ١١٥) at the stop, as his three «ثَمَّهۡ»: «وَذُوْ
/// نُدْبَةٍ مَعْ ثَمَّ طِبْ» (the Durrah 48; the user, 2026-12-06). The builder
/// took «ثَمَّ» alone, not with its fa.
Map<String, int> ruwaysFathamma(List variants, String id) {
  if (id != 'ruways') return const {};
  final rows = variants.cast<List>();
  if (rows.any(
    (v) =>
        v[0] == 2 &&
        v[1] == 115 &&
        v[2] == 5 &&
        v.length > 7 &&
        v[7] == 'ha_sakt',
  )) {
    return const {};
  }
  final i = rows.indexWhere(
    (v) =>
        (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
        2 * 1000000 + 115 * 1000 + 5,
  );
  variants.insert(i < 0 ? variants.length : i, [
    2,
    115,
    5,
    1,
    '',
    'u',
    'بإلحاق هاء السكت وقفًا فقط',
    'ha_sakt',
    {
      'source': 'yaqub_usul_pdf',
      'sourcePage': 31,
      'stopOnly': true,
      'stopText': 'فَثَمَّهۡ',
      'ways': ['إلحاق هاء السكت عند الوقف، دون الوصل'],
    },
  ]);
  return const {'fathamma': 1};
}

/// Ya'qub's «فَلِمَهۡ» and «فَبِمَهۡ» at the stop, as his «لِمَهۡ» and «بِمَهۡ»:
/// «وَقِفْ يَا أَبَهْ بِالْهَا أَلَا حُمْ وَلِمْ حَلَا / وَسَائِرُهَا كَالْبَزِّ» (the
/// Durrah 46، 47; the user, 2026-12-06). The builder took them without the fa.
Map<String, int> yaqubFalima(List variants, String id) {
  if (id != 'ruways' && id != 'rawh') return const {};
  final rows = variants.cast<List>();
  var n = 0;
  for (final (s, a, w, stop) in const [
    (2, 91, 21, 'فَلِمَهۡ'),
    (3, 66, 7, 'فَلِمَهۡ'),
    (3, 183, 23, 'فَلِمَهۡ'),
    (5, 18, 8, 'فَلِمَهۡ'),
    (15, 54, 6, 'فَبِمَهۡ'),
  ]) {
    if (rows.any(
      (v) =>
          v[0] == s &&
          v[1] == a &&
          v[2] == w &&
          v.length > 7 &&
          v[7] == 'ha_sakt',
    )) {
      continue;
    }
    final key = s * 1000000 + a * 1000 + w;
    final i = rows.indexWhere(
      (v) =>
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) > key,
    );
    variants.insert(i < 0 ? variants.length : i, [
      s,
      a,
      w,
      1,
      '',
      'u',
      'بإلحاق هاء السكت وقفًا فقط',
      'ha_sakt',
      {
        'source': 'yaqub_usul_pdf',
        'sourcePage': 31,
        'stopOnly': true,
        'stopText': stop,
        'ways': ['إلحاق هاء السكت عند الوقف، دون الوصل'],
      },
    ]);
    n++;
  }
  return n == 0 ? const {} : {'falima': n};
}

/// Ruways's light nun, quiet and hidden, before the ba turned (نَذۡهَبَنۢ بِكَ):
/// «خَفَّفُوا طُلَا / يَغُرَّنْكَ يَحْطِمْ نَذْهَبَ اوْ نُرِيَنْكَ يَسْـتَخِفَّنْ» (the
/// Durrah 92، 93; the user, 2026-12-06).
Map<String, int> ruwaysLightNun(List variants, String id) {
  if (id != 'ruways') return const {};
  const told = {
    '3:196:1': ('يَغُرَّنكَ', 'بإسكان النون وإخفائها'),
    '27:18:13': ('يَحْطِمَنكُمْ', 'بإسكان النون وإخفائها'),
    '30:60:6': ('يَسْتَخِفَّنكَ', 'بإسكان النون وإخفائها'),
    '43:41:1': ('نَذۡهَبَنۢ', 'بإسكان النون الأخيرة مع إقلابها'),
    '43:42:1': ('نُرِيَنكَ', 'بإسكان النون الثانية وإخفائها'),
  };
  var n = 0;
  for (final v in variants.cast<List>()) {
    final t = told['${v[0]}:${v[1]}:${v[2]}'];
    if (t == null || v[5] != 'f') continue;
    if (v[4] == t.$1 && v[6] == t.$2) continue;
    v[4] = t.$1;
    v[6] = t.$2;
    n++;
  }
  return n == 0 ? const {} : {'lightNun': n};
}

/// Ya'qub's «يَكُن فِتۡنَتَهُمۡ» (الأنعام ٢٣) as Hamza's and al-Kisa'i's, the
/// ya and the open ta, one row of the two words (the user, 2026-12-06).
Map<String, int> yaqubFitnatahum(List variants, String id) {
  if (id != 'ruways' && id != 'rawh') return const {};
  final rows = variants.cast<List>();
  final row = [
    6,
    23,
    2,
    2,
    'يَكُن فِتۡنَتَهُمۡ',
    'f',
    'الأولى بالياء، والثانية بفتح التاء',
    '',
    {'farshFrom': 'duri_kisai'},
  ];
  final i = rows.indexWhere(
    (v) => v[0] == 6 && v[1] == 23 && v[2] == 2 && v[5] == 'f',
  );
  if (i >= 0 && jsonEncode(rows[i]) == jsonEncode(row)) return const {};
  if (i >= 0) {
    rows[i]
      ..clear()
      ..addAll(row);
  } else {
    final at = rows.indexWhere(
      (v) => (v[0] as int) * 1000 + (v[1] as int) > 6023,
    );
    variants.insert(at < 0 ? variants.length : at, row);
  }
  return const {'fitnatahum': 1};
}

/// Rawh's «لِّعِبَادِي ٱلَّذِينَ» (إبراهيم ٣١) with the ya of the idafa quiet, as
/// Hamza's and al-Kisa'i's taken from his (the user, 2026-12-06).
Map<String, int> rawhLiibadi(List variants, String id) {
  if (id != 'rawh') return const {};
  for (final v in variants.cast<List>()) {
    if (v[0] != 14 || v[1] != 31 || v[2] != 1 || v[7] != 'ya_idafa') continue;
    if (v[4] == 'لِّعِبَادِي' && v[6] == 'بإسكان ياء الإضافة') return const {};
    v[4] = 'لِّعِبَادِي';
    v[6] = 'بإسكان ياء الإضافة';
    return const {'liibadi': 1};
  }
  return const {};
}

/// «كِلۡتَا»'s two faces at the stop (الكهف ٣٣), [lean] the imala or the
/// taqlil: its alif leaned as the feminine's, or opened as the dual's, the
/// preferred (the user, 2026-12-06).
List<String> kiltaWays(String lean) => [
  '$lean إذا اعتبرنا ألفها للتأنيث',
  'الفتح إذا اعتبرنا ألفها للتثنية، وهو الأرجح',
];

/// Abu 'Amr's «كِلۡتَا» at the stop by the taqlil or the opening, and Warsh's
/// added as his.
Map<String, int> kilta(List variants, String id) {
  if (const {'duri_abuamr', 'susi'}.contains(id)) {
    for (final v in variants.cast<List>()) {
      if (v[0] != 18 || v[1] != 33 || v[2] != 0 || v[5] != 'u') continue;
      final ways = kiltaWays('التقليل');
      v[6] = 'وقفًا بوجهين: ${ways.join('، أو ')}';
      v[8] = {...(v[8] as Map), 'ways': ways};
    }
    return const {'kilta': 1};
  }
  if (id != 'warsh') return const {};
  final rows = variants.cast<List>();
  final ways = kiltaWays('التقليل');
  final description = 'وقفًا بوجهين: ${ways.join('، أو ')}';
  if (rows.any(
    (v) => v[0] == 18 && v[1] == 33 && v[2] == 0 && v[6] == description,
  )) {
    return const {};
  }
  final i = rows.indexWhere(
    (v) =>
        (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
        18 * 1000000 + 33 * 1000,
  );
  variants.insert(i < 0 ? variants.length : i, [
    18,
    33,
    0,
    1,
    '',
    'u',
    description,
    'taqlil_stop',
    {'stopOnly': true, 'ways': ways},
  ]);
  return const {'kilta': 1};
}

/// Warsh's «أُذۡن» with its dhal quiet, as Qalun's, every place (المائدة ٤٥،
/// التوبة ٦١، لقمان ٧، الحاقة ١٢): with the naql where the hamza's vowel moves
/// onto the letter before it (وَالُاذْنَ بِالُاذْنِ، قُلُ اذْنُ) (the user, 2026-12-06).
Map<String, int> warshUdhn(List variants, String id) {
  if (id != 'warsh') return const {};
  const places = [
    (5, 45, 10, 'وَالُاذْنَ', true),
    (5, 45, 11, 'بِالُاذْنِ', true),
    (9, 61, 6, 'أُذۡنٞۖ', false),
    (9, 61, 8, 'اُذْنُ', true),
    (31, 7, 11, 'أُذۡنَيۡهِ', false),
    (69, 12, 4, 'أُذۡنٞ', false),
  ];
  final rows = variants.cast<List>();
  var n = 0;
  for (final (s, a, w, text, naql) in places) {
    final description = naql ? 'بإسكان الذال مع النقل' : 'بإسكان الذال';
    final old = rows
        .where((v) => v[0] == s && v[1] == a && v[2] == w && v[5] == 'f')
        .firstOrNull;
    if (old != null) {
      if (old[4] == text && old[6] == description) continue;
      old[4] = text;
      old[6] = description;
      n++;
      continue;
    }
    final i = rows.indexWhere(
      (v) =>
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >=
          s * 1000000 + a * 1000 + w,
    );
    variants.insert(i < 0 ? variants.length : i, [
      s,
      a,
      w,
      1,
      text,
      'f',
      description,
      '',
      {'farshFrom': 'qalun'},
    ]);
    n++;
  }
  return {if (n > 0) 'udhn': n};
}

/// Abu 'Amr reads «جِبۡرِيلَ» as Hafs in its three places (البقرة ٩٧، ٩٨،
/// التحريم ٤): no farsh, the Hafs text kept (the user, 2026-12-06).
Map<String, int> abuAmrJibril(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  final before = variants.length;
  variants.removeWhere(
    (r) =>
        r is List &&
        r[5] == 'f' &&
        '${r[4]}'.contains('جَبۡرَئِيل') &&
        const {
          '2:97:4',
          '2:98:6',
          '66:4:14',
        }.contains('${r[0]}:${r[1]}:${r[2]}'),
  );
  final n = before - variants.length;
  return n == 0 ? const {} : {'abuAmrJibril': n};
}

/// Al-Susi's big idgham of «وَٱلصَّٰٓفَّٰتِ صَفّٗا، فَٱلزَّٰجِرَٰتِ زَجۡرٗا،
/// فَٱلتَّٰلِيَٰتِ ذِكۡرًا» (الصافات ١-٣): the words alone in the band, no «بالمد
/// المشبع» beside them; «وَٱلذَّٰرِيَٰتِ ذَرۡوٗا» (الذاريات ١) too; Hamza's kept
/// (the user, 2026-12-07).
Map<String, int> susiSaffat(List variants, String id) {
  if (id != 'susi') return const {};
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        (v[0] == 37 && (v[1] as int) <= 3 || v[0] == 51 && v[1] == 1) &&
        v.length > 8 &&
        v[7] == 'idgham_kabir' &&
        (v[8] as Map).remove('bandNote') != null) {
      n++;
    }
  }
  return n == 0 ? const {} : {'susiSaffat': n};
}

/// Al-Susi's «ٱلۡفَجۡر لَّمۡ» (القدر ٥، البينة ١), the two surahs joined without the
/// basmala: the ra merged into the lam, told under الإدغام الكبير (the user,
/// 2026-12-07).
Map<String, int> susiFajrLam(List variants, String id) {
  if (id != 'susi') return const {};
  var n = 0;
  for (final (s, a, w, noBand) in const [(97, 5, 4, false), (98, 1, 0, true)]) {
    if (variants.any(
      (v) =>
          v is List &&
          v[0] == s &&
          v[1] == a &&
          v[2] == w &&
          v.length > 7 &&
          v[7] == 'idgham_kabir',
    )) {
      continue;
    }
    var at = variants.indexWhere(
      (v) =>
          v is List &&
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >=
              s * 1000000 + a * 1000 + w,
    );
    if (at < 0) at = variants.length;
    variants.insert(at, [
      s,
      a,
      w,
      1,
      '',
      'u',
      'بالإدغام الكبير',
      'idgham_kabir',
      {
        'source': 'abuamr_book',
        'context': 'ٱلۡفَجۡرِ لَمۡ',
        if (noBand) 'noBand': true,
      },
    ]);
    n++;
  }
  return n == 0 ? const {} : {'susiFajrLam': n};
}

/// Abu Amr's «أَكۡرَمَنِۦ» and «أَهَٰنَنِۦ» (الفجر ١٥، ١٦): the added ya joined by
/// khulf, dropped at the stop (the user, 2026-12-07).
Map<String, int> abuAmrAkramani(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  const desc = 'بإثبات الياء الزائدة وصلًا بخلف عنه، وحذفها وقفًا';
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 89 &&
        (v[1] == 15 && v[2] == 10 || v[1] == 16 && v[2] == 9) &&
        v[7] == 'ya_zaida' &&
        (v[6] != desc || v[4] != '')) {
      v[6] = desc;
      // Drawn as Hafs, without the small ya, shaded (the user, 2026-12-07).
      v[4] = '';
      (v[8] as Map)['ways'] = [
        'إثبات الياء وصلًا بخلف عنه',
        'حذف الياء وقفًا',
      ];
      n++;
    }
  }
  return n == 0 ? const {} : {'abuAmrAkramani': n};
}

/// Abu Amr's ayah ends leaned before «ٱلَّذِي» (ٱلۡأَعۡلَى، ٱلۡأَشۡقَى، ٱلۡأَتۡقَى:
/// الأعلى ١، ١١، الليل ١٥، ١٧): the alif gone joined, at the stop alone, no
/// sign under it (the user, 2026-12-07).
Map<String, int> abuAmrStopTaqlil(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  const places = {(87, 1, 3), (87, 11, 1), (92, 15, 3), (92, 17, 1)};
  var n = 0;
  for (final v in variants) {
    if (v is! List || v[5] != 'u' || v[6] != 'بالتقليل') continue;
    if (!places.contains((v[0], v[1], v[2]))) continue;
    v[6] = 'بالتقليل وقفًا';
    while (v.length < 8) {
      v.add('');
    }
    if (v.length > 8) {
      (v[8] as Map)['stopOnly'] = true;
    } else {
      v.add({'stopOnly': true});
    }
    n++;
  }
  return n == 0 ? const {} : {'abuAmrStopTaqlil': n};
}

/// Al-Duri's imala of «ٱلنَّاسِ» in the genitive alone: none where it is raised
/// or set up (يَقُومُ ٱلنَّاسُ، المطففين ٦, and ten more) (the user, 2026-12-07).
Map<String, int> duriNasNotMajrur(List variants, String id, Map quran) {
  if (id != 'duri_abuamr') return const {};
  final words = <String, String>{
    for (final a in quran['ayahs'] as List)
      for (final (i, w) in (a[4] as String).split(' ').indexed)
        '${a[0]}:${a[1]}:$i': w,
  };
  final before = variants.length;
  variants.removeWhere((v) {
    if (v is! List || v[5] != 'u' || !'${v[6]}'.contains('إمالة')) {
      return false;
    }
    final w = words['${v[0]}:${v[1]}:${v[2]}'] ?? '';
    final bare = w.replaceAll(RegExp('[ً-ٰۖ-ۭ]'), '').replaceAll('ٱ', 'ا');
    return bare.endsWith('الناس') && !w.contains('سِ');
  });
  final n = before - variants.length;
  return n == 0 ? const {} : {'duriNasNotMajrur': n};
}

/// Abu Amr's «يَرَىٰ» (النازعات ٣٦): his alif after a ra leaned whole, «بإمالة
/// الألف», told under الإمالة, not التقليل (the user, 2026-12-07).
Map<String, int> abuAmrYara(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 79 &&
        v[1] == 36 &&
        v[2] == 3 &&
        v[5] == 'u' &&
        v[6] == 'بالتقليل') {
      v[6] = 'بإمالة الألف';
      n++;
    }
  }
  return n == 0 ? const {} : {'abuAmrYara': n};
}

/// Abu Amr's «طُوَىٰ» (النازعات ١٦), «ٱذۡهَبۡ» after it: leaned at the stop
/// alone, as Warsh's, no sign under it joined (the user, 2026-12-07).
Map<String, int> abuAmrTuwa(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 79 &&
        v[1] == 16 &&
        v[2] == 5 &&
        v[5] == 'u' &&
        v[6] == 'بالتقليل') {
      v[6] = 'بالتقليل وقفًا';
      if (v.length > 8) {
        (v[8] as Map)['stopOnly'] = true;
      } else {
        while (v.length < 8) {
          v.add('');
        }
        v.add({'stopOnly': true});
      }
      n++;
    }
  }
  return n == 0 ? const {} : {'abuAmrTuwa': n};
}

/// Abu Amr's «وُقِّتَتۡ» (المرسلات ١١) on Hafs's alif: the small waw over the
/// alif and the damma over the waw (the user, 2026-12-07).
Map<String, int> abuAmrUqqitat(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  const drawn = 'اُࣳقِّتَتۡ';
  // One wording for both narrators (the user, 2026-12-07).
  const desc = 'بإبدال الهمزة واوًا';
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 77 &&
        v[1] == 11 &&
        v[2] == 2 &&
        v[5] == 'f' &&
        (v[4] != drawn || v[6] != desc || v[7] != 'reviewed_farsh')) {
      v[4] = drawn;
      v[6] = desc;
      // A farsh though worded as the ibdal, told in the hamesh.
      v[7] = 'reviewed_farsh';
      n++;
    }
  }
  return n == 0 ? const {} : {'abuAmrUqqitat': n};
}

/// «وَإِسۡتَبۡرَقٖ» (الإنسان ٢١) of Abu Amr, Ibn Amir, Abu Ja'far and Ya'qub: «بتنوين
/// القاف بالكسر», one drawing (the user, 2026-12-07).
Map<String, int> istabraqin(List variants, String id) {
  if (!const {
    'duri_abuamr',
    'susi',
    'hisham',
    'ibn_dhakwan',
    'ibn_wardan',
    'ibn_jammaz',
    'rawh',
    'ruways',
  }.contains(id)) {
    return const {};
  }
  const drawn = 'وَإِسۡتَبۡرَقٖ';
  const desc = 'بتنوين القاف بالكسر';
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 76 &&
        v[1] == 21 &&
        v[2] == 4 &&
        v[3] == 1 &&
        v[5] == 'f' &&
        (v[4] != drawn || v[6] != desc)) {
      v[4] = drawn;
      v[6] = desc;
      n++;
    }
  }
  return n == 0 ? const {} : {'istabraqin': n};
}

/// «سَلَٰسِلَا۠» (الإنسان ٤) of Abu Amr and Rawh: «بحذف التنوين وصلًا وبالألف وقفًا»,
/// the alif under the oval zero, read at the stop alone (the user,
/// 2026-12-07).
Map<String, int> salasila(List variants, String id) {
  if (!const {'duri_abuamr', 'susi', 'rawh'}.contains(id)) return const {};
  const drawn = 'سَلَٰسِلَا۠';
  const desc = 'بحذف التنوين وصلًا وبالألف وقفًا';
  bool here(Object? v) =>
      v is List && v[0] == 76 && v[1] == 4 && v[2] == 3 && v[5] == 'f';
  var n = 0;
  for (final v in variants.where(here).cast<List>()) {
    if (v[4] != drawn || v[6] != desc) {
      v[4] = drawn;
      v[6] = desc;
      n++;
    }
  }
  if (!variants.any(here)) {
    var at = variants.indexWhere(
      (v) =>
          v is List &&
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
              76004003,
    );
    if (at < 0) at = variants.length;
    variants.insert(at, [
      76,
      4,
      3,
      1,
      drawn,
      'f',
      desc,
      '',
      if (id != 'rawh') {'source': 'abuamr_book'},
    ]);
    n++;
  }
  return n == 0 ? const {} : {'salasila': n};
}

/// Abu Amr's ayah ends of القيامة ٣١-٣٩ (صَلَّىٰ، وَتَوَلَّىٰ، يَتَمَطَّىٰٓ، فَأَوۡلَىٰ،
/// يُمۡنَىٰ، فَسَوَّىٰ، وَٱلۡأُنثَىٰٓ): leaned joined too, no sakin after them;
/// «سُدًى» with its tanween at the stop alone. And his «تُمۡنَىٰ» drawn plain (the
/// user, 2026-12-07).
Map<String, int> abuAmrQiyamaTaqlil(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  const places = {
    '75:31:3',
    '75:32:2',
    '75:33:4',
    '75:34:2',
    '75:35:3',
    '75:37:5',
    '75:38:4',
    '75:39:4',
    '75:40:6',
  };
  var n = 0;
  for (final v in variants) {
    if (v is! List || v[5] != 'u') continue;
    if (!places.contains('${v[0]}:${v[1]}:${v[2]}')) continue;
    if (v[6] == 'بالتقليل وقفًا') {
      v[6] = 'بالتقليل';
      if (v.length > 8) (v[8] as Map).remove('stopOnly');
      n++;
    }
  }
  for (final v in variants) {
    if (v is List &&
        v[0] == 75 &&
        v[1] == 37 &&
        v[2] == 5 &&
        v[5] == 'f' &&
        v[4] != 'تُمۡنَىٰ') {
      v[4] = 'تُمۡنَىٰ';
      n++;
    }
  }
  return n == 0 ? const {} : {'abuAmrQiyamaTaqlil': n};
}

/// Abu Amr's «أَن لَّن» (المزمل ٢٠) as Hafs's: no farsh, not «أَلَّن» (the
/// user, 2026-12-07).
Map<String, int> abuAmrAnLan(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  final before = variants.length;
  variants.removeWhere(
    (v) =>
        v is List &&
        v[0] == 73 &&
        v[1] == 20 &&
        (v[2] == 20 || v[2] == 21) &&
        v[5] == 'f',
  );
  final n = before - variants.length;
  return n == 0 ? const {} : {'abuAmrAnLan': n};
}

/// «وَنِصۡفِهِۦ وَثُلُثِهِۦ» (المزمل ٢٠): «... وكسر الهاء» without «والياء», its
/// silah told by the rasm (the user, 2026-12-07).
Map<String, int> nisfihi(List variants) {
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 73 &&
        v[1] == 20 &&
        (v[2] == 9 || v[2] == 10) &&
        v[5] == 'f' &&
        '${v[6]}'.endsWith('وكسر الهاء والياء')) {
      final s = '${v[6]}';
      v[6] = s.substring(0, s.length - ' والياء'.length);
      n++;
    }
  }
  return n == 0 ? const {} : {'nisfihi': n};
}

/// «وِطَآءٗ» (المزمل ٦) of Abu Amr and Ibn Amir: its alif in the body of the
/// word, not the dagger one (the user, 2026-12-07).
Map<String, int> wita(List variants) {
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 73 &&
        v[1] == 6 &&
        v[2] == 5 &&
        v[5] == 'f' &&
        v[4] != 'وِطَآءٗ') {
      v[4] = 'وِطَآءٗ';
      n++;
    }
  }
  return n == 0 ? const {} : {'wita': n};
}

/// «يَسۡلُكۡهُ» (الجن ١٧) read «نَسۡلُكۡهُ»: «بالنون» alone, «دون صلة للهاء» dropped,
/// one line with Nafi' and Abu Ja'far (the user, 2026-12-07).
Map<String, int> naslukhu(List variants) {
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 72 &&
        v[1] == 17 &&
        v[2] == 7 &&
        v[5] == 'f' &&
        v[6] == 'بالنون دون صلة للهاء') {
      v[4] = 'نَسۡلُكۡهُ';
      v[6] = 'بالنون';
      n++;
    }
  }
  return n == 0 ? const {} : {'naslukhu': n};
}

/// Abu Amr's «وَأَن لَّوِ» (الجن ١٦): «بفصلهما رسمًا كما في المصحف البصري»,
/// his own city's mushaf (the user, 2026-12-07).
Map<String, int> abuAmrAnLaw(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 72 &&
        v[1] == 16 &&
        v[2] == 0 &&
        v[5] == 'f' &&
        '${v[6]}'.contains('المصحف المدني')) {
      v[6] = '${v[6]}'.replaceAll('المصحف المدني', 'المصحف البصري');
      n++;
    }
  }
  return n == 0 ? const {} : {'abuAmrAnLaw': n};
}

/// «مَالِيَهۡۜ هَلَكَ» (الحاقة ٢٨-٢٩) of those with its two faces: Abu Amr,
/// Ibn Amir, Asim, al-Kisa'i, Abu Ja'far and Khalaf: told in the hamesh and
/// under ترك السكت alike, the word coloured (the user, 2026-12-07).
Map<String, int> maliyah(List variants, String id) {
  if (!const {
    'duri_abuamr',
    'susi',
    'hisham',
    'ibn_dhakwan',
    'shubah',
    'ibn_wardan',
    'ibn_jammaz',
    'duri_kisai',
    'abul_harith',
    'idris',
    'ishaq',
  }.contains(id)) {
    return const {};
  }
  const desc =
      'بوجهين: ترك السكت مع الإدغام؛ أو الإظهار مع سكتة لطيفة على هاء «مَالِيَهۡ»';
  Map<String, Object> meta(bool hamesh) => {
    'context': 'مَالِيَهۡۜ هَلَكَ',
    if (hamesh) 'hamesh': true,
    'ways': ['ترك السكت مع الإدغام', 'الإظهار مع سكتة لطيفة على الهاء'],
  };
  bool here(Object? v, bool hamesh) =>
      v is List &&
      v[0] == 69 &&
      v[1] == 28 &&
      v[2] == 3 &&
      v.length > 7 &&
      v[7] == 'no_sakt' &&
      (v.length > 8 && (v[8] as Map)['hamesh'] == true) == hamesh;
  var n = 0;
  // Drawn with Hafs's small sin, its sakt one of the two faces.
  const drawn = 'مَالِيَهۡۜ';
  for (final v in variants) {
    if ((here(v, true) || here(v, false)) && (v as List)[4] != drawn) {
      v[4] = drawn;
      n++;
    }
  }
  for (final hamesh in [true, false]) {
    if (variants.any((v) => here(v, hamesh))) continue;
    var at = variants.indexWhere(
      (v) =>
          v is List &&
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
              69028003,
    );
    if (at < 0) at = variants.length;
    variants.insert(at, [
      69,
      28,
      3,
      1,
      drawn,
      'u',
      desc,
      'no_sakt',
      meta(hamesh),
    ]);
    n++;
  }
  // «هَلَكَ» shaded with it, the sakt between the two (the user, 2026-12-07).
  for (final v in variants) {
    if (v is List &&
        v[0] == 69 &&
        v[1] == 29 &&
        v[2] == 0 &&
        v.length > 8 &&
        v[7] == 'no_sakt' &&
        (v[8] as Map)['ways'] == null) {
      v[8] = meta(false);
      n++;
    }
  }
  if (!variants.any(
    (v) =>
        v is List &&
        v[0] == 69 &&
        v[1] == 29 &&
        v[2] == 0 &&
        v.length > 7 &&
        v[7] == 'no_sakt',
  )) {
    var at = variants.indexWhere(
      (v) =>
          v is List &&
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >=
              69029000,
    );
    if (at < 0) at = variants.length;
    variants.insert(at, [
      69,
      29,
      0,
      1,
      'هَلَكَ',
      'u',
      desc,
      'no_sakt',
      meta(false),
    ]);
    n++;
  }
  return n == 0 ? const {} : {'maliyah': n};
}

/// Abu Amr's «أَبۡصَٰرُهُمۡ» (القلم ٤٣) with the ra raised: no imala; his imala on
/// «بِأَبۡصَٰرِهِمۡ» (القلم ٥١), as in its other ten places with the kasra (the
/// user, 2026-12-07).
Map<String, int> abuAmrAbsarihim(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  var n = 0;
  final before = variants.length;
  variants.removeWhere(
    (v) =>
        v is List &&
        v[0] == 68 &&
        v[1] == 43 &&
        v[2] == 1 &&
        v[5] == 'u' &&
        '${v[6]}'.contains('إمالة'),
  );
  n += before - variants.length;
  if (!variants.any(
    (v) =>
        v is List && v[0] == 68 && v[1] == 51 && v[2] == 5 && v[5] == 'u',
  )) {
    var at = variants.indexWhere(
      (v) =>
          v is List &&
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
              68051005,
    );
    if (at < 0) at = variants.length;
    variants.insert(at, [
      68,
      51,
      5,
      1,
      '',
      'u',
      'بإمالة الألف',
      '',
      {'source': 'abuamr_book', 'book': 'kharouf'},
    ]);
    n++;
  }
  return n == 0 ? const {} : {'abuAmrAbsarihim': n};
}

/// Abu Amr's «هَل تَّرَىٰ» (الملك ٣، الحاقة ٨): the lam merged in the ta, his
/// small idgham, al-Duri and al-Susi alike: «وَهَلْ تَرَى الْإِدْغَامُ حُبَّ» (the
/// user, 2026-12-07).
Map<String, int> abuAmrHalTara(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  var n = 0;
  for (final (s, a, w, text) in const [
    (67, 3, 14, 'هَل تَّرَىٰ'),
    (69, 8, 0, 'فَهَل تَّرَىٰ'),
  ]) {
    if (variants.any(
      (v) =>
          v is List &&
          v[0] == s &&
          v[1] == a &&
          v[2] == w &&
          v[7] == 'idgham_saghir',
    )) {
      continue;
    }
    var at = variants.indexWhere(
      (v) =>
          v is List &&
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
              s * 1000000 + a * 1000 + w,
    );
    if (at < 0) at = variants.length;
    variants.insert(at, [
      s,
      a,
      w,
      2,
      text,
      'u',
      'بإدغام اللام في التاء',
      'idgham_saghir',
      {'source': 'abuamr_book'},
    ]);
    n++;
  }
  return n == 0 ? const {} : {'abuAmrHalTara': n};
}

/// Abu Amr's «وَأَكُونَ» (المنافقون ١٠): «بواو بعد الكاف ونصب النون», the waw a
/// small one between the kaf and the nun (the user, 2026-12-07).
Map<String, int> abuAmrAkuna(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  const drawn = 'وَأَكُۥنَ';
  const desc = 'بواو بعد الكاف ونصب النون';
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 63 &&
        v[1] == 10 &&
        v[2] == 18 &&
        v[5] == 'f' &&
        (v[4] != drawn || v[6] != desc)) {
      v[4] = drawn;
      v[6] = desc;
      n++;
    }
  }
  return n == 0 ? const {} : {'abuAmrAkuna': n};
}

/// «أَنصَارَ ٱللَّهِ» (الصف ١٤) read «أَنصَارٗا لِّلَّهِ»: «بتنوين الراء بالفتح،
/// وبحذف الألف وتشديد اللام مع كسرها», Abu Ja'far's for all its readers
/// (the user, 2026-12-07).
Map<String, int> ansaran(List variants) {
  const desc = 'بتنوين الراء بالفتح، وبحذف الألف وتشديد اللام مع كسرها';
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 61 &&
        v[1] == 14 &&
        v[2] == 4 &&
        v[5] == 'f' &&
        '${v[6]}'.contains('وإثبات الألف')) {
      v[6] = desc;
      n++;
    }
  }
  return n == 0 ? const {} : {'ansaran': n};
}

/// «مُتِمُّ نُورِهِۦ» (الصف ٨) read «مُتِمّٞ نُّورَهُۥ»: one row of the two words,
/// one wording for all its readers (the user, 2026-12-07).
Map<String, int> mutimmun(List variants, String id) {
  if (!const {
    'qalun',
    'warsh',
    'duri_abuamr',
    'susi',
    'hisham',
    'ibn_dhakwan',
    'shubah',
    'ibn_wardan',
    'ibn_jammaz',
    'rawh',
    'ruways',
  }.contains(id)) {
    return const {};
  }
  const drawn = 'مُتِمّٞ نُّورَهُۥ';
  const desc =
      'بتنوين الميم بالضم في الأولى، وبالإدغام في النون وفتح الراء وضم الهاء في الثانية';
  bool here(Object? v) =>
      v is List &&
      v[0] == 61 &&
      v[1] == 8 &&
      (v[2] == 6 || v[2] == 7) &&
      v[5] == 'f';
  final rows = variants.where(here).cast<List>().toList();
  if (rows.length == 1 &&
      rows.single[2] == 6 &&
      rows.single[3] == 2 &&
      rows.single[4] == drawn &&
      rows.single[6] == desc) {
    return const {};
  }
  final at = rows.isEmpty ? variants.length : variants.indexOf(rows.first);
  final keep = rows.isEmpty
      ? <Object?>[61, 8, 6, 2, drawn, 'f', desc]
      : rows.first;
  variants.removeWhere(here);
  keep
    ..[2] = 6
    ..[3] = 2
    ..[4] = drawn
    ..[6] = desc;
  variants.insert(at.clamp(0, variants.length), keep);
  return {'mutimmun': 1};
}

/// Abu Amr's «ٱلنَّارِ» leaned where its row was missing (السجدة ٢٠، الحشر ١٧),
/// as in its other 68 places (the user, 2026-12-07).
Map<String, int> abuAmrNar(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  var n = 0;
  for (final (s, a, w) in const [(32, 20, 16), (59, 17, 4)]) {
    if (variants.any(
      (v) =>
          v is List && v[0] == s && v[1] == a && v[2] == w && v[5] == 'u',
    )) {
      continue;
    }
    var at = variants.indexWhere(
      (v) =>
          v is List &&
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
              s * 1000000 + a * 1000 + w,
    );
    if (at < 0) at = variants.length;
    variants.insert(at, [
      s,
      a,
      w,
      1,
      '',
      'u',
      'بإمالة الألف',
      '',
      {'source': 'abuamr_book', 'book': 'kharouf'},
    ]);
    n++;
  }
  return n == 0 ? const {} : {'abuAmrNar': n};
}

/// Abu Amr's «جِدَارٍ» (الحشر ١٤): «بكسر الجيم وفتح الدال مع إثبات الألف»,
/// its alif leaned told under الإمالة, the dal in the imala's colour (the
/// user, 2026-12-07).
Map<String, int> jidar(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  const desc = 'بكسر الجيم وفتح الدال مع إثبات الألف';
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 59 &&
        v[1] == 14 &&
        v[2] == 10 &&
        v[5] == 'f') {
      // The iqlab's small mim under the ra, the next word's ba (بَأۡسُهُم).
      final drawn = (v[4] as String).replaceAll('ۢ', 'ۭ');
      if (v[6] != desc || v[4] != drawn) {
        v[6] = desc;
        v[4] = drawn;
        n++;
      }
    }
  }
  if (!variants.any(
    (v) =>
        v is List && v[0] == 59 && v[1] == 14 && v[2] == 10 && v[5] == 'u',
  )) {
    final at = variants.indexWhere(
      (v) => v is List && v[0] == 59 && v[1] == 14 && v[2] == 10,
    );
    variants.insert(at < 0 ? variants.length : at + 1, [
      59,
      14,
      10,
      1,
      '',
      'u',
      'بإمالة الألف',
      '',
      {'source': 'abuamr_book', 'book': 'kharouf'},
    ]);
    n++;
  }
  return n == 0 ? const {} : {'jidar': n};
}

/// «بِمَآ ءَاتَىٰكُمۡ» (الحديد ٢٣): Abu Amr's «أَتَىٰكُمۡ» «بحذف الألف الأولى بعد
/// الهمزة» (the user, 2026-12-07).
Map<String, int> atakum(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  const desc = 'بحذف الألف الأولى بعد الهمزة';
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 57 &&
        v[1] == 23 &&
        v[2] == 8 &&
        v[5] == 'f' &&
        v[6] != desc) {
      v[6] = desc;
      n++;
    }
  }
  return n == 0 ? const {} : {'atakum': n};
}

/// «وَلَا تَأۡثِيمٞ» (الطور ٢٣): Abu Amr as Ibn Kathir, «تَأۡثِيمَ» «بفتح الميم
/// دون تنوين»; al-Susi's «تَاثِيمَ» with his ibdal row, one line «والإبدال
/// للسوسي» (the user, 2026-12-07).
Map<String, int> taathim(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  const desc = 'بفتح الميم دون تنوين';
  final drawn = id == 'susi' ? 'تَاثِيمَ' : 'تَأۡثِيمَ';
  var n = 0;
  bool here(Object? v) => v is List && v[0] == 52 && v[1] == 23 && v[2] == 7;
  for (final v in variants.where(here).cast<List>()) {
    final farsh = v[6] == desc || (v[6] as String).contains('فتح الميم');
    if (farsh && (v[5] != 'f' || v[4] != drawn || v[6] != desc)) {
      v[5] = 'f';
      v[4] = drawn;
      v[6] = desc;
      n++;
    }
    if (v[7] == 'ibdal_single' && v[4] != drawn) {
      v[4] = drawn;
      n++;
    }
  }
  return n == 0 ? const {} : {'taathim': n};
}

/// «لَا يَلِتۡكُم» (الحجرات ١٤): Abu Amr as Ya'qub, «يَأۡلِتۡكُمۡ» «بهمزة ساكنة
/// بعد الياء وإسكان الميم»; al-Susi's «يَٰلِتۡكُمۡ» with his ibdal row, told in
/// one line «والإبدال للسوسي» (the user, 2026-12-07).
Map<String, int> yalitkum(List variants, String id) {
  if (!const {'duri_abuamr', 'susi', 'rawh', 'ruways'}.contains(id)) {
    return const {};
  }
  const hamz = 'يَأۡلِتۡكُمۡ';
  const alif = 'يَٰلِتۡكُمۡ';
  const desc = 'بهمزة ساكنة بعد الياء وإسكان الميم';
  final drawn = id == 'susi' ? alif : hamz;
  var n = 0;
  for (final v in variants) {
    if (v is List && v[0] == 49 && v[1] == 14 && v[2] == 19 && v[5] == 'f') {
      if (v[4] != drawn || v[6] != desc) {
        v[4] = drawn;
        v[6] = desc;
        n++;
      }
    }
  }
  for (final v in variants) {
    if (id == 'susi' &&
        v is List &&
        v[0] == 49 &&
        v[1] == 14 &&
        v[2] == 19 &&
        v[5] == 'h' &&
        v[4] != alif) {
      v[4] = alif;
      n++;
    }
  }
  if (id == 'susi' &&
      !variants.any(
        (v) =>
            v is List && v[0] == 49 && v[1] == 14 && v[2] == 19 && v[5] == 'h',
      )) {
    variants.add([
      49,
      14,
      19,
      1,
      alif,
      'h',
      'بإبدال الهمزة ألفًا',
      'ibdal_single',
      {'source': 'abuamr_book'},
    ]);
    n++;
  }
  return n == 0 ? const {} : {'yalitkum': n};
}

/// «بِئۡسَ ٱلِٱسۡمُ» (الحجرات ١١): no farsh for Abu Amr, Hafs's drawing
/// (the user, 2026-12-07).
Map<String, int> abuAmrIsm(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  final before = variants.length;
  variants.removeWhere(
    (r) => r is List && r[0] == 49 && r[1] == 11 && r[2] == 29 && r[5] == 'f',
  );
  final n = before - variants.length;
  return n == 0 ? const {} : {'abuAmrIsm': n};
}

/// «وَبِٱلَّيۡلِ» (الصافات ١٣٨): no farsh for Abu 'Amr, Hafs's text and
/// drawing (the user, 2026-12-07).
Map<String, int> abuAmrBillayl(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  final before = variants.length;
  variants.removeWhere(
    (r) => r is List && r[0] == 37 && r[1] == 138 && r[2] == 0 && r[5] == 'f',
  );
  final n = before - variants.length;
  return n == 0 ? const {} : {'abuAmrBillayl': n};
}

/// «فَٱلۡحَقُّ» (ص ٨٤) read «فَٱلۡحَقَّ»: one drawing for every reader of it,
/// the wasl's alif (the user, 2026-12-07).
Map<String, int> falHaqq(List variants) {
  const drawn = 'فَٱلۡحَقَّ';
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 38 &&
        v[1] == 84 &&
        v[2] == 1 &&
        v[5] == 'f' &&
        v[4] != drawn) {
      v[4] = drawn;
      n++;
    }
  }
  return n == 0 ? const {} : {'falHaqq': n};
}

/// «يَرۡضَهُ» (الزمر ٧): al-Susi's «بإسكان الهاء»; al-Duri's two faces in one
/// row, «بضم الهاء وإشباعها» then «بإسكان الهاء», no usul row of the silah
/// beside it (the user, 2026-12-07).
Map<String, int> abuAmrYardahu(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  final rows = [
    for (final v in variants)
      if (v is List && v[0] == 39 && v[1] == 7 && v[2] == 12) v,
  ];
  final want = id == 'susi'
      ? [
          39,
          7,
          12,
          1,
          'يَرۡضَهۡ',
          'f',
          'بإسكان الهاء',
          '',
          {'source': 'abuamr_book'},
        ]
      : [
          39,
          7,
          12,
          1,
          'يَرۡضَهُۥ',
          'f',
          'بوجهين: الأول بضم الهاء وإشباعها، والثاني بإسكان الهاء',
          '',
          {
            'source': 'abuamr_book',
            'ways': ['ضم الهاء وإشباعها', 'إسكان الهاء'],
            'ownWays': true,
          },
        ];
  if (rows.length == 1 && jsonEncode(rows.single) == jsonEncode(want)) {
    return const {};
  }
  final at = variants.indexOf(rows.first);
  variants.removeWhere((v) => rows.contains(v));
  variants.insert(at, want);
  return {'abuAmrYardahu': 1};
}

/// Al-Susi's «فَبَشِّرۡ عِبَادِ» (الزمر ١٧) under the ya of the idafa, by three
/// faces, drawn by the second, the first told (the user, 2026-12-07).
Map<String, int> susiFabashshirIbad(List variants, String id) {
  if (id != 'susi') return const {};
  const ways = [
    'إثبات الياء في الحالين مفتوحة وصلًا وساكنة وقفًا',
    'حذفها في الحالين، وهو المقدّم',
    'إثباتها مفتوحة وصلًا وحذفها وقفًا',
  ];
  final want = [
    39,
    17,
    11,
    1,
    'عِبَادِ',
    'u',
    'بثلاثة أوجه: إثبات الياء في الحالين مفتوحة وصلًا وساكنة وقفًا؛ أو حذفها في الحالين، وهو المقدّم؛ أو إثباتها مفتوحة وصلًا وحذفها وقفًا',
    'ya_idafa',
    {'source': 'abuamr_book', 'ways': ways, 'ownWays': true},
  ];
  final rows = [
    for (final v in variants)
      if (v is List && v[0] == 39 && v[1] == 17 && v[2] == 11) v,
  ];
  if (rows.length == 1 && jsonEncode(rows.single) == jsonEncode(want)) {
    return const {};
  }
  variants.removeWhere((v) => rows.contains(v));
  final at = variants.indexWhere(
    (v) => v is List && (v[0] > 39 || v[0] == 39 && v[1] > 17),
  );
  variants.insert(at < 0 ? variants.length : at, want);
  return {'susiFabashshirIbad': 1};
}

/// «كَٰشِفَٰتُ ضُرِّهِۦٓ» and «مُمۡسِكَٰتُ رَحۡمَتِهِۦ» (الزمر ٣٨) of Abu 'Amr and
/// Ya'qub: each two words one row, alike for the four (the user,
/// 2026-12-07).
Map<String, int> kashifatDurrihi(List variants, String id) {
  if (!const {'duri_abuamr', 'susi', 'ruways', 'rawh'}.contains(id)) {
    return const {};
  }
  final want = [
    [
      39,
      38,
      21,
      2,
      'كَٰشِفَٰتٌ ضُرَّهُۥ',
      'f',
      'بتنوين التاء بالضم في الأولى، وفتح الراء وضم الهاء مع الصلة في الثانية',
      '',
    ],
    [
      39,
      38,
      28,
      2,
      'مُمۡسِكَٰتٌ رَحۡمَتَهُۥ',
      'f',
      'بتنوين التاء بالضم في الأولى، وفتح التاء وضم الهاء مع الصلة في الثانية',
      '',
    ],
  ];
  final rows = [
    for (final v in variants)
      if (v is List &&
          v[0] == 39 &&
          v[1] == 38 &&
          v[5] == 'f' &&
          const {21, 22, 28, 29}.contains(v[2]))
        v,
  ];
  if (jsonEncode(rows) == jsonEncode(want)) return const {};
  final at = rows.isEmpty ? variants.length : variants.indexOf(rows.first);
  variants.removeWhere((v) => rows.contains(v));
  variants.insertAll(at, want);
  return {'kashifatDurrihi': 1};
}

/// Abu 'Amr's «حمٓ» of the seven (غافر to الأحقاف): the ha's taqlil drawn by
/// its dot under it, «ح۪مٓ», as Warsh's (the user, 2026-12-07).
Map<String, int> abuAmrHaMim(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        (v[0] as int) >= 40 &&
        (v[0] as int) <= 46 &&
        v[1] == 1 &&
        v[2] == 0 &&
        v[5] == 'u' &&
        v[6] == 'بالتقليل' &&
        v[4] != 'ح۪مٓ') {
      v[4] = 'ح۪مٓ';
      n++;
    }
  }
  return n == 0 ? const {} : {'abuAmrHaMim': n};
}

/// Al-Susi's «وَيُنۡزِل لَّكُم» (غافر ١٣): his farsh of the light zay, the lam
/// bare for the big idgham into «لَّكُم», told under الإدغام الكبير (the user,
/// 2026-12-07).
Map<String, int> susiYunzilLakum(List variants, String id) {
  if (id != 'susi') return const {};
  final want = [
    [
      40,
      13,
      4,
      1,
      'وَيُنۡزِل',
      'f',
      'بإسكان النون وتخفيف الزاي',
      '',
      {'source': 'abuamr_book'},
    ],
    [
      40,
      13,
      4,
      2,
      '',
      'u',
      'بالإدغام الكبير',
      'idgham_kabir',
      {'source': 'abuamr_book', 'context': 'وَيُنَزِّلُ لَكُم'},
    ],
  ];
  final rows = [
    for (final v in variants)
      if (v is List && v[0] == 40 && v[1] == 13 && v[2] == 4) v,
  ];
  if (jsonEncode(rows) == jsonEncode(want)) return const {};
  final at = rows.isEmpty
      ? variants.indexWhere(
          (v) => v is List && (v[0] > 40 || v[0] == 40 && v[1] > 13),
        )
      : variants.indexOf(rows.first);
  variants.removeWhere((v) => rows.contains(v));
  variants.insertAll(at < 0 ? variants.length : at, want);
  return {'susiYunzilLakum': 1};
}

/// «حمٓ» of the seven leaned alike by Ibn Dhakwan and Shu'ba as by Hamza and
/// al-Kisa'i: «ح۪مٓ» «بالإمالة» (the user, 2026-12-07).
Map<String, int> haMimImala(List variants, String id) {
  if (!const {'ibn_dhakwan', 'shubah'}.contains(id)) return const {};
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        (v[0] as int) >= 40 &&
        (v[0] as int) <= 46 &&
        v[1] == 1 &&
        v[2] == 0 &&
        v[5] == 'u' &&
        '${v[6]}'.contains('إمالة') &&
        (v[4] != 'ح۪مٓ' || v[6] != 'بالإمالة')) {
      v[4] = 'ح۪مٓ';
      v[6] = 'بالإمالة';
      n++;
    }
  }
  return n == 0 ? const {} : {'haMimImala': n};
}

/// Al-Susi's «وَهۡو وَّاقِعُۢ» (الشورى ٢٢): the waw of «وَهُوَ» merged into
/// «وَاقِعُۢ», told under الإدغام الكبير beside his farsh (the user,
/// 2026-12-07).
Map<String, int> susiWahwaWaqi(List variants, String id) {
  if (id != 'susi') return const {};
  final has = variants.any(
    (v) =>
        v is List &&
        v[0] == 42 &&
        v[1] == 22 &&
        v[2] == 5 &&
        v.length > 7 &&
        v[7] == 'idgham_kabir',
  );
  if (has) return const {};
  final at = variants.indexWhere(
    (v) => v is List && v[0] == 42 && v[1] == 22 && v[2] == 5,
  );
  variants.insert(at < 0 ? variants.length : at, [
    42,
    22,
    5,
    2,
    '',
    'u',
    'بالإدغام الكبير',
    'idgham_kabir',
    {'source': 'abuamr_book', 'context': 'وَهُوَ وَاقِعُۢ'},
  ]);
  return {'susiWahwaWaqi': 1};
}

/// Al-Susi's «فَهۡي يَّوۡمَئِذٖ» (الحاقة ١٦): the ya of «فَهِيَ» merged into
/// «يَوۡمَئِذٖ», told under الإدغام الكبير, as «وَهۡو وَّاقِعُۢ» (the user,
/// 2026-12-07).
Map<String, int> susiFahiya(List variants, String id) {
  if (id != 'susi') return const {};
  final has = variants.any(
    (v) =>
        v is List &&
        v[0] == 69 &&
        v[1] == 16 &&
        v[2] == 2 &&
        v.length > 7 &&
        v[7] == 'idgham_kabir',
  );
  if (has) return const {};
  final at = variants.indexWhere(
    (v) => v is List && v[0] == 69 && v[1] == 16 && v[2] == 2,
  );
  variants.insert(at < 0 ? variants.length : at, [
    69,
    16,
    2,
    2,
    '',
    'u',
    'بالإدغام الكبير',
    'idgham_kabir',
    {'source': 'abuamr_book', 'context': 'فَهِيَ يَوۡمَئِذٖ'},
  ]);
  return {'susiFahiya': 1};
}

/// «ءَأَٰلِهَتُنَا» (الزخرف ٥٨) eased: the dagger alif after the eased hamza's
/// alif, as Warsh's «ءَا۬ـٰلِهَتُنَا», not over it (the user, 2026-12-07).
Map<String, int> aalihatuna(List variants, String id) {
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 43 &&
        v[1] == 58 &&
        v[2] == 1 &&
        '${v[4]}'.contains('اٰ۬')) {
      v[4] = '${v[4]}'.replaceFirst('اٰ۬', 'ا۬ـٰ');
      n++;
    }
  }
  // Worded and drawn as Warsh's for Ibn Kathir, Abu 'Amr, Ibn 'Amir, Abu
  // Ja'far and Ruways (the user, 2026-12-07).
  const as = {
    'bazzi',
    'qunbul',
    'duri_abuamr',
    'susi',
    'hisham',
    'ibn_dhakwan',
    'ibn_wardan',
    'ibn_jammaz',
    'ruways',
  };
  if (as.contains(id)) {
    const way = 'تحقيق الأولى وتسهيل الثانية بلا إدخال';
    final drawn = String.fromCharCodes(const [
      0x621,
      0x64e,
      0x627,
      0x6ec,
      0x640,
      0x670,
      0x644,
      0x650,
      0x647,
      0x64e,
      0x62a,
      0x64f,
      0x646,
      0x64e,
      0x627,
    ]);
    for (final v in variants) {
      if (v is List &&
          v[0] == 43 &&
          v[1] == 58 &&
          v[2] == 1 &&
          v.length > 7 &&
          v[7] == 'tasheel_word' &&
          (v[4] != drawn || v[6] != 'ب$way')) {
        v[4] = drawn;
        v[5] = 'h';
        v[6] = 'ب$way';
        final meta = v.length > 8 ? Map.of(v[8] as Map) : <String, Object>{};
        meta['ways'] = [way];
        meta['context'] = 'ءَأَٰلِهَتُنَا';
        if (v.length > 8) {
          v[8] = meta;
        } else {
          v.add(meta);
        }
        n++;
      }
    }
  }
  return n == 0 ? const {} : {'aalihatuna': n};
}

/// «تَشۡتَهِيهِ» (الزخرف ٧١) read without its ha: drawn «تَشۡتَهِي», the ha gone
/// from the word (the user, 2026-12-07).
Map<String, int> tashtahi(List variants) {
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 43 &&
        v[1] == 71 &&
        v[2] == 8 &&
        v[5] == 'f' &&
        v[4] != 'تَشۡتَهِي') {
      v[4] = 'تَشۡتَهِي';
      n++;
    }
  }
  return n == 0 ? const {} : {'tashtahi': n};
}

/// «يُتَقَبَّلُ ... أَحۡسَنُ ... وَيُتَجَاوَزُ» (الأحقاف ١٦) of all its readers alike:
/// «بياء مضمومة», «أَحۡسَنُ» with the sukun of the print (the user,
/// 2026-12-07).
Map<String, int> yutaqabbal(List variants) {
  var n = 0;
  for (final v in variants) {
    if (v is! List || v[0] != 46 || v[1] != 16 || v[5] != 'f') continue;
    if ((v[2] == 2 || v[2] == 7) && v[6] != 'بياء مضمومة') {
      v[6] = 'بياء مضمومة';
      n++;
    }
    if (v[2] == 4 && v[4] != 'أَحۡسَنُ') {
      v[4] = 'أَحۡسَنُ';
      n++;
    }
  }
  return n == 0 ? const {} : {'yutaqabbal': n};
}

/// «لَا تَرَىٰٓ» (الأحقاف ٢٥) of all its readers alike, «بتاء مفتوحة»; its
/// leaning told under its asl, not in the farsh: Abu 'Amr's imala there
/// already, Warsh's taqlil added (the user, 2026-12-07).
Map<String, int> laTara(List variants, String id) {
  // The separated madd's sign for its long readers alone: none for those
  // who shorten it (قالون، ابن كثير، أبو عمرو، أبو جعفر).
  final drawn =
      const {
        'qalun',
        'bazzi',
        'qunbul',
        'duri_abuamr',
        'susi',
        'ibn_wardan',
        'ibn_jammaz',
      }.contains(id)
      ? 'تَرَىٰ'
      : 'تَرَىٰٓ';
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 46 &&
        v[1] == 25 &&
        v[2] == 7 &&
        v[5] == 'f' &&
        (v[4] != drawn || v[6] != 'بتاء مفتوحة')) {
      v[4] = drawn;
      v[6] = 'بتاء مفتوحة';
      n++;
    }
  }
  if (id == 'warsh' &&
      !variants.any(
        (v) =>
            v is List && v[0] == 46 && v[1] == 25 && v[2] == 7 && v[5] == 'u',
      )) {
    final at = variants.indexWhere(
      (v) => v is List && v[0] == 46 && v[1] == 25 && v[2] == 7,
    );
    variants.insert(at < 0 ? variants.length : at + 1, [
      46,
      25,
      7,
      1,
      'تَر۪ىٰٓ',
      'u',
      'بالتقليل',
    ]);
    n++;
  }
  return n == 0 ? const {} : {'laTara': n};
}

/// Abu 'Amr's «وَأُمۡلِيَ» (محمد ٢٥): «بضم الهمزة وكسر اللام ثم ياء مفتوحة»
/// (the user, 2026-12-07).
Map<String, int> abuAmrUmliya(List variants, String id) {
  if (!const {'duri_abuamr', 'susi'}.contains(id)) return const {};
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 47 &&
        v[1] == 25 &&
        v[2] == 14 &&
        v[5] == 'f' &&
        v[6] != 'بضم الهمزة وكسر اللام ثم ياء مفتوحة') {
      v[6] = 'بضم الهمزة وكسر اللام ثم ياء مفتوحة';
      n++;
    }
  }
  return n == 0 ? const {} : {'abuAmrUmliya': n};
}

/// «لِّيُؤۡمِنُواْ ... وَيُعَزِّرُوهُ وَيُوَقِّرُوهُ وَيُسَبِّحُوهُ» (الفتح ٩):
/// «بالياء» each, not «الياء» (the user, 2026-12-07).
Map<String, int> liyuminu(List variants) {
  var n = 0;
  for (final v in variants) {
    if (v is List &&
        v[0] == 48 &&
        v[1] == 9 &&
        v[5] == 'f' &&
        v[6] == 'الياء') {
      v[6] = 'بالياء';
      n++;
    }
  }
  return n == 0 ? const {} : {'liyuminu': n};
}
