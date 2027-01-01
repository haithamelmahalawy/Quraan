// Apply the reviewed readings while preserving unrelated riwaya/rule rows.
// Source: al-Tasheel, reviewed notes on mushaf pages 413–601.
// Run from app/: dart run tool/correct_reviewed_farsh.dart
import 'dart:convert';
import 'dart:io';

/// «وَكِتَٰبِهِۦ» read in the singular, by every reader who reads it so.
const kitabihiDescription = 'بكسر الكاف وفتح التاء وإثبات الألف (على الإفراد)';

/// «لِيَسُوٓأَ» (الإسراء ٧) of Ibn 'Amir, Shu'ba, Hamza and Khalaf al-'Ashir: its
/// hamza over an alif, after the madd (the user, 2026-11-24).
const liyasuaText = 'لِيَسُوٓأَ';
const liyasuaDescription = 'بهمز مفتوح في نهاية الكلمة وحذف الواو الأخيرة';

/// «ٱئۡتُونِيٓ» (الكهف ٩٦) of Shu'ba and Hamza: the alif of joining, then the
/// quiet hamza on its nabra (the user, 2026-11-24).
const ituniText = 'ٱئۡتُونِيٓ';
const ituniDescription = 'بإسكان الهمزة وحذف الألف';

/// «ٱلظُّنُونَاْ، ٱلرَّسُولَاْ، ٱلسَّبِيلَاْ» (الأحزاب ١٠، ٦٦، ٦٧).
const alifDropped = [(10, 15), (66, 10), (67, 7)];

/// A row dropping the alif of [alifDropped] joined and stopped.
bool dropsAlif(List row) =>
    row[0] == 33 &&
    alifDropped.contains((row[1], row[2])) &&
    '${row[6]}'.startsWith('بحذف الألف وصلاً ووقف');

/// Hafs's word, the round sukun (ْ) over the alif in place of his oval one.
String roundSukun(String hafs) => hafs.replaceAll('۠', 'ْ');

/// «ٱلتَّنَآؤُشُ» (سبأ ٥٢), its hamza after the alif.
const tanawushDescription = 'بالهمز مع المد المتصل';

/// «وَلُؤۡلُؤٖ» (فاطر ٣٣), its hamza with the kasra's tanween.
const luluDescription = 'بتنوين الهمزة بالكسر';

/// Its drawing, Hamza's, al-Kisa'i's and Khalaf's, for every reader of it
/// (the user, 2026-11-25).
const luluText = 'وَلُؤۡلُؤٖاْ';

/// «تَشۡتَهِي» (الزخرف ٧١), its ha dropped from the rasm (the user, 2026-12-07).
const tashtahihText = 'تَشۡتَهِي';

/// «ءَأَن كَانَ» (القلم ١٤), the question's hamza added (the user,
/// 2026-11-25): in the hamesh «بزيادة همزة استفهام», with each riwaya's way
/// with the two hamzas beside it; the easing ones told in «الهمزتان من كلمة»
/// too, the ones reading both whole (Hamza, Shu'ba, Rawh) not.
void qalamAn(String id, List rows) {
  const added = 'بزيادة همزة استفهام';
  const withIdkhal = 'تسهيل الهمزة الثانية مع الإدخال';
  const withoutIdkhal = 'تسهيل الهمزة الثانية بلا إدخال';
  final (text, way) = switch (id) {
    'khalaf_hamzah' || 'khallad' || 'shubah' || 'rawh' => ('ءَأَن', null),
    'hisham' || 'ibn_wardan' || 'ibn_jammaz' => ('ءَٰا۬ن', withIdkhal),
    'ibn_dhakwan' || 'ruways' => ('ءَا۬ن', withoutIdkhal),
    _ => ('', null),
  };
  if (text.isEmpty) return;
  bool here(List r) => r[0] == 68 && r[1] == 14 && r[2] == 0;
  final at = rows.indexWhere((r) => here(r as List));
  // Its stop on the hamza kept (Hamza's).
  rows.removeWhere(
    (r) => here(r as List) && (r.length < 8 || r[7] != 'hisham_waqf'),
  );
  final insertAt = at < 0
      ? rows.indexWhere(
          (r) =>
              (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int) >
              68014000,
        )
      : at;
  final told = [
    [
      68,
      14,
      0,
      1,
      text,
      'f',
      way == null ? added : '$added مع ${way.replaceAll(' بلا إدخال', '')}',
      '',
      <String, dynamic>{},
    ],
    if (way != null)
      [
        68,
        14,
        0,
        1,
        text,
        'h',
        'ب$way',
        'tasheel_word',
        {
          'context': 'ءَأَن',
          'ways': [way],
        },
      ],
  ];
  rows.insertAll(insertAt < 0 ? rows.length : insertAt, told);
}

/// «سَلَٰسِلَاْ» (الإنسان ٤) without its alif drawn as Hafs writes it, the alif
/// under the round sukun (the user, 2026-11-25).
const salasilText = 'سَلَٰسِلَاْ';

/// A row of «سَلَٰسِلَ» dropping the alif.
bool dropsSalasilAlif(List row) =>
    row[0] == 76 &&
    row[1] == 4 &&
    row[2] == 3 &&
    row[5] == 'f' &&
    '${row[6]}'.startsWith('بحذف الألف');

/// The first «قَوَارِيرَاْ» (الإنسان ١٥) of Hamza and Ruways: its alif under the
/// round sukun as the second's, without the tanween joined and stopped on the
/// ra (the user, 2026-11-25); the second as Hafs's, no row.
void qawariran(String id, List rows) {
  if (!const {'khalaf_hamzah', 'khallad', 'ruways'}.contains(id)) return;
  bool here(List r) => r[0] == 76 && r[1] == 15 && r[2] == 7 && r[5] == 'f';
  rows.removeWhere((r) => here(r as List));
  final at = rows.indexWhere(
    (r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int) >
        76015007,
  );
  rows.insert(at < 0 ? rows.length : at, [
    76,
    15,
    7,
    1,
    'قَوَارِيرَاْ',
    'f',
    'بترك التنوين وصلًا وبالراء وقفًا',
    '',
    <String, dynamic>{},
  ]);
}

void correctReviewedFarsh(String id, Map quran, List rows) {
  qalamAn(id, rows);
  qawariran(id, rows);
  for (final row in rows) {
    if (dropsSalasilAlif(row)) row[4] = salasilText;
  }
  // This spelling is shared by everyone who reads نِعْمَةً at 31:20.
  for (final row in rows) {
    if (row[0] == 31 &&
        row[1] == 20 &&
        row[2] == 14 &&
        (row[4] as String).contains('ة')) {
      row[5] = 'f';
      row[6] = 'بإسكان العين وإبدال الهاء تاء مربوطة منونة بالفتح';
    }
  }
  // «فَـَٔاذِنُواْ» (البقرة ٢٧٩) of Shu'ba and Hamza: the fa kept, not dropped
  // (the user, 2026-11-18).
  for (final row in rows) {
    if (row[0] == 2 &&
        row[1] == 279 &&
        row[2] == 3 &&
        (row[4] as String).contains('اذِنُواْ')) {
      row[6] = 'بفتح الهمزة وإثبات الألف وكسر الذال';
    }
  }
  // «وَكِتَٰبِهِۦ» (البقرة ٢٨٥، التحريم ١٢): one description for every reader
  // who reads it so (the user, 2026-11-18).
  for (final row in rows) {
    if (row.length > 6 && row[5] == 'f' && row[4] == 'وَكِتَٰبِهِۦ') {
      row[6] = kitabihiDescription;
    }
  }
  // «فَنَعِمَّا، نَعِمَّا» (البقرة ٢٧١، النساء ٥٨): the nun's fatha alone, the
  // ain's kasra Hafs's too (the user, 2026-11-18).
  for (final row in rows) {
    if (row.length > 6 &&
        row[5] == 'f' &&
        RegExp(r'^ف?نعما$')
            .hasMatch((row[4] as String).replaceAll(RegExp('[ً-ٰ]'), ''))) {
      row[6] = 'بفتح النون';
    }
  }
  // «ٱسۡتُحِقَّ» (المائدة ١٠٧): «وَضَمَّ اسْتُحِقَّ افْتَحْ لَحِفْصٍ وَكَسْرَهُ».
  if (!rows.any(
    (r) => r[0] == 5 && r[1] == 107 && r[2] <= 11 && r[2] + r[3] > 11,
  )) {
    final next = rows.indexWhere(
      (r) => r[0] > 5 || r[0] == 5 && (r[1] > 107 || r[1] == 107 && r[2] > 11),
    );
    rows.insert(next < 0 ? rows.length : next, <Object>[
      5,
      107,
      11,
      1,
      'ٱسۡتُحِقَّ',
      'f',
      'بضم التاء وكسر الحاء',
    ]);
  }
  // «لِيَسُوٓأَ» (الإسراء ٧) of Ibn 'Amir and Shu'ba, as of Hamza and Khalaf
  // al-'Ashir (the user, 2026-11-24).
  if (const {'hisham', 'ibn_dhakwan', 'shubah'}.contains(id)) {
    rows.removeWhere(
      // And the old «لِيَسُوٓءَ» of the hamesh, without a description.
      (r) =>
          r[0] == 17 &&
          r[1] == 7 &&
          r[2] == 11 &&
          (r[5] == 'f' || r[5] == 'h' && '${r.length > 6 ? r[6] : ''}'.isEmpty),
    );
    final next = rows.indexWhere(
      (r) => r[0] > 17 || r[0] == 17 && (r[1] > 7 || r[1] == 7 && r[2] > 11),
    );
    rows.insert(next < 0 ? rows.length : next, <Object>[
      17,
      7,
      11,
      1,
      liyasuaText,
      'f',
      liyasuaDescription,
    ]);
  }
  // «ٱلظُّنُونَاْ، ٱلرَّسُولَاْ، ٱلسَّبِيلَاْ» (الأحزاب ١٠، ٦٦، ٦٧) of those who drop
  // the alif joined and stopped: drawn with it, the round sukun over it; Abu
  // 'Amr reads them so too, with the same note (the user, 2026-11-25).
  if (id == 'duri_abuamr' || id == 'susi') {
    for (final (ayah, word) in alifDropped) {
      if (rows.any((r) => r[0] == 33 && r[1] == ayah && r[2] == word)) {
        continue;
      }
      final key = 33000000 + ayah * 1000 + word;
      final next = rows.indexWhere(
        (r) =>
            (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int) >
            key,
      );
      rows.insert(next < 0 ? rows.length : next, [
        33,
        ayah,
        word,
        1,
        '',
        'f',
        'بحذف الألف وصلاً ووقفًا',
      ]);
    }
  }
  for (final row in rows) {
    if (!dropsAlif(row)) continue;
    final a = (quran['ayahs'] as List).firstWhere(
      (a) => a[0] == 33 && a[1] == row[1],
    );
    row[4] = roundSukun((a[4] as String).split(' ')[row[2] as int]);
  }
  // «ٱلتَّنَآؤُشُ» (سبأ ٥٢): one note for Abu 'Amr, Shu'ba, Hamza, al-Kisa'i and
  // Khalaf al-'Ashir (the user, 2026-11-25).
  for (final row in rows) {
    if (row[0] == 34 && row[1] == 52 && row[2] == 5 && row[5] == 'h') {
      row[6] = tanawushDescription;
    }
  }
  // «وَلُؤۡلُؤٖ» (فاطر ٣٣، الحج ٢٣) with the kasra: one note for Ibn Kathir, Abu 'Amr,
  // Ibn 'Amir, Hamza, al-Kisa'i, Ya'qub and Khalaf, drawn alike (the user,
  // 2026-11-25).
  for (final row in rows) {
    if ((row[0] == 35 && row[1] == 33 && row[2] == 9 ||
            row[0] == 22 && row[1] == 23 && row[2] == 18) &&
        row[5] == 'f' &&
        RegExp('تنوين الهمزة بالكسر|بجر الهمزة الثانية')
            .hasMatch('${row[6]}')) {
      row[4] = luluText;
      // Its own drawing now, not the source's quotation.
      if (row.length > 8) (row[8] as Map).remove('vocalizationSource');
      row[6] = luluDescription;
    }
  }
  // «تَشۡتَهِيهْ» (الزخرف ٧١) without its ha: the ha drawn, the round sukun
  // over it, dropped joined and stopped, for every reader of it (the user,
  // 2026-11-25).
  for (final row in rows) {
    if (row[0] == 43 &&
        row[1] == 71 &&
        row[2] == 8 &&
        row[5] == 'f' &&
        '${row[6]}'.startsWith('بحذف الهاء')) {
      row[4] = tashtahihText;
      if (row.length > 8) (row[8] as Map).remove('vocalizationSource');
    }
  }
  // «ءَايَٰتٍ» (الجاثية ٤، ٥) with the kasra: one note, told together (معًا)
  // (the user, 2026-11-25).
  for (final row in rows) {
    if (row[0] == 45 &&
        (row[1] == 4 && row[2] == 6 || row[1] == 5 && row[2] == 17) &&
        row[5] == 'f' &&
        RegExp('تنوين|كسر').hasMatch('${row[6]}')) {
      row[6] = 'بتنوين التاء بالكسر';
    }
  }
  // «خَٰشِعًا» (القمر ٧): one note for every reader of it (the user,
  // 2026-11-25).
  for (final row in rows) {
    if (row[0] == 54 && row[1] == 7 && row[2] == 0 && row[5] == 'f') {
      row[6] = 'بفتح الخاء وإثبات الألف وكسر الشين مع تخفيفها';
    }
  }
  // «يَظَّٰهَرُونَ» (المجادلة ٢، ٣): one note for Ibn 'Amir, Hamza, al-Kisa'i,
  // Abu Ja'far and Khalaf (the user, 2026-11-25).
  for (final row in rows) {
    if (row[0] == 58 &&
        (row[1] == 2 || row[1] == 3) &&
        row[2] == 1 &&
        row[5] == 'f' &&
        '${row[4]}'.contains('ٰ')) {
      row[6] = 'بفتح الياء وفتح الظاء وتشديدها وفتح الهاء';
    }
  }
  // «يَظَّهَّرُونَ» there: one note for Nafi', Ibn Kathir, Abu 'Amr and Ya'qub
  // (the user, 2026-11-25).
  for (final row in rows) {
    if (row[0] == 58 &&
        (row[1] == 2 || row[1] == 3) &&
        row[2] == 1 &&
        row[5] == 'f' &&
        !'${row[4]}'.contains('ٰ')) {
      row[6] = 'بفتح الياء وفتح الظاء والهاء وتشديدهما';
    }
  }
  if (id != 'shubah') return;

  // «ٱئۡتُونِي زُبَرَ»، «قَالَ ٱئۡتُونِيٓ» (الكهف ٩٦): on its nabra and told as
  // Hamza's (the user, 2026-11-24).
  for (final row in rows) {
    if (row[0] == 18 && row[1] == 96 && (row[2] == 0 || row[2] == 15)) {
      if ('${row[4]}'.contains('تُونِي') && '${row[4]}'.startsWith('ٱ')) {
        row[4] = row[2] == 0 ? 'ٱئۡتُونِي' : ituniText;
        row[6] = ituniDescription;
      }
    }
  }

  void put(List<Object> row) {
    final i = rows.indexWhere(
      (r) => r[0] == row[0] && r[1] == row[1] && r[2] == row[2],
    );
    if (i >= 0) {
      rows[i] = row;
    } else {
      final key =
          (row[0] as int) * 1000000 + (row[1] as int) * 1000 + (row[2] as int);
      final next = rows.indexWhere(
        (r) =>
            (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int) >
            key,
      );
      rows.insert(next < 0 ? rows.length : next, row);
    }
  }

  put([33, 51, 0, 1, 'تُرۡجِئُ', 'f', 'بإبدال الياء همزة مضمومة']);
  for (final (ayah, word) in [(10, 15), (66, 10), (67, 7)]) {
    final a = (quran['ayahs'] as List).firstWhere(
      (a) => a[0] == 33 && a[1] == ayah,
    );
    final text = (a[4] as String)
        .split(' ')[word]
        .replaceAll(RegExp('[۠۟]'), '');
    put([33, ayah, word, 1, text, 'f', 'بإثبات الألف وصلاً ووقفًا']);
  }
  put([
    35,
    33,
    9,
    1,
    'وَلُولُؤٗاۖ',
    'f',
    'بإبدال الهمزة الأولى واوًا ساكنة مدية',
  ]);
  // Hafs's sakt left, as Warsh: in the usul «ترك السكت», the two words shaded
  // together (the user, 2026-11-16).
  put([
    36,
    52,
    5,
    2,
    'مَّرۡقَدِنَاۗ هَٰذَا',
    'u',
    'بالوصل دون سكت',
    'no_sakt',
    {'context': 'مَّرۡقَدِنَاۜۗ هَٰذَا'},
  ]);
  put([
    40,
    46,
    8,
    1,
    'ٱدۡخُلُوٓاْ',
    'f',
    'فعل أمر بهمزة وصل وضم الخاء، ويُبدأ بها بهمزة مضمومة',
  ]);
  put([
    55,
    24,
    2,
    1,
    'ٱلۡمُنشِـَٔاتُ',
    'f',
    '',
    '',
    {'wujuh': 'بوجهين: الأول بكسر الشين وهو المقدم، والثاني بفتح الشين'},
  ]);
  put([
    56,
    66,
    0,
    1,
    // On its nabra, as «أَئِنَّكُمۡ» (the user, 2026-11-20).
    'أَئِنَّا',
    'f',
    'بزيادة همزة استفهام',
  ]);
  for (final (word, text) in [(15, 'ٱنشِزُواْ'), (16, 'فَٱنشِزُواْ')]) {
    put([
      58,
      11,
      word,
      1,
      text,
      'f',
      '',
      '',
      {'wujuh': 'بوجهين: الأول بكسر الشين وهو المقدم، والثاني بضم الشين'},
    ]);
  }
  // «مُتِمّٞ نُّورَهُۥ» (الصف ٨): one row of the two words, its other readers'
  // (correct_false_farsh's mutimmun; the user, 2026-12-07).
  put([65, 3, 14, 1, 'أَمۡرَهُۥۚ', 'f', 'بفتح الراء وضم الهاء']);
  put([
    66,
    4,
    14,
    1,
    'وَجَبۡرَئِلُ',
    'f',
    'بفتح الجيم والراء وهمزة مكسورة بدل الياء',
  ]);
  rows.removeWhere((r) => r[0] == 69 && r[1] == 41 && r[2] == 6);
  put([
    75,
    27,
    1,
    1,
    '',
    'u',
    'بالإدغام دون سكت',
    'no_sakt',
    {'context': 'مَنۡۜ رَاقٖ'},
  ]);
  put([
    75,
    36,
    4,
    1,
    'سُدَ۪ى',
    'u',
    'بإمالة الألف وقفًا',
    '',
    {'stopOnly': true},
  ]);
  for (final (ayah, word) in [(15, 7), (16, 0)]) {
    put([
      76,
      ayah,
      word,
      1,
      'قَوَارِيرٗا',
      'f',
      'بتنوين الراء بالفتح وصلًا، وإبدال التنوين ألفًا وقفًا',
    ]);
  }
  // Both words joined, the lam bare and the ra doubled (the user, 2026-11-17).
  put([
    83,
    14,
    1,
    2,
    'بَل رَّانَ',
    'u',
    'بالإدغام دون سكت',
    'no_sakt',
    {'context': 'بَلۡۜ رَانَ'},
  ]);
  put([83, 14, 2, 1, 'رّٜانَ', 'u', 'بإمالة الألف']);
  put([104, 8, 2, 1, 'مُّوصَدَةٞ', 'f', 'بإبدال الهمزة واوًا مدية']);
}

void main() {
  final quran =
      jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
  final files = <File, (Map, String)>{};
  for (final file in Directory(
    'assets/data/qiraat',
  ).listSync().whereType<File>()) {
    if (!file.path.endsWith('.json')) continue;
    final data = jsonDecode(file.readAsStringSync()) as Map;
    if (data['variants'] is! List) continue;
    final before = jsonEncode(data);
    correctReviewedFarsh(
      data['riwaya'] as String,
      quran,
      data['variants'] as List,
    );
    files[file] = (data, before);
  }
  for (final (data, _) in files.values) {
    maliYaIdafa(
      data['riwaya'] as String,
      (data['variants'] as List).cast<List>(),
    );
    warshYaIdafa(
      data['riwaya'] as String,
      quran,
      (data['variants'] as List).cast<List>(),
    );
    ownFarshWording(
      data['riwaya'] as String,
      (data['variants'] as List).cast<List>(),
    );
    rafathFusuq((data['variants'] as List).cast<List>());
    dropFarshOfUsul((data['variants'] as List).cast<List>());
  }
  shareFarshWording([
    for (final (data, _) in files.values)
      (data['variants'] as List).cast<List>(),
  ]);
  for (final MapEntry(key: file, value: (data, before)) in files.entries) {
    if (jsonEncode(data) != before) {
      file.writeAsStringSync(jsonEncode(data));
      stdout.writeln('Corrected ${data['riwaya']}');
    }
  }
}

/// A farsh row told without its wording (Abu 'Amr's and Hisham's
/// «يُكَذِّبُونَ»، البقرة ١٠) takes the one wording of the readers who read the
/// word alike, in every riwaya (the user, 2026-11-26).
void shareFarshWording(List<List<List>> riwayat) {
  // The marks over one letter in either order (ٱلشَّيَٰطِينُ with the shadda
  // before the fatha or after it, Hisham's and Khallad's): the same drawing.
  String key(List r) =>
      '${r[0]}:${r[1]}:${r[2]}:${r[3]}:'
      // The sukun round, oval or left out (Warsh's «وَأَنْ», the others'
      // «وَأَن»), and the ha's small waw of the silah (Ibn Kathir's
      // «نَنكُسۡهُۥ»), told in the usul.
      '${'${r[4]}'.replaceAll(RegExp('[ۖ-ۜ۞۩ۥۦْۡ]'), '').trim().replaceAllMapped(RegExp('[ً-ْ]+'), (m) => (m[0]!.split('')..sort()).join())}';
  final wordings = <String, Set<String>>{};
  for (final rows in riwayat) {
    for (final r in rows) {
      if (r.length < 7 || r[5] != 'f' || '${r[4]}'.isEmpty) continue;
      if ('${r[6]}'.isNotEmpty) (wordings[key(r)] ??= {}).add('${r[6]}');
    }
  }
  for (final rows in riwayat) {
    for (final r in rows) {
      if (r.length < 7 || r[5] != 'f' || '${r[4]}'.isEmpty) continue;
      if ('${r[6]}'.isNotEmpty) continue;
      // Two faces told in its meta (Shu'ba's «ٱنشِزُواْ»): its own wording.
      if (r.length > 8 &&
          r[8] is Map &&
          ((r[8] as Map).containsKey('wujuh') ||
              (r[8] as Map).containsKey('ways'))) {
        continue;
      }
      final one = wordings[key(r)];
      if (one != null && one.length == 1) r[6] = one.single;
    }
  }
}

/// A farsh row standing on the riwaya's own usul row of the same letters,
/// telling nothing more (Ya'qub's «عَلَيۡهُمۡ، عَلَيۡهُنَّ» beside «بضم هاء الضمير
/// بعد الياء الساكنة»): the usul tell it; dropped (the user, 2026-11-26).
void dropFarshOfUsul(List<List> rows) {
  String bare(Object? t) => '$t'.replaceAll(RegExp('[^ء-ي]'), '');
  final usul = <String, List<List>>{};
  for (final r in rows) {
    if (r.length > 5 && r[5] == 'u') {
      (usul['${r[0]}:${r[1]}:${r[2]}:${r[3]}'] ??= []).add(r);
    }
  }
  rows.removeWhere(
    (r) =>
        r.length > 6 &&
        r[5] == 'f' &&
        bare(r[4]).isNotEmpty &&
        RegExp(r'^(:?\s*بضم الهاء)?$').hasMatch('${r[6]}'.trim()) &&
        (usul['${r[0]}:${r[1]}:${r[2]}:${r[3]}'] ?? const []).any(
          (u) => bare(u[4]) == bare(r[4]),
        ),
  );
}

/// «مَالِيَ لَآ أَرَى» (النمل ٢٠) with the quiet ya of Warsh, Abu 'Amr and Ibn
/// Dhakwan: told
/// under ياءات الإضافة, as Qalun's, not in the farsh (the user, 2026-11-26).
void maliYaIdafa(String riwaya, List<List> rows) {
  if (!const {'warsh', 'duri_abuamr', 'susi', 'ibn_dhakwan'}.contains(riwaya)) {
    return;
  }
  final i = rows.indexWhere(
    (r) =>
        r[0] == 27 &&
        r[1] == 20 &&
        r[2] == 3 &&
        (r[5] == 'f' || r.length > 7 && r[7] == 'ya_idafa'),
  );
  if (i < 0) return;
  rows[i] = [
    27,
    20,
    3,
    1,
    'مَالِي',
    'u',
    // Worded as the riwaya's other ya al-idafa: Nafi''s and Ibn 'Amir's
    // «بإسكان الياء», Abu 'Amr's «بإسكان ياء الإضافة».
    const {'warsh', 'ibn_dhakwan'}.contains(riwaya)
        ? 'بإسكان الياء'
        : 'بإسكان ياء الإضافة',
    'ya_idafa',
    if (rows[i].length > 8 && (rows[i][8] as Map).containsKey('source'))
      {'source': (rows[i][8] as Map)['source']},
  ];
}

/// The farsh no reader alike words in the same rows (the user, 2026-11-26):
/// Ya'qub's «رَفَثٌ وَلَا فُسُوقٌ» told as one, Abu Ja'far's «جِدَالٌ», and
/// Ya'qub's «وَجَٰعِلُ ٱلَّيۡلِ» (الأنعام ٩٦) as Ibn 'Amir's, its kasra restored,
/// and his «نَنۡكُسۡهُ» (يس ٦٨) with its quiet nun.
void ownFarshWording(String riwaya, List<List> rows) {
  void word(int s, int a, int w, String description, [String? text]) {
    for (final r in rows) {
      if (r[0] == s && r[1] == a && r[2] == w && r[5] == 'f') {
        if ('${r[6]}'.isEmpty) r[6] = description;
        if (text != null) {
          r[4] = text;
          // Its source quotation written wrong («وجَٰعلُ ٱلليلِ، نَنَكُسْهُ»):
          // not kept as the word's source.
          if (r.length > 8 && r[8] is Map) {
            (r[8] as Map).remove('vocalizationSource');
          }
        }
      }
    }
  }

  if (const {'ruways', 'rawh'}.contains(riwaya)) {
    word(2, 197, 8, 'بتنوين الثاء والقاف بالضم');
    // «نَنۡكُسۡهُ» (يس ٦٨): its second nun quiet, as its wording tells.
    word(36, 68, 2, '', 'نَنۡكُسۡهُ');
    word(
      6,
      96,
      2,
      'بألف بعد الجيم وكسر العين ورفع اللام، وجر «الليلِ»',
      'وَجَٰعِلُ ٱلَّيۡلِ',
    );
  }
  if (const {'ibn_wardan', 'ibn_jammaz'}.contains(riwaya)) {
    word(2, 197, 12, 'بتنوين اللام بالضم');
  }
}

/// «رَفَثٌ وَلَا فُسُوقٌ» (البقرة ١٩٧) told in one row by all who read both
/// with the damma's tanween, as Ya'qub's (the user, 2026-11-26).
void rafathFusuq(List<List> rows) {
  bool at(List r, int w) =>
      r[0] == 2 && r[1] == 197 && r[2] == w && r[3] == 1 && r[5] == 'f';
  final rafath = rows.where((r) => at(r, 8)).firstOrNull;
  final fusuq = rows.where((r) => at(r, 10)).firstOrNull;
  if (rafath == null || fusuq == null) return;
  final i = rows.indexOf(rafath);
  rows
    ..remove(fusuq)
    ..[i] = [
      2,
      197,
      8,
      3,
      '${rafath[4]} وَلَا ${fusuq[4]}',
      'f',
      'بتنوين الثاء والقاف بالضم',
      ...rafath.skip(7),
    ];
}

/// Warsh's ya al-idafa, «بفتح الياء» or «بإسكان الياء» on the speaker's ya
/// at the end of Hafs's word (إِنِّيَ، عَهۡدِيَ): told under ياءات الإضافة, as
/// Qalun's, with their wording; not in the farsh (the user, 2026-11-26).
void warshYaIdafa(String riwaya, Map quran, List<List> rows) {
  if (riwaya != 'warsh') return;
  final ayahs = {
    for (final a in (quran['ayahs'] as List).cast<List>())
      '${a[0]}:${a[1]}': '${a[4]}'.split(' '),
  };
  final moved = <List>[];
  for (final r in rows) {
    if (r[5] != 'f' ||
        !const {'بفتح الياء', 'بإسكان الياء'}.contains(r[6]) ||
        r.length > 7 && '${r[7]}'.isNotEmpty) {
      continue;
    }
    final words = ayahs['${r[0]}:${r[1]}'];
    if (words == null || (r[2] as int) + (r[3] as int) > words.length) continue;
    final hafs = words
        .sublist(r[2] as int, (r[2] as int) + (r[3] as int))
        .join(' ')
        .replaceAll(RegExp('[ۖ-ۜ]'), '');
    if (!RegExp(r'ي[َۡٓ]?$').hasMatch(hafs)) continue;
    r[5] = 'u';
    if (r.length < 8) r.add('');
    r[7] = 'ya_idafa';
    moved.add(r);
  }
  // After the word's other rows (its naql), where Warsh's usul tool puts it.
  for (final r in moved) {
    rows.remove(r);
    final last = rows.lastIndexWhere(
      (o) => o[0] == r[0] && o[1] == r[1] && o[2] == r[2],
    );
    final at = last >= 0
        ? last + 1
        : rows.indexWhere(
            (o) =>
                (o[0] as int) > (r[0] as int) ||
                o[0] == r[0] && (o[1] as int) > (r[1] as int) ||
                o[0] == r[0] && o[1] == r[1] && (o[2] as int) > (r[2] as int),
          );
    rows.insert(at < 0 ? rows.length : at, r);
  }
}
