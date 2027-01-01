// Nafi''s added hamza of «ٱلنَّبِيٓءُ» and its bab (ٱلنَّبِيٓـِٕۧنَ، أَنۢبِئَآءَ،
// ٱلنُّبُوٓءَةَ): one usul, «الهمز المفرد (زيادة الهمزة)», for Qalun and Warsh,
// never in the farsh; worded without «والمد», Warsh's «مع ثلاثة البدل» where
// his badal is read. Its small ya stands after the hamza, apart from it.
// Run from app/: dart run tool/apply_hamza_zaida.dart
import 'dart:convert';
import 'dart:io';

const hamzaZaidaReaders = {'qalun', 'warsh'};

String _bare(String t) => t.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '');

/// Hafs's word of the bab: نبي، نبيين، أنبياء، النبوة.
bool _ofBab(String hafs) => RegExp('نبي|نبو').hasMatch(_bare(hafs));

final _told = RegExp(
  r'زيادة الهمزة|إضافة همزة|^بالهمز|^بصلة ميم الجمع والهمز|إبدال الياء همزة',
);

/// Nafi''s and Abu Ja'far's «وَٱلصَّٰبِـِٔينَ، وَٱلصَّٰبِـُٔونَ» without the hamza:
/// «الهمز المفرد (حذف الهمزة)», not the farsh; written as Hafs, its alif the
/// dagger one, all vowelled.
const _sabiin = {
  '2:62:6': ('وَالصَّٰبِينَ', 'بحذف الهمزة'),
  '5:69:5': ('وَالصَّٰبُونَ', 'بضم الباء وحذف الهمزة'),
  '22:17:5': ('وَالصَّٰبِينَ', 'بحذف الهمزة'),
};

void applyHamzaHadhf(String id, List rows) {
  if (!const {'qalun', 'warsh', 'ibn_wardan', 'ibn_jammaz'}.contains(id)) {
    return;
  }
  for (final v in rows.cast<List>()) {
    final told = _sabiin['${v[0]}:${v[1]}:${v[2]}'];
    if (told == null || v[3] != 1) continue;
    if (!RegExp(r'همز|^بالباء$').hasMatch('${v[6]}')) continue;
    while (v.length < 8) {
      v.add('');
    }
    // «وَالصَّٰبُونَ» (المائدة ٦٩) a farsh, its ba with the damma: «وَفي
    // الصَّابِئِينَ الْهَمْزُ وَالصَّابِئُونَ خُذْ» (the user, 2027-01-01).
    final farsh = v[0] == 5 && v[1] == 69;
    v
      ..[4] = told.$1
      ..[5] = farsh ? 'f' : 'h'
      ..[6] = told.$2
      ..[7] = farsh ? '' : 'hamza_hadhf';
  }
  if (id == 'qalun' || id == 'warsh') return;
  // Abu Ja'far's bab of «مُسۡتَهۡزُونَ»: «وَيَحْذِفُ مُسْتَهْزُونَ وَالْبَابَ مَعْ تَطَوْا
  // يَطَوْا مُتَّكًا خَاطِيْنَ مُتَّكِئِي أُولا كَمُسْتَهْزِئِيْ مُنْشُونَ».
  final bab = RegExp(
    'تهزو|تهزي|طفوا|واطوا|تطو|متك|يتكو|خاطي|خطين|خاطو|خطو|مالو|نبو|منشو',
  );
  for (final v in rows.cast<List>()) {
    if (v[5] != 'h' ||
        !'${v[6]}'.contains('حذف الهمزة') ||
        v.length > 7 && '${v[7]}'.isNotEmpty ||
        !bab.hasMatch(_bare('${v[4]}').replaceAll(RegExp('[أإآٱ]'), 'ا'))) {
      continue;
    }
    while (v.length < 8) {
      v.add('');
    }
    v[7] = 'hamza_hadhf';
  }
}

/// «هُزُوٗا، كُفُوًا» with the hamza for the waw of Hafs, in their usul with
/// «ٱلنَّبِيٓءُ»: one row on the word, «بإبدال الواو همزة»; never in the farsh,
/// nor over the next word (Abu Ja'far's «هُزُؤًا أَهَذَا»).
void applyHuzuan(String id, Map quran, List rows) {
  if (!const {
    'qalun',
    'bazzi',
    'qunbul',
    'ibn_wardan',
    'ibn_jammaz',
    'warsh',
  }.contains(id)) {
    return;
  }
  final added = <List>[];
  for (final x in quran['ayahs'] as List) {
    for (final (w, word) in (x[4] as String).split(' ').indexed) {
      // Not «كُفُورٗا».
      if (!RegExp('^(هُزُو|كُفُو)[ًٗ]ا').hasMatch(word)) continue;
      final (s, a) = (x[0] as int, x[1] as int);
      final told = [
        for (final v in rows.cast<List>())
          if (v[0] == s &&
              v[1] == a &&
              (v[2] as int) <= w &&
              w < (v[2] as int) + (v[3] as num).toInt() &&
              RegExp('همز').hasMatch('${v[6]}') &&
              // Not Warsh's naql into it (هُزُوًا إِنَّ).
              !'${v[6]}'.startsWith('بنقل') &&
              !'${v.length > 7 ? v[7] : ''}'.startsWith('naql'))
            v,
      ];
      // Where the source tells it, or not (Abu Ja'far's الكهف 56): all six
      // read it so.
      told.forEach(rows.remove);
      added.add([
        s,
        a,
        w,
        1,
        word.replaceFirst(RegExp('(?<=^(هُزُ|كُفُ))و'), 'ؤ'),
        'h',
        'بإبدال الواو همزة',
        'hamza_zaida',
      ]);
    }
  }
  int order(List v) =>
      (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int);
  for (final v in added) {
    final next = rows.indexWhere((o) => order(o as List) > order(v));
    rows.insert(next < 0 ? rows.length : next, v);
  }
}

/// «وَمِيكَىٰلَ» (البقرة ٩٨): one note for Nafi' and Abu Ja'far, its alif the
/// dagger one; Ibn Kathir's with its ya, worded without the madd.
void applyMikail(String id, List rows) {
  for (final v in rows.cast<List>()) {
    if (v[0] != 2 || v[1] != 98 || v[2] != 7 || v[5] != 'f') continue;
    if (const {'qalun', 'warsh', 'ibn_wardan', 'ibn_jammaz'}.contains(id)) {
      v
        ..[4] = 'وَمِيكَٰٓئِلَ'
        ..[6] = 'بهمزة مكسورة بعد الألف';
    } else if (id == 'bazzi' || id == 'qunbul') {
      v[6] = 'بهمزة مكسورة بعد الألف وبعدها ياء ساكنة';
    }
  }
  // «وَيُعَذِّبۡ مَن» (البقرة ٢٨٤) of Ibn Kathir: shown, its ba with qalqala.
  if (id == 'bazzi' || id == 'qunbul') {
    for (final v in rows.cast<List>()) {
      if (v[0] != 2 || v[1] != 284 || v[2] != 20 || v[5] != 'f') continue;
      v[6] = 'بإسكان الباء مع الإظهار والقلقلة';
    }
  }
  // «فَنِعۡمَّا» (البقرة ٢٧١) of Qalun: the sukun or the kasra stolen, neither
  // told first (the user, 2026-12-30).
  if (id == 'qalun') {
    for (final v in rows.cast<List>()) {
      final twoFaces = v[0] == 2 && v[1] == 271 && v[2] == 3;
      final inNisa = v[0] == 4 && v[1] == 58 && v[2] == 17;
      if (!twoFaces && !inNisa || v[5] != 'f') continue;
      v
        ..[4] = inNisa ? 'نِعۡمَّا' : 'فَنِعۡمَّا'
        ..[6] = 'بوجهين: إسكان العين، أو اختلاس كسرة العين';
    }
  }
  // «لَأَعۡنَتَكُمۡ» (البقرة ٢٢٠) of al-Bazzi: eased or not, the easing first.
  if (id == 'bazzi') {
    for (final v in rows.cast<List>()) {
      if (v[0] != 2 || v[1] != 220 || v[2] != 21 || v[5] != 'h') continue;
      while (v.length < 9) {
        v.add('');
      }
      v
        ..[6] = 'بوجهين: تسهيل الهمزة، وهو المقدم؛ أو تحقيق الهمزة'
        ..[8] = {
          if (v[8] is Map) ...(v[8] as Map),
          'ways': ['تسهيل الهمزة، وهو المقدم', 'تحقيق الهمزة'],
        };
    }
  }
  for (final v in rows.cast<List>()) {
    if (v[5] != 'f') continue;
    // «وَأَوْصَىٰ» (البقرة ١٣٢): Abu Ja'far's as Qalun's, one note.
    if (v[0] == 2 &&
        v[1] == 132 &&
        v[2] == 0 &&
        (id == 'ibn_wardan' || id == 'ibn_jammaz')) {
      v
        ..[4] = 'وَأَوْصَىٰ'
        ..[6] = 'بزيادة الهمزة وإسكان الواو وتخفيف الصاد';
    }
    // «نَنسَـٔۡهَا» (البقرة ١٠٦) of Ibn Kathir.
    if (v[0] == 2 &&
        v[1] == 106 &&
        v[2] == 5 &&
        (id == 'bazzi' || id == 'qunbul')) {
      v[6] = 'بفتح النون الأولى والسين وزيادة الهمزة بعد السين';
    }
  }
}

void applyHamzaZaida(String id, Map quran, List rows) {
  applyMikail(id, rows);
  applyHamzaHadhf(id, rows);
  applyHuzuan(id, quran, rows);
  if (!hamzaZaidaReaders.contains(id)) return;
  final words = <String, String>{
    for (final x in quran['ayahs'] as List)
      for (final (i, w) in (x[4] as String).split(' ').indexed)
        '${x[0]}:${x[1]}:$i': w,
  };
  final badal = {
    for (final v in rows.cast<List>())
      if (v.length > 7 && v[7] == 'badal') '${v[0]}:${v[1]}:${v[2]}',
  };
  for (final v in rows.cast<List>()) {
    final key = '${v[0]}:${v[1]}:${v[2]}';
    if (!_ofBab(words[key] ?? '') || !_told.hasMatch('${v[6]}')) continue;
    if (v.length > 7 && '${v[7]}'.isNotEmpty && v[7] != 'hamza_zaida') {
      continue;
    }
    var how = '${v[6]}'
        .replaceAll(RegExp(r'\s*(مع ثلاثة البدل|والمد)'), '')
        .trim();
    // «أَنۢبِئَآءَ»: its ya the hamza, not one added (ٱلنَّبِيٓءُ), a farsh
    // in the hamesh, not the usul (the user, 2026-12-10).
    if (_bare(words[key]!).contains('أنبيا')) {
      while (v.length < 8) {
        v.add('');
      }
      v
        ..[5] = 'f'
        ..[6] = how.replaceFirst(RegExp(r'^بالهمز$'), 'بإبدال الياء همزة')
        ..[7] = '';
      continue;
    }
    // «ٱلنَّبِيٓـِٕـۧنَ» told letter by letter (the user, 2026-11-29).
    how = how.replaceFirst(
      'بزيادة الهمزة وإسكان الياء مخففة وحذف الياء',
      'بحذف الياء المشددة وإضافة همزة بعد الياء الساكنة مع ياء مدية بعد الهمزة',
    );
    if (id == 'warsh' && badal.contains(key)) how = '$how مع ثلاثة البدل';
    while (v.length < 8) {
      v.add('');
    }
    v
      // On a kashida of its own after the hamza's (ٱلنَّبِيٓـِٕـۧنَ).
      ..[4] = '${v[4]}'.replaceAllMapped(
        RegExp('ـ([ِٕ]+)ۧ'),
        (m) => 'ـ${m[1]}ـۧ',
      )
      ..[5] = 'h'
      ..[6] = how
      ..[7] = 'hamza_zaida';
  }
}

void main() {
  final quran =
      jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
  for (final id in {
    ...hamzaZaidaReaders,
    'bazzi',
    'qunbul',
    'ibn_wardan',
    'ibn_jammaz',
  }) {
    final file = File('assets/data/qiraat/$id.json');
    final data = jsonDecode(file.readAsStringSync()) as Map;
    final before = jsonEncode(data);
    applyHamzaZaida(id, quran, data['variants'] as List);
    if (jsonEncode(data) != before) {
      file.writeAsStringSync(jsonEncode(data));
      stdout.writeln('Applied $id');
    }
  }
}
