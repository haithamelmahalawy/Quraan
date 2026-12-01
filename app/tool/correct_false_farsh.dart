import 'dart:convert';
import 'dart:io';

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
  for (final id in const ['warsh', 'qalun']) {
    final file = File('assets/data/qiraat/$id.json');
    final data = jsonDecode(file.readAsStringSync()) as Map;
    final counts = correctFalseFarsh(quran, data['variants'] as List);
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
