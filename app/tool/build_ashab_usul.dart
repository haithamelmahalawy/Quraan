// The usul of al-Ashab — Hamza (Khalaf, Khallad), al-Kisa'i (Abu al-Harith,
// al-Duri) and Khalaf al-'Ashir (Ishaq, Idris) — from al-Taysir, the
// Shatibiyya and the Durrah, built on the chapters and wording of the readers
// already verified. The Quranpedia rows, worded against Warsh rather than
// Hafs, are kept aside in tool/ashab_raw and no longer drawn where a chapter
// built here tells the word. Rerunning gives the same file.
//   dart run tool/build_ashab_usul.dart
import 'dart:convert';
import 'dart:io';

import 'package:qiraat_mushaf/data/arabic.dart';
import 'package:qiraat_mushaf/data/waqf_hamza.dart';

import 'apply_dagger_alif.dart';
import 'apply_first_sakin.dart';
import 'correct_false_farsh.dart'
    show
        moveYaIdafa,
        huzuwanFarsh,
        kufuwanFarsh,
        istifhamWays,
        tahsibuhum,
        durriyyunFarsh,
        arjihi,
        tanaush,
        kiltaWays,
        falHaqq,
        tashtahi,
        laTara,
        maliyah;
import 'correct_reviewed_farsh.dart'
    show
        dropsAlif,
        qawariran,
        dropsSalasilAlif,
        salasilText,
        qalamAn,
        tashtahihText,
        roundSukun,
        ituniDescription,
        ituniText,
        kitabihiDescription,
        liyasuaDescription,
        luluDescription,
        liyasuaText;
import 'repeated_istifham.dart';
import 'build_data.dart' as bd show describe, currentRiwaya;

part 'ashab_farsh.dart';
part 'ashab_idgham.dart';
part 'ashab_imala.dart';
part 'ashab_waqf.dart';
part 'ashab_waqf_middle.dart';
part 'abuamr_usul.dart';

const ashabSource = 'ashab_pdf';
const ashabRiwayat = [
  'khalaf_hamzah',
  'khallad',
  'abul_harith',
  'duri_kisai',
  'ishaq',
  'idris',
];
const _hamza = {'khalaf_hamzah', 'khallad'};
const _kisai = {'abul_harith', 'duri_kisai'};
const _khalafAshir = {'ishaq', 'idris'};

/// «يَظَّٰهَرُونَ» (المجادلة ٢، ٣) for all who read it so (the user, 2026-11-24).
const yazzaharunDescription = 'بفتح الياء وفتح الظاء وتشديدها وفتح الهاء';

/// «بِشَهَٰدَتِهِمۡ» (المعارج ٣٣) for all who read it in the singular (the
/// user, 2026-11-24).
const shahadatihimDescription = 'بحذف الألف الثانية (على الإفراد)';

/// «سَلَٰسِلَ» (الإنسان ٤) for all who stop on it without the alif (the user,
/// 2026-11-24).
const salasilaDescription = 'بحذف الألف وصلًا ووقفًا مع إسكان اللام وقفًا';

typedef _Word = ({int s, int a, int w, String t});

String _bare(String s) =>
    s.replaceAll('ٱ', 'ا').replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '');

String _key(Object s, Object a, Object w) => '$s:$a:$w';

/// The verified readers' rows the Ashab read alike, by chapter.
class AshabSources {
  AshabSources(
    this.ruways,
    this.hisham,
    this.qalun,
    this.shubah,
    this.verified,
  );

  /// Ya'qub's «ضم هاء الضمير» rows; Hamza's are «عليهم، إليهم، لديهم» of them.
  /// Ruways's «إشمام الصاد صوت الزاي» in the twelve places, read by al-Ashab.
  final List<List> ruways;

  /// Hisham's «إشمام حركة بحركة» in قيل وأخواتها, read by al-Kisa'i; his
  /// idgham rows, worded and written as al-Ashab's.
  final List<List> hisham;

  /// Qalun's «وَيُعَذِّب مَّن».
  final List<List> qalun;

  /// Shu'bah's «فِيهِ مُهَانًا» without the silah.
  final List<List> shubah;

  /// Each verified reader's rows by the word they begin at: the farsh read
  /// alike is taken from them.
  final Map<String, Map<String, List<List>>> verified;

  static AshabSources load(String Function(String id) read) {
    List<List> rows(String id) =>
        ((jsonDecode(read(id)) as Map)['variants'] as List).cast<List>();
    return AshabSources(
      rows('ruways'),
      rows('hisham'),
      rows('qalun'),
      rows('shubah'),
      {
        for (final r in _verifiedOrder)
          r: () {
            final at = <String, List<List>>{};
            for (final v in rows(r)) {
              (at[_key(v[0], v[1], v[2])] ??= []).add(v);
            }
            return at;
          }(),
      },
    );
  }
}

/// The Quranpedia rows of [id] as they first were.
List<List> ashabRaw(String id) =>
    (jsonDecode(File('tool/ashab_raw/$id.json').readAsStringSync()) as List)
        .cast<List>();

Map<String, int> buildAshabUsul(
  Map quran,
  Map data,
  String id,
  AshabSources sources, {
  required List<List> raw,
  Map? book,
}) {
  if (!ashabRiwayat.contains(id)) {
    throw ArgumentError.value(id, 'id', 'Not one of al-Ashab');
  }
  final words = <_Word>[
    for (final a in quran['ayahs'] as List)
      for (final (w, t) in (a[4] as String).split(' ').indexed)
        (s: a[0] as int, a: a[1] as int, w: w, t: t),
  ];
  final index = {for (final w in words) _key(w.s, w.a, w.w): w};
  final rows = <List>[];
  final told = <String>{};
  final counts = <String, int>{};
  // The reader's text of a word so far: the rules told on it, one on another.
  final textAt = <String, String>{};
  final rowsAt = <String, List<List>>{};
  void setText(String key, String text) {
    textAt[key] = text;
    for (final v in rowsAt[key] ?? const <List>[]) {
      // The farsh without Khalaf's sakt, told by its own row: one row in the
      // hamesh with Khallad's (يُؤَدِّهۡ; the user, 2026-11-18).
      if ('${v[4]}'.isNotEmpty) {
        v[4] = v[5] == 'f' ? text.replaceAll('ۜ', '') : text;
      }
    }
  }

  void add(
    _Word w,
    String rule,
    String how, {
    required String text,
    List<String> ways = const [],
    String? context,
  }) {
    final key = _key(w.s, w.a, w.w);
    final count = w.t.split(' ').length;
    final row = <Object>[
      w.s,
      w.a,
      w.w,
      count,
      text,
      'u',
      how,
      rule,
      {
        'source': ashabSource,
        if (ways.isNotEmpty) ...{'ways': ways, 'ownWays': true},
        'context': ?context,
      },
    ];
    rows.add(row);
    (rowsAt[key] ??= []).add(row);
    for (var i = 0; i < count; i++) {
      told.add(_key(w.s, w.a, w.w + i));
    }
    if (text.isNotEmpty && count == 1) setText(key, text);
    counts.update(rule, (n) => n + 1, ifAbsent: () => 1);
  }

  void copy(List v) {
    final meta = v.length > 8 && v[8] is Map
        ? Map<String, Object?>.from(v[8] as Map)
        : <String, Object?>{};
    final row = [
      ...v.take(8),
      for (var i = v.length; i < 8; i++) '',
      meta
        ..remove('sourcePage')
        ..['source'] = ashabSource,
    ];
    rows.add(row);
    for (var i = 0; i < (v[3] as int); i++) {
      told.add(_key(v[0], v[1], (v[2] as int) + i));
    }
    if (v[3] == 1) {
      final key = _key(v[0], v[1], v[2]);
      (rowsAt[key] ??= []).add(row);
      if ('${v[4]}'.isNotEmpty) textAt[key] = '${v[4]}';
    }
    counts.update('${row[7]}', (n) => n + 1, ifAbsent: () => 1);
  }

  // ---- هاء الكناية: «عليهم، إليهم، لديهم» بضم الهاء وصلًا ووقفًا لحمزة،
  // كما يقرؤها يعقوب؛ لا «عاليهم» (بالألف).
  if (_hamza.contains(id)) {
    final hum = RegExp(r'^[وف]?(عليهم|إليهم|لديهم)$');
    final sites = {
      for (final w in words)
        if (!w.t.contains('ٰ') && hum.hasMatch(_bare(w.t))) _key(w.s, w.a, w.w),
    };
    for (final v in sources.ruways) {
      if (v.length > 7 &&
          v[7] == 'ha_damir' &&
          sites.contains(_key(v[0], v[1], v[2]))) {
        copy(v);
      }
    }
  }

  // ---- هاء الكناية: ضم الهاء قبل الساكن وصلًا بعد كسرة أو ياء، إتباعًا
  // للميم (بِهُمُ ٱلۡأَسۡبَابُ، عَلَيۡهُمُ ٱلۡقِتَالُ)، للأصحاب كلهم؛ وقفًا
  // كحفص. ما قرأه حمزة بالضم أصلًا («عليهم، إليهم، لديهم») تقدّم.
  for (var i = 0; i + 1 < words.length; i++) {
    final w = words[i], next = words[i + 1];
    final key = _key(w.s, w.a, w.w);
    if (told.contains(key) || next.s != w.s || next.a != w.a) continue;
    if (!next.t.startsWith('ٱ')) continue;
    final m = RegExp('هِمُ([ۖ-ۛ]*)\$').firstMatch(w.t);
    if (m == null) continue;
    add(
      w,
      'ha_damir',
      'بضم الهاء إتباعًا للميم قبل الساكن',
      text: '${w.t.substring(0, m.start)}هُمُ${m[1]}',
      // Its whole word: al-Kisa'i's «عَلَيۡهُمُ ٱلۡأَوۡلَيَٰنِ» apart from Hamza's
      // «عَلَيۡهُمُ ٱلۡأَوَّلِينَ» (المائدة ١٠٧; the user, 2027-01-01).
      context: (w.s, w.a, w.w) == (5, 107, 12)
          ? _kisai.contains(id)
                ? 'عَلَيۡهُمُ ٱلۡأَوۡلَيَٰنِ'
                : 'عَلَيۡهُمُ ٱلۡأَوَّلِينَ'
          : null,
    );
  }

  // ---- الإشمام، إشمام حرف بحرف: الصاد الساكنة قبل الدال في اثني عشر موضعًا
  // للأصحاب كرويس؛ و«الصراط، صراط» لخلف حيث وقعا ولخلاد في أول الفاتحة؛
  // و«المصيطرون، بمصيطر» لخلف، ولخلاد بخلف عنه والإشمام المقدّم.
  for (final v in sources.ruways) {
    if (v.length > 7 && v[7] == 'ishmam_sad') copy(v);
  }
  if (_hamza.contains(id)) {
    const how = 'بإشمام الصاد صوت الزاي';
    final khalaf = id == 'khalaf_hamzah';
    for (final w in words) {
      final bare = _bare(w.t);
      final sirat = RegExp(r'^(ال)?صرط[اكي]?$').hasMatch(bare);
      final musaytir = RegExp(r'^(المصيطرون|بمصيطر)$').hasMatch(bare);
      if (!sirat && !musaytir) continue;
      if (sirat && !khalaf && _key(w.s, w.a, w.w) != '1:6:1') continue;
      final khulf = musaytir && !khalaf;
      // «ٱلۡمُصَيۡطِرُونَ» (الطور ٣٧): drawn without the sin under the sad;
      // Khallad's pure sad first (the user, 2026-11-25).
      final tur = _key(w.s, w.a, w.w) == '52:37:6';
      add(
        w,
        'ishmam_sad',
        !khulf
            ? how
            : tur
            ? '$how بخلف عنه، والصاد الخالصة هي المقدّمة'
            : '$how بخلف عنه، والإشمام هو المقدّم',
        text: tur ? 'ٱلۡمُصَيۡطِرُونَ' : '',
        ways: !khulf
            ? const []
            : tur
            ? const ['الصاد الخالصة، وهي المقدّمة', 'الإشمام']
            : const ['الإشمام، وهو المقدّم', 'الصاد الخالصة'],
      );
    }
  }

  // ---- الإشمام، إشمام حركة بحركة: «قيل، غيض، جيء، حيل، سيق، سيء، سيئت»
  // للكسائي كهشام، ومنها «قيل» الثانية في المجادلة.
  if (_kisai.contains(id)) {
    for (final v in sources.hisham) {
      if (v.length > 7 && v[7] == 'ishmam') copy(v);
    }
    if (!told.contains('58:11:14')) {
      add(index['58:11:14']!, 'ishmam', 'بإشمام كسرة القاف ضمًّا', text: '');
    }
  }

  // ---- الهمزتان من كلمة والاستفهام: «ءَأَٰمَنتُمۡ» (الأعراف، طه، الشعراء)،
  // «أَءِنَّ لَنَا» (الأعراف)، «أَءِنَّكُمۡ» (العنكبوت ٢٨)، «ءَأَعۡجَمِيّٞ»
  // (فصلت) بتحقيق الهمزتين للأصحاب كشعبة؛ و«ءَأَن كَانَ» (القلم) لحمزة.
  for (final v in sources.shubah) {
    final at = _key(v[0], v[1], v[2]);
    if (const {
          '7:123:2',
          '20:71:1',
          '26:49:1',
          '7:113:4',
          '29:28:4',
          '41:44:8',
        }.contains(at) ||
        at == '68:14:0' && _hamza.contains(id)) {
      copy(v);
    }
  }
  // الاستفهام المكرر للكسائي: الاستفهام في الأول كحفص، والإخبار في الثاني
  // بهمزة واحدة مكسورة كقالون؛ و«إِنَّنَا» في النمل كهشام؛ والعنكبوت
  // بالاستفهام فيهما.
  if (_kisai.contains(id)) {
    for (final k in const [
      '13:5:7',
      '17:49:5',
      '17:98:10',
      '23:82:6',
      '32:10:5',
      '37:16:5',
      '37:53:5',
      '56:47:7',
      '79:11:0',
    ]) {
      final w = index[k]!;
      add(
        w,
        'tasheel_word',
        'بالإخبار بهمزة واحدة مكسورة',
        text: w.t.replaceFirst(RegExp('^أَ[ءئ]ِ'), 'إِ'),
      );
    }
    for (final v in sources.hisham) {
      if (v[0] == 27 && v[1] == 67 && v[2] == 7) copy(v);
    }
  }

  // ---- النقل في «فسل، وسل» للكسائي وخلف العاشر، كابن كثير: وصف البزي،
  // والنص من حفص بلا صلته (فَسَلۡهُمۡ).
  if (_kisai.contains(id) || _khalafAshir.contains(id)) {
    for (final w in words) {
      final bare = _bare(w.t);
      if (!RegExp('^[وف]سل').hasMatch(bare) || !w.t.contains('ٔ')) continue;
      final his =
          (sources.verified['bazzi']![_key(w.s, w.a, w.w)] ?? const <List>[])
              .where((v) => '${v[6]}'.startsWith('بنقل حركة الهمزة'))
              .firstOrNull;
      if (his == null) continue;
      final row = [
        w.s,
        w.a,
        w.w,
        1,
        w.t.replaceFirst(RegExp('سۡـ[َٔ]{2}'), 'سَ'),
        // Of the usul, «النقل», as Ibn Kathir's, though the book tells it
        // in its farsh (the user, 2026-11-14).
        'u',
        his[6],
        his.length > 7 ? his[7] : '',
        {'source': ashabSource, 'farshFrom': 'bazzi'},
      ];
      rows.add(row);
      told.add(_key(w.s, w.a, w.w));
      counts.update('naql sal', (n) => n + 1, ifAbsent: () => 1);
    }
  }

  // ---- ياءات الإضافة والزوائد التي لا يذكرها الكتاب في فرشه، من الدليل:
  // الإسكان بنص رويس حيث قرأه، وإلا بنص حفص والياء ساكنة؛ والزوائد بصفوف
  // من قرأها كذلك. وهي تحل محل قراءة الكتاب في كلمتها.
  final reserved = <String>{};
  {
    final hamza = _hamza.contains(id), ashir = _khalafAshir.contains(id);
    final iskan = [
      '5:116:10',
      '14:22:22',
      '38:69:2',
      if (hamza) ...['34:13:17', '39:38:16', '67:28:3'],
      if (hamza || ashir) ...['36:22:0', '27:20:3'],
    ];
    for (final k in iskan) {
      final ruways = (sources.verified['ruways']![k] ?? const <List>[])
          .where((v) => v.length > 7 && v[7] == 'ya_idafa')
          .firstOrNull;
      reserved.add(k);
      if (ruways != null) {
        copy(ruways);
        continue;
      }
      final w = index[k]!;
      add(
        w,
        'ya_idafa',
        'بإسكان ياء الإضافة',
        text: w.t.replaceFirstMapped(RegExp(r'يَ([ۖ-ۛ]*)$'), (m) => 'ي${m[1]}'),
      );
    }
    // The zawa'id: (riwaya the row is taken from, place, readers).
    for (final (from, k, who) in [
      ('ibn_wardan', '14:40:8', _hamza),
      ('qalun', '11:105:1', _kisai),
      ('ibn_wardan', '18:64:4', _kisai),
      ('bazzi', '27:36:7', ashabRiwayat.toSet()),
      ('ruways', '27:36:4', _hamza),
    ]) {
      if (!who.contains(id)) continue;
      final row = (sources.verified[from]![k] ?? const <List>[])
          // «أَتُمِدُّوٓنِّۦ» told under the idgham, as Ya'qub's (the user,
          // 2026-11-24).
          .where((v) => v.length > 7 && (v[7] == 'ya_zaida' || k == '27:36:4'))
          .firstOrNull;
      if (row == null) continue;
      reserved.add(k);
      copy(row);
    }
  }

  // ---- كلمات من هاء الكناية، فرشًا كما يكتبها شعبة: «يؤده، نؤته، نوله،
  // نصله» بإسكان الهاء لحمزة (صفوف شعبة)؛ «أنسانيه، عليهِ الله» بكسر الهاء
  // للأصحاب؛ «ويتقه»؛ «أرجه، فألقه، يرضه» للكسائي وخلف العاشر. من نص حفص
  // بتغيير حركة الهاء وحدها.
  {
    final hamza = _hamza.contains(id);
    final others = _kisai.contains(id) || _khalafAshir.contains(id);
    void ha(String k, String how, String Function(String) change) {
      reserved.add(k);
      final shubah = (sources.verified['shubah']![k] ?? const <List>[])
          .where((v) => '${v[6]}' == how)
          .firstOrNull;
      if (shubah != null) {
        copy(shubah);
        return;
      }
      final w = index[k]!;
      final row = [
        w.s,
        w.a,
        w.w,
        1,
        change(w.t),
        'f',
        how,
        '',
        {'source': ashabSource},
      ];
      rows.add(row);
      told.add(k);
      counts.update('ha words', (n) => n + 1, ifAbsent: () => 1);
    }

    // The ha with the vowel [v] and the silah's letter [silah], or quiet.
    String Function(String) haWith(String v, [String silah = '']) =>
        (t) => t.replaceFirstMapped(
          RegExp(r'ه[ُِۡ]?[ۥۦ]?(ٓ?)([ۖ-ۛ]*)$'),
          (m) => 'ه$v$silah${m[1]}${m[2]}',
        );
    if (hamza) {
      for (final k in const [
        '3:75:7',
        '3:75:15',
        '3:145:14',
        '3:145:20',
        '42:20:14',
        '4:115:13',
        '4:115:16',
      ]) {
        ha(k, 'بإسكان الهاء', haWith('ۡ'));
      }
    }
    ha('18:63:10', 'بكسر الهاء', haWith('ِ'));
    ha('48:10:20', 'بكسر الهاء', haWith('ِ'));
    // وَيَتَّقۡهِ: the qaf with the kasra; the ha joined (Khalaf, al-Kisa'i,
    // Khalaf al-'Ashir) or quiet (Khallad, by al-Taysir).
    ha(
      '24:52:6',
      id == 'khallad' ? 'بكسر القاف وإسكان الهاء' : 'بكسر القاف والهاء وصلتها',
      (t) => haWith(id == 'khallad' ? 'ۡ' : 'ِ', id == 'khallad' ? '' : 'ۦ')(
        t.replaceFirst('قۡ', 'قِ'),
      ),
    );
    if (others) {
      for (final k in const ['7:111:1', '26:36:1', '27:28:3']) {
        ha(k, 'بكسر الهاء وصلتها', haWith('ِ', 'ۦ'));
      }
      ha('39:7:12', 'بضم الهاء وصلتها', haWith('ُ', 'ۥ'));
    }
  }

  // ---- الإدغام، على نص هشام ووصفه: «بإدغام الدال في الجيم».
  _idgham(id, words, sources, add, copy);

  // ---- الوقف على الهمز لحمزة: المتطرف كهشام، ولخلاد الرسمي معه.
  counts['waqf final'] = _waqfFinal(id, index, sources.hisham, copy, rows.add);
  counts['waqf middle'] = _waqfMiddle(id, words, rows.add);
  counts['waqf separated'] = _waqfSeparated(id, words, rows.add);
  counts['waqf own'] = _waqfOwn(id, words, rows.add);

  // ---- السكت قبل الهمز، وصلًا، من التيسير وزيادة الشاطبية: لخلف على «أل»
  // و«شيء» بلا خلاف، وعلى الساكن المفصول بخلف عنه؛ ولخلاد مثله على «أل»
  // و«شيء» بلا خلاف (المستخدم، 2026-11-12). ترك السكت هو المقدّم حيث كان
  // الخلاف، طريق التيسير. لا سكت
  // على حرف المد، ولا على الموصول في كلمة. وعلى آخر الآية قبل همز أول التي
  // تليها وصلًا (قَدِيرٌۜ ۝ أَلَمۡ)، لا بين سورتين (المستخدم، 2026-11-18).
  if (_hamza.contains(id)) {
    final khalaf = id == 'khalaf_hamzah';
    const khulf = ['السكت', 'ترك السكت، وهو المقدّم'];
    const after = '، وترك السكت هو المقدّم';
    // The sakin's letter and its marks, then the hamza.
    // And «ءَآلۡـَٰٔنَ» (يونس ٥١، ٩١), its lam the article's (the user,
    // 2026-11-23).
    // «لۡـَٔيۡكَةِ» (الشعراء ١٧٦، ص ١٣) too, its article's alif unwritten (the
    // user, 2026-11-25).
    final al = RegExp(
      '^(ءَ(?:آ|آ)لۡ|لۡ|(?:[وفبلكأ][َِ]?){0,3}(?:ٱلۡ|(?<=[َِ])لۡ))(?=ـ?[ءأإآٔ])',
    );
    // And «لِشَاْيۡءٍ» (الكهف ٢٣), its extra alif (the user, 2026-11-24).
    final shay = RegExp('^([وفبلك]?[َِ]?شَ(?:اْ)?يۡ)(?=ـ?[ءٔ])');
    // The last letter sakin: a sukun, or a tanween (before its alif).
    final sakinEnd = RegExp(r'(ۡ|[ًࣰٌࣱٍࣲ])([اى]?[ۖ-ۛ]*)$|(ۡ)(ا[ْ۟][ۖ-ۛ]*)$');
    String marked(String key, String hafs, int at) {
      final t = textAt[key] ?? hafs;
      return '${t.substring(0, at)}ۜ${t.substring(at)}';
    }

    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      final key = _key(w.s, w.a, w.w);
      final own = textAt[key] ?? w.t;
      final a = al.firstMatch(own), b = shay.firstMatch(own);
      // Khalaf's «شيء» with its tanween before a hamza (شَيۡءٍ إِنَّمَا): the
      // sakt on its ya, and on its tanween by khulf (the user, 2026-11-12).
      final next = i + 1 < words.length ? words[i + 1] : null;
      final apart =
          khalaf &&
              b != null &&
              next != null &&
              next.s == w.s &&
              RegExp('^[ءأإآ]').hasMatch(next.t)
          ? sakinEnd.firstMatch(own)
          : null;
      if (apart != null) {
        final t = marked(key, w.t, b!.end);
        final at = apart.start + (apart[1] ?? apart[3])!.length + 1;
        add(
          w,
          'sakt',
          'بالسكت على الياء الساكنة في «شيء» قبل الهمز، وعلى تنوينها قبل '
              'الهمز بعدها بخلف عنه، وترك السكت عليه هو المقدّم',
          text: '${t.substring(0, at)}ۜ${t.substring(at)}',
          ways: const [
            'السكت على الياء والتنوين',
            'السكت على الياء وحدها، وهو المقدّم',
          ],
        );
        continue;
      }
      if (a != null || b != null) {
        final what = a != null ? 'لام التعريف' : 'الياء الساكنة في «شيء»';
        // Khallad's by khulf, without it the first (the user, 2026-11-24).
        add(
          w,
          'sakt',
          khalaf
              ? 'بالسكت على $what قبل الهمز'
              : 'بالسكت على $what قبل الهمز بخلف عنه، وعدم السكت هو المقدّم',
          text: marked(key, w.t, (a ?? b)!.end),
          ways: khalaf ? const [] : khalladSaktWays,
        );
        continue;
      }
      if (!khalaf || i + 1 == words.length) continue;
      final following = words[i + 1];
      // Into the next surah too, its first word: Hamza joins the surahs
      // without the basmala (وَٱقۡتَرِب ۝ إِنَّآ، العلق ١٩؛ the user, 2026-11-25).
      final nextSurah = following.s != w.s;
      if (nextSurah && (following.a != 1 || following.w != 0)) continue;
      if (!RegExp('^[ءأإآ]').hasMatch(following.t)) continue;
      // The opening letters, the last one's name ending sakin (الٓمٓ ۝ أَحَسِبَ،
      // العنكبوت ١-٢): the sakt after it (the user, 2026-11-24).
      if (w.a == 1 && w.w == 0 && RegExp(r'[منلصقكسع]ٓ$').hasMatch(own)) {
        add(
          w,
          'sakt',
          'بالسكت على الساكن المفصول قبل الهمز بخلف عنه$after',
          text: '${textAt[key] ?? w.t}ۜ',
          ways: khulf,
        );
        continue;
      }
      // A surah's last tanween written by the iqlab before the basmala's ba
      // (حَامِيَةُۢ، مُّمَدَّدَةِۭ، خَوۡفِۭ): a tanween before the hamza joined.
      final joined = nextSurah
          ? own
                .replaceAll('ُۢ', 'ٌ')
                .replaceAll('ِۭ', 'ٍ')
                .replaceAll('َۢ', 'ً')
          : own;
      final end = sakinEnd.firstMatch(joined);
      // A surah's last letter written bare, quiet in the joining
      // (وَٱقۡتَرِب۩، أَمۡثَٰلَكُم).
      final bare = end == null && nextSurah
          ? RegExp(r'[ء-ي]([ۖ-ۜ۩]*)$').firstMatch(own)
          : null;
      if (end == null && bare == null) continue;
      add(
        w,
        'sakt',
        'بالسكت على الساكن المفصول قبل الهمز بخلف عنه$after',
        text: joined != own
            ? '${joined.substring(0, end!.start + (end[1] ?? end[3])!.length)}ۜ'
                  '${joined.substring(end.start + (end[1] ?? end[3])!.length)}'
            : marked(
                key,
                w.t,
                end != null
                    ? end.start + (end[1] ?? end[3])!.length
                    : bare!.start + 1,
              ),
        ways: khulf,
      );
    }
  }

  // ---- الفرش، من «التسهيل لقراءات التنزيل»؛ ومعه لا يبقى من صفوف
  // Quranpedia شيء.
  if (book != null) {
    final f = _farsh(id, book, index, textAt, sources.verified, rows.add);
    // «وَسۡـَٔلُواْ» the book tells in its farsh too: told once, in «النقل»
    // of the usul, not again in the hamesh (the user, 2026-11-14).
    bool naql(List v) => '${v[6]}'.startsWith('بنقل حركة الهمزة إلى السين');
    final naqlAt = {
      for (final v in rows)
        if (v[5] == 'u' && naql(v)) _key(v[0], v[1], v[2]),
    };
    rows.removeWhere(
      (v) => v[5] != 'u' && naql(v) && naqlAt.contains(_key(v[0], v[1], v[2])),
    );
    counts['farsh copied'] = f.copied;
    counts['farsh worded'] = f.worded;
    counts['farsh quoted'] = f.quoted;
    counts['book usul'] = f.usul;
    raw = const [];
    // ---- الإمالة والتقليل، من قسم الممال في الكتاب.
    counts['imala'] = _imala(
      id,
      book,
      index,
      sources.verified['ibn_dhakwan']!,
      rows.add,
    );
    // The book's span of two words both ending in an alif maqsura
    // («وَمُوسَىٰ وَعِيسَىٰٓ»، «ٱلۡأُنثَىٰ بِٱلۡأُنثَىٰ»): the second leaned as the first,
    // not the particles that never lean (the user, 2026-11-16).
    const particles = {'الى', 'على', 'حتى', 'لدى'};
    for (final e in book['entries'] as List) {
      if (e[4] != 'mumal' || (e[3] as int) < 2) continue;
      final (s, a, from) = (e[0] as int, e[1] as int, e[2] as int);
      final mine = (e[5] as List).any(
        (g) => (g[1] as List).contains(id) || (g[2] as List).contains(id),
      );
      if (!mine) continue;
      final words = [
        for (var i = from; i < from + (e[3] as int); i++)
          if (index[_key(s, a, i)] case final w?)
            if (_bare(w.t).contains('ى') &&
                !particles.contains(
                  _bare(w.t)
                      .replaceFirst(RegExp('^[وف]'), '')
                      .replaceAll('إ', 'ا'),
                ))
              w,
      ];
      if (words.length < 2) continue;
      final first = rows
          .cast<List>()
          .where(
            (r) =>
                r[0] == s &&
                r[1] == a &&
                words.any((w) => w.w == r[2]) &&
                r[5] == 'u' &&
                '${r[6]}'.contains('إمالة') &&
                !(r.length > 8 &&
                    r[8] is Map &&
                    (r[8] as Map)['stopOnly'] == true),
          )
          .firstOrNull;
      if (first == null) continue;
      for (final w in words) {
        if (rows.cast<List>().any(
          (r) =>
              r[0] == s &&
              r[1] == a &&
              r[2] == w.w &&
              '${r[6]}'.contains(RegExp('إمالة|تقليل')),
        )) {
          continue;
        }
        rows.add([s, a, w.w, ...first.skip(3)]);
      }
    }
  }

  // ---- الوقف بالهاء على تاء التأنيث المبسوطة للكسائي (رَحۡمَتَ، نِعۡمَتَ):
  // صفوف البزي ورويس حيث يقرأ الكلمة مفردة، إلا «يا أبت»؛ و«مرضات، اللات،
  // ذات بهجة، ولات، هيهات، جمالت» له وحده. ثم تمال هاؤها كالمربوطة (المستخدم،
  // 2026-11-12).
  if (_kisai.contains(id)) {
    final told = {
      for (final v in rows)
        if (v[7] == 'rasm_stop') _key(v[0], v[1], v[2]),
    };
    final stops = <String, String>{};
    for (final src in const ['bazzi', 'ruways']) {
      for (final list in sources.verified[src]!.values) {
        for (final v in list) {
          if (v.length < 9 || v[7] != 'rasm_stop') continue;
          if (!'${v[6]}'.contains('تاء التأنيث')) continue;
          final key = _key(v[0], v[1], v[2]);
          final word = index[key];
          if (word == null || _bare(word.t).contains('يأبت')) continue;
          // His farsh read in the plural (كَلِمَٰتُ): no feminine ha.
          final own = textAt[key];
          if (own != null && _bare(own).contains('ات')) continue;
          if (told.add(key)) {
            copy([
              ...v.take(8),
              {...(v[8] as Map), 'farshFrom': src},
            ]);
          }
          stops[key] = '${(v[8] as Map)['stopText'] ?? word.t}';
        }
      }
    }
    for (final word in index.values) {
      final key = _key(word.s, word.a, word.w);
      final bare = _bare(word.t);
      final next = index[_key(word.s, word.a, word.w + 1)];
      final his =
          RegExp(r'^(و?مرضات|ا?للت|ولات|هيهات|جملت)$').hasMatch(bare) ||
          bare == 'ذات' && next != null && _bare(next.t).startsWith('بهج');
      if (!his || !told.add(key)) continue;
      rows.add([
        word.s,
        word.a,
        word.w,
        1,
        '',
        'u',
        'بالوقف بالهاء',
        'rasm_stop',
        {
          'source': ashabSource,
          'stopOnly': true,
          'stopText': word.t.replaceFirst(RegExp(r'ت[ً-ٟۖ-ۛ]*$'), 'هۡ'),
        },
      ]);
      stops[key] = word.t;
    }
    // «فَمَالِ، مَالِ»: the stop on the alif, his by a khulf (the user,
    // 2026-12-30).
    for (final (s, a, w) in _malStops) {
      final key = _key(s, a, w);
      final word = index[key];
      if (word == null || !told.add(key)) continue;
      rows.add([
        s,
        a,
        w,
        1,
        '',
        'u',
        _malStop,
        'rasm_stop',
        {
          'source': ashabSource,
          'stopOnly': true,
          'bandNote': 'بخلف عنه',
          'stopText': word.t.replaceFirst(RegExp(r'لِ$'), ''),
        },
      ]);
    }
    // Its ha as a feminine ha: imala by the letter before it.
    final imala = {
      for (final v in rows)
        if (v[7] == 'imala_ha') _key(v[0], v[1], v[2]),
    };
    for (final MapEntry(:key, :value) in stops.entries) {
      if (imala.contains(key)) continue;
      // The word as he stops on it (ثَمَرَهۡ), its ha a feminine one.
      final how = _kisaiHa(
        value
            .replaceFirst(RegExp(r'ت(?=[ً-ٟۖ-ۛ]*$)'), 'ة')
            .replaceFirst(RegExp(r'هۡ$'), 'ة'),
      );
      if (how == null) continue;
      final w = index[key]!;
      final khulf = how == _KisaiHa.khulf;
      // The book's imala of an alif his singular has not (ثَمَرَهۡ).
      rows.removeWhere(
        (v) =>
            _key(v[0], v[1], v[2]) == key &&
            v[7] == '' &&
            '${v[6]}'.startsWith('بإمالة الألف'),
      );
      rows.add([
        w.s,
        w.a,
        w.w,
        1,
        '',
        'u',
        khulf
            ? 'بإمالة هاء التأنيث وما قبلها وقفًا بخلف عنه'
            : 'بإمالة هاء التأنيث وما قبلها وقفًا قولًا واحدًا',
        'imala_ha',
        {
          'source': ashabSource,
          'stopOnly': true,
          if (khulf) 'ways': const ['الإمالة', 'الفتح'],
          if (khulf) 'ownWays': true,
        },
      ]);
    }
  }

  // ---- هاء الكناية: «فِيهِ مُهَانًا» بلا صلة، كشعبة وكل من خالف حفصًا.
  for (final v in sources.shubah) {
    if (v[0] == 25 && v[1] == 69 && v[2] == 6) copy(v);
  }

  // The ya's rows above over the book's farsh of their word.
  rows.removeWhere(
    (v) =>
        reserved.contains(_key(v[0], v[1], v[2])) &&
        v[5] != 'u' &&
        v[8] is Map &&
        ((v[8] as Map)['book'] == 'kharouf' ||
            (v[8] as Map).containsKey('farshFrom')),
  );

  // «فَمَن تَطَوَّعَ خَيۡرٗا فَهُوَ» (البقرة ١٨٤): al-Ashab read it as Hafs; the
  // ya and the shadda are the first one's alone (١٥٨، «وفي يطّوّع في التا يا
  // شاع»), the book's row here a slip (the user, 2026-11-18).
  rows.removeWhere(
    (v) => v[0] == 2 && v[1] == 184 && v[2] == 20 && v[5] != 'u',
  );

  // The idgham without ghunna over the two words as the reader reads each
  // (the sakt of «وَٱلۡۜأَرۡضِ» kept).
  // And as his farsh reads the word (حَقّٖ وَّيَقُولُ, Hamza's «ويقول»).
  final farshOf = {
    for (final v in rows)
      if (v[5] != 'u' && v[3] == 1 && '${v[4]}'.isNotEmpty)
        _key(v[0], v[1], v[2]): '${v[4]}',
  };
  String read(String k) {
    // The farsh with Khalaf's sakt drawn on it (بِقِنطَارٖ يُّؤَدِّهۡۜ).
    final f = farshOf[k], t = textAt[k];
    if (f != null && t != null && t.replaceAll('ۜ', '') == f) return t;
    return f ?? t ?? index[k]!.t;
  }

  // Khalaf's idgham into a word his farsh starts with a ya or a waw where
  // Hafs's does not (مَن يَطَّوَّعۡ for «تطوع»; the user, 2026-11-18).
  if (id == 'khalaf_hamzah') {
    final nun = RegExp(r'(نۡ?|[ًࣰٌࣱٍࣲٖٗٞ][اى]?)[ۖ-ۛ]*$');
    final told = {
      for (final v in rows)
        if (v[7] == 'idgham_bila_ghunna') _key(v[0], v[1], v[2]),
    };
    for (var i = 0; i + 1 < words.length; i++) {
      final w = words[i], next = words[i + 1];
      if (next.s != w.s) continue;
      final k = _key(w.s, w.a, w.w), nk = _key(next.s, next.a, next.w);
      final own = farshOf[nk];
      if (own == null || told.contains(k)) continue;
      if (RegExp('^[وي]').hasMatch(next.t) || !RegExp('^[وي]').hasMatch(own)) {
        continue;
      }
      final m = nun.firstMatch(read(k));
      if (m == null) continue;
      final what = m[1]!.startsWith('ن') ? 'النون' : 'التنوين';
      rows.add([
        w.s,
        w.a,
        w.w,
        next.a == w.a ? 2 : 1,
        '',
        'u',
        'بإدغام $what في ${_letterName[own.substring(0, 1)]} وترك الغنة',
        'idgham_bila_ghunna',
        {'source': ashabSource},
      ]);
    }
  }
  // A sakin his farsh ends a word with where Hafs's has a vowel, before a
  // hamza (قَالَ ٱعۡلَمۡ أَنَّ ٱللَّهَ, Hafs's «أَعۡلَمُ»; the user, 2026-11-18):
  // Khalaf's sakt on it, as on any separated sakin, and the stop on the
  // hamza after it, Hamza's two narrators.
  if (_hamza.contains(id)) {
    final sakinEnd = RegExp(r'(ۡ|[ًࣰٌࣱٍࣲ])([اى]?[ۖ-ۛ]*)$|(ۡ)(ا[ْ۟][ۖ-ۛ]*)$');
    final mimJam = RegExp(r'(ه[ُِ]|ك[ُ]|ت[ُ])مۡ[ۖ-ۛ]*$');
    bool has(String k, String rule) =>
        rows.any((v) => _key(v[0], v[1], v[2]) == k && v[7] == rule);
    for (var i = 0; i + 1 < words.length; i++) {
      final w = words[i], next = words[i + 1];
      if (next.s != w.s || next.a != w.a) continue;
      final k = _key(w.s, w.a, w.w), nk = _key(next.s, next.a, next.w);
      // The wasl alif as Hafs writes it (ٱعۡلَمۡ, the book's «اْعْلَمْ»).
      final own = farshOf[k]?.replaceFirstMapped(
        RegExp('^([وف]?[َِ]?)اْ'),
        (m) => '${m[1]}ٱ',
      );
      if (own == null || sakinEnd.hasMatch(w.t)) continue;
      final end = sakinEnd.firstMatch(own);
      if (end == null || !RegExp('^[ءأإآ]').hasMatch(read(nk))) continue;
      if (id == 'khalaf_hamzah' && !has(k, 'sakt')) {
        final at = end.start + (end[1] ?? end[3])!.length;
        rows.add([
          w.s,
          w.a,
          w.w,
          1,
          '${own.substring(0, at)}ۜ${own.substring(at)}',
          'u',
          'بالسكت على الساكن المفصول قبل الهمز بخلف عنه، وترك السكت هو المقدّم',
          'sakt',
          {
            'source': ashabSource,
            'ways': const ['السكت', 'ترك السكت، وهو المقدّم'],
          },
        ]);
      }
      if (!has(nk, 'hisham_waqf')) {
        final faces = mimJam.hasMatch(own)
            ? const [
                'التحقيق',
                'السكت (من سكت فله السكت، ومن لم يسكت فله التحقيق؛ ولا نقل بعد ميم الجمع)',
              ]
            : const [
                'التحقيق',
                'النقل',
                'السكت (من سكت فله السكت والنقل، ومن لم يسكت فله التحقيق والنقل)',
              ];
        rows.add([
          next.s,
          next.a,
          next.w,
          1,
          '',
          'u',
          'وقفًا: ${faces.join('، أو ')}',
          'hisham_waqf',
          {
            'source': ashabSource,
            'stopOnly': true,
            'ways': faces,
            'context': '$own ${read(nk)}',
            'kind': 'الوقف على الساكن المفصول',
          },
        ]);
      }
    }
  }
  // None where his farsh starts the word otherwise (نُعَاسٗا تَغۡشَىٰ: the ta,
  // the tanween hidden before it).
  // The word after: the next ayah's first for a row on an ayah's last word
  // (عَظِيمٞ ۝ وَمِنَ).
  String after(List v) => v[3] == 1
      ? _key(v[0], (v[1] as int) + 1, 0)
      : _key(v[0], v[1], (v[2] as int) + 1);
  rows.removeWhere(
    (v) =>
        v[7] == 'idgham_bila_ghunna' &&
        !RegExp('^[وي]').hasMatch(read(after(v))),
  );
  for (final v in rows) {
    if (v[7] != 'idgham_bila_ghunna' || v[3] == 1) continue;
    v[4] = _merged(read(_key(v[0], v[1], v[2])), read(after(v)));
  }

  // «دَأۡبٗا» (يوسف ٤٧): Hamza with all but Hafs, the hamza quiet, which his
  // rows lost (نهج حمزة; the user, 2026-11-18).
  // And «سَوَآءٌ» (الحج ٢٥) with all but Hafs, its hamza with the damma.
  for (final (s, a, w, text, how) in const [
    (12, 47, 4, 'دَأۡبٗا', 'بإسكان الهمزة'),
    (22, 25, 12, 'سَوَآءٌ', 'بتنوين الهمزة بالضم'),
  ]) {
    if (!_hamza.contains(id) ||
        rows.any(
          (v) => v[5] != 'u' && _key(v[0], v[1], v[2]) == _key(s, a, w),
        )) {
      continue;
    }
    rows.add([
      s,
      a,
      w,
      1,
      text,
      'f',
      how,
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ]);
  }
  // The book's note on a stop read as a farsh (الأنعام ٤٢-٤٣: «في الثانية من
  // الباسآءِ إبدال الهمزة ألفاً…»): no reading of the word.
  rows.removeWhere((v) => v[5] == 'f' && '${v[6]}'.startsWith('في الثانية من'));
  // «سَيُكۡتَبُ» (آل عمران ١٨١): its ya with the damma told (the user,
  // 2026-11-18).
  for (final v in rows) {
    if (v[5] == 'f' && _key(v[0], v[1], v[2]) == '3:181:11') {
      v[6] = 'بالياء وضمها وفتح التاء';
    }
  }
  // «فِيهِمۡ ... وَيُزَكِّيهِمۡ» (آل عمران ١٦٤) as Hafs's: the book's span of
  // three gives Hamza «عَلَيۡهُمۡ» alone among them, the others Ya'qub's (the
  // user, 2026-11-18).
  rows.removeWhere(
    (v) =>
        v[5] == 'f' &&
        v[6] == 'بضم الهاء' &&
        RegExp(r'يهُمۡ$').hasMatch('${v[4]}') &&
        !RegExp(r'^[وف]?(عليهم|إليهم|لديهم)$').hasMatch(_bare('${v[4]}')),
  );
  // One farsh row a word: the first told (a chapter here) over the book's.
  final farshAt = <String>{};
  rows.removeWhere(
    (v) => v[5] != 'u' && !farshAt.add('${_key(v[0], v[1], v[2])}:${v[3]}'),
  );

  // No stop on a hamza the reader's farsh leaves out (يُضَٰهُونَ).
  final farshText = {
    for (final v in rows)
      if (v[5] == 'f' && v[3] == 1) _key(v[0], v[1], v[2]): '${v[4]}',
  };
  bool hasHamza(String t) => RegExp('[ءأإؤئإٓٔ]').hasMatch(t);
  rows.removeWhere((v) {
    // Nor on one Hisham reads and Hamza does not, with Hafs (زَكَرِيَّا،
    // تُرۡجِي).
    if (v[7] != 'hisham_waqf') return false;
    if ((v[8] as Map).remove('_own') == true) return false;
    final key = _key(v[0], v[1], v[2]);
    final t = farshText[key] ?? index[key]!.t;
    return !hasHamza(t);
  });
  // Hisham's row on his own farsh (وِطَٰٓءً) where Hamza reads the hamza
  // otherwise (وَطۡـٔٗا): not Hamza's; and the faces of a hamza with the nasb's
  // tanween where Hamza's farsh gives it another case (وَلُؤۡلُؤٖ) (the user,
  // 2026-11-18).
  {
    // The hamza and the letter before it, as read; its shadda aside, no
    // matter to the stop (يُنَشَّؤُاْ by Hisham's يَنۡشَؤُاْ, الزخرف ١٨; the user,
    // 2027-01-02).
    String tail(String s) {
      final cs = _letters(
        s
            .replaceAll(RegExp('[ۖ-ۭـّ]'), '')
            .replaceAll('ْ', 'ۡ')
            .replaceAll('ٗ', 'ً')
            .replaceAll('ٞ', 'ٌ')
            .replaceAll('ٖ', 'ٍ'),
      );
      while (cs.isNotEmpty &&
          'اى'.contains(cs.last.base) &&
          !_isHamza(cs.last)) {
        cs.removeLast();
      }
      String c(_Cluster x) => _isHamza(x)
          ? 'ء${x.marks.replaceAll(RegExp('[ٕٔ]'), '')}'
          : '${x.base}${x.marks}';
      return cs.skip(cs.length < 2 ? 0 : cs.length - 2).map(c).join();
    }

    final drop = <List>{};
    // Hamza's own word (دَأۡبٗا، فَلِإِمِّهِ، ٱلۡأَيۡكَةِ، أَءِنَّكُمۡ، ٱلتَّنَآؤُشُ،
    // ٱلسَّيِّئۡ): the faces of its hamzas as he reads them, not Hafs's (نهج
    // حمزة; the user, 2026-11-18).
    if (_hamza.contains(id)) {
      final khallad = id == 'khallad';
      final ownText = {
        for (final v in rows)
          if ((v[5] == 'f' || v[5] == 'h') && v[3] == 1 && '${v[4]}'.isNotEmpty)
            _key(v[0], v[1], v[2]): '${v[4]}',
        // His genitive «وَلُؤۡلُؤٖاْ» (الحج ٢٣، فاطر ٣٣), its row added below.
        '22:23:18': 'وَلُؤۡلُؤٖاْ',
        '35:33:9': 'وَلُؤۡلُؤٖاْ',
      };
      for (final MapEntry(key: key, value: raw) in ownText.entries) {
        final hafs = index[key]?.t;
        if (hafs == null || !hasHamza(raw)) continue;
        // The book's round sukun, and its madd alif written «آ» within the
        // word (دَكَّآءَ، يَبۡلُغَآنِّ، تُمَآسُّوهُنَّ).
        final own = raw
            .replaceAll('ْ', 'ۡ')
            .replaceAll(RegExp('(?<=.)آ'), 'آ');
        final m = _middleOf(own, khallad, finalSakin: true);
        final was = _middleOf(hafs, khallad);
        // A quiet final hamza of his (ٱلسَّيِّئۡ): no rawm, nor Hisham's row.
        final quietFinal = RegExp(r'[ءأؤئٔ]ۡ[ۖ-ۭ]*$').hasMatch(own);
        // His own final hamza where Hafs's differs (دَكَّآءَ، جَزَآءً، دُرِّيٓءٞ،
        // لِيَسُوٓءَ).
        final fin = tail(own) == tail(hafs) ? null : _ownFinal(own);
        if (jsonEncode(m.faces) == jsonEncode(was.faces) &&
            !quietFinal &&
            fin == null) {
          continue;
        }
        bool hisFinal(List v) =>
            v[7] == 'hisham_waqf' &&
            _key(v[0], v[1], v[2]) == key &&
            !(v[8] as Map).containsKey('_parts') &&
            (v[8] as Map)['kind'] != 'الوقف على الساكن المفصول';
        if (quietFinal || fin != null) drop.addAll(rows.where(hisFinal));
        final middle = rows.where(
          (v) =>
              v[7] == 'hisham_waqf' &&
              _key(v[0], v[1], v[2]) == key &&
              (v[8] as Map).containsKey('_parts'),
        );
        if (middle.isNotEmpty) {
          for (final v in middle) {
            if (m.faces.isEmpty) {
              drop.add(v);
              continue;
            }
            final row = _middleRow(v[0], v[1], v[2], own, m);
            v[6] = row[6];
            final meta = v[8] as Map
              ..remove('_nasbAt')
              ..addAll(row[8] as Map);
            meta['context'] = (v[8] as Map)['context'];
          }
        } else if (m.faces.isNotEmpty &&
            !rows.any(
              (v) =>
                  v[7] == 'hisham_waqf' &&
                  _key(v[0], v[1], v[2]) == key &&
                  (v[8] as Map)['kind'] != 'الوقف على الساكن المفصول' &&
                  !drop.contains(v),
            )) {
          final p = key.split(':').map(int.parse).toList();
          rows.add(_middleRow(p[0], p[1], p[2], hafs, m));
        }
        if (fin != null) {
          final p = key.split(':').map(int.parse).toList();
          rows.add([
            p[0],
            p[1],
            p[2],
            1,
            '',
            'u',
            'وقفًا: ${fin.ways.join('، أو ')}',
            'hisham_waqf',
            {
              'source': ashabSource,
              'stopOnly': true,
              'ways': fin.ways,
              'context': own,
              'kind': fin.kind,
            },
          ]);
        }
      }
    }
    for (final v in rows) {
      if (v[7] != 'hisham_waqf') continue;
      final meta = v[8] as Map;
      final key = _key(v[0], v[1], v[2]);
      // His genitive «وَلُؤۡلُؤٖاْ», its farsh row added below.
      final own =
          const {'22:23:18': 'وَلُؤۡلُؤٖاْ', '35:33:9': 'وَلُؤۡلُؤٖاْ'}[key] ??
          farshText[key] ??
          index[key]!.t;
      final his = meta.remove('_hisFarsh');
      // The nasb's hamza after an alif where his farsh has another case
      // (سَوَآءٌ، الحج ٢٥).
      if (meta.remove('_nasbOf') == true &&
          farshText[key] != null &&
          !RegExp('[ًٗ]|َۢ|َۢ').hasMatch(farshText[key]!)) {
        drop.add(v);
      }
      if (his != null && tail('$his') != tail(own)) {
        drop.add(v);
      } else if (his != null) {
        // Its word the reader's own, not Hisham's (يُنَشَّؤُاْ).
        meta['context'] = own;
      }
      final at = meta.remove('_nasbAt');
      if (at is int &&
          farshText[key] != null &&
          !RegExp('[ًٗ]').hasMatch(farshText[key]!)) {
        final parts = [...(meta['_parts'] as List)]..removeAt(at);
        if (parts.isEmpty) {
          drop.add(v);
          continue;
        }
        final ways = parts.length == 1
            ? (parts.single as List).cast<String>()
            : [_byHamza(parts.map((p) => (p as List).cast<String>()).toList())];
        meta['_parts'] = parts;
        meta['ways'] = ways;
        v[6] = 'وقفًا: ${ways.join('، أو ')}';
      }
    }
    rows.removeWhere(drop.contains);
  }
  // The kind of a final hamza Hafs does not read, by the reader's word.
  for (final v in rows) {
    if (v[7] != 'hisham_waqf') continue;
    final key = _key(v[0], v[1], v[2]);
    (v[8] as Map)['kind'] ??= waqfHamzaKindOfFinal(
      farshText[key] ?? index[key]!.t,
    );
  }
  // A word with a middle hamza and a final one (بِأَسۡمَآءِ): one row, the
  // middle hamzas first, each told by itself.
  {
    final middle = <String, List>{};
    for (final v in rows) {
      final meta = v.length > 8 && v[8] is Map ? v[8] as Map : const {};
      if (v[7] == 'hisham_waqf' && meta.containsKey('_parts')) {
        middle[_key(v[0], v[1], v[2])] = v;
      }
    }
    final merged = <List>{};
    for (final v in rows) {
      final first = middle[_key(v[0], v[1], v[2])];
      final meta = v.length > 8 && v[8] is Map ? v[8] as Map : const {};
      if (v[7] != 'hisham_waqf' ||
          first == null ||
          identical(first, v) ||
          meta['kind'] == 'الوقف على الساكن المفصول') {
        continue;
      }
      final parts = [
        ...((first[8] as Map)['_parts'] as List).map(
          (p) => (p as List).cast<String>(),
        ),
        (meta['ways'] as List).cast<String>(),
      ];
      final ways = [_byHamza(parts)];
      (first[8] as Map)['ways'] = ways;
      first[6] = 'وقفًا: ${ways.single}';
      merged.add(v);
    }
    rows.removeWhere(merged.contains);
    for (final v in rows) {
      if (v.length > 8 && v[8] is Map) (v[8] as Map).remove('_parts');
    }
  }

  // The Quranpedia rows still drawn: those on no word a chapter here tells,
  // and, till the farsh is built, those whose letters differ from Hafs's.
  String letters(String s) =>
      _bare(s)
          .replaceAll(RegExp('[^ء-ي ]'), '')
          .replaceAll(RegExp('[أإآءؤئى]'), 'ا')
          .replaceAll(' ', '');
  bool farsh(List v) {
    final hafs = [
      for (var i = 0; i < (v[3] as int); i++)
        index[_key(v[0], v[1], (v[2] as int) + i)]?.t ?? '',
    ].join(' ');
    final text = '${v[4]}'.replaceAll(RegExp(r'\(.*?\)|\[.*?\]|:.*'), '');
    return text.trim().isNotEmpty && letters(text) != letters(hafs);
  }

  bool covered(List v) =>
      !farsh(v) &&
      List.generate(
        v[3] as int,
        (i) => _key(v[0], v[1], (v[2] as int) + i),
      ).any(told.contains);
  // By place, the rows of one word in the order made: List.sort is not
  // stable, and a row added elsewhere reordered them (a word's two-word
  // idgham before its sakt hid the word after it).
  final made = [
    for (final v in raw)
      if (!covered(v)) v,
    ...rows,
  ];
  final order = {for (final (i, v) in made.indexed) v: i};
  data['variants'] = made
    ..sort((x, y) {
      for (var i = 0; i < 3; i++) {
        final c = (x[i] as int).compareTo(y[i] as int);
        if (c != 0) return c;
      }
      return order[x]!.compareTo(order[y]!);
    });
  _finishRows(id, quran, data, index, words, sources, book, counts);
  // Last: «تَشۡتَهِي» without its ha (the user, 2026-12-07).
  tashtahi(data['variants'] as List);
  laTara(data['variants'] as List, id);
  maliyah(data['variants'] as List, id);
  _userRasm(data['variants'] as List);
  _verifiedWording(data['variants'] as List, sources);
  _nuwallihiJoined(data['variants'] as List);
  // A band row's note the very description: told once (رَءَا ٱلۡقَمَرَ، the user,
  // 2026-12-29).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v.length > 8 &&
        v[8] is Map &&
        (v[8] as Map)['bandOnly'] == true &&
        (v[8] as Map)['bandNote'] == v[6]) {
      (v[8] as Map).remove('bandNote');
    }
  }
  return counts;
}

/// «نُوَلِّهۡ مَا تَوَلَّىٰ وَنُصۡلِهۡ» (النساء ١١٥) one farsh row, each word's
/// face told («الأولى …، والثانية …»), as every reader's (the user,
/// 2026-12-31).
void _nuwallihiJoined(List variants) {
  bool at(List v, int w) =>
      v[0] == 4 && v[1] == 115 && v[2] == w && v[3] == 1 && v[5] == 'f';
  final first = variants.cast<List>().where((v) => at(v, 13)).firstOrNull;
  final second = variants.cast<List>().where((v) => at(v, 16)).firstOrNull;
  if (first == null || second == null) return;
  first[3] = 4;
  first[4] = '${first[4]} مَا تَوَلَّىٰ ${second[4]}';
  first[6] = 'الأولى ${first[6]}، والثانية ${second[6]}';
  variants.remove(second);
}

/// A farsh read as a verified reader reads it, the same words in the same
/// place: told in his wording, the readers in one row (the user, 2026-12-19).
void _verifiedWording(List variants, AshabSources sources) {
  // An alif dropped (ٱلظُّنُونَاْ, Hamza's) is not the alif kept (ٱلظُّنُونَا).
  String norm(String t) => t
      .replaceAll(RegExp('ا[ْ۟]'), '∅')
      // Only the pause signs and the sukun's shapes: the small waw and ya of
      // a silah (أَرۡجِهِۦ) are the reading.
      .replaceAll(RegExp('[ْۖ-ۜ۞ۡ۩]'), '')
      .replaceAll('ٱ', 'ا')
      .replaceAll('ٖ', 'ٍ')
      .replaceAll('ٗ', 'ً')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  for (final v in variants.cast<List>()) {
    if (v.length < 7 || v[5] != 'f' || (v[4] as String).isEmpty) continue;
    // «غَيۡرِهِۦ» (الأعراف ٧٣): the silah told by the rasm, as «وَنِصۡفِهِۦ»
    // (the user, 2026-12-07); worded as the word's other places.
    if (v[6] == 'بكسر الراء وكسر الهاء والياء') v[6] = 'بكسر الراء والهاء';
    // «وَلَا يَأۡمُرَكُمۡ» (آل عمران ٨٠): «برفع الراء», as Nafi' and Ibn Kathir
    // (the user, 2026-12-25).
    if (v[0] == 3 && v[1] == 80 && v[2] == 1 && v[6] == 'بضم الراء') {
      v[6] = 'برفع الراء';
    }
    // Two faces or a khulf are the reader's own (يبصط، بصطة، ويتقه).
    if (RegExp('وجه|خلف').hasMatch(v[6] as String)) continue;
    final own = norm(v[4] as String);
    for (final r in _verifiedOrder) {
      final same = sources.verified[r]?[_key(v[0], v[1], v[2])]?.where(
        (o) =>
            o.length >= 7 &&
            o[5] == 'f' &&
            o[3] == v[3] &&
            (o[4] as String).isNotEmpty &&
            norm(o[4] as String) == own &&
            (o[6] as String).isNotEmpty &&
            // Nor another's own two faces (Hisham's «لَمَا»، الزخرف ٣٥).
            !RegExp('وجه|خلف').hasMatch(o[6] as String),
      );
      if (same == null || same.isEmpty) continue;
      // Kept when it says more of the same reading (ضُعۡفٗا «بضم الضاد
      // وإسكان العين وتنوين الفاء بالفتح», pinned).
      if ((v[6] as String).startsWith('${same.first[6]} ')) break;
      v[6] = same.first[6];
      break;
    }
  }
}

/// The user's own corrections, run last.
void _userRasm(List variants) {
  // «لَتُبَيِّتُنَّهُۥ» (النمل ٤٩) told by its two letters; «ءَايَتٞ» (العنكبوت
  // ٥٠) read one, with the open ta of the rasm (the user, 2026-12-14).
  for (final v in variants.cast<List>()) {
    if (v[5] != 'f') continue;
    if (v[0] == 27 && v[1] == 49 && v[2] == 3 && v[6] == 'بالتاء وضم التاء') {
      v[6] = 'بإبدال النون التي بعد اللام تاءً وبضم التاء التي بعد الياء';
    }
    if (v[0] == 29 && v[1] == 50 && v[2] == 4 && v[6] == 'بحذف الألف') {
      v[4] = 'ءَايَتٞ';
    }
  }
}

/// The corrections run on the rows once made, al-Ashab's and Abu 'Amr's
/// alike, each guarded by its readers.
void _finishRows(
  String id,
  Map quran,
  Map data,
  Map<String, _Word> index,
  List<_Word> words,
  AshabSources sources,
  Map? book,
  Map<String, int> counts,
) {
  // An alif added to Hafs's rasm is the dagger one.
  applyDaggerAlif(quran, data['variants'] as List);
  // The small alif over a final ya where Hafs writes it (تَسَوَّىٰ، سَكۡرَىٰ،
  // يَخۡفَىٰ), the book's quotation without it (the user, 2026-11-14).
  final finalYa = RegExp(r'ى([ً-ٰٟۖ-ۭ]*)$');
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'u' || v[3] != 1) continue;
    final text = '${v[4]}';
    final hafs = index[_key(v[0], v[1], v[2])]?.t ?? '';
    final mine = finalYa.firstMatch(text), his = finalYa.firstMatch(hafs);
    if (mine == null || his == null) continue;
    if (!his[1]!.contains('ٰ') || mine[1]!.contains('ٰ')) continue;
    v[4] = '${text.substring(0, mine.start)}ىٰ${mine[1]}';
  }
  // «هُزُوٗا» with its zay quiet and its hamza (Hamza, Khalaf al-'Ashir):
  // written as al-Kisa'i's «هُزُؤٗاۖ», its hamza on Hafs's waw, its zay quiet
  // (the user, 2026-11-12).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'u' || v[3] != 1) continue;
    final hafs = index[_key(v[0], v[1], v[2])]?.t ?? '';
    if (!RegExp('زُو').hasMatch(hafs) || !'${v[6]}'.contains('إسكان الزاي')) {
      continue;
    }
    v[4] = hafs.replaceFirst('زُو', 'زۡؤ');
    // Told «بإسكان الزاي وبالهمز», as «كُفۡؤٗا»'s «بإسكان الفاء وبالهمز», for all
    // who read it so (the user, 2026-11-19).
    if (v[6] == 'بإسكان الزاي والهمز') v[6] = 'بإسكان الزاي وبالهمز';
  }
  _userFarsh(id, data['variants'] as List);
  // Hafs's sakin Hamza's farsh reads with a vowel (وَلِيَحۡكُمَ أَهۡلُ for
  // «وَلۡيَحۡكُمۡ»; the user, 2026-11-18): no sakt on it, no stop as after a
  // sakin on the hamza after it.
  if (_hamza.contains(id)) {
    final variants = (data['variants'] as List).cast<List>();
    final sakinEnd = RegExp(r'(ۡ|[ًࣰٌࣱٍࣲٖٗٞ])([اى]?[ۖ-ۛ]*)$|(ۡ)(ا[ْ۟][ۖ-ۛ]*)$');
    final voweled = <String>{
      for (final v in variants)
        if (v[5] == 'f' &&
            v[3] == 1 &&
            '${v[4]}'.isNotEmpty &&
            sakinEnd.hasMatch(index[_key(v[0], v[1], v[2])]?.t ?? '') &&
            !sakinEnd.hasMatch('${v[4]}'.replaceAll('ْ', 'ۡ')))
          _key(v[0], v[1], v[2]),
    };
    variants.removeWhere(
      (v) =>
          v[7] == 'sakt' &&
              '${v[6]}'.contains('الساكن المفصول') &&
              voweled.contains(_key(v[0], v[1], v[2])) ||
          v[7] == 'hisham_waqf' &&
              (v[8] as Map)['kind'] == 'الوقف على الساكن المفصول' &&
              voweled.contains(_key(v[0], v[1], (v[2] as int) - 1)),
    );
  }
  // The ya of the idafa made quiet before a wasl alif (رَبِّي ٱلَّذِي): gone
  // in the reading, bare in the rasm, without its sukun (the user,
  // 2026-11-18).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'u' || v[3] != 1) continue;
    final next = index[_key(v[0], v[1], (v[2] as int) + 1)]?.t ?? '';
    if (!next.startsWith('ٱ')) continue;
    v[4] = '${v[4]}'.replaceFirstMapped(
      RegExp(r'ي[ْۡ]([ۖ-ۭ]*)$'),
      (m) => 'ي${m[1]}',
    );
  }
  // al-Kisa'i's «وَهۡوَ، فَهۡوَ، لَهۡيَ» its ha quiet in all the places, as
  // Qalun's: the book names but some (الأنعام ١٧، ١٨ without) (the user,
  // 2026-11-14).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    final told = {
      for (final v in variants.cast<List>())
        if ('${v[6]}'.contains('إسكان الهاء')) _key(v[0], v[1], v[2]),
    };
    for (final list in sources.verified['qalun']!.values) {
      for (final v in list) {
        if (v[3] != 1 || !'${v[6]}'.contains('إسكان الهاء')) continue;
        final key = _key(v[0], v[1], v[2]);
        final word = index[key];
        if (word == null || !RegExp(r'^[وفل]ه[وي]$').hasMatch(_bare(word.t))) {
          continue;
        }
        if (!told.add(key)) continue;
        int order(List r) =>
            (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
        final row = [
          v[0],
          v[1],
          v[2],
          1,
          word.t.replaceFirst(RegExp('ه[ُِ]'), 'هۡ'),
          'f',
          'بإسكان الهاء',
          '',
          {'source': ashabSource, 'farshFrom': 'qalun'},
        ];
        final at = variants.cast<List>().indexWhere(
          (r) => order(r) > order(row),
        );
        variants.insert(at < 0 ? variants.length : at, row);
      }
    }
  }
  // al-Kisa'i's «أَرَيۡتُمۡ، أَرَيۡتَكُمۡ، أَفَرَيۡتَ» its second hamza gone in every
  // «أَرَءَيۡتَ» after the question's hamza: «وَحَيْثُ أَرَأَيْتَ فِي الاِسْتِفْهَامِ لاَ
  // عَيْنٌ رَاجِعٌ» (the user, 2026-11-14); Hafs's word, «ءَ» dropped.
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final word in words) {
      if (!RegExp('^أَ(?:فَ)?رَءَيۡت').hasMatch(word.t)) continue;
      variants.removeWhere(
        (r) =>
            r[5] == 'f' && r[0] == word.s && r[1] == word.a && r[2] == word.w,
      );
      final row = [
        word.s,
        word.a,
        word.w,
        1,
        word.t.replaceFirst('رَءَ', 'رَ'),
        'f',
        'بحذف الهمزة الثانية',
        '',
        {'source': ashabSource},
      ];
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // A ya of idafa read quiet before a hamza (يَدِيٓ إِلَيۡكَ، المائدة ٢٨): the
  // separated madd over it, as al-Ashab read it long (the user,
  // 2026-11-14).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[7] != 'ya_idafa' || v[3] != 1) continue;
    final text = '${v[4]}';
    if (!RegExp(r'ي$').hasMatch(text)) continue;
    final next = index[_key(v[0], v[1], (v[2] as int) + 1)]?.t ?? '';
    if (RegExp('^[أإءآ]').hasMatch(next)) v[4] = '$textٓ';
  }
  // «يَوۡمَ ٱلۡتَقَى ٱلۡجَمۡعَانِ» الأنفال ٤١, the book silent: leaned at the stop as
  // in Al 'Imran (١٥٥، ١٦٦), its qaf coloured (the user, 2026-11-14).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      8,
      41,
      26,
      1,
      '',
      'u',
      'بإمالة الألف وقفًا',
      '',
      {'source': ashabSource, 'book': 'kharouf', 'stopOnly': true},
    ];
    // The verb «يَحۡيَىٰ» (الأنفال ٤٢، طه ٧٤) leaned as its others, the book
    // silent on these two (2026-11-14).
    final verbs = [
      for (final (s, a, w) in const [(8, 42, 26), (20, 74, 12)])
        [
          s,
          a,
          w,
          1,
          '',
          'u',
          'بإمالة الألف',
          '',
          {'source': ashabSource, 'book': 'kharouf'},
        ],
    ];
    for (final row in [row, ...verbs]) {
      if (variants.cast<List>().any(
        (r) => order(r) == order(row) && '${r[6]}'.startsWith('بإمالة الألف'),
      )) {
        continue;
      }
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // The book's «وقفًا» on an alif with no quiescent after it (مُوسَىٰ ثَلَٰثِينَ،
  // مُوسَىٰ لِمِيقَٰتِنَا، بَلَىٰ وَلَٰكِن، صَلَّىٰ / وَلَٰكِن): leaned joined too, its sign
  // drawn; a tanween's alif (هُدٗى) and one before a quiescent stay the
  // stop's (the user, 2026-11-14).
  final plainLeaned = {
    for (final v in (data['variants'] as List).cast<List>())
      if (v[5] == 'u' && v[6] == 'بإمالة الألف' && '${v[4]}'.isEmpty)
        _key(v[0], v[1], v[2]),
  };
  for (final v in (data['variants'] as List).cast<List>().toList()) {
    if (v[5] != 'u' || v[6] != 'بإمالة الألف وقفًا' || '${v[4]}'.isNotEmpty) {
      continue;
    }
    final word = index[_key(v[0], v[1], v[2])]?.t ?? '';
    if (word.isEmpty || RegExp('[ًٌٍۭٗ٘ٙۢ]').hasMatch(word)) continue;
    final next =
        index[_key(v[0], v[1], (v[2] as int) + 1)]?.t ??
        index[_key(v[0], (v[1] as int) + 1, 0)]?.t;
    if (next == null || next.startsWith('ٱ')) continue;
    // Told leaned in both already (أَهۡدَىٰ مِنۡهُمۡ): the stop's row goes.
    if (plainLeaned.contains(_key(v[0], v[1], v[2]))) {
      (data['variants'] as List).remove(v);
      continue;
    }
    v[6] = 'بإمالة الألف';
    v[8] = {...(v[8] as Map)}..remove('stopOnly');
  }
  // A word told leaned both in all states and at the stop alone: before a
  // quiescent (إِلَى ٱلۡهُدَى ٱئۡتِنَا) its alif gone in joining, leaned at the stop
  // alone (the user, 2026-11-14); else (أَهۡدَىٰ مِنۡهُمۡ) leaned in both.
  {
    final variants = data['variants'] as List;
    bool stopOnly(List v) => v.length > 8 && (v[8] as Map)['stopOnly'] == true;
    bool leaned(List v) => v[5] == 'u' && '${v[6]}'.contains('إمالة');
    final stops = {
      for (final v in variants.cast<List>())
        if (leaned(v) && stopOnly(v)) _key(v[0], v[1], v[2]),
    };
    final plains = {
      for (final v in variants.cast<List>())
        if (leaned(v) && !stopOnly(v) && '${v[4]}'.isEmpty)
          _key(v[0], v[1], v[2]),
    };
    variants.removeWhere((r) {
      final v = r as List;
      final key = _key(v[0], v[1], v[2]);
      if (!leaned(v) || !stops.contains(key) || !plains.contains(key)) {
        return false;
      }
      final next = index[_key(v[0], v[1], (v[2] as int) + 1)]?.t ?? '';
      final quiet = next.startsWith('ٱ');
      return quiet
          ? !stopOnly(v) && '${v[4]}'.isEmpty
          : stopOnly(v) && '${v[6]}' == 'بإمالة الألف وقفًا';
    });
    // The alif maqsura at a word's end before a quiescent, told leaned in
    // joining alone (يَتَٰمَى ٱلنِّسَآءِ، النساء ١٢٧): gone in joining, leaned at
    // the stop alone, no sign drawn (the user, 2026-11-18).
    for (final v in variants.cast<List>()) {
      if (!leaned(v) || stopOnly(v) || v[7] == 'imala_ha') continue;
      if ('${v[4]}'.isNotEmpty || stops.contains(_key(v[0], v[1], v[2]))) {
        continue;
      }
      final word = index[_key(v[0], v[1], v[2])]?.t ?? '';
      final next = index[_key(v[0], v[1], (v[2] as int) + 1)]?.t ?? '';
      // Or with the tanween (هُدٗى، مُّسَمّٗى، قُرٗى، طُوًى): leaned at the stop
      // alone, no sign drawn (the user, 2026-11-23).
      final tanween = RegExp('[ًٗ]ى[ۖ-ۜ]*\$')
          .hasMatch(word.replaceAll('ّ', ''));
      if (!tanween && (!_bare(word).endsWith('ى') || !next.startsWith('ٱ'))) {
        continue;
      }
      const khulf = ' بخلف عنه';
      final how = '${v[6]}';
      v[6] = how.endsWith(khulf)
          ? '${how.substring(0, how.length - khulf.length)} وقفًا$khulf'
          : '$how وقفًا';
      v[8] = {...(v[8] as Map), 'stopOnly': true};
    }
  }
  // «رَءَا» before a quiescent (رَءَا ٱلشَّمۡسَ، وَرَءَا ٱلۡمُجۡرِمُونَ، تَرَٰٓءَا ٱلۡجَمۡعَانِ):
  // Hamza and Khalaf al-'Ashir lean its ra in joining, its sign drawn; at the
  // stop the ra and the hamza, as al-Kisa'i, who leans it at the stop alone
  // (the user, 2026-11-14).
  if (_hamza.contains(id) || _khalafAshir.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final word in words) {
      if (!RegExp(r'^[وف]?ت?رءا$').hasMatch(_bare(word.t))) continue;
      final next = index[_key(word.s, word.a, word.w + 1)]?.t ?? '';
      if (!next.startsWith('ٱ')) continue;
      final row = [
        word.s,
        word.a,
        word.w,
        1,
        word.t.replaceFirst('رَ', 'رَ۪'),
        'u',
        'بإمالة الراء فقط وصلًا',
        '',
        {'source': ashabSource},
      ];
      variants.removeWhere(
        (r) =>
            r[5] == 'u' &&
            order(r) == order(row) &&
            (r[6] == 'بإمالة الراء وصلًا' || r[6] == 'بإمالة الراء فقط وصلًا'),
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // The ha of silence in the usul, as Ya'qub's (يَتَسَنَّه۠، ٱقۡتَدِه۠: «وَاقْتَدِهْ
  // حَذْفُ هَائِهِ شِفَاءً»), not the hamesh; Hamza's «مَالِيَه۠، سُلۡطَٰنِيَه۠، هِيَه۠»
  // too: «وَيَخْفَى شِفَاءً مَالِيَهْ مَاهِيَهْ فَصِلْ / وَسُلْطَانِيَهْ مِنْ دُونِ هَاءٍ
  // فَتُوصلَا» (the user, 2026-11-14).
  {
    final variants = data['variants'] as List;
    const ways = ['حذف هاء السكت وصلاً', 'إثبات هاء السكت وقفًا'];
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final v in variants.cast<List>()) {
      if (v[5] != 'f' || v[6] != 'بحذف الهاء وصلًا وإثباتها وقفًا') continue;
      v[5] = 'u';
      v[6] = 'بحذف هاء السكت وصلاً وإثباتها وقفًا';
      v[7] = 'ha_sakt';
      v[8] = {...(v[8] as Map), 'ways': ways};
    }
    if (_hamza.contains(id)) {
      for (final (s, a, w) in const [(69, 28, 3), (69, 29, 2), (101, 10, 3)]) {
        final row = [
          s,
          a,
          w,
          1,
          index[_key(s, a, w)]!.t.replaceAll('ۜ', '').replaceFirst('هۡ', 'ه۠'),
          'u',
          'بحذف هاء السكت وصلاً وإثباتها وقفًا',
          'ha_sakt',
          {'source': ashabSource, 'ways': ways},
        ];
        variants.removeWhere(
          (r) => r[7] == 'ha_sakt' && order(r) == order(row),
        );
        final at = variants.cast<List>().indexWhere(
          (r) => order(r) > order(row),
        );
        variants.insert(at < 0 ? variants.length : at, row);
      }
    }
  }
  // «التقاء الساكنين» for al-Kisa'i and Khalaf al-'Ashir in all its places,
  // not those the book names alone (the user, 2026-11-14).
  applyFirstSakin(id, quran, data['variants'] as List);
  // A farsh word ending in a madd letter before a hamza (يَهۡدِيٓ إِلَّآ، يُخَافَآ
  // أَلَّا، يُؤۡتِهَآ أَجۡرَهَا): the separated madd over it, as al-Ashab read it
  // long (the user, 2026-11-14).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] != 'f' || v[3] != 1) continue;
    final text = '${v[4]}';
    final m = RegExp(r'(ِي|ُو|َا|َىٰ)([ۖ-ۜ]*)$').firstMatch(text);
    if (m == null) continue;
    final next = index[_key(v[0], v[1], (v[2] as int) + 1)]?.t ?? '';
    if (!RegExp('^[أإءآ]').hasMatch(next)) continue;
    v[4] = '${text.substring(0, m.start)}${m[1]}ٓ${m[2]}';
    // «والقصر» of the readers it was copied from, who read it short.
    v[6] = '${v[6]}'.replaceFirst(RegExp(r'،? ?و?القصر$'), '').trim();
  }
  // «سَحَّٰرٍ» (الأعراف ١١٢، يونس ٧٩) told as read (the user, 2026-11-14).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'f' && v[6] == 'بزيادة الحاء وحذف الحاء') {
      v[6] = 'بتشديد الحاء ونقل الألف بعد الحاء';
    }
    // Hamza's «أَسۡرَىٰ» (البقرة ٨٥): its ya as Hafs's, not told (the user,
    // 2026-11-18).
    if (v[5] == 'f' &&
        v[6] == 'بفتح الهمزة وإسكان السين وحذف الألف وإسكان الياء') {
      v[6] = 'بفتح الهمزة وإسكان السين وحذف الألف';
    }
  }
  // Khalaf al-'Ashir's «مُوسَىٰ» (يونس ٧٥، ٧٧) leaned as Hamza's (2026-11-14).
  if (_khalafAshir.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a, w) in const [(10, 75, 4), (10, 77, 1)]) {
      final row = [
        s,
        a,
        w,
        1,
        '',
        'u',
        'بإمالة الألف',
        '',
        {'source': ashabSource, 'book': 'kharouf'},
      ];
      if (variants.cast<List>().any(
        (r) => order(r) == order(row) && '${r[6]}'.startsWith('بإمالة الألف'),
      )) {
        continue;
      }
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // «وَقَالَتۡ أُولَىٰهُمۡ» (الأعراف ٣٩) leaned for Hamza, al-Kisa'i and Khalaf
  // al-'Ashir as its «لِأُولَىٰهُمۡ» of ٣٨; the book is silent there (the user,
  // 2026-11-20).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      7,
      39,
      1,
      1,
      '',
      'u',
      'بإمالة الألف',
      '',
      {'source': ashabSource},
    ];
    if (!variants.cast<List>().any(
      (r) => order(r) == order(row) && '${r[6]}'.startsWith('بإمالة الألف'),
    )) {
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // «مَا نَرَىٰكَ ... وَمَا نَرَىٰكَ ... وَمَا نَرَىٰ» هود ٢٧: the book's imala a
  // word early, on «مَا»; on «نَرَىٰ» each, once (the user, 2026-11-14).
  {
    final variants = data['variants'] as List;
    bool leaned(List r) =>
        r[0] == 11 && r[1] == 27 && r[5] == 'u' && r[6] == 'بإمالة الألف';
    for (final v in variants.cast<List>()) {
      if (leaned(v) && const {6, 11, 20}.contains(v[2])) {
        v[2] = (v[2] as int) + 1;
      }
    }
    final seen = <int>{};
    variants.removeWhere((r) => leaned(r as List) && !seen.add(r[2] as int));
  }
  // «ٱرۡكَب مَّعَنَا» هود ٤٢: al-Kisa'i's idgham in the usul, as Hafs's; Khalaf's
  // and Khalaf al-'Ashir's izhar in the usul too (the user, 2026-11-21; till
  // then in the hamesh); Khallad's two faces kept (2026-11-14).
  {
    final variants = data['variants'] as List;
    bool here(List r) => r[0] == 11 && r[1] == 42 && r[2] == 13;
    final row = switch (id) {
      'abul_harith' || 'duri_kisai' => [
        11,
        42,
        13,
        2,
        'ٱرۡكَب مَّعَنَا',
        'u',
        'بإدغام الباء في الميم',
        'idgham_saghir',
        {'source': ashabSource},
      ],
      // Their izhar in the usul under the idgham, the words shaded, no
      // hamesh row (the user, 2026-11-21).
      'khalaf_hamzah' || 'ishaq' || 'idris' => [
        11,
        42,
        13,
        2,
        'ٱرۡكَبۡ مَعَنَا',
        'u',
        'بالإظهار',
        'idgham_saghir',
        {'source': ashabSource, 'bandNote': 'بالإظهار'},
      ],
      _ => null,
    };
    if (row != null) {
      variants.removeWhere((r) => here(r as List));
      final i = variants.cast<List>().indexWhere(
        (r) =>
            (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int) >
            11042013,
      );
      variants.insert(i < 0 ? variants.length : i, row);
    }
    // Khallad's drawn by his first face, the idgham, as Hafs's; his two faces
    // told as they were (the user, 2026-12-01).
    if (id == 'khallad') {
      for (final r in variants.cast<List>()) {
        if (here(r) && r[7] == 'idgham_saghir') r[4] = 'ٱرۡكَب مَّعَنَا';
      }
    }
  }
  // al-Kisa'i's and Khalaf al-'Ashir's «ٱلذِّيبُ» (يوسف ١٣، ١٤، ١٧): its hamza a
  // ya, as Warsh's and Abu Ja'far's, in the usul (the user, 2026-11-14).
  if (_kisai.contains(id) || _khalafAshir.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a, w) in const [(12, 13, 9), (12, 14, 3), (12, 17, 10)]) {
      final row = [
        s,
        a,
        w,
        1,
        index[_key(s, a, w)]!.t.replaceFirst('ئۡ', 'ي'),
        'h',
        'بإبدال الهمزة ياءً',
        'ibdal_single',
        {'source': ashabSource, 'farshFrom': 'warsh'},
      ];
      variants.removeWhere(
        (r) => order(r as List) == order(row) && r[5] == 'h',
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // al-Kisa'i's «غَيَٰبَتِ» (يوسف ١٠، ١٥؛ the second its 8th word, not 24th): stopped on with the ha as the rasm's
  // open ta, «غَيَٰبَهۡ», and leaned there, its ba of «فجثت زينب»
  // (the user, 2026-11-14).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a, w) in const [(12, 10, 8), (12, 15, 7)]) {
      for (final row in [
        [
          s,
          a,
          w,
          1,
          '',
          'u',
          'بالوقف بالهاء على تاء التأنيث المرسومة تاء مفتوحة',
          'rasm_stop',
          {'source': ashabSource, 'stopOnly': true, 'stopText': 'غَيَٰبَهۡ'},
        ],
        [
          s,
          a,
          w,
          1,
          '',
          'u',
          'بإمالة هاء التأنيث وما قبلها وقفًا قولًا واحدًا',
          'imala_ha',
          {'source': ashabSource, 'stopOnly': true},
        ],
      ]) {
        if (variants.cast<List>().any(
          (r) => order(r) == order(row) && r[7] == row[7],
        )) {
          continue;
        }
        final at = variants.cast<List>().indexWhere(
          (r) => order(r) > order(row),
        );
        variants.insert(at < 0 ? variants.length : at, row);
      }
    }
  }
  // «يُوحَىٰٓ إِلَيۡهِمۡ» (يوسف ١٠٩، النحل ٤٣، الأنبياء ٧) told as read, as all
  // who read it with the ya (the user, 2026-11-14).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'f' &&
        const {
          '12:109:6',
          '16:43:6',
          '21:7:5',
        }.contains('${v[0]}:${v[1]}:${v[2]}') &&
        '${v[4]}'.startsWith('يُوح')) {
      v[6] = 'بضم الياء وإسكان الواو وفتح الحاء وألف مقصورة على الياء';
    }
  }
  // Its alif leaned, as al-Ashab's «يُوحَىٰٓ» elsewhere.
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a, w) in const [(12, 109, 6), (16, 43, 6), (21, 7, 5)]) {
      final row = [
        s,
        a,
        w,
        1,
        '',
        'u',
        'بإمالة الألف',
        '',
        {'source': ashabSource},
      ];
      if (variants.cast<List>().any(
        (r) => order(r) == order(row) && '${r[6]}'.startsWith('بإمالة'),
      )) {
        continue;
      }
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // «فَنُـۨجِي» يوسف ١١٠ written as the verified readers': the small raised nun
  // between the nun and the jim (the user, 2026-11-14).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 12 && v[1] == 110 && v[2] == 10 && v[5] == 'f') {
      v[4] = 'فَنُـۨجِي';
    }
  }
  // al-Kisa'i's repeated question: the first asked, its hamzas whole, the
  // second told with one; its two ways beside both, as Qalun's (the user,
  // 2026-11-14). An-Naml's «إِنَّنَا» his farsh, left to the hamesh.
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a1, w1, a2, w2, n1, n2, firstAsked)
        in repeatedIstifhamPairs) {
      if (!firstAsked) continue;
      final ways = [
        'الاستفهام في «$n1» مع التحقيق',
        'الإخبار في «$n2» بالتحقيق',
      ];
      final asked = index[_key(s, a1, w1)]!.t;
      final told = index[_key(s, a2, w2)]!.t;
      for (final (a, w, text, said, context) in [
        (a1, w1, asked, 'بالاستفهام مع التحقيق', asked),
        (
          a2,
          w2,
          told.replaceFirst(RegExp('^أَ[ءئ]ِ'), 'إِ'),
          'بالإخبار بهمزة واحدة مكسورة',
          told,
        ),
      ]) {
        final row = [
          s,
          a,
          w,
          1,
          text,
          'h',
          said,
          'tasheel_word',
          {'source': ashabSource, 'context': context, 'ways': ways},
        ];
        variants.removeWhere(
          (r) => order(r as List) == order(row) && r[7] == 'tasheel_word',
        );
        final at = variants.cast<List>().indexWhere(
          (r) => order(r) > order(row),
        );
        variants.insert(at < 0 ? variants.length : at, row);
      }
    }
    // An-Naml's two (٦٧) in the usul too, «إِنَّنَا» with its two nuns, no
    // more in the hamesh (the user, 2026-11-16).
    const ways = [
      'الاستفهام في «أءذا» مع التحقيق',
      'الإخبار في «إننا» بالتحقيق',
    ];
    variants.removeWhere(
      (r) =>
          (r as List)[0] == 27 &&
          r[1] == 67 &&
          (r[2] == 3 || r[2] == 7) &&
          (r[5] == 'f' || r[7] == 'tasheel_word'),
    );
    for (final (w, text, said, context) in [
      (3, index[_key(27, 67, 3)]!.t, 'بالاستفهام مع التحقيق', 'أَءِذَا'),
      (
        7,
        'إِنَّنَا',
        'بالإخبار بهمزة واحدة مكسورة، وبعدها نون مشددة مفتوحة ثم نون مخففة مفتوحة',
        'أَئِنَّا',
      ),
    ]) {
      final row = [
        27,
        67,
        w,
        1,
        text,
        'h',
        said,
        'tasheel_word',
        {'source': ashabSource, 'context': context, 'ways': ways},
      ];
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // Hamza's and al-Kisa'i's «لِّعِبَادِي ٱلَّذِينَ» (إبراهيم ٣١), its ya quiet:
  // «وَقُلْ لِعِبَادِيْ كَانَ شَرْعاً»; Khalaf al-'Ashir opens it, «وَقُلْ لِعِبَادِي
  // طِبْ فَشَا» (the user, 2026-11-14).
  if (_hamza.contains(id) || _kisai.contains(id)) {
    for (final v in (data['variants'] as List).cast<List>()) {
      if (v[0] == 14 && v[1] == 31 && v[2] == 1 && v[7] == 'ya_idafa') {
        v[4] = 'لِّعِبَادِي';
        v[6] = 'بإسكان ياء الإضافة';
      }
    }
  }
  // النحل ٧٨-٨٠ (the user, 2026-11-15). «أُمَّهَٰتِكُمۡ» joined after a kasra
  // (النحل ٧٨، النور ٦١، الزمر ٦، النجم ٣٢): al-Kisa'i's hamza broken, Hamza's
  // hamza and mim; Khalaf al-'Ashir as Hafs. «تَرَوۡاْ» with the ta, no more
  // than that; «بِيُوتٗا» (٨٠) with the ba broken as «بِيُوتِكُمۡ» before it;
  // al-Duri's «وَأَشۡعَارِهَآ» leaned as «وَأَوۡبَارِهَا».
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    void put(List row) {
      variants.removeWhere(
        (r) => order(r as List) == order(row) && r[5] == row[5],
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }

    if (_hamza.contains(id) || _kisai.contains(id)) {
      for (final (s, a) in const [(16, 78), (24, 61), (39, 6), (53, 32)]) {
        final word = words.firstWhere(
          (w) => w.s == s && w.a == a && _bare(w.t).startsWith('أمهت'),
        );
        final rest = word.t.substring(2);
        put([
          s,
          a,
          word.w,
          1,
          _hamza.contains(id)
              ? 'إِ${rest.replaceFirst(RegExp('^م[ًٌٍَُِّْ]+'), 'مِّ')}'
              : 'إِ$rest',
          'f',
          // In joining; begun with, both read as Hafs (the user,
          // 2026-12-01).
          '${_hamza.contains(id) ? 'بكسر الهمزة وكسر الميم المشددة' : 'بكسر الهمزة وفتح الميم المشددة'}'
              ' وصلًا، وفي حالة الابتداء بها تقرأ كحفص «أُمَّهَٰتِكُمۡ» بضم '
              'الهمزة وفتح الميم',
          '',
          {'source': ashabSource},
        ]);
      }
    }
    for (final v in variants.cast<List>()) {
      if (v[0] == 16 && v[1] == 79 && v[2] == 1 && v[5] == 'f') {
        v[4] = 'ت${index[_key(16, 79, 1)]!.t.substring(1)}';
        v[6] = '${v[6]}'.replaceFirst(' وبعدها همزة مكسورة', '');
      }
    }
    final buyut = index[_key(16, 80, 11)]!.t;
    put([
      16,
      80,
      11,
      1,
      'بِ${buyut.substring(2)}',
      'f',
      'بكسر الباء',
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ]);
    if (id == 'duri_kisai') {
      put([
        16,
        80,
        20,
        1,
        '',
        'u',
        'بإمالة الألف',
        '',
        {'source': ashabSource, 'book': 'kharouf'},
      ]);
    }
  }
  // al-Kisa'i's «لِنَسُوٓأَ» (الإسراء ٧): the madd over the waw, the nun opened
  // (the user, 2026-11-15); its hamza over an alif, as «لِيَسُوٓأَ» (the user,
  // 2026-11-24).
  if (_kisai.contains(id)) {
    for (final v in (data['variants'] as List).cast<List>()) {
      if (v[0] == 17 && v[1] == 7 && v[2] == 11 && v[5] == 'f') {
        v[4] = 'لِنَسُوٓأَ';
        v[6] = 'بالنون وبهمزة مفتوحة بعد المد المتصل';
      }
    }
  }
  // Hamza's and al-Kisa'i's «وَيَبۡشُرُ» (الإسراء ٩): its ya opened and worded
  // as in its sisters (the user, 2026-11-15).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 17 && v[1] == 9 && v[2] == 7 && v[5] == 'f') {
      v[4] = 'وَيَبۡشُرُ';
      v[6] = 'بفتح الياء وإسكان الباء وتخفيف الشين وضم الشين';
    }
  }
  // «يَبۡلُغَٰٓنِّ» (الإسراء ٢٣): «كَفَى يَبْلُغَنَّ امْدُدْهُ وَاكْسِرْ شَمَرْدَلَا»
  // (the user, 2026-11-15).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 17 && v[1] == 23 && v[2] == 9 && v[5] == 'f') {
      v[6] = 'بإثبات الألف والمد المشبع وكسر النون مع التشديد';
    }
  }
  // «وَنَـَٔا» (الإسراء ٨٣، فصلت ٥١): Hamza, al-Kisa'i and Khalaf al-'Ashir
  // lean the nun and the hamza together, not the hamza alone (the user,
  // 2026-11-15).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a) in const [(17, 83), (41, 51)]) {
      final hafs = index[_key(s, a, 5)]!.t;
      // Khallad's the hamza alone, as the book gives it in al-Isra: «بإمالة
      // الهمزة فقط» (the user, 2026-11-24); in Fussilat so too for now, till
      // its review.
      final hamzaOnly = id == 'khallad';
      final row = [
        s,
        a,
        5,
        1,
        hamzaOnly
            ? hafs.replaceFirst('ٔ', 'ٔ$imalaSign')
            : hafs
                  .replaceFirst('نَ', 'نَ$imalaSign')
                  .replaceFirst('ٔ', 'ٔ$imalaSign'),
        'u',
        hamzaOnly ? 'بإمالة الهمزة فقط' : 'بإمالة النون والهمزة',
        '',
        {'source': ashabSource},
      ];
      variants.removeWhere(
        (r) =>
            order(r as List) == order(row) &&
            r[5] == 'u' &&
            '${r[6]}'.startsWith('بإمالة'),
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // «عِوَجَاۜ قَيِّمٗا» (الكهف ١-٢): no sakt for any but Hafs, its small sin
  // gone, both words in the asl of «ترك السكت» (the user, 2026-11-15).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (a, w, text) in const [(1, 10, 'عِوَجٗا'), (2, 0, 'قَيِّمٗا')]) {
      final row = [
        18,
        a,
        w,
        1,
        text,
        'u',
        'بالوصل دون سكت وإخفاء التنوين',
        'no_sakt',
        {'source': ashabSource},
      ];
      variants.removeWhere(
        (r) =>
            order(r as List) == order(row) && r.length > 7 && r[7] == 'no_sakt',
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // الكهف ١٨-٢٥ (the user, 2026-11-15): al-Kisa'i's «رُعُبٗا» as Abu Ja'far's
  // and Ya'qub's; «لَبِثۡتُمۡ» the second (١٩) merged as the first; «مِاْئَةِ»
  // drawn as Hafs's, its ta broken for the tanween.
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    void put(List row, bool Function(List) old) {
      variants.removeWhere((r) => order(r as List) == order(row) && old(r));
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }

    if (_kisai.contains(id)) {
      put([
        18,
        18,
        21,
        1,
        'رُعُبٗا',
        'f',
        'بضم العين',
        '',
        {'source': ashabSource, 'farshFrom': 'ibn_wardan'},
      ], (r) => r[5] == 'f');
    }
    final merged = variants.cast<List>().any(
      (r) =>
          r[0] == 18 &&
          r[1] == 19 &&
          r[2] == 8 &&
          r.length > 7 &&
          r[7] == 'idgham_saghir',
    );
    if (merged) {
      final hafs = index[_key(18, 19, 19)]!.t;
      put([
        18,
        19,
        19,
        1,
        hafs.replaceFirst('ثۡتُ', 'ثتُّ'),
        'u',
        'بإدغام الثاء في التاء',
        'idgham_saghir',
        {'source': ashabSource},
      ], (r) => r.length > 7 && r[7] == 'idgham_saghir');
    }
    if (_hamza.contains(id) ||
        _kisai.contains(id) ||
        _khalafAshir.contains(id)) {
      final hafs = index[_key(18, 25, 4)]!.t;
      put([
        18,
        25,
        4,
        1,
        hafs.replaceFirst(RegExp('[ٍٖ]\$'), 'ِ'),
        'f',
        'بكسر التاء دون التنوين',
        '',
        {'source': ashabSource},
      ], (r) => r[5] == 'f');
    }
  }
  // «بِثُمُرِهِۦ» (الكهف ٤٢) as «ثُمُرٞ» before it, as Ibn Kathir's, Ibn
  // 'Amir's and Ruways's; «ثُمُرٞ» with Hafs's tanween (the user, 2026-11-15).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final v in variants.cast<List>()) {
      if (v[0] == 18 && v[1] == 34 && v[2] == 2 && v[5] == 'f') {
        v[4] = 'ثُمُرٞ';
      }
    }
    final row = [
      18,
      42,
      1,
      1,
      'بِثُمُرِهِۦ',
      'f',
      'بضم الثاء والميم',
      '',
      {'source': ashabSource, 'farshFrom': 'hisham'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // al-Kisa'i's «هُزُؤٗا» in the hamesh as Shu'ba's: «بالهمز» (the user,
  // 2026-11-15).
  // Nor in the usul's «زيادة الهمزة» apart: in the hamesh, as Shu'ba's,
  // shown with Hafs too (the user, 2026-11-16).
  if (_kisai.contains(id)) {
    for (final v in (data['variants'] as List).cast<List>()) {
      if (v[5] == 'h' && '${v[4]}'.startsWith('هُزُؤ')) {
        v[6] = 'بالهمز';
        if (v.length > 7 && v[7] == 'hamza_zaida') v[7] = '';
      }
    }
  }
  // «كٓهيعٓصٓ ذِكۡرُ» (مريم ١-٢) merged: «ذِّكۡرُ» with the shadda on its dhal,
  // in the idgham with «كٓهيعٓصٓ» (the user, 2026-11-15).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final merged = variants.cast<List>().any(
      (r) =>
          r[0] == 19 &&
          r[1] == 1 &&
          r[2] == 0 &&
          r.length > 7 &&
          r[7] == 'idgham_saghir',
    );
    if (merged) {
      final hafs = index[_key(19, 2, 0)]!.t;
      final row = [
        19,
        2,
        0,
        1,
        'ذّ${hafs.substring(1)}',
        'u',
        'بإدغام الصاد في الذال',
        'idgham_saghir',
        {'source': ashabSource},
      ];
      variants.removeWhere(
        (r) =>
            order(r as List) == order(row) &&
            r.length > 7 &&
            r[7] == 'idgham_saghir',
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
    // Its words as the user tells them, «كٓهيعٓصٓ» too; and its imala: Hamza's
    // and Khalaf al-'Ashir's of the ya, al-Kisa'i's of the ha and the ya
    // (the user, 2026-11-15).
    for (final r in variants.cast<List>()) {
      if (r[0] != 19 || r[1] != 1 || r[2] != 0 || r[5] != 'u') continue;
      if (r.length > 7 && r[7] == 'idgham_saghir') {
        r[6] = 'بإدغام الصاد في الذال';
      } else if ('${r[6]}'.startsWith('بإمالة')) {
        final both = _kisai.contains(id);
        r[4] = both ? 'كٓه۪ي۪عٓصٓ' : 'كٓهي۪عٓصٓ';
        r[6] = both ? 'بإمالة الهاء والياء' : 'بإمالة الياء';
      }
    }
  }
  // Hamza's and al-Kisa'i's «خَلَقۡنَٰكَ» (مريم ٩): the added alif the dagger one
  // (the user, 2026-11-15).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 19 && v[1] == 9 && v[2] == 8 && v[5] == 'f') {
      v[4] = 'خَلَقۡنَٰكَ';
    }
  }
  // «وُلۡدٗا» (مريم ٨٨، ٩١، ٩٢): Hafs's «وَلَدٗا» with its waw raised and its lam
  // quiet, one waw, none added; «وَوُلۡدًا» (٧٧) as it is (the user,
  // 2026-11-15).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] != 19 || v[5] != 'f' || !const {88, 91, 92}.contains(v[1])) {
      continue;
    }
    final hafs = index[_key(19, v[1] as int, v[2] as int)]?.t;
    if (hafs == null || !hafs.startsWith('وَلَد')) continue;
    v[4] = hafs.replaceFirst('وَلَد', 'وُلۡد');
    v[6] = 'بضم الواو وإسكان اللام';
  }
  // «طه» (طه ١): Hamza, al-Kisa'i and Khalaf al-'Ashir lean the ta and the ha,
  // in the imala (the user, 2026-11-15).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      20,
      1,
      0,
      1,
      'ط$imalaSignه$imalaSign',
      'u',
      'بإمالة الطاء والهاء',
      '',
      {'source': ashabSource},
    ];
    variants.removeWhere(
      (r) =>
          order(r as List) == order(row) &&
          (r[5] == 'f' || '${r[6]}'.contains('إمالة')),
    );
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «ضَعۡفٖ ... ضَعۡفٗا» (الروم ٥٤): the book's quote of the three together
  // («ضَعف» معاً، «ضَعفاً») was drawn as each word; Hafs's words, read with the
  // fatha alone, as Shu'ba's (the user, 2026-11-15).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] != 30 || v[1] != 54 || !'${v[4]}'.contains('»')) continue;
    final w = v[2] as int;
    v[4] = [
      for (var i = w; i < w + (v[3] as int); i++) index[_key(30, 54, i)]!.t,
    ].join(' ');
    if (v[5] == 'f') {
      v[6] = 'بفتح الضاد وجهًا واحدًا';
      (v[8] as Map).remove('vocalizationSource');
    }
  }
  // The idgham of its tanween in the waw: the waw doubled, as elsewhere.
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 30 &&
        v[1] == 54 &&
        v[2] == 16 &&
        v.length > 7 &&
        v[7] == 'idgham_bila_ghunna') {
      v[4] = '${index[_key(30, 54, 16)]!.t} وَّشَيۡبَةٗۚ';
    }
  }
  // «مِن كُلِّ زَوۡجَيۡنِ» (المؤمنون ٢٧) without the tanween, Hafs alone reading
  // it: as every other riwaya's, in its words (the user, 2026-11-15).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      23,
      27,
      15,
      1,
      // كُلِّ, its shadda before its kasra as in Qalun's.
      'كُلِّ',
      'f',
      'بكسر اللام دون تنوين',
      '',
      {'source': ashabSource, 'farshFrom': 'qalun'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // رؤوس الآي of طه and النجم, their alif maqsura leaned, which the book
  // leaves to the chapter (لِتَشۡقَىٰٓ، يَخۡشَىٰ، ٱلۡعُلَى): at the stop alone
  // before the next ayah's quiescent (وَأَخۡفَى ٱللَّهُ) or with the tanween
  // (هُدٗى، طُوٗى) (the user, 2026-11-15).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final leaned = {
      for (final r in variants.cast<List>())
        if (r[5] == 'u' && '${r[6]}'.contains('إمالة'))
          for (var i = 0; i < (r[3] as int); i++)
            _key(r[0] as int, r[1] as int, (r[2] as int) + i),
    };
    final ends = <(int, int), _Word>{};
    for (final w in words) {
      if (w.s != 20 && w.s != 53) continue;
      final at = (w.s, w.a);
      if ((ends[at]?.w ?? -1) < w.w) ends[at] = w;
    }
    for (final MapEntry(key: (s, a), value: w) in ends.entries) {
      if (!_bare(w.t).endsWith('ى')) continue;
      // The word as the reader reads it: al-Kisa'i's «سِوٗى» (طه ٥٨), not
      // Hafs's «سُوٗى» (the user, 2026-11-15).
      final own =
          variants
                  .cast<List>()
                  .where(
                    (r) =>
                        r[0] == s &&
                        r[1] == a &&
                        r[2] == w.w &&
                        r[3] == 1 &&
                        r[5] == 'f',
                  )
                  .firstOrNull?[4]
              as String? ??
          w.t;
      if (leaned.contains(_key(s, a, w.w))) {
        // This chapter's own rows of an earlier run: drawn on the reader's
        // word; the book's as they are.
        for (final r in variants.cast<List>()) {
          if (r[0] == s &&
              r[1] == a &&
              r[2] == w.w &&
              r[5] == 'u' &&
              '${r[6]}'.startsWith('بإمالة الألف') &&
              r.length > 8 &&
              r[8] is Map &&
              !(r[8] as Map).containsKey('book')) {
            r[4] = withImalaSign(own);
          }
        }
        continue;
      }
      final next = index[_key(s, a + 1, 0)]?.t ?? '';
      final stop = next.startsWith('ٱ') || RegExp('[ًٌٍٗ]').hasMatch(w.t);
      final row = [
        s,
        a,
        w.w,
        1,
        withImalaSign(own),
        'u',
        stop ? 'بإمالة الألف وقفًا' : 'بإمالة الألف',
        '',
        {'source': ashabSource, if (stop) 'stopOnly': true},
      ];
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // «تَلَقَّفۡ» (طه ٦٩) on its own word, not over «يَمِينِكَ» before it, told
  // as Qalun's and Shu'ba's (the user, 2026-11-15).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 20 && v[1] == 69 && v[2] == 3 && v[3] == 2 && v[5] == 'f') {
      v[2] = 4;
      v[3] = 1;
      // تَلَقَّفۡ, its shadda before its fatha as in Qalun's.
      v[4] = 'تَلَقَّفۡ';
      v[6] = 'بفتح اللام وتشديد القاف';
      (v[8] as Map).remove('vocalizationSource');
    }
  }
  // «وَوَٰعَدتُّكُمۡ» (طه ٨٠): its alif the small dagger one above, as Hafs's
  // «وَوَٰعَدۡنَٰكُمۡ» (the user, 2026-11-15).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 20 && v[1] == 80 && v[2] == 6 && v[5] == 'f') {
      v[4] = '${v[4]}'.replaceFirst('وَوَا', 'وَوَٰ');
    }
  }
  // «أُفِّ» (الأنبياء ٦٧) broken without the tanween, as in its two sisters
  // and as Shu'ba's (the user, 2026-11-15).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      21,
      67,
      0,
      1,
      // أُفِّ, its shadda before its kasra as in Shu'ba's.
      'أُفِّ',
      'f',
      'بكسر الفاء دون تنوين',
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «قُل رَّبِّ» (الأنبياء ١١٢) told without «على الأمر»; «سَكۡرَىٰ» (الحج ٢)
  // in both its places without «وإسكان الياء» (the user, 2026-11-15).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] != 'f') continue;
    if (v[0] == 21 && v[1] == 112 && v[2] == 0) {
      v[6] = '${v[6]}'.replaceFirst(' على الأمر', '');
    }
    if (v[0] == 22 && v[1] == 2 && (v[2] == 14 || v[2] == 17)) {
      v[6] = '${v[6]}'.replaceFirst(' وإسكان الياء', '');
    }
  }
  // «وَلُؤۡلُؤٖاْ» (الحج ٢٣) broken: its alif written, the round sukun on it,
  // as Ibn 'Amir's (the user, 2026-11-15).
  // Fatir's (٣٣) as al-Hajj's; Hamza's too, his farsh in both and his idgham
  // without ghunna drawn on the genitive (the user, 2026-11-16).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a, w) in const [(22, 23, 18), (35, 33, 9)]) {
      final row = [
        s,
        a,
        w,
        1,
        'وَلُؤۡلُؤٖاْ',
        'f',
        // Told by the tanween alone, as every reader of it (the user,
        // 2026-11-25).
        luluDescription,
        '',
        {'source': ashabSource},
      ];
      variants.removeWhere(
        (r) => order(r as List) == order(row) && r[5] == 'f',
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
      for (final r in variants.cast<List>()) {
        if (r[0] == s &&
            r[1] == a &&
            r[7] == 'idgham_bila_ghunna' &&
            '${r[4]}'.contains('لُؤۡلُؤٗا')) {
          r[4] = '${r[4]}'.replaceFirstMapped(
            RegExp('(و[َّ]*)لُؤۡلُؤٗاۖ?'),
            (m) => '${m[1]}لُؤۡلُؤٖاْ',
          );
        }
      }
    }
  }
  // Hamza's farsh the book tells with its stop (فأزالَهما «ووقف بالتحقيق»،
  // والأرحامِ «ووقف بالنقل والسكت»), flagged a stop alone there and lost
  // (the user, 2026-11-18): «وفي فأزل اللام خفف لحمزة وزد ألفًا من قبله».
  if (_hamza.contains(id)) {
    final variants = (data['variants'] as List).cast<List>();
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final row in [
      [
        2,
        36,
        0,
        1,
        'فَأَزَٰلَهُمَا',
        'f',
        'بإثبات الألف بعد الزاي وتخفيف اللام',
        '',
        {'source': ashabSource, 'book': 'kharouf'},
      ],
      [
        4,
        1,
        22,
        1,
        'وَٱلۡأَرۡحَامِۚ',
        'f',
        'بخفض الميم',
        '',
        {'source': ashabSource, 'book': 'kharouf'},
      ],
    ]) {
      if (variants.any((r) => order(r) == order(row) && r[5] == 'f')) continue;
      final at = variants.indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
    // The sakt of «وَٱلۡۜأَرۡحَامِۚ» with his kasra.
    for (final v in variants) {
      if (order(v) == order(const [4, 1, 22]) && v[7] == 'sakt') {
        v[4] = '${v[4]}'.replaceFirst('مَۚ', 'مِۚ');
      }
    }
    // The book's words unvowelled and run together (the user, 2026-11-18):
    // «ولاخوفٌ عليهُم» read as Hafs's but the ha, told in its chapter; «أو
    // لا ترون» the ta of «تَرَوۡنَ» alone, as Ya'qub's.
    variants.removeWhere(
      (r) =>
          r[5] == 'f' &&
          (order(r) == order(const [2, 62, 18]) ||
              order(r) == order(const [9, 126, 0])),
    );
    final row = [
      9,
      126,
      1,
      1,
      'تَرَوۡنَ',
      'f',
      'بالتاء',
      '',
      {'source': ashabSource, 'farshFrom': 'ruways'},
    ];
    final at = variants.indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // The wasl alif of «ٱل» where Hafs writes it, in a row copied without it
  // (السَّلَمَ, Hisham's): every word vowelled (the user, 2026-11-18).
  for (final v in (data['variants'] as List).cast<List>()) {
    final hafs = index[_key(v[0], v[1], v[2])]?.t ?? '';
    final m = RegExp('^([وفبكل]?[َِ]?)ال').firstMatch('${v[4]}');
    if (m != null && hafs.startsWith('${m[1]}ٱل')) {
      v[4] = '${v[4]}'.replaceFirst('${m[1]}ال', '${m[1]}ٱل');
    }
  }
  // «صَلَوٰتِهِمۡ» (المؤمنون ٩) one prayer: its waw kept, the small alif above
  // it, not «صَلَاتِهِمۡ» (the user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 23 && v[1] == 9 && v[2] == 3 && v[5] == 'f') {
      v[4] = 'صَلَوٰتِهِمۡ';
    }
  }
  // «قُلۡ كَمۡ لَبِثۡتُمۡ ... قُلۡ إِن لَّبِثۡتُمۡ» (المؤمنون ١١٢، ١١٤): both the
  // command, its lam quiet, told alike (the user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 23 &&
        (v[1] == 112 || v[1] == 114) &&
        v[2] == 0 &&
        v[5] == 'f') {
      v[4] = 'قُلۡ';
      v[6] = 'بضم القاف وحذف الألف وإسكان اللام';
    }
  }
  // al-Kisa'i's stop on «أَيُّهَ» (النور ٣١، الزخرف ٤٩، الرحمن ٣١) with its alif,
  // as Ya'qub's and Abu 'Amr's: the asl of the stop on the written form (the
  // user, 2026-11-16).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a, w, stop) in const [
      (24, 31, 74, 'أَيُّهَا'),
      (43, 49, 1, 'يَٰٓأَيُّهَا'),
      (55, 31, 2, 'أَيُّهَا'),
    ]) {
      final row = [
        s,
        a,
        w,
        1,
        '',
        'u',
        'بإثبات الألف وقفًا',
        'rasm_stop',
        {'source': ashabSource, 'stopOnly': true, 'stopText': stop},
      ];
      variants.removeWhere(
        (r) =>
            order(r as List) == order(row) &&
            r.length > 7 &&
            r[7] == 'rasm_stop',
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // al-Kisa'i's «وَادِ ٱلنَّمۡلِ» (النمل ١٨) and «بِهَٰدِ ٱلۡعُمۡيِ» (الروم ٥٣): the
  // ya dropped in wasl, kept at the stop, as Ya'qub's rows (the user,
  // 2026-11-16).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a, w, stop) in const [
      (27, 18, 4, 'وَادِۦ'),
      (30, 53, 2, 'بِهَٰدِۦ'),
    ]) {
      final row = [
        s,
        a,
        w,
        1,
        '',
        'u',
        'بحذف الياء وصلاً لالتقاء الساكنين وإثباتها وقفًا',
        'ya_zaida',
        {
          'source': ashabSource,
          'stopOnly': true,
          'stopText': stop,
          'ways': ['حذف الياء وصلاً', 'إثبات الياء وقفًا'],
        },
      ];
      variants.removeWhere(
        (r) =>
            order(r as List) == order(row) &&
            r.length > 7 &&
            r[7] == 'ya_zaida',
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // al-Kisa'i's «أَلَا يَسۡجُدُواْ» (النمل ٢٥), drawn and told as Abu Ja'far's and
  // Ruways's (the user, 2026-11-16).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      27,
      25,
      0,
      2,
      'أَلَا يَسۡجُدُواْ',
      'f',
      'بتخفيف اللام ثم ياء نداء ثم فعل أمر، ويجوز الوقف اختبارًا على «ألا يا» ويبتدئون «اسجدوا» بهمزة مضمومة على الأمر، على معنى «ألا يا هؤلاء»',
      '',
      {
        'source': ashabSource,
        'farshFrom': 'ruways',
        'marginText': 'أَلَا يَا ٱسۡجُدُواْ',
      },
    ];
    variants.removeWhere(
      (r) =>
          (r as List)[0] == 27 &&
          r[1] == 25 &&
          (r[2] == 0 || r[2] == 1) &&
          r[5] == 'f',
    );
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // al-Kisa'i's «ءَاتَىٰنِ» (النمل ٣٦) leaned, the imala sign under its ta (the
  // user, 2026-11-16).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final v in variants.cast<List>()) {
      if (v[0] == 27 && v[1] == 36 && v[2] == 7 && v[7] == 'ya_zaida') {
        v[4] = 'ءَاتَىٰنِ';
      }
    }
    final row = [
      27,
      36,
      7,
      1,
      'ءَات$imalaSignىٰنِ',
      'u',
      'بإمالة الألف',
      '',
      {'source': ashabSource},
    ];
    variants.removeWhere(
      (r) =>
          order(r as List) == order(row) &&
          r[5] == 'u' &&
          r[6] == 'بإمالة الألف',
    );
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // al-Kisa'i's stop by test on the ya of «وَيۡكَأَنَّ» and «وَيۡكَأَنَّهُۥ» (القصص
  // ٨٢), starting «كَأَنَّ» and «كَأَنَّهُۥ», in the hamesh (the user, 2026-11-16).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (w, start) in const [(6, 'كَأَنَّ'), (22, 'كَأَنَّهُۥ')]) {
      final row = [
        28,
        82,
        w,
        1,
        index[_key(28, 82, w)]!.t,
        'u',
        'بالوقف اختبارًا على الياء «وَيۡ»، والابتداء «$start»',
        '',
        {'source': ashabSource, 'hamesh': true},
      ];
      variants.removeWhere(
        (r) =>
            order(r as List) == order(row) &&
            '${r[6]}'.startsWith('بالوقف اختبارًا'),
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // Khalaf al-'Ashir's «ضُعۡفٖ ... ضُعۡفٖ ... ضُعۡفٗا» (الروم ٥٤) with the dad
  // raised, as al-Kisa'i's, Ya'qub's and Ibn Kathir's, one hamesh with theirs
  // (the user, 2026-11-16).
  if (_khalafAshir.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (w, text) in const [
      (4, 'ضُعۡفٖ'),
      (9, 'ضُعۡفٖ'),
      (16, 'ضُعۡفٗا'),
    ]) {
      final row = [
        30,
        54,
        w,
        1,
        text,
        'f',
        'بضم الضاد',
        '',
        {'source': ashabSource, 'farshFrom': 'qalun'},
      ];
      variants.removeWhere(
        (r) => order(r as List) == order(row) && r[5] == 'f',
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // Khalaf al-'Ashir reads «لَمَّا صَبَرُواْ» (السجدة ٢٤) as Hafs, «وَفَتْحُهُ مَعْ
  // لِمَا فَصْلٌ»: no row of his there.
  if (_khalafAshir.contains(id)) {
    (data['variants'] as List).removeWhere(
      (r) => (r as List)[0] == 32 && r[1] == 24 && r[2] == 5 && r[5] == 'f',
    );
  }
  // «إِن نَّشَأۡ نَخۡسِفۡ بِهِمُ» (سبأ ٩) with the ya: each word its own row, so
  // al-Kisa'i's idgham drawn as his, «يَخۡسِف بِّهُمُ», keeps «بِهُمُ» on the
  // page (the user, 2026-11-16).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final i = variants.cast<List>().indexWhere(
      (r) => r[0] == 34 && r[1] == 9 && r[2] == 12 && r[3] == 2 && r[5] == 'f',
    );
    if (i >= 0) {
      final v = variants[i] as List;
      variants.removeAt(i);
      for (final (w, text) in const [(12, 'يَّشَأۡ'), (13, 'يَخۡسِفۡ')]) {
        final row = [
          34,
          9,
          w,
          1,
          text,
          'f',
          v[6],
          v[7],
          {...(v[8] as Map)}..remove('vocalizationSource'),
        ];
        final at = variants.cast<List>().indexWhere(
          (r) => order(r) > order(row),
        );
        variants.insert(at < 0 ? variants.length : at, row);
      }
    }
    for (final r in variants.cast<List>()) {
      if (r[0] == 34 && r[1] == 9 && r[2] == 13 && r[7] == 'idgham_saghir') {
        r[4] = 'يَخۡسِف بِّهُمُ';
      }
    }
  }
  // «عَٰلِمِ ٱلۡغَيۡبِ» (سبأ ٣) read «عَلَّٰمِ»: told as the alif moved after the
  // lam, the lam doubled and opened (the user, 2026-11-16, 2026-11-25,
  // 2026-12-13).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 34 && v[1] == 3 && v[2] == 10 && v[5] == 'f') {
      v[6] = 'بتشديد اللام مع الفتح ونقل ألف المد بعد اللام';
    }
    // «ٱلۡغُرُفَٰتِ» (سبأ ٣٧) read «ٱلۡغُرۡفَتِ»: the singular, its ta open as
    // the rasm (the user, 2026-11-25; kept so, 2026-12-13).
    if (v[0] == 34 && v[1] == 37 && v[2] == 21 && v[5] == 'f') {
      v[4] = 'ٱلۡغُرۡفَتِ';
      v[6] = 'بحذف الألف (على الإفراد)';
    }
  }
  // «تُظَٰهِرُونَ» (الأحزاب ٤) read «تَظَٰهَرُونَ»: its ha opened too (the user,
  // 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 33 && v[1] == 4 && v[2] == 12 && v[5] == 'f') {
      v[4] = 'تَظَٰهَرُونَ';
      v[6] = 'بفتح التاء والهاء';
      (v[8] as Map).remove('vocalizationSource');
    }
  }
  // «فَرَّقُواْ» (الروم ٣٢) as in al-An'am (١٥٩): «فَٰرَقُواْ», its ra light (the
  // user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 30 && v[1] == 32 && v[2] == 2 && v[5] == 'f') {
      v[4] = 'فَٰرَقُواْ';
      v[6] = 'بإثبات الألف وتخفيف الراء';
      (v[8] as Map).remove('vocalizationSource');
    }
  }
  // «يَٰعِبَادِيَ ٱلَّذِينَ» (العنكبوت ٥٦): no farsh of the two words in the
  // hamesh; «يَٰعِبَادِي» alone, with the dagger alif, its ya quiet, in the ya of
  // the idafa (the user, 2026-11-16).
  // And al-Zumar's «قُلۡ يَٰعِبَادِيَ ٱلَّذِينَ» (٥٣) alike, Hafs's word with its
  // ya bare (the user, 2026-11-16).
  for (final (s, a, w) in const [(29, 56, 0), (39, 53, 1)]) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    variants.removeWhere(
      (r) =>
          (r as List)[0] == s &&
          r[1] == a &&
          r[2] == w &&
          (r[5] == 'f' || r[7] == 'ya_idafa'),
    );
    final row = [
      s,
      a,
      w,
      1,
      'يَٰعِبَادِي',
      'u',
      'بإسكان ياء الإضافة',
      'ya_idafa',
      {'source': ashabSource},
    ];
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «ءَايَٰتٞ مِّن رَّبِّهِۦ» (العنكبوت ٥٠) read as one, «ءَايَتٞ», as al-Bazzi's
  // («وَآيَاتٌ التَّوْحِيدُ صُحْبَةُ دُخْلُلًا»); al-Kisa'i stops on it with the
  // ha, «ءَايَهۡ», leaned (the user, 2026-11-16).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    void put(List row) {
      variants.removeWhere(
        (r) =>
            order(r as List) == order(row) && r[5] == row[5] && r[7] == row[7],
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }

    put([
      29,
      50,
      4,
      1,
      'ءَايَتٞ',
      'f',
      'بحذف الألف',
      '',
      {'source': ashabSource, 'farshFrom': 'bazzi'},
    ]);
    if (_kisai.contains(id)) {
      put([
        29,
        50,
        4,
        1,
        '',
        'u',
        'بالوقف بالهاء على تاء التأنيث المرسومة تاء مفتوحة',
        'rasm_stop',
        {'source': ashabSource, 'stopOnly': true, 'stopText': 'ءَايَهۡ'},
      ]);
      put([
        29,
        50,
        4,
        1,
        '',
        'u',
        'بإمالة هاء التأنيث وما قبلها وقفًا قولًا واحدًا',
        'imala_ha',
        {'source': ashabSource, 'stopOnly': true},
      ]);
    }
  }
  // «نَشۡرًا» (الأعراف ٥٧، الفرقان ٤٨، النمل ٦٣) told with its nun's fatha, not
  // the nun alone (the user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'f' && v[4] == 'نَشۡرًا' && v[6] == 'بالنون') {
      v[6] = 'بالنون وفتح النون';
    }
  }
  // al-Duri's «كَمِشۡكَ۪وٰةٖ» (النور ٣٥) leaned on its second kaf, in the imala
  // (the user, 2026-11-16).
  if (id == 'duri_kisai') {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final word = words.firstWhere(
      (w) => w.s == 24 && w.a == 35 && _bare(w.t).startsWith('كمشكو'),
    );
    final row = [
      24,
      35,
      word.w,
      1,
      word.t.replaceFirst('شۡكَ', 'شۡكَ$imalaSign'),
      'u',
      'بإمالة الألف',
      '',
      {'source': ashabSource},
    ];
    variants.removeWhere(
      (r) =>
          order(r as List) == order(row) &&
          r[5] == 'u' &&
          r[6] == 'بإمالة الألف',
    );
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «فِي بِيُوتٍ أَذِنَ» (النور ٣٦): the ba broken alone, its tanween as Hafs's,
  // drawn and told as Shu'ba's (the user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 24 && v[1] == 36 && v[2] == 1 && v[5] == 'f') {
      v[4] = 'بِيُوتٍ';
      v[6] = 'بكسر الباء';
      (v[8] as Map).remove('vocalizationSource');
    }
  }
  // «بُيُوتِ» in every place of النور ٦١ with the ba broken, as Shu'ba's, not
  // the first two alone (the user, 2026-11-16).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final w in words.where((w) => w.s == 24 && w.a == 61)) {
      if (!_bare(w.t).startsWith('بيوت')) continue;
      final row = [
        24,
        61,
        w.w,
        1,
        'بِ${w.t.substring(2)}',
        'f',
        'بكسر الباء',
        '',
        {'source': ashabSource, 'farshFrom': 'shubah'},
      ];
      if (variants.cast<List>().any(
        (r) => order(r) == order(row) && r[5] == 'f',
      )) {
        continue;
      }
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // «طسٓمٓ» and «طسٓ» (الشعراء، النمل، القصص ١): the ta leaned, drawn with the
  // imala sign on it as «طه»'s, told «بإمالة الطاء» (the user, 2026-11-16).
  for (final s in const [26, 27, 28]) {
    final hafs = index[_key(s, 1, 0)]?.t;
    if (hafs == null || !hafs.startsWith('ط')) continue;
    for (final v in (data['variants'] as List).cast<List>()) {
      if (v[0] != s || v[1] != 1 || v[2] != 0 || v[5] != 'u') continue;
      if (v[6] != 'بإمالة الألف' && v[6] != 'بإمالة الطاء') continue;
      v[4] = 'ط$imalaSign${hafs.substring(1)}';
      v[6] = 'بإمالة الطاء';
    }
  }
  // «لَهُوَ» (الشعراء ٩) and «فَهِيَ» (الحاقة ١٦): the book's «وهْو» was drawn
  // in their place; Hafs's word, its ha quiet, as Qalun's (the user,
  // 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] != 'f' || v[6] != 'بالواو وإسكان الهاء') continue;
    final hafs = index[_key(v[0] as int, v[1] as int, v[2] as int)]?.t;
    if (hafs == null || hafs.startsWith('وَ')) continue;
    v[4] = hafs.replaceFirst(RegExp('ه[ُِ]'), 'هۡ');
    v[6] = 'بإسكان الهاء';
    (v[8] as Map)
      ..remove('book')
      ..remove('vocalizationSource')
      ..['farshFrom'] = 'qalun';
  }
  // «تَرَٰٓءَا» (الشعراء ٦١) at the stop: Hamza and Khalaf al-'Ashir lean the ra
  // and the hamza, al-Kisa'i the hamza alone; in wasl Hamza and Khalaf
  // al-'Ashir the ra alone (the user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] != 26 || v[1] != 61 || v[2] != 1 || v[5] != 'u') continue;
    if ((v[8] as Map)['stopOnly'] != true || !'${v[6]}'.contains('إمالة')) {
      continue;
    }
    v[6] = _kisai.contains(id)
        ? 'بإمالة الهمزة فقط وقفًا'
        : 'بإمالة الراء والهمزة وقفًا';
  }
  // «ٱقۡتَدِهۡ» (الأنعام ٩٠) a farsh, as Ya'qub's: «بحذف الهاء وصلًا وإثباتها
  // وقفًا» (the user, 2027-01-02).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] != 6 || v[1] != 90 || v[2] != 5 || v[7] != 'ha_sakt') continue;
    v[5] = 'f';
    v[6] = 'بحذف الهاء وصلًا وإثباتها وقفًا';
    v[7] = 'reviewed_farsh';
    v[8] = {'source': ashabSource};
  }
  // «يَرۡضَهُ لَكُمۡ» (الزمر ٧) with its silah, told as Ibn Kathir's and Ibn
  // Dhakwan's, one hamesh with them (the user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 39 && v[1] == 7 && v[2] == 12 && v[5] == 'f') {
      v[6] = 'بضم الهاء وبمد الصلة';
    }
  }
  // al-Kisa'i's «أَنَّهُۥ هُوَ ٱلۡبَرُّ» (الطور ٢٨) opened, as Qalun's (the user,
  // 2026-11-17).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      52,
      28,
      5,
      1,
      'أَنَّهُۥ',
      'f',
      'بفتح الهمزة',
      '',
      {'source': ashabSource, 'farshFrom': 'qalun'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // al-Kisa'i's «ٱلصَّعۡقَةُ» (الذاريات ٤٤): its ayn quiet too (the user,
  // 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 51 && v[1] == 44 && v[2] == 5 && v[5] == 'f') {
      v[4] = 'ٱلصَّعۡقَةُ';
      v[6] = 'بحذف الألف وإسكان العين';
      (v[8] as Map).remove('vocalizationSource');
    }
  }
  // «لِيَجۡزِيَ قَوۡمَۢا» (الجاثية ١٤): «لِنَجۡزِيَ» alone, «قَوۡمَۢا» as Hafs's (the
  // user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 45 && v[1] == 14 && v[2] == 9 && v[3] == 2 && v[5] == 'f') {
      v[3] = 1;
      v[4] = 'لِنَجۡزِيَ';
      (v[8] as Map).remove('vocalizationSource');
    }
  }
  // «بُيُوت» with the ba broken where the book left al-Ashab without it (النمل
  // ٥٢، الزخرف ٣٤، الحشر ٢), as Shu'ba's (the user, 2026-11-16).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a, w, text) in const [
      (27, 52, 1, 'بِيُوتُهُمۡ'),
      (43, 34, 0, 'وَلِبِيُوتِهِمۡ'),
      (59, 2, 33, 'بِيُوتَهُم'),
    ]) {
      final row = [
        s,
        a,
        w,
        1,
        text,
        'f',
        'بكسر الباء',
        '',
        {'source': ashabSource, 'farshFrom': 'shubah'},
      ];
      variants.removeWhere(
        (r) => order(r as List) == order(row) && r[5] == 'f',
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // «حمٓ» (غافر to الأحقاف) told as Shu'ba's, in the imala alone, no wording of
  // its own (the user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if ((v[0] as int) >= 40 &&
        (v[0] as int) <= 46 &&
        v[1] == 1 &&
        v[2] == 0 &&
        '${v[6]}'.contains('على الحرفين المقطعين')) {
      v[6] = 'بالإمالة';
    }
  }
  // «ثَمَرَٰتٖ» (فصلت ٤٧) as one, «ثَمَرَتٖ», as Shu'ba's, Ibn Kathir's and
  // Ya'qub's (the user, 2026-11-16).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      41,
      47,
      7,
      1,
      'ثَمَرَتٖ',
      'f',
      'بحذف الألف',
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «ٱللَّٰتَ» (النجم ١٩) stopped on as «اللاه», its alif written, not drawn as
  // the Name of Allah (the user, 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 53 && v[1] == 19 && v[2] == 1 && v[7] == 'rasm_stop') {
      (v[8] as Map)['stopText'] = 'ٱللَّاهۡ';
    }
  }
  // «ٱنشُزُواْ فَٱنشُزُواْ» (المجادلة ١١) one way, the shin broken in both, as
  // Ya'qub's; not Shu'ba's two ways (the user, 2026-11-17).
  {
    final variants = (data['variants'] as List).cast<List>();
    variants.removeWhere(
      (v) =>
          v[0] == 58 && v[1] == 11 && (v[2] == 15 || v[2] == 16) && v[5] == 'f',
    );
    final row = [
      58,
      11,
      15,
      2,
      'ٱنشِزُواْ فَٱنشِزُواْ',
      'f',
      'بكسر الشين في الكلمتين',
      '',
      {
        'source': ashabSource,
        'farshFrom': 'ruways',
        'vocalizationSource': 'ٱنشِزُوا فَٱنشِزُوا',
      },
    ];
    final at = variants.indexWhere(
      (r) =>
          (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int) >
          58011015,
    );
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «رَءُوفٞ» with the waw dropped wherever Shu'ba drops it, as his: al-Ashab
  // lacked al-Hadid 9 and Hamza al-Nahl 7 (the user, 2026-11-17).
  {
    final variants = (data['variants'] as List).cast<List>();
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final s in sources.shubah) {
      if (s[5] != 'f' || !'${s[4]}'.contains('رَؤُف')) continue;
      final row = [
        ...s.take(4),
        s[4],
        'f',
        s[6],
        '',
        {'source': ashabSource, 'farshFrom': 'shubah'},
      ];
      if (variants.any(
        (r) => order(r) == order(row) && r[5] == 'f' && r[4] == row[4],
      )) {
        continue;
      }
      variants.removeWhere((r) => order(r) == order(row) && r[5] == 'f');
      final at = variants.indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // «مَرۡضَاتِ» leaned for al-Kisa'i, its dot under the dad (the user,
  // 2026-11-17).
  if (_kisai.contains(id)) {
    final ayahs = {
      for (final a in quran['ayahs'] as List) (a[0], a[1]): a[4] as String,
    };
    for (final v in (data['variants'] as List).cast<List>()) {
      if (v[5] != 'u' || '${v[4]}'.isNotEmpty || v[6] != 'بإمالة الألف') {
        continue;
      }
      final words = ayahs[(v[0], v[1])]!.split(' ');
      final word = words[v[2] as int];
      if (word.startsWith('مَرۡضَات')) {
        v[4] = word.replaceFirst('مَرۡضَات', 'مَرۡض۪ات');
      }
    }
  }
  // «ءَاتَىٰكُمۡ» (الحديد ٢٣) leaned with its dot under the ta, as «ءَات۪ىٰنِ»
  // (النمل ٣٦); «فَاتَكُمۡ» before it has none (the user, 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 57 &&
        v[1] == 23 &&
        v[2] == 8 &&
        v[5] == 'u' &&
        '${v[6]}'.startsWith('بإمالة')) {
      v[4] = 'ءَات۪ىٰكُمۡ';
    }
  }
  // «يَطۡمِثۡهُنَّ» (الرحمن ٧٤) of al-Kisa'i told as in ayah 56, its two ways
  // (the user, 2026-11-17).
  if (_kisai.contains(id)) {
    final variants = (data['variants'] as List).cast<List>();
    final first = variants
        .where((v) => v[0] == 55 && v[1] == 56 && v[2] == 4 && v[5] == 'f')
        .firstOrNull;
    if (first != null) {
      variants.removeWhere(
        (v) => v[0] == 55 && v[1] == 74 && v[2] == 1 && v[5] == 'f',
      );
      final row = [
        55,
        74,
        1,
        ...first.skip(3).map((x) => x is Map ? {...x} : x),
      ];
      final at = variants.indexWhere(
        (r) =>
            (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int) >
            55074001,
      );
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // A quiet ya of the idafa before a hamza told with its madd (مَّعِيٓ أَوۡ،
  // الملك ٢٨; the user, 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v.length > 7 &&
        v[7] == 'ya_idafa' &&
        v[6] == 'بإسكان ياء الإضافة' &&
        '${v[4]}'.contains('ٓ')) {
      v[6] = 'بإسكان ياء الإضافة مع المد المنفصل';
    }
  }
  // «إِذَا دَبَرَ» (المدثر ٣٣) for al-Kisa'i one row, written and told as Ibn
  // Wardan's (the user, 2026-11-17).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    variants.removeWhere(
      (r) =>
          r[0] == 74 && r[1] == 33 && (r[2] == 1 || r[2] == 2) && r[5] == 'f',
    );
    final at = variants.indexWhere(
      (r) =>
          (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int) >
          74033001,
    );
    variants.insert(at < 0 ? variants.length : at, [
      74,
      33,
      1,
      2,
      'إِذَا دَبَرَ',
      'f',
      'بفتح الذال وإثبات الألف، وبحذف الهمزة وفتح الدال',
      '',
      {'source': ashabSource, 'farshFrom': 'ibn_wardan'},
    ]);
  }
  // «خَـٰتَمُهُۥ» (المطففين ٢٦) for al-Kisa'i: the kha opened, its alif moved
  // between the kha and the ta on a kashida;
  // before the ta (the user, 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 83 && v[1] == 26 && v[2] == 0 && v[5] == 'f') {
      v[4] = 'خَـٰتَمُهُۥ';
      v[6] = 'بفتح الخاء ونقل المد إلى ما قبل التاء';
    }
  }
  // «أَطۡعَمَ» (البلد ١٤) with the fatha on its hamza (the user, 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 90 && v[1] == 14 && v[2] == 1 && v[5] == 'f') {
      v[4] = 'أَطۡعَمَ';
    }
  }
  // «ٱلۡأَشۡقَى ٱلَّذِي» and «ٱلۡأَتۡقَى ٱلَّذِي» (الليل ١٥-١٨): leaned at the
  // stop alone, the quiescent after them in joining (the user, 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 92 &&
        (v[1] == 15 && v[2] == 3 || v[1] == 17 && v[2] == 1) &&
        v[5] == 'u' &&
        v[6] == 'بإمالة الألف') {
      v[6] = 'بإمالة الألف وقفًا';
      v[8] = {...(v[8] as Map), 'stopOnly': true};
    }
  }
  // «كُفُؤٗا» (الإخلاص ٤) for al-Kisa'i as Abu Ja'far's, the tanween on the
  // hamza over the waw (the user, 2026-11-17).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    for (var i = 0; i < variants.length; i++) {
      final r = variants[i] as List;
      if (r[0] == 112 && r[1] == 4 && r[2] == 3 && r[5] == 'h') {
        variants[i] = [
          112,
          4,
          3,
          1,
          'كُفُؤٗا',
          'h',
          'بإبدال الواو همزة',
          'hamza_zaida',
          {'source': ashabSource, 'farshFrom': 'ibn_wardan'},
        ];
      }
    }
  }
  // «جَبۡرَئِيلَ» in its three places (البقرة ٩٧، ٩٨، التحريم ٤) and
  // «مِيكَٰٓـِٔيلَ» (البقرة ٩٨) told in full (the user, 2026-11-17).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final (s, a, w, text) in const [
      (2, 97, 4, 'لِّجَبۡرَئِيلَ'),
      (2, 98, 6, 'وَجَبۡرَئِيلَ'),
      (66, 4, 14, 'وَجَبۡرَئِيلُ'),
    ]) {
      final row = [
        s,
        a,
        w,
        1,
        text,
        'f',
        'بفتح الجيم وفتح الراء وزيادة همز قبل الياء',
        '',
        {'source': ashabSource, 'book': 'kharouf'},
      ];
      variants.removeWhere(
        (r) => order(r as List) == order(row) && r[5] == 'f',
      );
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
    for (final v in variants.cast<List>()) {
      if (v[0] == 2 && v[1] == 98 && v[2] == 7 && v[5] == 'f') {
        v[6] = 'بزيادة همز وياء مدية بعد الألف مع المد المتصل';
      }
    }
  }
  // «يَحۡسِبُهُمُ» (البقرة ٢٧٣) with the sin broken for al-Kisa'i and Khalaf
  // al-'Ashir, as Ruways's: the book's row has no wording (the user,
  // 2026-11-17).
  if (_kisai.contains(id) || _khalafAshir.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      2,
      273,
      11,
      1,
      'يَحۡسِبُهُمُ',
      'f',
      'بكسر السين',
      '',
      {
        'vocalizationSource': 'يحسِبهمُ',
        'source': ashabSource,
        'farshFrom': 'ruways',
      },
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «وَيُعَذِّب مَّن» (البقرة ٢٨٤): the ba merged in the mim, both words told
  // and shaded, the mim doubled (the user, 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 2 &&
        v[1] == 284 &&
        v[2] == 20 &&
        v.length > 7 &&
        v[7] == 'idgham_saghir') {
      v[3] = 2;
      v[4] = 'وَيُعَذِّب مَّن';
    }
  }
  // The ba merged into the mim, its farsh «وَيُعَذِّبۡ» with the jussive's sukun, one
  // row with Qalun's and Abu Amr's (the user, 2026-12-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 2 &&
        v[1] == 284 &&
        v[2] == 20 &&
        v[5] == 'f' &&
        '${v[6]}'.contains('إدغام')) {
      v[4] = 'وَيُعَذِّبۡ';
      v[6] = 'بإسكان الباء وإدغامها في الميم، بخلف عن ابن كثير';
    }
  }
  // Not Ibn Kathir's ba shown (بإسكان الباء مع الإظهار): merged.
  (data['variants'] as List).removeWhere(
    (r) =>
        r[0] == 2 &&
        r[1] == 284 &&
        r[2] == 20 &&
        r[5] == 'f' &&
        '${r[6]}'.contains('الإظهار'),
  );
  // «وَكِتَٰبِهِۦ» (البقرة ٢٨٥) the singular: the kaf broken, the ta opened,
  // its alif after it (the user, 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 2 && v[1] == 285 && v[2] == 12 && v[5] == 'f') {
      v[4] = 'وَكِتَٰبِهِۦ';
      v[6] = 'بكسر الكاف وفتح التاء وإثبات الألف بعد التاء على الإفراد';
    }
  }
  // «لَا يَخۡفَىٰ» (الحاقة ١٨) told by its ya alone (the user, 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 69 && v[1] == 18 && v[2] == 3 && v[5] == 'f') {
      v[6] = 'بالياء';
    }
  }
  // «كِلَاهُمَا» (الإسراء ٢٣): the alif after the lam leaned, its sign under the
  // lam, not the last alif's (the user, 2026-11-24).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 17 &&
        v[1] == 23 &&
        v[2] == 14 &&
        v[5] == 'u' &&
        '${v[6]}'.contains('إمالة')) {
      v[4] = 'كِلَ۪اهُمَا';
    }
  }
  // «جَآءَنَا» (الزخرف ٣٨) read singular, as Hafs: not Ibn Dhakwan's dual
  // «جَآءَٰنَا» its imala was taken from (the user, 2026-11-23).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 43 &&
        v[1] == 38 &&
        v[2] == 2 &&
        v[5] == 'u' &&
        '${v[6]}'.contains('إمالة')) {
      v[4] = 'جَ۪آءَنَا';
      v[6] = 'بإمالة الألف';
    }
  }
  // «تُمَٰٓسُّوهُنَّ» (البقرة ٢٣٦، ٢٣٧، الأحزاب ٤٩) (the user, 2026-11-23).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'f' &&
        v[6] == 'بضم التاء وتشديد السين مع المد المشبع' &&
        '${v[4]}'.contains('تُمَٰٓسُّوهُنَّ')) {
      v[6] = 'بضم التاء وإضافة ألف بمد مشبع بعد الميم';
    }
  }
  // «بِشَهَٰدَتِهِمۡ» (المعارج ٣٣): one description for all who read it so (the
  // user, 2026-11-24).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'f' && v[0] == 70 && v[1] == 33 && v[2] == 2) {
      v[6] = shahadatihimDescription;
    }
  }
  // «يَظَّٰهَرُونَ» (المجادلة ٢، ٣): one description, without «وتخفيف الهاء»
  // (the user, 2026-11-24).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'f' &&
        v[0] == 58 &&
        (v[1] == 2 || v[1] == 3) &&
        v[2] == 1 &&
        '${v[4]}'.contains('ٰ')) {
      v[6] = yazzaharunDescription;
    }
  }
  // The farsh the book gives a reader with no row of it (the user,
  // 2026-11-24): «لَّمَا» (الطارق ٤) lightened, as Nafi''s, for al-Kisa'i and
  // Khalaf al-'Ashir; «سَلَٰسِلَ» (الإنسان ٤) without the alif, its lam sakin
  // at the stop, for Hamza and Khalaf al-'Ashir.
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    for (final row in [
      if (_kisai.contains(id) || _khalafAshir.contains(id))
        [86, 4, 3, 1, 'لَّمَا', 'f', 'بتخفيف الميم', ''],
      if (_hamza.contains(id) || _khalafAshir.contains(id))
        [76, 4, 3, 1, 'سَلَٰسِلَ', 'f', salasilaDescription, ''],
      // «لِيَسُوٓأَ» (الإسراء ٧), as Ibn 'Amir's and Shu'ba's, no other row
      // drawing it (the old «لِيَسُوٓءَ» copied from Shu'ba).
      if (_hamza.contains(id) || _khalafAshir.contains(id))
        [17, 7, 11, 1, liyasuaText, 'f', liyasuaDescription, ''],
      // «فَمَن يَطَّوَّعۡ خَيۡرٗا فَهُوَ» (البقرة ١٨٤), as «وَمَن يَطَّوَّعۡ» of ١٥٨,
      // for Hamza, al-Kisa'i and Khalaf al-'Ashir; Khalaf's nun merged into
      // its ya (the user, 2026-11-24).
      if (_hamza.contains(id) ||
          _kisai.contains(id) ||
          _khalafAshir.contains(id))
        [
          2,
          184,
          20,
          1,
          'يَطَّوَّعۡ',
          'f',
          'بالياء وتشديد الطاء مع إسكان العين',
          '',
        ],
      if (id == 'khalaf_hamzah')
        [
          2,
          184,
          19,
          2,
          'فَمَن يَّطَّوَّعۡ',
          'u',
          'بإدغام النون في الياء وترك الغنة',
          'idgham_bila_ghunna',
        ],
    ]) {
      if (row[0] == 17) {
        variants.removeWhere(
          (r) =>
              order(r as List) == order(row) &&
              r[5] == 'h' &&
              '${r[6]}'.isEmpty,
        );
      }
      final own = variants.cast<List>().where(
        (r) =>
            order(r) == order(row) &&
            r[5] == row[5] &&
            (row[5] == 'f' || r.length > 7 && r[7] == row[7]),
      );
      if (own.isNotEmpty) {
        for (final r in own) {
          r[6] = row[6];
        }
        continue;
      }
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, [
        ...row,
        {'source': ashabSource},
      ]);
    }
  }
  // «لَمُنجُوهُمۡ» (الحجر ٥٩): the lightened jim alone, the rest as Hafs's
  // (the user, 2026-11-24).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'f' && v[0] == 15 && v[1] == 59 && v[2] == 4) {
      v[6] = 'بتخفيف الجيم';
    }
  }
  // «فَمَا ٱسۡطَّٰعُواْ» (الكهف ٩٧): the doubled ta alone (the user,
  // 2026-11-24).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'f' && v[0] == 18 && v[1] == 97 && v[2] == 1) {
      v[6] = 'بتشديد الطاء';
    }
    // Khallad's «وَيَتَّقِهۡ» (النور ٥٢) of two faces: the ha quiet, then as
    // Khalaf's (the user, 2026-11-24).
    if (id == 'khallad' &&
        v[5] == 'f' &&
        v[0] == 24 &&
        v[1] == 52 &&
        v[2] == 6) {
      v[6] =
          'بوجهين: الأول بكسر القاف وإسكان الهاء، والثاني بكسر القاف والهاء '
          'وصلتها';
    }
    // «وَأَنَّا ٱخۡتَرۡنَٰكَ» (طه ١٣): the added alif a dagger one, in the
    // Madinah script (the user, 2026-11-24).
    if (v[5] == 'f' && v[0] == 20 && v[1] == 13 && v[2] == 0) {
      v[4] = 'وَأَنَّا ٱخۡتَرۡنَٰكَ';
    }
    // «وَوُلۡدًا» (مريم ٧٧) and «وَوُلۡدُهُۥ» (نوح ٢١): the second waw, not the
    // conjunction's (the user, 2026-11-24).
    if (v[5] == 'f' &&
        '${v[4]}'.startsWith('وَوُ') &&
        v[6] == 'بضم الواو وإسكان اللام') {
      v[6] = 'بضم الواو الثانية وإسكان اللام';
    }
  }
  // «قَالَ ٱئۡتُونِيٓ» (الكهف ٩٦): the alif of joining, then the quiet hamza on
  // its nabra (the user, 2026-11-24).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'f' && v[0] == 18 && v[1] == 96 && v[2] == 15) {
      v[4] = ituniText;
      v[6] = ituniDescription;
    }
  }
  // «أَئِنَّكُمۡ» (العنكبوت ٢٨): the added hamza of the question alone, its two
  // hamzas told in their usul (the user, 2026-11-23).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 29 &&
        v[1] == 28 &&
        v[2] == 4 &&
        v[5] == 'f' &&
        v[6] == 'بزيادة همزة استفهام مع تحقيق الهمزتين بلا إدخال') {
      v[6] = 'بزيادة همزة استفهام';
    }
  }
  // «ءَاتِيكَ» (النمل ٣٩، ٤٠): the alif after the hamza leaned, its sign under
  // the hamza (the user, 2026-11-23).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 27 &&
        (v[1] == 39 && v[2] == 5 || v[1] == 40 && v[2] == 7) &&
        v[5] == 'u' &&
        '${v[6]}'.contains('إمالة')) {
      v[4] = 'ءَ۪اتِيكَ';
    }
  }
  // «وَيَخۡلُدۡ فِيهِۦ مُهَانًا» (الفرقان ٦٩) without the silah: under هاء الكناية,
  // as Ya'qub's, not a farsh (the user, 2026-11-23).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 25 && v[1] == 69 && v[2] == 6 && v[5] == 'f') {
      v[5] = 'u';
      v[6] = 'دون صلة';
      if (v.length > 7) {
        v[7] = 'ha_silah';
      } else {
        v.add('ha_silah');
      }
    }
  }
  // «بَٰلِغٌ أَمۡرَهُۥ» (الطلاق ٣): the ha raised after the fatha, told by its
  // tanween and ra alone (the user, 2026-11-17); since Shu'ba's review
  // (2026-12-07), every reader's two rows as his: «بتنوين الغين بالضم» and
  // «بفتح الراء وضم الهاء» (the user, 2026-12-19).
  {
    final list = data['variants'] as List;
    final i = list.indexWhere(
      (v) => v[0] == 65 && v[1] == 3 && v[2] == 13 && v[5] == 'f',
    );
    if (i >= 0) {
      final meta = (list[i] as List).length > 8 ? list[i][8] : null;
      list.removeWhere(
        (v) =>
            v[0] == 65 &&
            v[1] == 3 &&
            (v[2] == 13 || v[2] == 14) &&
            v[5] == 'f',
      );
      list
        ..insert(i, <dynamic>[
          65, 3, 13, 1, 'بَٰلِغٌ', 'f', 'بتنوين الغين بالضم', '', ?meta, //
        ])
        ..insert(i + 1, <dynamic>[
          65,
          3,
          14,
          1,
          'أَمۡرَهُۥۚ',
          'f',
          'بفتح الراء وضم الهاء',
          '',
          ?meta,
        ]);
    }
  }
  // «أَفَتَمۡرُونَهُۥ» (النجم ١٢) told with its ta and mim (the user,
  // 2026-11-17).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 53 && v[1] == 12 && v[2] == 0 && v[5] == 'f') {
      v[6] = 'بفتح التاء وإسكان الميم وحذف الألف';
    }
  }
  // «وَوَٰعَدتُّكُمۡ» (طه ٨٠): the alif after the waw kept, the one before the
  // kaf gone with the nun (the user, 2026-11-22).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 20 && v[1] == 80 && v[2] == 6 && v[5] == 'f') {
      v[6] = 'بالتاء وحذف الألف الثانية قبل الكاف';
    }
  }
  // «قَوَارِيرٗا» (الإنسان ١٥) with its tanween for al-Kisa'i and Khalaf
  // al-'Ashir, and the second (١٦) for al-Kisa'i, as Shu'ba's (the user,
  // 2026-11-17).
  for (final (a, w, readers) in [
    (15, 7, {..._kisai, ..._khalafAshir}),
    (16, 0, _kisai),
  ]) {
    if (!readers.contains(id)) continue;
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      76,
      a,
      w,
      1,
      'قَوَارِيرٗا',
      'f',
      'بتنوين الراء بالفتح وصلًا، وإبدال التنوين ألفًا وقفًا',
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «كِذَٰبٗا» (النبأ ٣٥) light for al-Kisa'i: «وَلَا كِذَاباً بِتَخْفِيفِ الْكِسَائِيِّ»
  // (the user, 2026-11-17).
  if (_kisai.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      78,
      35,
      5,
      1,
      'كِذَٰبٗا',
      'f',
      'بتخفيف الذال',
      '',
      {'source': ashabSource, 'book': 'kharouf'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «سَلَٰسِلَ» (الإنسان ٤) of Khalaf al-'Ashir written and told as Ruways's
  // (the user, 2026-11-17).
  if (_khalafAshir.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      76,
      4,
      3,
      1,
      'سَلَٰسِلَ',
      'f',
      salasilaDescription,
      '',
      {'source': ashabSource, 'farshFrom': 'ruways'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «ٱلۡمُصَيۡطِرُونَ» (الطور ٣٧) with the sad alone for al-Kisa'i and Khalaf
  // al-'Ashir, as Shu'ba's (the user, 2026-11-17).
  if (_kisai.contains(id) || _khalafAshir.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      52,
      37,
      6,
      1,
      'ٱلۡمُصَيۡطِرُونَ',
      'f',
      'بالصاد وجهًا واحدًا',
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «ءَا۬عۡجَمِيّٞ» (فصلت ٤٤) with both hamzas whole, in «الهمزتان من كلمة» (the
  // user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (ashabRiwayat.contains(id) &&
        v[0] == 41 &&
        v[1] == 44 &&
        v[2] == 8 &&
        v[3] == 1 &&
        v[5] != 'u') {
      v[4] = 'ءَأَعۡجَمِيّٞ';
      v[5] = 'h';
      v[6] = 'بتحقيق الهمزتين';
      v[7] = 'tasheel_word';
      v[8] = {
        ...(v[8] as Map),
        'context': 'ءَا۬عۡجَمِيّٞ',
        'ways': ['تحقيق الهمزتين'],
      };
    }
  }
  // al-Duri's «ءَاذَانِنَا» (فصلت ٥): the sign under the dhal, not the nun of «نَا»
  // (the user, 2026-11-16).
  if (id == 'duri_kisai') {
    for (final v in (data['variants'] as List).cast<List>()) {
      if (v[0] == 41 && v[1] == 5 && v[2] == 8 && '${v[6]}' == 'بإمالة الألف') {
        v[4] = 'ءَاذَ$imalaSignانِنَا';
      }
    }
  }
  // «قَضَىٰ عَلَيۡهَا» (الزمر ٤٢) read «قُضِيَ»: told with its ya opened (the
  // user, 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 39 && v[1] == 42 && v[2] == 12 && v[5] == 'f') {
      v[6] = 'بضم القاف وكسر الضاد وفتح الياء';
    }
  }
  // Its silah in «هاء الكناية» too, for those who read it (the user,
  // 2026-11-16).
  if (_kisai.contains(id) || _khalafAshir.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      39,
      7,
      12,
      1,
      'يَرۡضَهُۥ',
      'u',
      'بصلة الهاء',
      'ha_kinaya',
      {'source': ashabSource},
    ];
    variants.removeWhere(
      (r) =>
          order(r as List) == order(row) && r.length > 7 && r[7] == 'ha_kinaya',
    );
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «أَتَّخَذۡنَٰهُمۡ» (ص ٦٣) with the alif of wasl: «وَوَصْلُ اتَّخَذْنَاهُمْ حَلاَ
  // شَرْعُهُ» (the user, 2026-11-16).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      38,
      63,
      0,
      1,
      'ٱتَّخَذۡنَٰهُمۡ',
      'f',
      'بهمزة وصل تُكسر ابتداءً',
      '',
      {'source': ashabSource},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «يَٰبُنَيَّ إِنِّيٓ أَرَىٰ» (الصافات ١٠٢) broken, as Shu'ba's and as the ones
  // before it (هود، لقمان) (the user, 2026-11-16).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      37,
      102,
      5,
      1,
      'يَٰبُنَيِّ',
      'f',
      'بكسر الياء',
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «بَلۡۜ رَانَ» (المطففين ١٤): Hafs's sakt alone; the lam bare and the ra
  // doubled, both words in ترك السكت for every other reader (the user,
  // 2026-11-17).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      83,
      14,
      1,
      2,
      'بَل رَّانَ',
      'u',
      'بالإدغام دون سكت',
      'no_sakt',
      {'source': ashabSource, 'context': 'بَلۡۜ رَانَ'},
    ];
    variants.removeWhere(
      (r) =>
          order(r as List) == order(row) && r.length > 7 && r[7] == 'no_sakt',
    );
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «مَنۡۜ رَاقٖ» (القيامة ٢٧): as «بَلۡۜ رَانَ», Hafs's sakt alone; the nun bare
  // and the ra doubled in ترك السكت (the user, 2026-11-24).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      75,
      27,
      1,
      2,
      'مَن رَّاقٖ',
      'u',
      'بالإدغام دون سكت',
      'no_sakt',
      {'source': ashabSource, 'context': 'مَنۡۜ رَاقٖ'},
    ];
    variants.removeWhere(
      (r) =>
          order(r as List) == order(row) && r.length > 7 && r[7] == 'no_sakt',
    );
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «مِن مَّرۡقَدِنَاۜۗ هَٰذَا» (يس ٥٢): Hafs's sakt alone; the two words joined
  // in ترك السكت, shaded together, for every other reader (the user,
  // 2026-11-16).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      36,
      52,
      5,
      2,
      'مَّرۡقَدِنَاۗ هَٰذَا',
      'u',
      'بالوصل دون سكت',
      'no_sakt',
      {'source': ashabSource, 'context': 'مَّرۡقَدِنَاۜۗ هَٰذَا'},
    ];
    variants.removeWhere(
      (r) =>
          order(r as List) == order(row) && r.length > 7 && r[7] == 'no_sakt',
    );
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // One ya of the idafa a word (وَمَالِي يس ٢٢، لِي ص ٦٩): the copy of Ruways's
  // row beside the book's made a farsh of it in the hamesh (the user,
  // 2026-11-16).
  {
    final seen = <String>{};
    (data['variants'] as List).removeWhere((r) {
      final v = r as List;
      if (v.length < 8 || v[7] != 'ya_idafa') return false;
      return !seen.add('${v[0]}:${v[1]}:${v[2]}');
    });
  }
  // «يسٓ» (يس ١) leaned as Shu'ba's: the sign under its ya (the user,
  // 2026-11-16).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 36 && v[1] == 1 && v[2] == 0 && v[5] == 'u') {
      if (v[6] != 'بإمالة الألف' && v[6] != 'بإمالة الياء') continue;
      v[4] = 'ي$imalaSignسٓ';
      v[6] = 'بإمالة الياء';
    }
  }
  // Hamza's and Khalaf al-'Ashir's «يَتَوَفَّىٰهُمُ» (النحل ٢٨، ٣٢): Hafs's word
  // with the ya for the ta, its dagger alif kept, leaned; and their and
  // al-Kisa'i's «يَأۡتِيَهُمُ» (النحل ٣٣) with the ya, its own opened (the user,
  // 2026-11-15).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] != 'f' || v[0] != 16) continue;
    final key = _key(v[0] as int, v[1] as int, v[2] as int);
    final hafs = index[key]?.t;
    if (hafs == null) continue;
    if ((v[1] == 28 || v[1] == 32) &&
        v[2] == 1 &&
        (_hamza.contains(id) || _khalafAshir.contains(id))) {
      v[4] = withImalaSign('ي${hafs.substring(1)}');
      v[6] = 'بالياء بدل التاء مع الإمالة';
    }
    if (v[1] == 33 && v[2] == 4) {
      v[4] = 'ي${hafs.substring(1)}';
      v[6] = 'بالياء';
    }
  }
  // al-Kisa'i's and Khalaf al-'Ashir's «تَحۡسِبَنَّ» (إبراهيم ٤٧), as Nafi''s: «وَيَحْسَبُ
  // كَسْرُ السِّينِ مُسْتَقبِلاً سَمَا / رِضَاهُ» (the user, 2026-11-14).
  if (_kisai.contains(id) || _khalafAshir.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final row = [
      14,
      47,
      1,
      1,
      'تَحۡسِبَنَّ',
      'f',
      'بكسر السين',
      '',
      {'source': ashabSource, 'farshFrom': 'qalun'},
    ];
    variants.removeWhere((r) => order(r as List) == order(row) && r[5] == 'f');
    final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
    variants.insert(at < 0 ? variants.length : at, row);
  }
  // «أَمۡ هَلۡ يَسۡتَوِي» الرعد ١٦ with the ya: no idgham of «هل»'s lam there
  // (the user, 2026-11-14).
  (data['variants'] as List).removeWhere(
    (r) =>
        r[0] == 13 &&
        r[1] == 16 &&
        r[2] == 24 &&
        (r as List).length > 7 &&
        r[7] == 'idgham_saghir',
  );
  // «مُوسَىٰ» leaned in every place (رؤوس آي طه the book left out): joined too,
  // or at the stop alone before a quiescent (the user, 2026-11-14).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final leaned = {
      for (final v in variants.cast<List>())
        if ('${v[6]}'.contains('إمالة')) _key(v[0], v[1], v[2]),
    };
    for (final word in words) {
      if (!RegExp(r'^[وفبل]?(ي)?موسى$').hasMatch(_bare(word.t))) continue;
      if (leaned.contains(_key(word.s, word.a, word.w))) continue;
      final next =
          index[_key(word.s, word.a, word.w + 1)]?.t ??
          index[_key(word.s, word.a + 1, 0)]?.t ??
          '';
      final stop = next.startsWith('ٱ');
      final row = [
        word.s,
        word.a,
        word.w,
        1,
        '',
        'u',
        stop ? 'بإمالة الألف وقفًا' : 'بإمالة الألف',
        '',
        {'source': ashabSource, 'book': 'kharouf', if (stop) 'stopOnly': true},
      ];
      final at = variants.cast<List>().indexWhere((r) => order(r) > order(row));
      variants.insert(at < 0 ? variants.length : at, row);
    }
  }
  // «تَتۡلُواْ» يونس ٣٠: Hafs's word, its ba a ta, its alif with the round
  // sukun kept (the user, 2026-11-14).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 10 && v[1] == 30 && v[2] == 1 && v[5] == 'f') {
      v[4] = (index[_key(10, 30, 1)]?.t ?? '').replaceFirst('بۡ', 'تۡ');
      v[6] = 'بالتاء بدل الباء';
    }
  }
  // «رَءَا» before a moving letter (فَلَمَّا رَءَا قَمِيصَهُۥ، رَءَاهُ مُسۡتَقِرًّا): its ra
  // and hamza leaned, «وَحَرْفَيْ رَأَى كُلاًّ أَمِلْ مُزْنَ صُحْبَةٍ», as Ibn
  // Dhakwan's, not its alif alone (the user, 2026-11-14).
  {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final told = {
      for (final v in variants.cast<List>())
        if ('${v[6]}'.contains('إمالة الراء')) _key(v[0], v[1], v[2]),
    };
    for (final list in sources.verified['ibn_dhakwan']!.values) {
      for (final v in list) {
        if (v[5] != 'u' || !'${v[6]}'.startsWith('بإمالة الراء والهمزة')) {
          continue;
        }
        if (v.length > 8 && (v[8] as Map)['stopOnly'] == true) continue;
        final key = _key(v[0], v[1], v[2]);
        if (told.contains(key)) continue;
        final row = [
          v[0],
          v[1],
          v[2],
          1,
          withImalaSign(index[key]?.t ?? '${v[4]}', '${v[4]}'),
          'u',
          'بإمالة الراء والهمزة',
          '',
          {'source': ashabSource, 'farshFrom': 'ibn_dhakwan'},
        ];
        variants.removeWhere(
          (r) =>
              order(r as List) == order(row) &&
              r[5] == 'u' &&
              '${r[4]}'.isEmpty &&
              '${r[6]}'.startsWith('بإمالة الألف'),
        );
        final at = variants.cast<List>().indexWhere(
          (r) => order(r) > order(row),
        );
        variants.insert(at < 0 ? variants.length : at, row);
        told.add(key);
      }
    }
  }
  // Hamza's and Khalaf al-'Ashir's «جَآءَ» leaned with its waw or fa too
  // (وَجَآءَ ٱلۡمُعَذِّرُونَ، فَجَآءُوهُم), as Ibn Dhakwan's; the copy above took the
  // bare word alone (the user, 2026-11-14).
  if (_hamza.contains(id) || _khalafAshir.contains(id)) {
    final variants = data['variants'] as List;
    int order(List r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
    final leaned = {
      for (final v in variants.cast<List>())
        if ('${v[6]}'.contains('إمالة') && !'${v[6]}'.contains('وقفًا'))
          _key(v[0], v[1], v[2]),
    };
    for (final list in sources.verified['ibn_dhakwan']!.values) {
      for (final v in list) {
        if (v[5] != 'u' || !'${v[6]}'.contains('إمالة')) continue;
        final key = _key(v[0], v[1], v[2]);
        final word = index[key];
        if (word == null ||
            !RegExp(r'^[وف]جاء').hasMatch(_bare(word.t)) ||
            leaned.contains(key)) {
          continue;
        }
        final row = [
          v[0],
          v[1],
          v[2],
          1,
          '',
          'u',
          'بإمالة الألف',
          '',
          {'source': ashabSource, 'farshFrom': 'ibn_dhakwan'},
        ];
        final at = variants.cast<List>().indexWhere(
          (r) => order(r) > order(row),
        );
        variants.insert(at < 0 ? variants.length : at, row);
        leaned.add(key);
      }
    }
  }
  // «يُضَٰهُونَ» التوبة ٣٠ told in the usul with the hamza dropped, as Abu
  // Ja'far's, its hamesh kept; no hamza to stop on (the user, 2026-11-14).
  {
    final variants = data['variants'] as List;
    bool here(List r) => r[0] == 9 && r[1] == 30 && r[2] == 13;
    // The row of a run before (its usul) stands for the farsh a step above
    // dropped beside it.
    final base = variants.cast<List>().where(
      (r) => here(r) && (r[5] == 'f' || r[7] == 'hamza_hadhf'),
    );
    if (base.firstOrNull case final v?) {
      final i = variants.indexOf(v);
      variants.removeWhere(
        (r) =>
            here(r as List) &&
            (r[5] == 'f' || r[5] == 'h' || r[7] == 'hisham_waqf'),
      );
      final at = i < 0 ? variants.length : i;
      variants.insert(at, [9, 30, 13, 1, v[4], 'f', v[6], '', v[8]]);
      variants.insert(at + 1, [
        9,
        30,
        13,
        1,
        v[4],
        'h',
        v[6],
        'hamza_hadhf',
        v[8],
      ]);
    }
  }
  // Drawn on the farsh as it ends, after its last corrections (بِيُوتٍۜ, not
  // the book's «بِيُوتًا» it is corrected from).
  _saktOnFarsh(data['variants'] as List);
  // Ya' al-idafa in its chapter alone (the user, 2026-12-01).
  moveYaIdafa(quran, data['variants'] as List);
  // «هُزُوٗا» a farsh alone (the user, 2026-12-02).
  huzuwanFarsh(quran, data['variants'] as List, id);
  kufuwanFarsh(data['variants'] as List, id);
  durriyyunFarsh(data['variants'] as List, id);
  arjihi(data['variants'] as List, id);
  tanaush(data['variants'] as List, id);
  istifhamWays(quran, data['variants'] as List);
  tahsibuhum(data['variants'] as List);
  _idghamOnFarsh(data['variants'] as List);
  _idghamIntoYaIdafa(data['variants'] as List);
  _raaaKawkab(id, data['variants'] as List);
  _taraaa(id, data['variants'] as List);
  _kilta(data['variants'] as List);
  _mutatarrifMadd(data['variants'] as List);
  falHaqq(data['variants'] as List);
  // «ءَاتَىٰنِيَ ٱلۡكِتَٰبَ» (مريم ٣٠) leaned by al-Kisa'i alone, not by Hamza nor
  // Khalaf al-'Ashir (the user, 2026-12-06).
  if (_hamza.contains(id) || _khalafAshir.contains(id)) {
    (data['variants'] as List).removeWhere(
      (r) =>
          r[0] == 19 &&
          r[1] == 30 &&
          r[2] == 4 &&
          r[5] == 'u' &&
          '${r[6]}'.contains('إمالة'),
    );
  }
  _raaaJoined(id, data['variants'] as List);
  _majraha(id, data['variants'] as List);
  // «ءَأَن كَانَ» (القلم ١٤): told as the reviewed farsh tells it.
  qalamAn(id, data['variants'] as List);
  qawariran(id, data['variants'] as List);
  // «رِسَالَٰتِهِۦ» worded as all who read it so (the user, 2026-11-29).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[4] == 'رِسَالَٰتِهِۦ' && v[5] == 'f') {
      v[6] = '(بالجمع) بإثبات ألف بعد السين وكسر التاء والهاء';
    }
    // «فِيٓ إِمِّ ٱلۡكِتَٰبِ» (الزخرف ٤)، «فِيٓ إِمِّهَا» (القصص ٥٩): Hamza's and
    // al-Kisa'i's kasra in joining only, Hafs's damma begun with (the user,
    // 2026-12-01).
    if (v[5] == 'f' &&
        v[6] == 'بكسر الهمزة' &&
        (_key(v[0], v[1], v[2]) == _key(43, 4, 2) ||
            _key(v[0], v[1], v[2]) == _key(28, 59, 8))) {
      final hafs = v[0] == 43 ? 'أُمِّ' : 'أُمِّهَا';
      v[6] =
          'بكسر الهمزة وصلًا فقط، وفي حالة الابتداء بها تقرأ كحفص «$hafs» '
          'بضم الهمزة';
    }
    // «فَلِإِمِّهِ» (النساء ١١): in joining and at the stop, its lam with the
    // kasra joined to it (the user, 2026-12-01).
    if (v[5] == 'f' &&
        v[6] == 'بكسر الهمزة' &&
        v[0] == 4 &&
        v[1] == 11 &&
        (v[2] == 40 || v[2] == 46)) {
      v[6] = 'بكسر الهمزة وصلًا ووقفًا لاتصال اللام المكسورة بالكلمة';
    }
  }
  _idghamChain(data['variants'] as List);
  _saktInSpan(data['variants'] as List);
  // The plural's mim told only where the reader's ha before it is not
  // Hafs's: «يَحۡسَبُهُمُ» (البقرة ٢٧٣) is Hafs's own, its mim no rule, the
  // farsh drawing the word (يَحۡسِبُهُمُ; the user, 2026-11-18).
  String marksOf(String s) =>
      s.replaceAll('ْ', 'ۡ').replaceAll(RegExp('[ۖ-ۛ]'), '');
  (data['variants'] as List).removeWhere((v) {
    if (v is! List || v[7] != 'mim_jam' || v[3] != 1) return false;
    final hafs = index[_key(v[0], v[1], v[2])]?.t;
    return hafs != null && _sameVowels(marksOf('${v[4]}'), marksOf(hafs));
  });
  // «وَكِتَٰبِهِۦ»: one description with every reader (the user, 2026-11-18).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] == 'f' && v[4] == 'وَكِتَٰبِهِۦ') v[6] = kitabihiDescription;
    // The alif drawn, the round sukun over it (الأحزاب ١٠، ٦٦، ٦٧).
    if (dropsAlif(v)) v[4] = roundSukun(index[_key(v[0], v[1], v[2])]!.t);
    if (dropsSalasilAlif(v)) v[4] = salasilText;
    // «بَل رَّ۪انَ» (المطففين ١٤): its ra leaned, drawn with the sign in both
    // rows, the idgham's and the imala's, so the ra takes the imala's green
    // (the user, 2026-11-25).
    if (v[0] == 83 && v[1] == 14 && v[2] == 1 && v[7] == 'no_sakt') {
      v[4] = 'بَل رَّ۪انَ';
    }
    if (v[0] == 83 &&
        v[1] == 14 &&
        v[2] == 2 &&
        v[5] == 'u' &&
        ''.contains('إمالة')) {
      v[4] = 'رَّ۪انَ';
    }
    // «ٱلرَّحۡمَٰنُ» (النبأ ٣٧): Hafs's rasm, its dagger alif, the nun's damma
    // alone (the user, 2026-11-25).
    if (v[0] == 78 && v[1] == 37 && v[2] == 5 && v[5] == 'f') {
      v[4] = 'ٱلرَّحۡمَٰنُۖ';
      v[6] = 'بضم النون';
      (v[8] as Map).remove('vocalizationSource');
    }
    // Hamza's «ٱلۡمُنشِـَٔاتُ» (الرحمن ٢٤): the shin's kasra alone; the two
    // faces are Shu'ba's (the user, 2026-11-25).
    if (v[0] == 55 &&
        v[1] == 24 &&
        v[2] == 2 &&
        v[5] == 'f' &&
        _hamza.contains(id)) {
      v[6] = 'بكسر الشين';
      (v[8] as Map).remove('wujuh');
    }
    // «تَشۡتَهِيهْ» (الزخرف ٧١): the ha under the round sukun (the user,
    // 2026-11-25).
    if (v[0] == 43 && v[1] == 71 && v[2] == 8 && v[5] == 'f') {
      v[4] = tashtahihText;
      (v[8] as Map).remove('vocalizationSource');
    }
    // Khallad's «فَٱلۡمُلۡقِيَٰٓت ذِّكۡرًا» (المرسلات ٥): two faces, the idgham with
    // the full madd the preferred of the Taysir and the Shatibiyya (the user,
    // 2026-11-25).
    // And «فَٱلۡمُغِيرَٰٓت صُّبۡحٗا» (العاديات ٣), the idgham the preferred.
    if (id == 'khallad' &&
        v[0] == 100 &&
        v[1] == 3 &&
        v[2] == 0 &&
        v[7] == 'idgham_kabir') {
      const both = 'بوجهين: بالإظهار، والإدغام مع المد المشبع وهو المقدّم';
      v[6] = both;
      // Told in the description alone, not again beside the word (the
      // user, 2026-12-15).
      (v[8] as Map).remove('bandNote');
    }
    if (id == 'khallad' &&
        v[0] == 77 &&
        v[1] == 5 &&
        v[2] == 0 &&
        v[7] == 'idgham_kabir') {
      const both =
          'بوجهين: بالإظهار، والإدغام مع المد المشبع وهو الراجح من طريق '
          'التيسير والشاطبية';
      v[6] = both;
      // Told in the description alone, not again beside the word (the
      // user, 2026-12-15).
      (v[8] as Map).remove('bandNote');
    }
    // «وَٱلصَّٰٓفَّٰٓت صَّفّٗا» (الصافات ١): both madds told beside the idgham
    // (the user, 2026-11-25).
    if (v[0] == 37 && v[1] == 1 && v[2] == 0 && v[7] == 'idgham_kabir') {
      (v[8] as Map)['bandNote'] = 'بالمد المشبع في المدين';
    }
    // «فَٱلزَّٰجِرَٰٓت زَّجۡرٗا، فَٱلتَّٰلِيَٰٓت ذِّكۡرًا» (الصافات ٢، ٣): their madd
    // told so too (the user,
    // 2026-11-25).
    // «وَٱلذَّٰرِيَٰٓت ذَّرۡوٗا» (الذاريات ١) too (the user, 2026-11-25).
    if ((v[0] == 37 && (v[1] == 2 || v[1] == 3) || v[0] == 51 && v[1] == 1) &&
        v[2] == 0 &&
        v[7] == 'idgham_kabir') {
      (v[8] as Map)['bandNote'] = 'بالمد المشبع';
    }
    // «فَنَعِمَّا، نَعِمَّا»: the nun's fatha alone, the ain's kasra Hafs's too.
    if (v[5] == 'f' &&
        RegExp(r'^ف?نعما$')
            .hasMatch('${v[4]}'.replaceAll(RegExp('[ً-ٰ]'), ''))) {
      v[6] = 'بفتح النون';
    }
    // «دَكَّآءَ» (الأعراف ١٤٣): one description for all who read it so (the
    // user, 2026-11-20).
    if (v[5] == 'f' && v[0] == 7 && v[1] == 143 && v[4] == 'دَكَّآءَ') {
      v[6] = 'بفتح الكاف دون التنوين مع زيادة الهمزة';
    }
  }
  // The question's second hamza where Hafs tells (الأعراف ٨١، ١١٣، العنكبوت
  // ٢٨): on its nabra for every reader, as Rawh's and Ruways's «أَئِنَّكُمۡ»
  // (the user, 2026-11-20).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[5] != 'u' &&
        const {
          '7:81:0',
          '7:113:4',
          '29:28:4',
        }.contains('${v[0]}:${v[1]}:${v[2]}')) {
      v[4] = '${v[4]}'.replaceFirst('أَءِ', 'أَئِ');
    }
  }
  // Khalaf's «دَكَّآءَ» without tanween: nothing to merge into the waw of
  // «وَخَرَّ».
  (data['variants'] as List).removeWhere(
    (v) =>
        v is List &&
        v[0] == 7 &&
        v[1] == 143 &&
        v[2] == 28 &&
        v[7] == 'idgham_bila_ghunna',
  );
  // After the nabra above: this one's hamza on the line (the user,
  // 2026-11-29).
  _innaLana(id, data['variants'] as List);
  // al-Duri al-Kisa'i's «ٱلنَّارِ» (السجدة ٢٠، الحشر ١٧) and «بِأَبۡصَٰرِهِمۡ»
  // (القلم ٥١): leaned as the rest of «وَفِي أَلِفَاتٍ قَبْلَ رَا طَرَفٍ أَتَتْ
  // بِكَسْرٍ أَمِلْ تُدْعَى حَمِيدًا» (321-322) (the user, 2026-12-15).
  if (id == 'duri_kisai') {
    final all = (data['variants'] as List).cast<List>();
    for (final (s, a, w) in const [(32, 20, 16), (59, 17, 4), (68, 51, 5)]) {
      if (all.any(
        (v) =>
            v[0] == s && v[1] == a && v[2] == w && '${v[6]}'.contains('إمالة'),
      )) {
        continue;
      }
      final i = all.indexWhere(
        (v) =>
            (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
            s * 1000000 + a * 1000 + w,
      );
      all.insert(i < 0 ? all.length : i, [
        s,
        a,
        w,
        1,
        '',
        'u',
        'بإمالة الألف',
        '',
        {'source': ashabSource, 'book': 'kharouf'},
      ]);
    }
  }
  // Hamza's «أَنظِرُونَا» (الحديد ١٣) with «ءَامَنُوٓاْ» before it: its madd
  // made long by the hamza al-qat' (the user, 2026-12-15).
  for (final v in (data['variants'] as List).cast<List>()) {
    if (v[0] == 57 && v[1] == 13 && v[2] == 6 && v[5] == 'f') {
      v[2] = 5;
      v[3] = 2;
      v[4] = 'ءَامَنُوٓاْ أَنظِرُونَا';
      v[6] =
          'بإبدال همزة الوصل همزة قطع وكسر الظاء، مع المد المشبع في '
          '«ءَامَنُوٓاْ» بسبب همزة القطع';
    }
  }
}

/// The farsh the user set (2026-11-12) where the book's rows fall short.
void _userFarsh(String id, List variants) {
  const kisai = {'abul_harith', 'duri_kisai'};
  const hamza = {'khalaf_hamzah', 'khallad'};
  const khalaf = {'ishaq', 'idris'};
  List? at(int s, int a, int w) => variants
      .cast<List>()
      .where((v) => v[0] == s && v[1] == a && v[2] == w && v[5] == 'f')
      .firstOrNull;
  void put(List row) {
    final old = at(row[0] as int, row[1] as int, row[2] as int);
    if (old != null) variants.remove(old);
    final i = variants.cast<List>().indexWhere(
      (v) =>
          (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
          (row[0] as int) * 1000000 + (row[1] as int) * 1000 + (row[2] as int),
    );
    variants.insert(i < 0 ? variants.length : i, row);
  }

  // «تَكُن فِتۡنَتَهُمۡ» (الأنعام ٢٣) one farsh of both words, as Hamza's
  // and al-Kisa'i's (the user, 2027-01-01).
  if (khalaf.contains(id)) {
    if (at(6, 23, 3) case final v?) {
      v[2] = 2;
      v[3] = 2;
      v[4] = 'تَكُن ${v[4]}';
      v[6] = 'الأولى بالتاء، والثانية بفتح التاء';
      if (v.length > 8) v[8] = {'source': ashabSource, 'farshFrom': 'shubah'};
    }
  }
  // «أَنَّ ٱلدِّينَ» (آل عمران ١٩): al-Kisa'i's fatha, «وَبَعْدُ وَأَنَّ الدِّينَ
  // بِالْفَتْحِ رُفِّلَا» (548).
  if (kisai.contains(id)) {
    put([
      3,
      19,
      0,
      1,
      'أَنَّ',
      'f',
      'بفتح الهمزة',
      '',
      {'source': 'shatibiyya_548'},
    ]);
  }
  // «وَٱلۡخَٰمِسَةُ» (النور ٩) one row with every reader who reads it alike,
  // Shu'bah's (the user, 2026-12-19).
  if (at(24, 9, 0) case final v? when v[3] == 1) {
    variants[variants.indexOf(v)] = [
      24,
      9,
      0,
      4,
      'وَٱلۡخَٰمِسَةُ أَنَّ غَضَبَ ٱللَّهِ',
      'f',
      'بضم التاء في «والخامسة»',
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ];
  }

  // «تُمَٰٓسُّوهُنَّ»: the madd over the dagger alif, the madd lazim.
  for (final v in variants.cast<List>()) {
    final letters = '${v[4]}'.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '');
    if (v[5] == 'f' && letters == 'تمسوهن' && '${v[4]}'.contains('ٰ')) {
      v[4] = 'تُمَٰٓسُّوهُنَّ';
      v[6] = 'بضم التاء وتشديد السين مع المد المشبع';
    }
  }
  // «تَسَوَّىٰ» النساء ٤٢: its ta opened and its waw leaned (the user,
  // 2026-11-14); the book's quotation, its small alif left out, told a ya
  // quiet and an alif gone.
  if (at(4, 42, 7) case final v?) v[6] = 'بفتح التاء وبإمالة الألف';
  // «رِسَالَٰتِهِۦ» (الأنعام ١٢٤) in the plural, its ha with the kasra, written
  // as Ruways's for every reader of it (the user, 2026-11-19).
  if (at(6, 124, 17) case final v?) v[4] = 'رِسَالَٰتِهِۦ';
  // «أَن يَأۡتِيَهُمُ ٱلۡمَلَٰٓئِكَةُ» (الأنعام ١٥٨) as in al-Nahl 33: «بالياء», its
  // second ya with the fatha (the user, 2026-11-19).
  if (at(6, 158, 4) case final v?) {
    v[4] = 'يَأۡتِيَهُمُ';
    v[6] = 'بالياء';
  }
  // Hamza's «ءَاتَىٰنِي ٱلۡكِتَٰبَ» (مريم ٣٠) in the rasm, its ya of the idafa
  // quiet and bare before the wasl alif, as «رَبِّي ٱلۡفَوَٰحِشَ» (the user,
  // 2026-11-20); the book's «آتانِي» had no description.
  if (at(19, 30, 4) case final v? when hamza.contains(id)) {
    v[4] = 'ءَاتَىٰنِي';
    v[6] = 'بإسكان الياء';
    (v[8] as Map).remove('vocalizationSource');
  }
  // «وَإِنَّ هَٰذَا صِرَٰطِي» (الأنعام ١٥٣): «بكسر الهمزة» alone, one row for
  // Khalaf and Khallad; the book's two faces are of the ishmam of «صِرَٰطِي»,
  // told in its usul (the user, 2026-11-19).
  if (at(6, 153, 0) case final v?) {
    v[8] = {...(v.length > 8 ? v[8] as Map : const {}), 'ownWays': true};
  }
  // Hamza's «تَوَفَّٰهُ، ٱسۡتَهۡوَٰهُ» (الأنعام ٦١، ٧١): the ta made a madd alif,
  // the dagger one, not in the word's body (the user, 2026-11-19).
  if (hamza.contains(id)) {
    for (final (s, a, w, text) in const [
      (6, 61, 12, 'تَوَفَّٰ۪هُ'),
      (6, 71, 18, 'ٱسۡتَهۡوَٰ۪هُ'),
    ]) {
      if (at(s, a, w) case final v?) {
        v[4] = text;
        v[6] = 'بإبدال التاء ألفًا مدية مع الإمالة';
      }
      // And leaned, the dot under the fa and the waw.
      final leaned = variants.cast<List>().any(
        (v) =>
            v[0] == s &&
            v[1] == a &&
            v[2] == w &&
            v[5] == 'u' &&
            '${v[6]}'.contains('إمالة'),
      );
      if (!leaned) {
        final i = variants.cast<List>().indexWhere(
          (v) =>
              (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
              s * 1000000 + a * 1000 + w,
        );
        variants.insert(i < 0 ? variants.length : i, [
          s,
          a,
          w,
          1,
          '',
          'u',
          'بإمالة الألف',
          '',
          {'source': ashabSource},
        ]);
      }
    }
  }
  // «فَتَثَبَّتُواْ» for «فَتَبَيَّنُواْ» (النساء ٩٤ مرتين، الحجرات ٦), Hamza's,
  // al-Kisa'i's and Khalaf al-'Ashir's; the book tells it in al-Hujurat
  // alone, and without its wording (the user, 2026-11-14). Hafs's word, its
  // madd and stop sign kept, its letters changed.
  if (kisai.contains(id) || hamza.contains(id) || khalaf.contains(id)) {
    for (final (s, a, w, text) in const [
      (4, 94, 8, 'فَتَثَبَّتُواْ'),
      (4, 94, 32, 'فَتَثَبَّتُوٓاْۚ'),
      (49, 6, 7, 'فَتَثَبَّتُوٓاْ'),
    ]) {
      put([
        s,
        a,
        w,
        1,
        text,
        'f',
        'بفاء ثم تاء ثم ثاء ثم باء مفتوحة مشددة ثم تاء مضمومة ثم واو',
        '',
        {'source': ashabSource},
      ]);
    }
  }
  // «نُؤۡتِيهِمۡ» النساء ١٥٢ with the nun for Hamza too, as al-Kisa'i's: the
  // ya is Hafs's alone, «وَيَا سَوْفَ نُؤْتِيهِمْ عَزِيزٌ»; the book's farsh left
  // him out (2026-11-14).
  if (hamza.contains(id)) {
    put([
      4,
      152,
      11,
      1,
      'نُؤۡتِيهِمۡ',
      'f',
      'بالنون',
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ]);
  }
  // «وَقَتۡلِهُمُ ٱلۡأَنۢبِيَآءَ» النساء ١٥٥: the book quotes the two words for
  // the ha's damma, told on «وَقَتۡلِهُمُ» in the usul; «ٱلۡأَنۢبِيَآءَ» read as
  // Hafs's, no farsh of its own («بالهمز والقصر» was the quotation's) (the
  // user, 2026-11-14).
  variants.removeWhere(
    (v) => v[0] == 4 && v[1] == 155 && v[2] == 7 && v[5] == 'f',
  );
  // Hamza's «إِلَيۡهُمۡ» النساء ٦ (twice): the book's «إليهُم معاً» quoted with
  // «عليهُم» as a farsh of its own, its text broken; the ha's damma is told
  // in the usul (the user, 2026-11-14).
  variants.removeWhere(
    (v) => v[0] == 4 && v[1] == 6 && v[5] == 'f' && '${v[4]}'.contains('،'),
  );
  // al-Kisa'i's «يُكۡذِبُونَكَۖ» الأنعام ٣٣ with its nun's fatha and the stop
  // sign, as Qalun's (the user, 2026-11-14).
  if (kisai.contains(id)) {
    if (at(6, 33, 8) case final v?) v[4] = 'يُكۡذِبُونَكَۖ';
  }
  // «إِلَٰهَيۡنِ» المائدة ١١٦ read as Hafs's: the book quotes it with «وَأُمِّيٓ»
  // for the ya of idafa; no farsh of its own, no colour (the user,
  // 2026-11-14).
  variants.removeWhere(
    (v) => v[0] == 5 && v[1] == 116 && v[2] == 11 && v[5] == 'f',
  );
  // al-Kisa'i's «هَل تَّسۡتَطِيعُ رَبَّكَ» المائدة ١١٢: «هل» with them, its lam
  // bare, merged into the ta, shaded and in the hamesh (the user,
  // 2026-11-14).
  if (kisai.contains(id)) {
    variants.removeWhere(
      (v) => v[0] == 5 && v[1] == 112 && v[2] == 7 && v[5] == 'f',
    );
    put([
      5,
      112,
      6,
      3,
      'هَل تَّسۡتَطِيعُ رَبَّكَ',
      'f',
      'بالتاء وإدغام لام «هل» فيها وفتح باء «ربك» وتشديدها',
      '',
      {'source': ashabSource},
    ]);
    // Its lam merged into the ta under الإدغام الصغير too (the user,
    // 2027-01-01).
    variants.removeWhere(
      (v) => v[0] == 5 && v[1] == 112 && v[2] == 6 && v[7] == 'idgham_saghir',
    );
    final farsh = variants.cast<List>().indexWhere(
      (v) => v[0] == 5 && v[1] == 112 && v[2] == 6 && v[5] == 'f',
    );
    variants.insert(farsh + 1, [
      5,
      112,
      6,
      2,
      'هَل تَّسۡتَطِيعُ',
      'u',
      'بإدغام اللام في التاء',
      'idgham_saghir',
      {'source': ashabSource},
    ]);
  }
  // al-Duri's «وَٱلۡكُفَّارِ» المائدة ٥٧: its ra with a kasra in the farsh,
  // one row with Abu 'Amr's and Ya'qub's «بكسر الراء», its imala in the usul
  // alone (the user, 2027-01-01).
  if (id == 'duri_kisai') {
    if (at(5, 57, 16) case final v?) {
      v[4] = 'وَٱلۡكُفَّارِ';
      v[6] = 'بكسر الراء';
    }
    final leaned = variants.cast<List>().any(
      (v) =>
          v[0] == 5 &&
          v[1] == 57 &&
          v[2] == 16 &&
          v[5] == 'u' &&
          '${v[6]}'.contains('مال'),
    );
    if (!leaned) {
      final i = variants.cast<List>().indexWhere(
        (v) => v[0] == 5 && v[1] == 57 && v[2] == 16,
      );
      variants.insert(i < 0 ? variants.length : i, [
        5,
        57,
        16,
        1,
        '',
        'u',
        'بإمالة الألف',
        '',
        {'source': ashabSource},
      ]);
    }
  }
  // «يُظۡلَمُونَ» النساء ٧٧: by the ya alone, as Ibn Kathir's and Abu
  // Ja'far's, not Rawh's «وترقيق اللام» (the user, 2026-11-14).
  if (at(4, 77, 46) case final v?) {
    v[6] = 'بالياء';
    (v[8] as Map)['farshFrom'] = 'bazzi';
  }
  // «لَمَسۡتُمُ» النساء ٤٣ for al-Kisa'i too, as Khalaf al-'Ashir's, in
  // letters and hamesh, as in المائدة ٦; the book names him not there (the
  // user, 2026-11-14).
  if (kisai.contains(id)) {
    put([
      4,
      43,
      32,
      1,
      'لَمَسۡتُمُ',
      'f',
      'بحذف الألف',
      '',
      {'source': ashabSource},
    ]);
  }
  // «وَيَبۡصُطُ» البقرة ٢٤٥ with the sad, the small sin above it gone, as the
  // verified readers who read it so (Qalun, Shu'ba).
  if (kisai.contains(id)) {
    put([
      2,
      245,
      13,
      1,
      'وَيَبۡصُطُ',
      'f',
      'بالصاد',
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ]);
    // «بَصۡطَةٗ» الأعراف ٦٩ so too (the user, 2026-11-14).
    put([
      7,
      69,
      21,
      1,
      'بَصۡطَةٗۖ',
      'f',
      'بالصاد',
      '',
      {'source': ashabSource, 'farshFrom': 'shubah'},
    ]);
  }
  // al-Kisa'i's «طَيۡفٞ» الأعراف ٢٠١ as Ibn Kathir's, verified (the user,
  // 2026-11-14).
  if (at(7, 201, 5) case final v? when kisai.contains(id)) {
    v[4] = 'طَيۡفٞ';
    v[6] = 'بالياء وحذف الهمزة';
  }
  // «وَلَٰكِنِ ٱللَّهُ» (الأنفال ١٧ مرتين) and its like, the nun light: Hafs's
  // dagger alif after the lam kept, nothing gone (the user, 2026-11-14).
  if (kisai.contains(id) || hamza.contains(id) || khalaf.contains(id)) {
    for (final (s, a, w, text, said) in const [
      (2, 102, 10, 'وَلَٰكِنِ ٱلشَّيَٰطِينُ', 'وضم نون «الشياطين»'),
      (8, 17, 2, 'وَلَٰكِنِ ٱللَّهُ', 'وضم الهاء'),
      (8, 17, 9, 'وَلَٰكِنِ ٱللَّهُ', 'وضم الهاء'),
      (10, 44, 6, 'وَلَٰكِنِ ٱلنَّاسُ', 'وضم السين'),
    ]) {
      if (at(s, a, w) case final v?) {
        v[4] = text;
        v[6] = 'بتخفيف النون وكسرها $said';
      }
    }
  }
  // al-Kisa'i's «ضُعۡفٗا» الأنفال ٦٦, nothing gone (the user, 2026-11-14);
  // in al-Rum (٥٤) his damma too, as the verified readers': Hamza's, Shu'ba's
  // and Hafs's fath alone, «وَفِي الرُّومِ صِفْ عَنْ خُلْفِ فُصِّلَا».
  if (kisai.contains(id)) {
    if (at(8, 66, 7) case final v?) {
      v[4] = 'ضُعۡفٗاۚ';
      v[6] = 'بضم الضاد وإسكان العين وتنوين الفاء بالفتح';
    }
    for (final (w, text) in const [
      (4, 'ضُعۡفٖ'),
      (9, 'ضُعۡفٖ'),
      (16, 'ضُعۡفٗا'),
    ]) {
      put([
        30,
        54,
        w,
        1,
        text,
        'f',
        'بضم الضاد',
        '',
        {'source': ashabSource, 'farshFrom': 'qalun'},
      ]);
    }
  }
  // «مَعِيَ عَدُوًّا» التوبة ٨٣: no farsh, «عَدُوًّا» as Hafs's; «مَعِي» a ya of
  // idafa read quiet, its ya bare (the user, 2026-11-14).
  variants.removeWhere(
    (r) => r[0] == 9 && r[1] == 83 && r[2] == 15 && r[5] == 'f',
  );
  if (!variants.cast<List>().any(
    (r) => r[0] == 9 && r[1] == 83 && r[2] == 15 && r[7] == 'ya_idafa',
  )) {
    final i = variants.cast<List>().indexWhere(
      (r) =>
          r[0] as int > 9 ||
          r[0] == 9 && (r[1] as int) > 83 ||
          r[0] == 9 && r[1] == 83 && (r[2] as int) > 15,
    );
    variants.insert(i < 0 ? variants.length : i, [
      9,
      83,
      15,
      1,
      'مَعِي',
      'u',
      'بإسكان ياء الإضافة',
      'ya_idafa',
      {'source': ashabSource},
    ]);
  }
  // Khalaf al-'Ashir's «حَـِۧيَ» الأنفال ٤٢ written as the verified readers'
  // (Nafi''s, al-Bazzi's, Shu'ba's, Ya'qub's): the small ya above the line
  // between the ha and the ya (the user, 2026-11-14).
  if (at(8, 42, 28) case final v? when khalaf.contains(id)) {
    v[4] = 'حَـِۧيَ';
  }
  // «أَنِّي لَكُمۡ نَذِيرٞ» هود ٢٥ for al-Ashab, as the verified readers': Nafi',
  // Ibn 'Amir and 'Asim alone break it (the user, 2026-11-14).
  put([
    11,
    25,
    5,
    1,
    'أَنِّي',
    'f',
    'بفتح الهمزة',
    '',
    {'source': ashabSource, 'farshFrom': 'bazzi'},
  ]);
  // «نُنَجِّ ٱلۡمُؤۡمِنِينَ» يونس ١٠٣, Hamza's and Khalaf al-'Ashir's, as the
  // verified readers': Hafs and al-Kisa'i alone light (the user, 2026-11-14).
  if (hamza.contains(id) || khalaf.contains(id)) {
    put([
      10,
      103,
      8,
      1,
      'نُنَجِّ',
      'f',
      'بفتح النون وتشديد الجيم',
      '',
      {'source': ashabSource, 'farshFrom': 'qalun'},
    ]);
  }
  // «يَتَسَنَّه۠» البقرة ٢٥٩: the ha gone joined and kept at the stop, the
  // oval of «أنا» on it for its sukun, as Ya'qub's.
  if (kisai.contains(id) || hamza.contains(id) || khalaf.contains(id)) {
    put([
      2,
      259,
      41,
      1,
      'يَتَسَنَّه۠ۖ',
      'f',
      'بحذف الهاء وصلًا وإثباتها وقفًا',
      '',
      {'source': ashabSource, 'farshFrom': 'ruways'},
    ]);
  }
  // Khallad's «وَيَبۡصُۜطُ» by khulf, drawn as Hafs's with the sin over the
  // sad; one row with Ibn Dhakwan's, the sin first (the user, 2026-12-16).
  if (id == 'khallad') {
    put([
      2,
      245,
      13,
      1,
      'وَيَبۡصُۜطُ',
      'f',
      'بخلف (بوجهين الأول بالسين والثاني بالصاد)',
      '',
      {'source': ashabSource},
    ]);
  }
  // Khallad's «بَصۣۡطَةٗ» (الأعراف ٦٩) with his khulf, the sin and the sad, in
  // the hamesh; the sad his first, the small sin under it, shaded as his farsh
  // (the user, 2026-11-30; it was Hafs's drawing, 2026-11-20).
  if (id == 'khallad') {
    put([
      7,
      69,
      21,
      1,
      'بَصۣۡطَةٗۖ',
      'f',
      'بخلف عنه، بالوجهين: السين والصاد',
      '',
      {
        'source': ashabSource,
        'ways': ['السين', 'الصاد'],
      },
    ]);
  }
  // «ٱقۡتَدِه۠» الأنعام ٩٠: as «يَتَسَنَّه۠», the ha gone joined and kept at
  // the stop, the hamza of the imperative a hamzat al-wasl.
  if (at(6, 90, 5) case final v?) {
    v[4] = 'ٱقۡتَدِه۠ۗ';
    v[6] = 'بحذف الهاء وصلًا وإثباتها وقفًا';
    (v[8] as Map)['farshFrom'] = 'ruways';
  }
  // «وَقُتِلُواْ وَقَٰتَلُواْ» آل عمران ١٩٥: the two words in the other order
  // («هُنَا قَاتَلُوا أَخِّرْ شِفَاءً»), each told at its own word: the
  // first's row the book's, the second, Hafs's «وَقُتِلُواْ», read
  // «وَقَٰتَلُواْ» with the dagger alif (the user, 2026-11-12).
  if (at(3, 195, 24) case final v?) {
    put([
      3,
      195,
      25,
      1,
      'وَقَٰتَلُواْ',
      'f',
      'بفتح القاف وإثبات الألف وفتح التاء',
      '',
      {...(v[8] as Map), 'source': ashabSource},
    ]);
  }
  // «فَنَادَىٰهُ» آل عمران ٣٩: Hafs's ta's tooth without its dots, the
  // dagger alif on it (as «هَدَىٰهُمُ»), not a full alif.
  if (at(3, 39, 0) case final v?) v[4] = 'فَنَادَىٰهُ';
  // «تَغۡشَىٰ» آل عمران ١٥٤: Hafs's word, its ya a ta; the dagger alif kept
  // over the ya, the ta the only difference.
  if (at(3, 154, 8) case final v?) {
    v[4] = 'تَغۡشَىٰ';
    v[6] = 'بالتاء';
  }
  // «وَٱلَّيۡسَعَ» (الأنعام ٨٦، ص ٤٨), Hamza's, al-Kisa'i's and Khalaf
  // al-'Ashir's: its lam doubled, its ya quiet (the user, 2026-11-14).
  for (final (s, a, w) in const [(6, 86, 1), (38, 48, 2)]) {
    if (at(s, a, w) case final v?) {
      v[4] = 'وَٱلَّيۡسَعَ';
      v[6] = 'بتشديد اللام وإسكان الياء';
    }
  }
  // «قَالَ ٱعۡلَمۡ»: the hamza of the imperative, a hamzat al-wasl.
  if (at(2, 259, 60) case final v?) {
    v[4] = 'ٱعۡلَمۡ';
    v[6] = 'بإبدال همزة القطع همزة وصل وإسكان الميم';
  }
}

void main() {
  final quran =
      jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
  String read(String id) =>
      File('assets/data/qiraat/$id.json').readAsStringSync();
  final sources = AshabSources.load(read);
  final book =
      jsonDecode(File('assets/data/kharouf.json').readAsStringSync()) as Map;
  for (final id in ashabRiwayat) {
    final f = File('assets/data/qiraat/$id.json');
    final data = jsonDecode(f.readAsStringSync()) as Map;
    final counts = buildAshabUsul(
      quran,
      data,
      id,
      sources,
      raw: ashabRaw(id),
      book: book,
    );
    stdout.writeln('$id: $counts');
    // The naql at a stop: the letter moved onto then made still (the user,
    // 2026-11-28), not «مع السكون المحض».
    f.writeAsStringSync(jsonEncode(data).replaceAll(naqlSukun, naqlStill));
  }
}

const naqlSukun = 'نقل حركتها إلى الساكن قبلها مع السكون المحض';
const naqlStill =
    'نقل حركتها إلى الساكن قبلها ثم تسكين ما نقلت إليه بسبب الوقف';

/// A sakt drawn on Hafs's word where the riwaya reads other letters
/// (سَنُؤۡتِيهِمۡۜ for Hamza's «سَيُؤۡتِيهِمۡ»، هُزُوًۜا for «هُزۡؤًا»): drawn on
/// the farsh's word instead, its sign where it stood, so the word shows as
/// read (2026-11-14).
void _saktOnFarsh(List variants) {
  // Its letters, its shadda and small alif kept: «ٱلۡأَوۡلَيَٰنِ» is not
  // «ٱلۡأَوَّلِينَ» (the user, 2026-11-14).
  String letters(String s) =>
      s.replaceAll(RegExp('[ً-ِْ-ٟۖ-ۭـ]'), '').replaceAll('ٱ', 'ا');
  // A sakt on the article's lam, at the word's head.
  final article = RegExp(r'^((?:[وفبكل][َُِ]?)?[ٱا]لۡ)');
  final farsh = <String, String>{
    for (final v in variants.cast<List>())
      if (v[5] == 'f' && v[3] == 1)
        if ('${v[4]}' case final t
            when t.isNotEmpty && !t.contains(RegExp('[ ،]')))
          _key(v[0], v[1], v[2]): t,
  };
  for (final v in variants.cast<List>()) {
    final text = '${v[4]}';
    if (v[5] != 'u' || v[3] != 1 || !text.contains('ۜ')) continue;
    final own = farsh[_key(v[0], v[1], v[2])];
    if (own == null) continue;
    // Or its vowels another, the sakt at the word's end (بِرُبۡوَةٍۜ for
    // Hafs's «بِرَبۡوَةٍ»; the user, 2026-11-18).
    String vowelled(String s) => s
        .replaceAll('ْ', 'ۡ')
        .replaceAll(RegExp('[ۖ-ۭـ]'), '')
        .replaceAll('ٱ', 'ا');
    final atEnd = RegExp(r'ۜ[اى]?[ۖ-ۛ]*$').hasMatch(text);
    // On the article, its word's own vowels too (وَٱلۡۜأَرۡضِ for Hafs's
    // «وَٱلۡأَرۡضَ»، إبراهيم ١٩; the user, 2026-12-01).
    final onArticle = RegExp(r'^(?:[وفبكل][َُِ]?)?[ٱا]لۡۜ').hasMatch(text);
    if (letters(own) == letters(text) &&
        (!(atEnd || onArticle) || vowelled(own) == vowelled(text))) {
      continue;
    }
    if (RegExp(r'^(?:[وفبكل][َُِ]?)?[ٱا]لۡۜ').hasMatch(text) &&
        article.hasMatch(own)) {
      v[4] = own.replaceFirstMapped(article, (m) => '${m[1]}ۜ');
      continue;
    }
    // What follows the sign in Hafs's word (the tanween's alif, a stop
    // sign): the sign before the same in the farsh's word.
    final after = text.substring(text.lastIndexOf('ۜ') + 1);
    // At the word's end: before the tanween's alif and the stop sign of the
    // farsh's own word (وَحُزۡنًۜا).
    if (atEnd) {
      v[4] = own.replaceFirstMapped(
        RegExp(r'([اى]?[ۖ-ۛ]*)$'),
        (m) => 'ۜ${m[1]}',
      );
      continue;
    }
    v[4] = after.isNotEmpty && own.endsWith(after)
        ? '${own.substring(0, own.length - after.length)}ۜ$after'
        : RegExp(r'[ۖ-ۛ]$').hasMatch(own)
        ? '${own.substring(0, own.length - 1)}ۜ${own.substring(own.length - 1)}'
        : '$ownۜ';
  }
}

/// The same letters with the same marks, in whatever order the marks come.
bool _sameVowels(String a, String b) {
  String key(String s) => [
    for (final m in RegExp('([^ً-ٰٟۖ-ۭ])([ً-ٰٟۖ-ۭ]*)').allMatches(s))
      m[1]! + (m[2]!.split('')..sort()).join(),
  ].join('|');
  return key(a) == key(b);
}

/// Khalaf's idgham without ghunna into a word merged in turn into the next
/// (وَمَن يُّرِد ثَّوَابَ، آل عمران ١٤٥): that word's last letter bare, as
/// Khallad's (the user, 2026-11-18).
/// A word of a two-word row (أُنزِلَت سُّورَةٌۜ أَنۡ، فِتۡنَتَهُمۡۜ إِلَّآ، ٱلرُّوحُ
/// ٱلۡۜأَمِينُ) keeps the sakt its own row tells: the page draws the span,
/// which hid the sign (التوبة ٨٦; the user, 2026-11-23). The sakt row takes
/// the span's word when the farsh reads it otherwise (فِتۡنَتَهُمۡۜ).
void _saktInSpan(List variants) {
  final rows = variants.cast<List>();
  final sakt = <String, List>{
    for (final v in rows)
      if (v[7] == 'sakt' && v[3] == 1 && '${v[4]}'.contains('ۜ'))
        _key(v[0], v[1], v[2]): v,
  };
  String bare(String s) => s.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '');
  for (final v in rows) {
    final text = '${v[4]}';
    if ((v[3] as int) < 2 || text.isEmpty) continue;
    final words = text.split(' ');
    if (words.length != v[3]) continue;
    var changed = false;
    for (var i = 0; i < words.length; i++) {
      final s = sakt[_key(v[0], v[1], (v[2] as int) + i)];
      final w = words[i];
      if (s == null || w.contains('ۜ')) continue;
      final own = '${s[4]}';
      if (bare(own) != bare(w)) continue;
      final article = RegExp(r'^((?:[وفبكل][َُِ]?)?[ٱا]لۡ)');
      final signed = RegExp(r'^(?:[وفبكل][َُِ]?)?[ٱا]لۡۜ').hasMatch(own)
          ? w.replaceFirstMapped(article, (m) => '${m[1]}ۜ')
          : w.replaceFirstMapped(RegExp(r'([اى]?[ۖ-ۛ]*)$'), (m) => 'ۜ${m[1]}');
      if (!signed.contains('ۜ')) continue;
      words[i] = signed;
      changed = true;
      // The farsh's vowels on the sakt's own row, not Hafs's; an idgham's
      // shadda stays with the span.
      if (v[7] != 'idgham_saghir' &&
          v[7] != 'idgham_kabir' &&
          v[7] != 'idgham_bila_ghunna') {
        s[4] = signed;
      }
    }
    if (changed) v[4] = words.join(' ');
  }
}

void _idghamChain(List variants) {
  final sukun = RegExp(r'[ْۡ](?=[ۖ-ۛ]*$)');
  final merged = <String>{
    for (final v in variants.cast<List>())
      if ('${v[7]}'.startsWith('idgham') &&
          v[7] != 'idgham_bila_ghunna' &&
          '${v[4]}'.contains(' ') &&
          !sukun.hasMatch('${v[4]}'.split(' ').first))
        _key(v[0], v[1], v[2]),
  };
  for (final v in variants.cast<List>()) {
    if (v[7] != 'idgham_bila_ghunna' || v[3] != 2) continue;
    if (!merged.contains(_key(v[0], v[1], (v[2] as int) + 1))) continue;
    final parts = '${v[4]}'.split(' ');
    if (parts.length != 2) continue;
    v[4] = '${parts[0]} ${parts[1].replaceFirst(sukun, '')}';
  }
}

/// The farsh by its words: a row of one word, and each word of a row of
/// several told word for word (وَزَرۡعٖ وَنَخِيلٖ صِنۡوَانٖ وَغَيۡرِ, الرعد ٤).
Map<String, String> _farshWords(List variants) => {
  for (final v in variants.cast<List>())
    if (v[5] == 'f' && '${v[4]}'.isNotEmpty)
      if ('${v[4]}'.split(' ') case final words when words.length == v[3])
        for (final (i, w) in words.indexed)
          _key(v[0], v[1], (v[2] as int) + i): w,
};

/// Khalaf's idgham without ghunna whose first word is his farsh, its letters
/// another than the row took (هُزۡؤٗا وَّٱذۡكُرُواْ, the hamza on the waw as the
/// farsh's and Khalaf al-'Ashir's, not «هُزۡءًا»; the user, 2026-11-18): the
/// farsh's word.
void _idghamOnFarsh(List variants) {
  String plain(String s) => s.replaceAll(RegExp('[ً-ٰۖ-ۭـ]'), '');
  final farsh = _farshWords(variants);
  // Its vowels too (وَزَرۡعٖ for Hafs's «وَزَرۡعٞ», الرعد ٤; the user,
  // 2026-11-24), without the signs of stop and sakt.
  String marked(String s) =>
      s.replaceAll(RegExp('[ۖ-ۜ]'), '').replaceFirst(RegExp(r'ۡ$'), '');
  for (final v in variants.cast<List>()) {
    if (v[7] != 'idgham_bila_ghunna' || v[3] != 2) continue;
    final parts = '${v[4]}'.split(' ');
    if (parts.length != 2) continue;
    final own = farsh[_key(v[0], v[1], v[2])];
    if (own == null ||
        plain(own) == plain(parts[0]) &&
            _sameVowels(marked(own), marked(parts[0]))) {
      continue;
    }
    // Hafs's stop sign on it kept (وَإِسۡتَبۡرَقٍۖ).
    final stop = RegExp(r'[ۖ-ۛ]+$').firstMatch(parts[0])?[0] ?? '';
    var first = own.replaceFirst(RegExp(r'ۡ$'), '');
    if (stop.isNotEmpty && !first.endsWith(stop)) first = '$first$stop';
    v[4] = '$first ${parts[1]}';
  }
}

/// Khalaf's idgham without ghunna into a word whose ya of the idafa he reads
/// otherwise than Hafs (بِبَاسِطٖ يَّدِيٓ إِلَيۡكَ، المائدة ٢٨): the second word
/// as his own row writes it, as Khallad's (the user, 2026-11-19).
void _idghamIntoYaIdafa(List variants) {
  final ya = <String, String>{
    ..._farshWords(variants),
    for (final v in variants.cast<List>())
      if ((v[7] == 'ya_idafa' || v[5] == 'f') &&
          v[3] == 1 &&
          '${v[4]}'.isNotEmpty)
        _key(v[0], v[1], v[2]): '${v[4]}',
  };
  final cluster = RegExp('^.[ً-ٰ]*');
  for (final v in variants.cast<List>()) {
    if (v[7] != 'idgham_bila_ghunna' || v[3] != 2) continue;
    final parts = '${v[4]}'.split(' ');
    if (parts.length != 2) continue;
    final own = ya[_key(v[0], v[1], (v[2] as int) + 1)];
    if (own == null) continue;
    final first = cluster.firstMatch(parts[1])![0]!;
    var rest = own.substring(cluster.firstMatch(own)![0]!.length);
    // Its sakt kept (بِقِنطَارٖ يُّؤَدِّهۡۜ).
    if (parts[1].endsWith('ۜ') && !rest.endsWith('ۜ')) rest = '$restۜ';
    // And Hafs's stop sign (خُضۡرٍ وَّإِسۡتَبۡرَقٍۖ).
    final stop = RegExp(r'[ۖ-ۛ]+$').firstMatch(parts[1])?[0] ?? '';
    if (stop.isNotEmpty && !rest.endsWith(stop)) rest = '$rest$stop';
    v[4] = '${parts[0]} $first$rest';
  }
}

/// «مَجۡر۪ىٰهَا» (هود ٤١), leaned as Hafs leans it: «وَمَا بَعْدَ رَاءٍ شَاعَ
/// حُكْمًا وَحَفْصُهُمْ يُوَالِي بِمَجْرَاهَا» (311), told with the imala (the
/// user, 2026-11-23).
void _majraha(String id, List variants) {
  if (!_hamza.contains(id) &&
      !_kisai.contains(id) &&
      !_khalafAshir.contains(id)) {
    return;
  }
  final rows = variants.cast<List>();
  bool here(List r) => r[0] == 11 && r[1] == 41 && r[2] == 5;
  if (rows.any((r) => here(r) && '${r[6]}'.contains('إمالة'))) return;
  final at = rows.indexWhere(
    (r) =>
        (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int) >
        11041005,
  );
  variants.insert(at < 0 ? rows.length : at, [
    11,
    41,
    5,
    1,
    'مَجۡر۪ىٰهَا',
    'u',
    'بإمالة الألف',
    '',
    {'source': ashabSource},
  ]);
}

/// «رَءَا» before a sakin (النحل ٨٥، ٨٦، الكهف ٥٣، الأحزاب ٢٢) for Hamza and
/// Khalaf al-'Ashir: its two rows coloured alone, told once under the imala,
/// «بإمالة الراء والهمزة وقفًا، والراء فقط وصلًا», alike in two places «(معًا)»
/// (the user, 2026-11-24).
void _raaaJoined(String id, List variants) {
  if (!_hamza.contains(id) && !_khalafAshir.contains(id)) return;
  const stop = 'بإمالة الراء والهمزة وقفًا', wasl = 'بإمالة الراء فقط وصلًا';
  const joined = 'بإمالة الراء والهمزة وقفًا، والراء فقط وصلًا';
  final rows = variants.cast<List>();
  bool flagged(List r) =>
      r.length > 8 &&
      const [
        'noBand',
        'bandOnly',
        'hamesh',
      ].any((k) => (r[8] as Map)[k] == true);
  final by = <String, List<List>>{};
  for (final r in rows) {
    if (r[5] == 'u' && (r[6] == stop || r[6] == wasl)) {
      (by[_key(r[0], r[1], r[2])] ??= []).add(r);
    }
  }
  for (final pair in by.values) {
    if (pair.length != 2 || pair.any(flagged)) continue;
    if (!pair.any((r) => r[6] == stop) || !pair.any((r) => r[6] == wasl)) {
      continue;
    }
    for (final r in pair) {
      while (r.length < 8) {
        r.add('');
      }
      if (r.length < 9) r.add(<String, Object?>{});
      r[8] = {...(r[8] as Map), 'noBand': true};
    }
    final own = pair.firstWhere((r) => r[6] == wasl);
    variants.insert(rows.indexOf(pair.last) + 1, [
      own[0],
      own[1],
      own[2],
      1,
      own[4],
      'u',
      joined,
      '',
      {'source': ashabSource, 'bandOnly': true, 'bandNote': joined},
    ]);
  }
}

/// «تَرَٰٓءَا ٱلۡجَمۡعَانِ» (الشعراء ٦١) for Hamza and Khalaf al-'Ashir: told once
/// under the imala, «بإمالة الراء والهمزة وقفًا، والراء فقط وصلًا», its two rows
/// (the stop's and the joining's) coloured alone (the user, 2026-11-23).
/// «كِلۡتَا» (الكهف ٣٣) at the stop by two faces: its alif leaned (or
/// lessened) as the feminine's, or opened as the dual's, the preferred (the
/// user, 2026-12-06).
void _kilta(List variants) {
  for (final r in variants.cast<List>()) {
    if (r[0] != 18 || r[1] != 33 || r[2] != 0 || r[5] != 'u') continue;
    final lean = '${r[6]}'.contains('تقليل') ? 'التقليل' : 'الإمالة';
    final ways = kiltaWays(lean);
    r[6] = 'وقفًا بوجهين: ${ways.join('، أو ')}';
    r[8] = {...(r[8] as Map), 'ways': ways};
  }
}

/// A hamza eased «بين بين» after an alif at the stop (سَوَآءٗ، تَرَٰٓءَا، خَآئِبِينَ،
/// طَآئِفَتَانِ، ٱلۡمَلَٰٓئِكَةِ): its easing «مع المد المشبع», wherever the hamza
/// stands (the user, 2026-12-28, every kind 2026-12-29).
void _mutatarrifMadd(List variants) {
  const bare = 'تسهيلها بين بين مع المد';
  final re = RegExp('$bare(?! المشبع)');
  for (final r in variants.cast<List>()) {
    if (r.length < 9 || r[7] != 'hisham_waqf') continue;
    final m = r[8] as Map;
    final ways = m['ways'];
    if (ways is! List || !ways.any((w) => re.hasMatch('$w'))) continue;
    r[6] = '${r[6]}'.replaceAll(re, '$bare المشبع');
    r[8] = {
      ...m,
      'ways': [for (final w in ways) '$w'.replaceAll(re, '$bare المشبع')],
    };
  }
}

void _taraaa(String id, List variants) {
  if (!_hamza.contains(id) && !_khalafAshir.contains(id)) return;
  final rows = variants.cast<List>();
  bool here(List r) =>
      r[0] == 26 &&
      r[1] == 61 &&
      r[2] == 1 &&
      r[5] == 'u' &&
      '${r[6]}'.contains('إمالة');
  final leaned = rows.where(here).toList();
  if (leaned.isEmpty) return;
  for (final r in leaned) {
    while (r.length < 8) {
      r.add('');
    }
    if (r.length < 9) r.add(<String, Object?>{});
    r[8] = {...(r[8] as Map), 'noBand': true};
  }
  const joined = 'بإمالة الراء والهمزة وقفًا، والراء فقط وصلًا';
  final at = rows.indexOf(leaned.last);
  variants.insert(at + 1, [
    26,
    61,
    1,
    1,
    'تَرَٰ۪ٓءَا',
    'u',
    joined,
    '',
    {'source': ashabSource, 'bandOnly': true, 'bandNote': joined},
  ]);
}

/// «رَءَا كَوۡكَبٗا، رَءَا ٱلۡقَمَرَ، رَءَا ٱلشَّمۡسَ» (الأنعام ٧٦-٧٨), told in the
/// hamesh (the user, 2026-11-19): before the kaf, the two words, the ra and
/// the hamza leaned in joining and at the stop; before the quiet letter,
/// the ra alone in joining (Hamza, Khalaf al-'Ashir), the two at the stop
/// (al-Kisa'i at the stop alone), its hamza coloured without the sign.
void _raaaKawkab(String id, List variants) {
  final rows = variants.cast<List>();
  int order(List r) =>
      (r[0] as int) * 1000000 + (r[1] as int) * 1000 + (r[2] as int);
  bool at(List r, int a, int w) => r[0] == 6 && r[1] == a && r[2] == w;
  bool leaned(List r) => r[5] == 'u' && '${r[6]}'.contains('إمالة');
  bool flagged(List r) =>
      r.length > 8 &&
      ((r[8] as Map)['hamesh'] == true || (r[8] as Map)['bandOnly'] == true);
  void insert(List row) {
    final i = rows.lastIndexWhere((r) => order(r) <= order(row));
    variants.insert(i + 1, row);
  }

  // The rows coloured, told below the page by a row of the two words.
  void colourOnly(List r) {
    while (r.length < 8) {
      r.add('');
    }
    if (r.length < 9) r.add(<String, Object?>{});
    r[8] = {...(r[8] as Map), 'noBand': true};
  }

  const both = 'بإمالة الهمزة والراء وقفًا ووصلًا';
  // As the user words it (2026-11-21), told beside the words in the band.
  const joined = 'بإمالة الهمزة والراء وقفًا، وإمالة الراء فقط وصلًا';
  const stopped = 'بإمالة الراء والهمزة وقفًا وبالفتح وصلًا';
  rows.removeWhere((r) => at(r, 76, 4) && leaned(r));
  final kawkab = [
    6,
    76,
    4,
    1,
    'رَ۪ءَ۪ا',
    'u',
    both,
    '',
    {'source': ashabSource},
  ];
  colourOnly(kawkab);
  insert(kawkab);
  insert([
    6,
    76,
    4,
    1,
    'رَ۪ءَ۪ا كَوۡكَبٗاۖ',
    'u',
    both,
    '',
    {'source': ashabSource, 'bandOnly': true, 'bandNote': both},
  ]);
  for (final (a, next) in const [(77, 'ٱلۡقَمَرَ'), (78, 'ٱلشَّمۡسَ')]) {
    rows.removeWhere((r) => at(r, a, 1) && leaned(r) && flagged(r));
    for (final r in rows.where((r) => at(r, a, 1) && leaned(r))) {
      final stop = r.length > 8 && (r[8] as Map)['stopOnly'] == true;
      if (!stop) r[6] = 'بإمالة الراء فقط وصلًا';
      colourOnly(r);
    }
    insert(
      _kisai.contains(id)
          ? [
              6,
              a,
              1,
              1,
              'رَءَا $next',
              'u',
              stopped,
              '',
              {
                'source': ashabSource,
                'bandOnly': true,
                'stopOnly': true,
                'bandNote': stopped,
              },
            ]
          : [
              6,
              a,
              1,
              1,
              'رَ۪ءَا $next',
              'u',
              joined,
              '',
              {'source': ashabSource, 'bandOnly': true, 'bandNote': joined},
            ],
    );
  }
}

/// The stop on a final hamza of Hamza's own word, where his reading ends
/// otherwise than Hafs's and no row of Hisham's tells it (نهج حمزة; the user,
/// 2026-11-18).
({List<String> ways, String kind})? _ownFinal(String own) {
  final t = own.replaceAll(RegExp('[ۖ-ۭ]'), '');
  // دَكَّآءَ: after an alif, with its fatha: the alif of three lengths.
  if (RegExp(r'[اٰ]ٓ?ءَ$').hasMatch(t)) {
    return (
      ways: const [
        'إبدالها ألفًا مع القصر',
        'إبدالها ألفًا مع التوسط',
        'إبدالها ألفًا مع الإشباع',
      ],
      kind: 'الهمز المتطرف بعد ألف',
    );
  }
  // جَزَآءً: after an alif with the nasb's tanween, middle at the stop.
  if (RegExp(r'[اٰ]ٓ?ء[ًٗ]ا?$').hasMatch(t)) {
    return (
      ways: const ['تسهيلها بين بين مع المد', 'تسهيلها بين بين مع القصر'],
      kind: 'الهمز المتوسط بعد ألف',
    );
  }
  // لِيَسُوٓءَ: after the waw of the root, merged or moved onto.
  if (RegExp(r'سُوٓ?ءَ$').hasMatch(t)) {
    return (
      ways: const [
        'إبدالها من جنس ما قبلها وإدغامه فيه مع السكون المحض، وهو المقدّم',
        'نقل حركتها إلى الساكن قبلها مع السكون المحض',
      ],
      kind: 'الهمز بعد واو أو ياء ساكنتين',
    );
  }
  // دُرِّيٓءٞ: after an added ya, with its damma: merged, with the sukun, the
  // rawm or the ishmam.
  if (RegExp(r'يٓ?ء[ٌُٞ]$').hasMatch(t)) {
    return (
      ways: const [
        'إبدالها من جنس ما قبلها وإدغامه فيه مع السكون المحض',
        'الإبدال والإدغام مع الروم',
        'الإبدال والإدغام مع الإشمام',
      ],
      kind: 'الهمز بعد واو أو ياء ساكنتين',
    );
  }
  return null;
}

/// «إِنَّ لَنَا لَأَجۡرًا» (الأعراف ١١٣) read with the question by Abu 'Amr,
/// Ibn 'Amir, Shu'ba, Hamza, al-Kisa'i, Ya'qub and Khalaf: its hamza added in
/// the farsh, its two hamzas by each reader's own rule under the usul; the
/// second written on the line, its tasheel dot in its place (the user,
/// 2026-11-29).
const innaLanaReaders = {
  'duri_abuamr': (
    'أَٰءِ۬نَّ',
    'بتسهيل الهمزة الثانية مع الإدخال',
    ['تسهيل الهمزة الثانية مع الإدخال'],
  ),
  'susi': (
    'أَٰءِ۬نَّ',
    'بتسهيل الهمزة الثانية مع الإدخال',
    ['تسهيل الهمزة الثانية مع الإدخال'],
  ),
  'hisham': (
    'أَٰءِنَّ',
    'بوجهين: تحقيق الهمزة الثانية مع الإدخال؛ أو تحقيقها دون إدخال',
    ['تحقيق الهمزة الثانية مع الإدخال', 'تحقيق الهمزة الثانية دون إدخال'],
  ),
  'ruways': (
    'أَءِ۬نَّ',
    'بتسهيل الهمزة الثانية بلا إدخال',
    ['تسهيل الهمزة الثانية بين بين بلا إدخال'],
  ),
  'ibn_dhakwan': ('أَءِنَّ', 'بتحقيق الهمزتين', ['تحقيق الهمزتين']),
  'shubah': ('أَءِنَّ', 'بتحقيق الهمزتين', ['تحقيق الهمزتين']),
  'khalaf_hamzah': ('أَءِنَّ', 'بتحقيق الهمزتين', ['تحقيق الهمزتين']),
  'khallad': ('أَءِنَّ', 'بتحقيق الهمزتين', ['تحقيق الهمزتين']),
  'abul_harith': ('أَءِنَّ', 'بتحقيق الهمزتين', ['تحقيق الهمزتين']),
  'duri_kisai': ('أَءِنَّ', 'بتحقيق الهمزتين', ['تحقيق الهمزتين']),
  'ishaq': ('أَءِنَّ', 'بتحقيق الهمزتين', ['تحقيق الهمزتين']),
  'idris': ('أَءِنَّ', 'بتحقيق الهمزتين', ['تحقيق الهمزتين']),
  'rawh': ('أَءِنَّ', 'بتحقيق الهمزتين', ['تحقيق الهمزتين']),
};

/// The rows of «إِنَّ لَنَا» for [id], in place of any it has.
List<List> innaLanaRows(String id) {
  final r = innaLanaReaders[id];
  if (r == null) return const [];
  final (raw, how, ways) = r;
  // The shadda before the fatha, as the data keeps them.
  final text = raw.replaceAll('َّ', 'َّ');
  final farsh = how == 'بتحقيق الهمزتين'
      ? 'بإضافة همزة'
      : 'بإضافة همزة مع مراعاة الأصول بالأسفل في الهمزتين في كلمة';
  return [
    [7, 113, 4, 1, text, 'f', farsh, ''],
    [
      7,
      113,
      4,
      1,
      text,
      'u',
      how,
      'tasheel_word',
      {'context': 'أَئِنَّ', 'ways': ways},
    ],
  ];
}

void _innaLana(String id, List variants) {
  final rows = innaLanaRows(id);
  if (rows.isEmpty) return;
  variants.removeWhere(
    (v) =>
        v is List &&
        v[0] == 7 &&
        v[1] == 113 &&
        v[2] == 4 &&
        (v.length < 8 || v[7] != 'hisham_waqf'),
  );
  final i = variants.indexWhere(
    (v) =>
        v is List &&
        (v[0] as int) * 1000000 + (v[1] as int) * 1000 + (v[2] as int) >
            7113004,
  );
  variants.insertAll(i < 0 ? variants.length : i, rows);
}
