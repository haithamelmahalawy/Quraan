import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/page_link.dart';

import '../data/arabic.dart';
import '../data/audio_numbering.dart';
import '../data/lin_hamz.dart';
import '../data/manhaj.dart';
import '../data/mutashabihat_repository.dart';
import '../data/quran_repository.dart';
import '../data/variant_repository.dart';
import '../data/usul_guide.dart';
import '../data/waqf_hamza.dart';
import '../data/usul_text.dart';
import '../data/mim_silah.dart';
import '../data/reading_comparison.dart';
import '../models/qiraat_catalog.dart';
import '../models/quran.dart';
import '../state/reader_settings.dart';
import 'mushaf_decor.dart';
import '../services/qcf_fonts.dart';
import 'kharouf_section.dart' show readersAr;
import 'mushaf_lines.dart';
import 'mushaf_zoom.dart';
import 'hamza_replacement_mark.dart';
import 'letter_above_mark.dart';
import 'hafs_font_marks.dart';
import 'quran_word_text.dart';
import 'partition_marker.dart';
import 'reference_sheet.dart';
import 'reading_colors.dart';
import 'theme.dart';
import 'usul_guide_sheet.dart';
import 'usul_labels.dart';
import 'lamp.dart';
import 'word_swap.dart';

typedef WordTap = void Function(Ayah ayah, int word);

/// A note of the hamesh tapped: its word, and the readers of the line
/// tapped, their evidence alone (the user, 2026-12-04); all of the note's
/// where [only] is null.
typedef NoteTap = void Function(Ayah ayah, int word, [Set<String>? only]);

/// A chapter's title in the band: «مد البدل» with its three faces (the user,
/// 2026-11-29).
/// Warsh's words of a hamza after a sound sakin joined to it, by their
/// letters, with the name told in the note under مد البدل (the user,
/// 2026-12-01).
const _sakinHamzaWords = {
  'قرءان': 'القرآن',
  'ظمءان': 'الظمآن',
  'مذءوم': 'مذؤوما',
  'مسءول': 'مسؤولا',
  'جزء': 'جزءا',
  'دفء': 'دفء',
};

/// The name of [word] among [_sakinHamzaWords]; null where it is none.
String? sakinHamzaWord(String word) {
  final letters = word
      .replaceAll('ٔ', 'ء')
      .replaceAll(RegExp('[^ء-ي]'), '')
      .replaceAll('ـ', '');
  for (final MapEntry(:key, :value) in _sakinHamzaWords.entries) {
    if (letters.contains(key)) return value;
  }
  return null;
}

const _israilBadalNote =
    'ملحوظة: كلمة إسرائيل مستثناة من مد البدل وصلًا لورش، والعلة: استثقال '
    'مدين في كلمة أعجمية، وكثرة دورانها في القرآن، وكثرة حروفها؛ أما وقفًا '
    'ففيها مد عارض للسكون، وله أوجه (القصر والتوسط والإشباع)';

/// Warsh's «يُؤَاخِذُكُمُ»: its badal short, one face, a note under مد البدل with
/// its bayt (المائدة ٨٩; the user, 2027-01-01).
String _yuakhidhNote(String name) =>
    'ملحوظة: كلمة $name بقصر مد البدل لورش قولًا واحدًا، والدليل: '
    '«إِذَا سَكَنَتْ فَاءً مِنَ الْفِعْلِ هَمْزَةٌ فَوَرْشٌ يُرِيهَا حَرْفَ مَدٍّ '
    'مُبَدِّلَا» (ش ٢١٤)';

/// Warsh's «إِبۡرَٰهِيمَ»، «إِسۡرَٰٓءِيلَ»، «عِمۡرَٰنَ»: one note under ترقيق الراء
/// (the user, 2026-12-28).
const _ajamiRaNote = 'تفخم الراء في الأسماء الأعجمية (إبراهيم وإسرائيل وعمران)';

/// Warsh's ra repeated (ضِرَارٗا، مِّدۡرَارٗا، إِسۡرَارٗا، ٱلۡفِرَارُ، فِرَارٗا): thick, the
/// word not shaded, a note under ترقيق الراء (the user, 2026-12-28).
const _takrirRaNote = 'تفخم الراء إذا تكررت';

/// Hafs's «عِمۡرَٰنَ».
/// Each word of the usul a row of its own, its evidence beside it (the
/// print of al-Kisa'i, the user, 2026-12-20).
bool usulRowPerWord = false;

/// With [usulRowPerWord]: the words of an asl whose rows' bayts are the same
/// told in one row, «و» between them (the user, 2026-12-23); the bayts of
/// a row's readings, by [evidenceSignature].
String? Function(List<Variant> readings)? usulEvidenceKey;

/// The manhaj below the first pages; off where it is printed on a sheet of
/// its own at the head of each volume (the user, 2026-12-21).
bool manhajBelowPages = true;

bool isImran(String word) => _lettersOf(word) == 'عمرن';

bool isIbrahim(String word) => _lettersOf(word).contains(RegExp('[اإ]برهيم'));

/// A word of a repeated ra Warsh reads thick: ضِرَارٗا، مِّدۡرَارٗا، إِسۡرَارٗا،
/// ٱلۡفِرَارُ، فِرَارٗا.
bool isTakrirRa(String word) =>
    RegExp(r'^[وفل]?(ضرار|مدرار|[اإ]سرار|(ا?ل)?فرار)ا?$')
        .hasMatch(_lettersOf(word));

/// Warsh's «إِرَمَ» (الفجر ٧): its ra thick, a note under ترقيق الراء (the
/// user, 2026-12-28).
const _iramNote = 'تفخم راؤه لورش';

bool isIram(String word) => RegExp(r'^[اإ]رم$').hasMatch(_lettersOf(word));

/// A word a note of ترقيق الراء tells of.
bool _raNoteWord(String word) =>
    isIsrail(word) ||
    isImran(word) ||
    isIbrahim(word) ||
    isTakrirRa(word) ||
    isIram(word) ||
    isIstilaRa(word);

/// Warsh's ra before a letter of isti'la (ٱلصِّرَٰطَ، إِعۡرَاضًا، إِعۡرَاضُهُمۡ، فِرۡقَةٖ،
/// فِرَاقُ): thick, the word not shaded, a note under ترقيق الراء (the user,
/// 2026-12-28).
const _istilaRaNote = 'تفخم الراء إذا أتى بعدها حرف استعلاء';

bool isIstilaRa(String word) =>
    RegExp(r'صرط|^[وف]?[اإ]عراض|^فرقة$|^و?(ا?ل)?فراق$')
        .hasMatch(_lettersOf(word));

/// Hafs's «إِسۡرَٰٓءِيلَ», with a letter before it or not.
bool isIsrail(String word) =>
    word.replaceAll(RegExp('[^ء-ي]'), '').contains(RegExp('سر.?ءيل'));

/// A word's letters alone, its marks and its alif maqsura's dots aside.
String _lettersOf(String word) =>
    word.replaceAll(RegExp('[^ء-ي]'), '').replaceAll('ى', 'ي');

/// The chapter's name as shown (the user, 2026-12-30).
String _chapterTitle(String label) => switch (label) {
  'مد البدل' => 'مد البدل (تثليث البدل "القصر - التوسط - الإشباع")',
  'الإدغام' => 'الإدغام الصغير',
  'الإدغام بلا غنة' => 'ترك الغنة (لخلف)',
  'الإخفاء' => 'الإخفاء مع الغنة (لأبي جعفر)',
  _ => label,
};

/// The usul in the band in this order, each after those before it; one not
/// named beside its kin, the rest before الوقف على الهمز (the user,
/// 2026-12-30).
const _chapterOrder = [
  ayahCountLabel,
  'صلة ميم الجمع',
  'ميم الجمع',
  'تاءات البزي',
  'هاء الكناية',
  'ترقيق الراء',
  'تغليظ اللام',
  'مد البدل',
  'مد اللين المهموز',
  'مد أنا',
  'المد المنفصل',
  'الإمالة',
  'إمالة هاء التأنيث',
  'التقليل',
  'الإدغام',
  'الإدغام الكبير',
  'الهمز المفرد',
  'الهمزتان من كلمة',
  'الهمزتان من كلمتين',
  'النقل',
  'تحقيق الهمز',
  'الإدغام بلا غنة',
  'الإخفاء',
  'السكت قبل الهمز',
  'ترك السكت',
  'ياءات الإضافة',
  'ياءات الزوائد',
  'الوقف على مرسوم الخط',
  'هاء السكت',
  'الإشمام',
];

int _chapterRank(String label) {
  final chapter = usulGuideLabel(label);
  if (chapter == 'الوقف على الهمز') return _chapterOrder.length + 1;
  final at = _chapterOrder.indexOf(chapter);
  return at < 0 ? _chapterOrder.length : at;
}

const _ashabSilah = {'qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz'};

/// The riwayat whose eased hamza is drawn on Hafs's word, the tasheel dot in
/// its hamza's place (شُهَدَآءَ إِ۬ذۡ): Ashab al-Silah, and Abu 'Amr alike (the
/// user, 2026-11-26).
const _easedOnHafs = {..._ashabSilah, 'duri_abuamr', 'susi'};

/// Al-Susi's note on a ra leaned before a quiet letter, in joining by khulf
/// (tool/abuamr_usul.dart).
const _susiWaslKhulf = 'وقفًا، والوصل بخلف عنه';

/// A quiet ya of the idafa before a hamza, told with its madd (مَّعِيٓ أَوۡ،
/// the user, 2026-11-17).
const _yaWithMadd = 'بإسكان ياء الإضافة مع المد المنفصل';

/// The added ya's wasl-only reading, told beside its word.
const _yaZaidaWasl = 'بإثبات الياء الزائدة وصلاً وحذفها وقفًا';

/// Ashab al-Silah's eased hamza in the place Hafs writes it, marked ۬ for
/// the tasheel dot to take: after a ra, its seat the dagger alif in their
/// source (أَرَٰ۬يْتَ → أَرَءَ۬يْتَ); a waw with the sifr (أَٰوْ۟نَبِّئُكُمُۥ →
/// أَٰؤُ۬نَبِّئُكُمُۥ); the last hamza, the sifr on its alif (هَٰؤُلَآ۟ →
/// هَٰؤُلَآءِ۬); the first, before an alif, its sifr dropped with the alif
/// taken for a naql (جَآءَ ا۟لَ → ءَ۬الَ).
String _easedAsHafs(String text, String hafs, bool hamza) {
  // Before a pause mark too (ٱلسَّمَآءِۚ).
  final last = RegExp(r'ء[َُِ](?=[ۖ-ۜ]*$)').firstMatch(hafs)?[0];
  if (hamza && hafs.startsWith('ءَا') && RegExp('^ا[^ً-ٰ]').hasMatch(text)) {
    text = 'ءَ۬$text';
  }
  return text
      .replaceAll('رَٰ۬', 'رَءَ۬')
      .replaceAll('وْ۟', 'ؤُ۬')
      .replaceFirstMapped(
        RegExp(r'([اآ]ٓ?)۟([ۖ-ۜ]*)$'),
        (m) => last == null ? m[0]! : '${m[1]}$last۬${m[2]}',
      );
}

/// A row easing the hamza that begins its word (شُهَدَآءَ إِذۡ).
bool _easesFirstHamza(Variant v) =>
    v.kind == VariantKind.hamza &&
    v.rule != 'tasheel_pair_first' &&
    // Its ibdal first, in the circle (يَشَآءُ إِلَىٰ for Abu Ja'far).
    v.hamzaReplacement == null &&
    RegExp('تسهيل|تخفيف الهمزة').hasMatch(v.description);

/// Where Ashab al-Silah's [drawn] word eases a hamza, and the hamza of
/// [hafs] there for its vowel: the dot their source writes on its seat
/// (ءَٰا۬نذَرْتَهُمُۥ، أَرَءَ۬يْتَ), which the font draws as a big round blot;
/// or, when [initial], the word's first hamza eased after the one before
/// (شُهَدَآءَ إِذۡ), which the Madinah script took for a wasl alif (ٱذۡ) or a
/// bare one (ا۟مَّةٗ), or which is written as Hafs. The tasheel dot of Warsh
/// takes its place (أَءِذَا).
(int, String)? _easedHamzaDot(
  String drawn,
  String hafs, {
  required bool initial,
}) {
  final letters = lettersOf(drawn);
  final own = lettersOf(hafs);
  final hamza = RegExp('^[ءأإآؤئ]');
  for (var i = 0; i < letters.length; i++) {
    // The dot on a first alif is a wasl's.
    if (!letters[i].contains('۬') ||
        !RegExp(i == 0 ? '^[ءؤئ]' : '^[اءؤئ]').hasMatch(letters[i])) {
      continue;
    }
    final h = own.elementAtOrNull(i);
    // Its own vowel where it differs from Hafs's (أَٰاَ۬يْن for أَئِن).
    final vowel = RegExp('[َُِ]').firstMatch(letters[i])?[0];
    return (
      i,
      RegExp('^[ءؤئ]').hasMatch(letters[i])
          ? letters[i]
          : h != null &&
                hamza.hasMatch(h) &&
                (vowel == null || h.contains(vowel))
          ? h
          : 'أ${vowel ?? 'َ'}',
    );
  }
  final first = letters.firstOrNull ?? '';
  return initial &&
          RegExp('^[أإ]').hasMatch(own.firstOrNull ?? '') &&
          (first.startsWith('ٱ') ||
              // Its source's dot under the alif after a kasra (أَوۡلِيَآءَ
              // ا۪نِ), not a wasl's (the user, 2026-12-01).
              RegExp(r'^ا[َُِ]?[۪۬]?$').hasMatch(first) ||
              first.startsWith(own.first[0]))
      ? (0, own.first)
      : null;
}

/// One mushaf page: Hafs text with the selected riwayat's differences
/// applied according to [ReaderSettings.mode], and mutashabihat underlined.
/// How a page is printed into the PDF (the user, 2026-12-18): as shown, the
/// usul below; the page smaller, two thirds of its width, its usul and farsh
/// large in the third beside it and what does not fit below; or as shown with
/// the evidence of the Shatibiyya and the Durrah of each asl and each farsh.
enum PrintStyle {
  /// As read, not offered for print now: all printed on the page small
  /// (the user, 2026-12-19).
  full('الصفحة كاملة والأصول بالأسفل'),
  small('بدون أدلة الشاطبية والدرة'),
  farsh('أدلة الفرش من الشاطبية والدرة'),
  evidence('أدلة الفرش والأصول من الشاطبية والدرة');

  const PrintStyle(this.labelAr);
  final String labelAr;
}

class MushafPage extends StatefulWidget {
  const MushafPage({
    super.key,
    required this.page,
    required this.quran,
    required this.variants,
    required this.mutashabihat,
    required this.settings,
    required this.onWordTap,
    this.showHamesh = true,
    this.captureKey,
    this.printStyle = PrintStyle.full,
    this.printScale,
    this.printUsulBoost = 1,
    this.printColumns,
    this.onZoomChanged,
    this.onEdgeTurn,
    this.onDoubleTap,
    this.tapTaken,
    this.onAyahEndTap,
    this.onHameshTap,
    this.onShowRiwaya,
    this.onPageNumberTap,
    this.qcf = false,
    this.onAyahTap,
    this.onAyahWordTap,
    this.onHeaderMiddle,
    this.onJuzName,
    this.ayahShade,
    this.shadeWord,
  });

  /// Where the juz's name in the header is, on the screen: the lamp of
  /// «تنبيه الاختلافات» stands beside it, clear of the frame's band.
  final ValueChanged<Rect>? onJuzName;

  /// A shade behind an ayah's words (the Jam''s ayah read, and those done).
  final Color? Function(Ayah ayah)? ayahShade;

  /// The words of a shaded ayah shaded, when only some are (the opening's
  /// «يَٰيَحۡيَىٰ خُذِ ٱلۡكِتَٰبَ بِقُوَّةٖۖ»); all of them when null.
  final bool Function(Ayah ayah, int word)? shadeWord;

  /// Where the middle of the page's header is, across the page: the arrow of
  /// the riwayat stands there, between the surah and the juz.
  final ValueChanged<double>? onHeaderMiddle;

  /// The pages built, in order: turning one page should build only the
  /// page newly come near, whatever the riwayat chosen.
  @visibleForTesting
  static final built = <int>[];

  final int page;
  final QuranRepository quran;
  final VariantRepository variants;
  final MutashabihatRepository mutashabihat;
  final ReaderSettings settings;
  final WordTap onWordTap;

  /// False in full-screen reading: the page alone, words still coloured.
  final bool showHamesh;

  /// Around the whole page, its hamesh and its usul below, the scroll aside:
  /// a picture of it all for the PDF (the user, 2026-12-02).
  final GlobalKey? captureKey;

  /// Printed so into the PDF: [PrintStyle.full] as read.
  final PrintStyle printStyle;

  /// Printed small: the notes' size, smaller the more they are, so the page
  /// fits one A4 sheet (the user, 2026-12-18).
  final double? printScale;

  /// Printed small: the usul and their bayts this many times larger, the
  /// last sheet's room filled (the user, 2026-12-27).
  final double printUsulBoost;

  /// Printed small: the notes below the page in this many columns, one
  /// where they fit the sheets so, two only where one runs past them (the
  /// user, 2026-12-19: «لا تجعل صفين الا اذا كانت الصفوف كثيره»).
  final int? printColumns;

  /// Told when the page is zoomed in (so turning pages pauses) or back.
  final ValueChanged<bool>? onZoomChanged;

  /// Zoomed in, dragged on past the page's side: turn the page that way.
  final ValueChanged<int>? onEdgeTurn;

  /// Two quick taps on the page (full screen on or off).
  final VoidCallback? onDoubleTap;

  /// Asked before a note of the hamesh or the usul opens: true when the
  /// touch was the reader's own (its bars put away), nothing opened.
  final bool Function()? tapTaken;

  /// An ayah's end, its circle, touched.
  final ValueChanged<Ayah>? onAyahEndTap;

  /// A note of the hamesh or the usul touched: in its place, nothing of its
  /// own opened (the user, 2026-12-09).
  final VoidCallback? onHameshTap;

  /// A riwaya's square on the frame touched: the page shown in it (null:
  /// Hafs). Without it, no squares.
  final ValueChanged<String?>? onShowRiwaya;

  /// Tapping the page number (opens the page picker).
  final VoidCallback? onPageNumberTap;

  /// Draw with the QCF V2 font of this page (it is loaded).
  final bool qcf;

  /// A word held: opens its ayah (tafsir, recitation).
  final ValueChanged<Ayah>? onAyahTap;
  final WordTap? onAyahWordTap;

  @override
  State<MushafPage> createState() => _MushafPageState();
}

/// One hamesh entry: a Hafs word (or words), coloured as on the page, and
/// how the selected riwayat read it.
class HameshEntry {
  HameshEntry(this.ayah, this.word, this.hafs, this.color, this.readings);

  final Ayah ayah;
  final int word;
  final String hafs;
  final Color color;
  final List<Variant> readings;

  /// The places on the page read alike, told on this one (معًا، جميعًا).
  int together = 1;

  /// Several places told in one row ([_joined]): each place's readings, its
  /// evidence by its own word (المائدة ٤٥; the user, 2026-12-31).
  List<Variant>? placeReadings;

  /// The places told in it, from and to ([_joined]): the lamp over any of
  /// them tells the row whole (المائدة ٤٥; the user, 2027-01-01).
  List<(int, int)>? places;

  /// The word is on the page again in another ayah: its ayah told beside it
  /// (ٱلرِّيَٰحَ - آية ٤٨، الروم ٤٦ و٤٨ on one page; the user, 2026-12-06).
  bool ayahTold = false;

  /// The word twice or more in its ayah: which of them, «الأولى»، «الثانية»
  /// (وَنَخِيلٞ صِنۡوَانٞ وَغَيۡرُ صِنۡوَانٖ، الرعد ٤; the user, 2026-12-13).
  String? get placeInAyah {
    if (together > 1 ||
        hafs.trim().contains(' ') ||
        word >= ayah.words.length) {
      return null;
    }
    // Its letters as written, its small alif too: «يُخَٰدِعُونَ» not one with
    // «يَخۡدَعُونَ» (البقرة ٩).
    String written(String w) => w.replaceAll(RegExp('[ً-ٟۖ-ۭ]'), '');
    final bare = written(ayah.words[word]);
    final at = [
      for (final (i, w) in ayah.words.indexed)
        if (written(w) == bare) i,
    ];
    if (at.length < 2) return null;
    const names = ['الأولى', 'الثانية', 'الثالثة', 'الرابعة', 'الخامسة'];
    final n = at.indexOf(word);
    return n < 0 || n >= names.length ? null : names[n];
  }

  /// The word after this one in its ayah, Hafs's, told after a word twice in
  /// its ayah to tell which (إِن صَدُّوكُمۡ); null at the ayah's end.
  String? get nextInAyah {
    final k = word + 1;
    if (k >= ayah.words.length) return null;
    return ayah.words[k];
  }
}

/// A word's letters, its alifs aside: «ٱلرِّيَاحَ» and «ٱلرِّيَٰحَ» one word; an
/// added question's hamza aside too, «إِنَّكُمۡ» (العنكبوت ٢٨) one with
/// «أَئِنَّكُمۡ» (٢٩), which readers read alike (the user, 2026-12-06).
String _bareOf(String word) =>
    _lettersOf(word).replaceAll('ا', '').replaceFirst(RegExp('^أ[ءئإ]'), 'إ');

/// Of [words] on the page, the ayat each word is in, by [_bareOf].
Map<String, Set<String>> _ayahsOfWords(Iterable<(Ayah, int)> words) {
  final ayahsOf = <String, Set<String>>{};
  for (final (a, w) in words) {
    ayahsOf
        .putIfAbsent(_bareOf(a.words[w]), () => {})
        .add('${a.surah}:${a.number}');
  }
  return ayahsOf;
}

/// Marks [entries] whose word is on the page in another ayah too, [words]
/// the page's words, each with its ayah.
List<HameshEntry> _ayahsTold(
  List<HameshEntry> entries,
  Iterable<(Ayah, int)> words,
) {
  final ayahsOf = _ayahsOfWords(words);
  for (final e in entries) {
    if (e.together > 1) continue;
    final here = ayahsOf[_bareOf(e.ayah.words[e.word])] ?? const {};
    e.ayahTold = here.any((k) => k != '${e.ayah.surah}:${e.ayah.number}');
  }
  return entries;
}

/// The sheets a printed page is cut into, their height by their width: the
/// part of A4 inside a blank margin of 1 cm on every edge (the user,
/// 2026-12-27: «1 سم هامش … علي مستوي كل الحواف»).
double printSheetRatio = 27.7 / 19;
double get _a4 => printSheetRatio;

class _MushafPageState extends State<MushafPage>
    with SingleTickerProviderStateMixin {
  /// The opening pages (al-Fatiha, the first of al-Baqara): the text in a
  /// window within an illuminated border (the user, 2026-11-14).
  bool get _opening => widget.page - widget.quran.firstPage < 2;

  final _recognizers = <TapGestureRecognizer>[];

  /// How many hamesh notes fit beside the page (the rest go below it),
  /// measured after layout for [_splitFor].
  int? _split;
  String? _splitFor;

  /// The notes measured to fit beside each page, by its signature.
  static final _splits = <String, int>{};

  /// Pinch zoom of the page.
  final _zoom = TransformationController();

  bool _zoomed = false;
  bool _pinching = false;
  bool _pageQcf = false;

  Widget _captured(Widget child) => widget.captureKey == null
      ? child
      // On the mushaf's paper, not see-through (the user, 2026-12-18).
      : RepaintBoundary(
          key: widget.captureKey,
          child: ColoredBox(
            color: MushafColors.printPaper,
            // Printed small, its tables kept off the sheets' edges.
            child: _printSmall
                ? _PrintSheets(sheet: widget.captureKey!, child: child)
                : child,
          ),
        );

  /// A word in the editable font among the print's words is drawn this much
  /// larger, its letters as large as theirs: the print's are about a tenth
  /// larger at one size (measured on six pages, the height ×1.10–1.15).
  static const hafsInPrint = 1.1;

  /// The basmala of a surah's head in the print's calligraphy: al-Fatiha's
  /// first ayah in the first page's font (the user, 2026-11-21), when the
  /// page is drawn so and that font is ready.
  ({String text, String font})? get _basmala {
    if (!_pageQcf || !QcfFonts.instance.isReady(1)) return null;
    final first = widget.quran.page(1).first;
    final glyphs = first.glyphs;
    if (glyphs == null) return null;
    return (
      text: glyphs.where((g) => g.isNotEmpty).join(' '),
      font: QcfFonts.family(1),
    );
  }

  bool get _showFarshMargins =>
      widget.showHamesh &&
      (widget.settings.mode == DisplayMode.hamesh ||
          widget.settings.selected.any(
            (id) => id != widget.settings.displayed,
          ) ||
          widget.settings.displayed != null && widget.settings.compareHafs);

  /// The page with its hamesh and usul below it.
  final _scroll = ScrollController();
  final _landscapeScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_syncZoom);
  }

  void _syncZoom() {
    final zoomed = _pinching || _zoom.value.getMaxScaleOnAxis() > 1.001;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoomChanged?.call(zoomed);
  }

  @override
  void dispose() {
    _disposeRecognizers();
    _zoom.dispose();
    _scroll.dispose();
    _landscapeScroll.dispose();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    assert(() {
      MushafPage.built.add(widget.page);
      return true;
    }());
    if (_printEvidence && widget.captureKey != null) _orderEvidence();
    _disposeRecognizers();
    // The riwayat or their data may have changed since the last build.
    _readingsMemo.clear();
    final ayahs = widget.quran.page(widget.page);
    // The print's words wherever a word is Hafs's own, the editable font
    // only for a word with a reading or a sign of its own (the user,
    // 2026-11-21: the two mixed, the page in the print's calligraphy), a
    // riwaya counting its ayat otherwise too (Hisham's, the user,
    // 2026-11-21): its own numbers at its own ends, the words the print's.
    _pageQcf = widget.qcf;
    final s = widget.settings;
    final narrow = MediaQuery.sizeOf(context).width < 600;

    // Every mode but inline keeps the printed lines of the Madinah mushaf;
    // a riwaya shown in full (replace) uses the same pages and lines as Hafs.
    // Inline adds text to the lines, so it flows instead.
    final lines = widget.quran.lines(widget.page);
    final printed = lines != null && s.mode != DisplayMode.inline;

    return LayoutBuilder(
      builder: (context, viewport) {
        final content = printed
            ? MediaQuery.orientationOf(context) == Orientation.landscape
                  ? _landscapePage(ayahs, lines, viewport.biggest)
                  : (widget.settings.marginLayout == MarginLayout.sequential ||
                            _printSmall) &&
                        widget.showHamesh
                  ? _sequentialPage(ayahs, lines, viewport.biggest)
                  : _printedPage(ayahs, lines, viewport.biggest, narrow)
            : SingleChildScrollView(
                physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
                child: _PageFrame(
                  squares: _riwayaStrip(),
                  page: widget.page,
                  opening: _opening,
                  onNumberTap: widget.onPageNumberTap,
                  child: _flowingText(ayahs, narrow),
                ),
              );
        // Pinch zooms the whole page image: frame, text and hamesh together,
        // turned as upright (the user, 2026-11-16: zoomed apart, the margins'
        // words hid in their narrow columns under the mushaf).
        final landscape =
            printed &&
            MediaQuery.orientationOf(context) == Orientation.landscape;
        return Stack(
          children: [
            _zoomable(viewport.biggest, content),
            if (_zoomed)
              // Turned, in the middle below the page, off the margins beside it.
              PositionedDirectional(
                bottom: 12,
                end: landscape ? 0 : 12,
                start: landscape ? 0 : null,
                child: Center(
                  widthFactor: landscape ? null : 1,
                  child: FilledButton.tonalIcon(
                    onPressed: () => _zoom.value = Matrix4.identity(),
                    icon: const Icon(Icons.zoom_out_map, size: 18),
                    label: const Text('حجم الصفحة'),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// One box per origin; lexical notes keep their own printed-line anchor.
  /// The notes beside the page: large when printed small.
  double get _noteScale => _printSmall ? widget.printScale ?? 0.6 : 1.1;

  /// Printed small, the evidence with it or not (the user, 2026-12-18):
  /// the page half the A4 sheet, the usul and farsh beside it and below.
  bool get _printSmall => widget.printStyle != PrintStyle.full;

  /// Printed with the farsh's bayts, the usul's too or not.
  bool get _printFarshEvidence =>
      widget.printStyle == PrintStyle.farsh ||
      widget.printStyle == PrintStyle.evidence;

  /// About how many lines [of] takes: its titles, each row's words, readers
  /// and description.
  static double _weightOf(
    List<_UsulGroup> of, {
    bool evidence = false,
    Set<String>? told,
  }) {
    var lines = 0.0;
    for (final g in of) {
      lines += 2 + (g.note == null ? 0 : 1);
      // Printed with the evidence: its bayts under each row, those of the
      // stop on the hamza twice as many; an asl's bayts told already only
      // pointed to, «راجع دليل».
      if (evidence) {
        final rows = {
          for (final i in g.items.values)
            i.readings.map((v) => v.description).join('|'),
        }.length;
        final waqf = g.label.startsWith('الوقف على الهمز');
        final asl = waqf ? 'الوقف على الهمز' : g.label;
        final again = told != null && !told.add(asl);
        lines += again ? rows : rows * (waqf ? 13 : 6);
      }
      for (final i in g.items.values) {
        final told = i.readings
            .map((v) => v.description.length)
            .fold(0, math.max);
        final ways = [...i.ways, ...g.ways].join('؛ ').length;
        lines +=
            1.5 +
            (i.text.length / 40).ceil() +
            (math.max(told, ways) / 45).ceil();
      }
    }
    return lines;
  }

  List<_SequentialNote> _sequentialNotes(
    List<(Ayah, int)> words,
    List<HameshEntry> entries,
  ) {
    final notes = <_SequentialNote>[
      for (final e in entries)
        _SequentialNote(
          e.ayah,
          e.word,
          true,
          KeyedSubtree(
            key: ValueKey(
              'sequential-farsh:${VariantRepository.key(e.ayah.surah, e.ayah.number, e.word)}',
            ),
            // Printed with the evidence: each farsh with its bayts under it
            // (the user, 2026-12-18).
            // Printed: the readers in a row, the ayah's number before them
            // (the user, 2026-12-19), the bayts under them if chosen.
            child: _printSmall
                ? LayoutBuilder(
                    builder: (context, box) => _shrunk(
                      KeyedSubtree(
                        key: const ValueKey('print-farsh-evidence'),
                        child: _EntryView(
                          entry: e,
                          onTap: _openReference,
                          compact: false,
                          scale: 1.1,
                          below: true,
                          surahNames: _printFarshEvidence
                              ? [for (final s in widget.quran.surahs) s.nameAr]
                              : null,
                        ),
                      ),
                      box.maxWidth,
                      // The farsh a little larger (the user, 2026-12-19).
                      _evidenceShrink * 1.75,
                    ),
                  )
                : _EntryView(
                    entry: e,
                    onTap: _openReference,
                    compact: true,
                    scale: _noteScale,
                  ),
          ),
        ),
    ];
    // As in the organised layout: the words of one rule with the same ways in
    // one group, the ways written once under them.
    final merged = <String, _UsulGroup>{};
    for (final source in _usulNotes(
      words,
      widget.variants,
      widget.settings,
      widget.quran,
    )) {
      final group = merged.putIfAbsent(
        '${source.label}:${source.ways.join("|")}',
        () => _UsulGroup(source.label, source.color)..ways.addAll(source.ways),
      );
      // Its note too (ترقيق الراء: «تفخم الراء في الأسماء الأعجمية»).
      if (source.note case final note? when group.note == null) {
        group.note = note;
      }
      for (final item in source.items.values) {
        // Those told beside («بقية القراء»، Hafs) an item of their own, as
        // in the organised layout: not joined to Warsh's «ءَامَنُوٓاْ» of
        // مد البدل (the user, 2026-12-09).
        final told = item.readings.any((v) => v.usulKind == toldBeside);
        // The madd sign before a hamza aside: «ءَامَنُوٓاْ» and «ءَامَنُواْ» one
        // word of مد البدل (the user, 2026-12-31).
        // A last sukun aside: «قَد جَّآءَكُمۡ» and «قَد جَّآءَكُم» (المائدة ١٥) one
        // (the user, 2026-12-31).
        final key =
            '${item.stopOnly}:'
            '${item.text.replaceAll(RegExp('[ۖ-ۜ\u0653]|\u06E1(?= |\$)'), '')}:'
            '${item.replacement}${told ? ':told' : ''}'
            '${item.readings.any((v) => v.fathPreferred) ? ':fath' : ''}'
            // Warsh's taqlil by khulf apart from Abu 'Amr's (عِيسَى، المائدة
            // ١١٦; the user, 2027-01-01).
            '${source.label == 'التقليل' && item.readings.any((v) => v.description.contains('بخلف')) ? ':khulf' : ''}';
        var existing = group.items.putIfAbsent(key, () => item);
        // Another place of the word read by other readers: told apart, not
        // joined to it («إِنِّيَ» of الأنعام ١٤ for Nafi' and Abu Ja'far,
        // of ١٥ for Ibn Kathir and Abu 'Amr too; the user, 2026-12-02).
        // Nor one of its places joined to one of two (Warsh's «اِنِّيَ» of
        // both, Qalun's of the first alone).
        bool sameSpots(_UsulItem a, _UsulItem b) =>
            a.spots.length == b.spots.length && a.spots.containsAll(b.spots);
        if (existing != item &&
            (!sameSpots(existing, item) ||
                (existing.ayah, existing.word) != (item.ayah, item.word)) &&
            !(existing.riwayat.length == item.riwayat.length &&
                existing.riwayat.containsAll(item.riwayat))) {
          existing = group.items.putIfAbsent(
            '$key:${(item.spots.toList()..sort()).join(',')}',
            () => item,
          );
        }
        if (existing != item) {
          // Another place read alike by the same readers (معًا، جميعًا).
          if ((existing.ayah, existing.word) != (item.ayah, item.word) &&
              existing.riwayat.length == item.riwayat.length &&
              existing.riwayat.containsAll(item.riwayat)) {
            existing.spots.addAll(item.spots);
          }
          existing.riwayat.addAll(item.riwayat);
          existing.readings.addAll(item.readings);
        }
      }
    }
    for (final g in merged.values) {
      _splitByReaders(g, widget.quran);
    }
    // The verified readers: a chapter once, at its first word.
    final notesOf = <String, List<_UsulGroup>>{};
    for (final (index, group) in merged.values.indexed) {
      // A note alone too (إرم: «تفخم راؤه لورش», no ra thinned on the page).
      if (group.items.isEmpty && (group.note == null || words.isEmpty)) {
        continue;
      }
      (notesOf[_isUnifiedGroup(group)
                  ? usulGuideLabel(group.label)
                  : '$index'] ??=
              [])
          .add(group);
    }
    // «السكت قبل الهمز» then «الوقف على الهمز» after every other note, by
    // the page's last word (the user, 2026-11-18).
    int last(List<_UsulGroup> of) => switch (usulGuideLabel(of.first.label)) {
      'الوقف على الهمز' => 2,
      'السكت قبل الهمز' => 1,
      _ => 0,
    };
    for (final (index, of) in notesOf.values.indexed) {
      final rank = last(of);
      final first = of.first.items.values.firstOrNull;
      // A note alone at the word it tells of, else at the page's first.
      final (ayah, word) = rank > 0 && words.isNotEmpty
          ? words.last
          : first != null
          ? (first.ayah, first.word)
          : words.firstWhere(
              (e) => _raNoteWord(e.$1.words[e.$2]),
              orElse: () => words.first,
            );
      notes.add(
        _SequentialNote(
          ayah,
          word,
          false,
          KeyedSubtree(
            key: ValueKey(
              'sequential-usul:${VariantRepository.key(first?.ayah.surah ?? ayah.surah, first?.ayah.number ?? ayah.number, first?.word ?? word)}:$index',
            ),
            child: _UsulBox(
              groups: of,
              onTap: _openUsulReference,
              // Printed: no hand pointing at the asl's name.
              onGuide: _printSmall ? null : _openUsulGuide,
              lampPanel: _usulLampPanel,
              scale: _noteScale,
              compact: !_printSmall,
              grid: _printSmall,
              evidence: _printEvidence ? _usulEvidenceOf : null,
              evidenceStar: _printEvidence ? _usulEvidenceStar : null,
            ),
          ),
          rank,
          _weightOf(of),
          of,
        ),
      );
    }
    notes.sort(
      (a, b) => a.rank != b.rank
          ? a.rank.compareTo(b.rank)
          : a.position.compareTo(b.position),
    );
    return notes;
  }

  List<double> _sequentialTops(
    List<_SequentialNote> notes,
    List<MushafLine> lines,
    double lineHeight,
    double top,
  ) {
    final lineOf = <int, int>{};
    var span = 0;
    for (final line in lines) {
      if (line is TextLine) {
        for (final (a, w) in line.words) {
          lineOf[VariantRepository.key(a.surah, a.number, w)] = span;
        }
      }
      span += line.span;
    }
    return [
      for (final note in notes)
        math.max(0.0, top + ((lineOf[note.position] ?? 0) + .5) * lineHeight),
    ];
  }

  Widget _sequentialPage(List<Ayah> ayahs, List<MushafLine> lines, Size size) {
    final entries = _showFarshMargins
        ? _hameshEntries(ayahs)
        : const <HameshEntry>[];
    final notes = _sequentialNotes([
      for (final line in lines)
        if (line is TextLine) ...line.words,
    ], entries);
    // Printed small: the page half the sheet, the notes beside and below.
    final small = _printSmall;
    // The ten printed: the page always on the sheet's right, a left page too
    // (the user, 2026-12-27: «اجعلها ايضا دائما تاتي في يمين الصفحة»).
    // ([right]: a right page, its notes on the outer, right side.)
    final right =
        !(small && widget.settings.selected.length > 6) &&
        widget.quran.isRightPage(widget.page);
    // Printed small: the page as large as on every other sheet, though
    // nothing is beside it (الفاتحة، the user, 2026-12-20).
    final rail = small
        ? size.width * 0.5
        : notes.isEmpty
        ? 0.0
        : (size.width * 0.20).clamp(60.0, 220.0);
    // Printed small on A4: the page shorter too, the room under it for the
    // usul side by side (the user, 2026-12-18).
    final height = small ? size.height * 0.5 : size.height;
    _reportHeaderMiddle((size.width - rail) / 2 + (right ? 0 : rail));
    final textHeight = math.max(
      1.0,
      height -
          30 -
          2 * OrnamentFrame.insetOf(_opening) -
          (small ? 0 : _PageFrame.numberHeight),
    );
    return _SequentialMarginPage(
      key: ValueKey(_sequentialSignature(size)),
      notes: notes,
      tops: _sequentialTops(
        notes,
        lines,
        textHeight / lines.fold(0, (n, l) => n + l.span),
        26 + OrnamentFrame.insetOf(_opening),
      ),
      right: right,
      rail: rail,
      height: height,
      zoomed: _zoomed,
      capture: _captured,
      columns: small ? (widget.printColumns ?? 2) : 1,
      packed: small,
      evidence: _printEvidence,
      mark: small
          ? _PrintMark(
              link: _pageLink,
              starNote: _printEvidence && !evidenceEveryRow,
            )
          : null,
      intro: small && manhajBelowPages ? _manhajParts() : const [],
      usulParts: small
          ? (context, width, groups) => _UsulBox(
              groups: groups,
              onTap: _openUsulReference,
              // A little larger than the evidence (the user, 2026-12-19).
              scale: _noteScale * 1.6 * widget.printUsulBoost,
              fill: true,
              grid: true,
              evidence: _printEvidence ? _usulEvidenceOf : null,
              evidenceStar: _printEvidence ? _usulEvidenceStar : null,
            ).sheetParts(context, width)
          : null,
      // Printed small: the usul below the page in one table across it.
      together: small
          ? (groups) => Padding(
              padding: EdgeInsets.zero,
              child: _UsulBox(
                groups: groups,
                onTap: _openUsulReference,
                scale: _noteScale,
                fill: true,
                grid: true,
                evidence: _printEvidence ? _usulEvidenceOf : null,
                evidenceStar: _printEvidence ? _usulEvidenceStar : null,
              ),
            )
          : null,
      page: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          children: [
            SizedBox(
              height: 22,
              child: _PageHeader(
                juzKey: _juzName,
                surah: widget.quran.surah(ayahs.first.surah).nameAr,
                juz: ayahs.first.juz,
                mark: small,
              ),
            ),
            Expanded(
              child: _PageFrame(
                squares: _riwayaStrip(),
                page: widget.page,
                opening: _opening,
                sides: true,
                numberInside: small,
                onNumberTap: widget.onPageNumberTap,
                child: MushafLines(
                  lines: lines,
                  centered: widget.quran.isCentered(widget.page),
                  quran: widget.quran,
                  wordBuilder: _word,
                  onTapNearest: widget.onWordTap,
                  onEndTap: widget.onAyahEndTap,
                  display: _display,
                  marker: _marker,
                  basmala: _basmala,
                  hafsScale: _pageQcf ? hafsInPrint : 1,
                  partitionBand: OrnamentFrame.sideInset(true, _opening),
                  partitionRight: right,
                  wordMarker: _nativeNumbering ? _wordMarker : null,
                  wordGap: _wordGap,
                  height: textHeight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Room before a word whose ibdal mark stands ahead of its alif (ءَالِهَةٗ),
  /// in ems, so the mark keeps clear of the word before it.
  double _wordGap(Ayah ayah, int w) {
    // A line begun with a waw whose print glyph stands out past the line's
    // start (وَقَالُواْ, ص ١٤٦): room for its tail, clear of the frame (the
    // user, 2026-11-29). Only those: the other lines keep their start (وَٱلنَّٰهُونَ،
    // وَبَشِّرِ, ص ٢٠٥; وَلۡيَجِدُواْ، وَإِذَا, ص ٢٠٧, the user, 2026-12-01).
    final overhang = _lineStartOverhang['${ayah.surah}:${ayah.number}:$w'];
    if (overhang != null &&
        (_display(ayah, w)?.font.startsWith('QCF_') ?? false) &&
        (widget.quran.lines(widget.page) ?? const []).any(
          (l) =>
              l is TextLine &&
              l.words.isNotEmpty &&
              l.words.first.$1 == ayah &&
              l.words.first.$2 == w,
        )) {
      return overhang;
    }
    final replacement = _replacementAt(ayah, w)?.hamzaReplacement;
    final text = _display(ayah, w)?.text;
    // A word drawn in the Hafs font begun with a kaf (al-Susi's كَاسٗا after
    // فِيهَا): its stroke reaches past its start, clear of the word before it
    // (the user, 2026-12-07).
    if (text != null &&
        _display(ayah, w)?.font == 'Hafs' &&
        text.startsWith('ك') &&
        // After a word of the print's glyphs, whose ends sit tight.
        w > 0 &&
        (_display(ayah, w - 1)?.font.startsWith('QCF_') ?? false)) {
      return .3;
    }
    if (replacement == null || text == null) return 0;
    final h = _hamzaLetter(ayah.words[w]);
    return HamzaReplacementMark.beforeAlif(
          replacement,
          lettersOf(ayah.words[w])[h],
          text,
          lettersOf(text).take(h).join().length,
        )
        ? .16
        : 0;
  }

  String _sequentialSignature(Size size) => [
    widget.page,
    widget.quran.edition,
    size,
    widget.settings.displayed,
    widget.settings.selected.join(','),
    widget.settings.kinds.join(','),
    widget.settings.compareHafs,
    widget.showHamesh,
    widget.printStyle,
    widget.printScale,
    widget.printUsulBoost,
  ].join('|');

  /// A large, continuously scrolling print. Fixed side margins follow
  /// only the lines currently in view; their own scroll keeps dense
  /// readings accessible without reducing the font or dropping notes.
  void _reportHeaderMiddle(double x) {
    final report = widget.onHeaderMiddle;
    final name = widget.onJuzName;
    if (report == null && name == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      report?.call(x);
      final box = _juzName.currentContext?.findRenderObject();
      if (name != null && box is RenderBox && box.hasSize) {
        name(box.localToGlobal(Offset.zero) & box.size);
      }
    });
  }

  /// The juz's name in the header shown.
  final _juzName = GlobalKey();

  /// On the frame's bands, a small square for each riwaya chosen, in the
  /// qari's colour and the order of the readers, Hafs among them when he is
  /// chosen: one touched shows the page in it, without opening the riwayat.
  /// Each is built along the band it is set on, with its length along it.
  List<_FrameRiwaya> _riwayaStrip() {
    final s = widget.settings;
    // Printed too, the riwaya shown pressed in, as in the mushaf (the user,
    // 2026-12-19); nothing to press on paper.
    final show =
        widget.onShowRiwaya ??
        (widget.captureKey == null ? null : (String? _) {});
    if (show == null || s.selected.isEmpty) return const [];
    // In the order of the readers, Hafs among them (after Shu'bah) when he
    // is chosen; not without it.
    final ids = [
      for (final q in qiraat)
        for (final r in q.riwayat)
          if (r.id == hafsId ? s.compareHafs : s.selected.contains(r.id))
            r.id == hafsId ? null : r.id,
    ];
    const label = TextStyle(
      fontSize: 11,
      height: 1,
      fontWeight: FontWeight.w600,
    );
    // Its width: the name, its padding and the gap beside it.
    double widthOf(String name) {
      final painter = TextPainter(
        // In the font it is drawn with.
        text: TextSpan(
          text: name,
          style: DefaultTextStyle.of(context).style.merge(label),
        ),
        textDirection: TextDirection.rtl,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final width = painter.width + 24 + 3 + 3;
      painter.dispose();
      return width;
    }

    _FrameSquare square(String? id) => (axis, depth, grow) {
      final now = s.displayed == id;
      final color = id == null ? MushafColors.green : qiraaOf(id).color;
      final across = axis == Axis.horizontal;
      // Raised out of the frame towards [grow], the riwaya shown pressed
      // back into it, as a button pushed in.
      final lift = now ? 0.0 : _PageFrame.squareLift;
      final anchor = switch (grow) {
        AxisDirection.down => Alignment.topCenter,
        AxisDirection.up => Alignment.bottomCenter,
        AxisDirection.left => Alignment.centerRight,
        AxisDirection.right => Alignment.centerLeft,
      };
      final away = Alignment(-anchor.x, -anchor.y);
      final name = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        // As long as its name, whichever band it is on.
        child: Center(
          widthFactor: 1,
          child: Text(
            id == null ? 'حفص' : riwayaById(id).nameAr,
            style: label.copyWith(color: now ? Colors.white : color),
          ),
        ),
      );
      final radius = BorderRadius.circular(4);
      // Its face, on the band; on a side band its name read downwards.
      final face = Container(
        width: across ? null : depth,
        height: across ? depth : null,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: color, width: 1.2),
          gradient: LinearGradient(
            begin: anchor,
            end: away,
            colors: now
                // Pushed in: the light at its far side.
                ? [Color.lerp(color, Colors.black, 0.3)!, color]
                : [
                    Color.lerp(MushafColors.page, Colors.white, 0.7)!,
                    MushafColors.page,
                    Color.lerp(MushafColors.page, color, 0.22)!,
                  ],
          ),
        ),
        child: across ? name : RotatedBox(quarterTurns: 3, child: name),
      );
      // Its side, beyond the face, darker, with the shadow it casts.
      final button = AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: across ? null : depth + lift,
        height: across ? depth + lift : null,
        alignment: anchor,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: Color.lerp(color, Colors.black, 0.25),
          boxShadow: [
            if (!now)
              BoxShadow(
                color: Colors.black.withAlpha(70),
                offset: Offset(away.x * -1.5, away.y * -1.5),
                blurRadius: 2.5,
              ),
          ],
        ),
        child: face,
      );
      return Padding(
        padding: across
            ? const EdgeInsets.symmetric(horizontal: 1.5)
            : const EdgeInsets.symmetric(vertical: 1.5),
        // Each in a slot as deep as a raised one, set against the band.
        child: SizedBox(
          width: across ? null : depth + _PageFrame.squareLift,
          height: across ? depth + _PageFrame.squareLift : null,
          child: Align(
            alignment: anchor,
            widthFactor: across ? 1 : null,
            heightFactor: across ? null : 1,
            child: Semantics(
              button: true,
              selected: now,
              child: GestureDetector(
                key: ValueKey('frame-riwaya-${id ?? 'hafs'}'),
                behavior: HitTestBehavior.opaque,
                onTap: now ? null : () => show(id),
                child: button,
              ),
            ),
          ),
        ),
      );
    };

    return [
      for (final id in ids)
        (
          square: square(id),
          width: widthOf(id == null ? 'حفص' : riwayaById(id).nameAr),
          shown: s.displayed == id,
          select: () => show(id),
        ),
    ];
  }

  Widget _landscapePage(List<Ayah> ayahs, List<MushafLine> lines, Size size) {
    final scroll = _landscapeScroll;
    final sides = widget.showHamesh;
    final entries = _showFarshMargins
        ? _hameshEntries(ayahs)
        : const <HameshEntry>[];
    final words = [
      for (final l in lines)
        if (l is TextLine) ...l.words,
    ];
    final sequential = widget.settings.marginLayout == MarginLayout.sequential;
    final anyNotes =
        entries.isNotEmpty ||
        (sides &&
            _usulNotes(
              words,
              widget.variants,
              widget.settings,
              widget.quran,
            ).isNotEmpty);
    final hasUsul = sequential
        ? anyNotes
        : sides &&
              _usulNotes(
                words,
                widget.variants,
                widget.settings,
                widget.quran,
              ).isNotEmpty;
    final hasFarsh = sequential ? anyNotes : entries.isNotEmpty;
    final both = hasUsul && hasFarsh;
    final rail = (size.width * (both ? 0.19 : 0.30)).clamp(96.0, 280.0);
    final used = sequential
        ? (anyNotes ? rail : 0.0)
        : (hasUsul ? rail : 0.0) + (hasFarsh ? rail : 0.0);
    // No hamesh or usul beside it: the page no wider than beside one, in the
    // middle, so its lines stay as large and as many show (the user,
    // 2026-11-14).
    final oneRail = (size.width * 0.30).clamp(96.0, 280.0);
    final pageWidth = size.width - math.max(used, oneRail);
    final aside = (size.width - used - pageWidth) / 2;
    _reportHeaderMiddle(
      aside +
          pageWidth / 2 +
          (sequential
              ? (anyNotes && !widget.quran.isRightPage(widget.page) ? rail : 0)
              : (hasUsul ? rail : 0)),
    );
    // Turned: little room above and below the frame, the text the larger
    // (the user, 2026-11-13).
    const outer = 4.0, header = 20.0, top = 1.0;
    final contentTop = top + header + OrnamentFrame.insetOf(_opening);
    final textWidth =
        pageWidth - 2 * outer - 2 * OrnamentFrame.sideInset(sides, _opening);
    final spans = lines.fold(0, (n, l) => n + l.span);
    final natural = MushafLines(
      lines: lines,
      centered: widget.quran.isCentered(widget.page),
      quran: widget.quran,
      wordBuilder: _word,
      onTapNearest: widget.onWordTap,
      onEndTap: widget.onAyahEndTap,
      display: _display,
      marker: _marker,
      basmala: _basmala,
      hafsScale: _pageQcf ? hafsInPrint : 1,
      wordMarker: _nativeNumbering ? _wordMarker : null,
      wordGap: _wordGap,
    ).metrics(textWidth);
    // Size by width, with a little less vertical expansion. The glyphs
    // keep their shapes, the print's word order and its inter-word spaces.
    final textHeight = math.max(
      natural.fontSize * 1.8 * spans,
      size.height * 1.65 -
          contentTop -
          OrnamentFrame.insetOf(_opening) -
          _PageFrame.compactNumberHeight -
          top,
    );
    final lineHeight = textHeight / spans;
    // The frame fixed, its upper and lower bands always in sight with their
    // riwayat, the lines scrolled between them, never under them (the user,
    // 2026-11-13).
    final window = math.max(
      1.0,
      size.height -
          contentTop -
          OrnamentFrame.insetOf(_opening) -
          _PageFrame.compactNumberHeight -
          top,
    );
    final first = ayahs.first;
    final print = SizedBox(
      key: const ValueKey('mushaf-print'),
      width: pageWidth,
      height: size.height,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(outer, top, outer, top),
        child: Column(
          children: [
            SizedBox(
              height: header,
              child: _PageHeader(
                juzKey: _juzName,
                surah: widget.quran.surah(first.surah).nameAr,
                juz: first.juz,
              ),
            ),
            Expanded(
              child: _PageFrame(
                squares: _riwayaStrip(),
                page: widget.page,
                opening: _opening,
                sides: sides,
                compact: true,
                onNumberTap: widget.onPageNumberTap,
                child: Scrollbar(
                  controller: scroll,
                  child: SingleChildScrollView(
                    key: const ValueKey('landscape-page-scroll'),
                    controller: scroll,
                    physics: _zoomed
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    child: MushafLines(
                      lines: lines,
                      centered: widget.quran.isCentered(widget.page),
                      quran: widget.quran,
                      wordBuilder: _word,
                      onTapNearest: widget.onWordTap,
                      onEndTap: widget.onAyahEndTap,
                      display: _display,
                      marker: _marker,
                      basmala: _basmala,
                      hafsScale: _pageQcf ? hafsInPrint : 1,
                      partitionBand: sides
                          ? OrnamentFrame.sideInset(sides, _opening)
                          : null,
                      partitionRight: widget.quran.isRightPage(widget.page),
                      wordMarker: _nativeNumbering ? _wordMarker : null,
                      wordGap: _wordGap,
                      height: textHeight,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (sequential) {
      return ListenableBuilder(
        listenable: scroll,
        builder: (context, _) {
          final offset = scroll.hasClients ? scroll.offset : 0.0;
          // The lines more than half in sight: one cut by the frame past its
          // half has no note beside it (the user, 2026-11-14).
          final visible = <(Ayah, int)>[];
          var span = 0;
          for (final line in lines) {
            final top = span * lineHeight;
            final bottom = top + line.span * lineHeight;
            if (line is TextLine &&
                math.min(bottom, offset + window) - math.max(top, offset) >
                    (bottom - top) / 2) {
              visible.addAll(line.words);
            }
            span += line.span;
          }
          final keys = {
            for (final (a, w) in visible)
              VariantRepository.key(a.surah, a.number, w),
          };
          final notes = _sequentialNotes(
            visible,
            entries
                .where(
                  (e) => keys.contains(
                    VariantRepository.key(e.ayah.surah, e.ayah.number, e.word),
                  ),
                )
                .toList(),
          );
          return _SequentialMarginPage(
            key: ValueKey(_sequentialSignature(size)),
            section: keys.join(','),
            notes: notes,
            tops: _sequentialTops(
              notes,
              lines,
              lineHeight,
              contentTop - offset,
            ),
            right: widget.quran.isRightPage(widget.page),
            rail: anyNotes ? rail : 0,
            height: size.height,
            zoomed: _zoomed,
            page: Center(child: print),
          );
        },
      );
    }

    Widget margin(bool farsh) => SizedBox(
      width: rail,
      child: ListenableBuilder(
        listenable: scroll,
        builder: (context, _) {
          final offset = scroll.hasClients ? scroll.offset : 0.0;
          // The lines more than half in sight (the user, 2026-11-14).
          final visible = <(Ayah, int)>[];
          var span = 0;
          for (final l in lines) {
            final top = span * lineHeight;
            final bottom = top + l.span * lineHeight;
            if (l is TextLine &&
                math.min(bottom, offset + window) - math.max(top, offset) >
                    (bottom - top) / 2) {
              visible.addAll(l.words);
            }
            span += l.span;
          }
          final keys = {
            for (final (a, w) in visible)
              VariantRepository.key(a.surah, a.number, w),
          };
          final section = visible.isEmpty
              ? 'empty'
              : '${keys.first}:${keys.last}';
          final notes = entries
              .where(
                (e) => keys.contains(
                  VariantRepository.key(e.ayah.surah, e.ayah.number, e.word),
                ),
              )
              .toList();
          final groups = farsh
              ? const <_UsulGroup>[]
              : _usulNotes(
                  visible,
                  widget.variants,
                  widget.settings,
                  widget.quran,
                );
          // Zoomed with the page, as upright: dragged into sight when zoomed
          // in (the user, 2026-11-16).
          return KeyedSubtree(
            key: const ValueKey('landscape-margin-zoom'),
            child: _LandscapeMargin(
              key: ValueKey('landscape-${farsh ? 'farsh' : 'usul'}-$section'),
              farsh: farsh,
              child: farsh
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'الفرش',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: MushafColors.green,
                          ),
                        ),
                        for (final e in notes)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: KeyedSubtree(
                              key: ValueKey(
                                'landscape-note:${e.ayah.surah}:${e.ayah.number}:${e.word}',
                              ),
                              child: _EntryView(
                                entry: e,
                                onTap: _openReference,
                                compact: false,
                                scale: 1.1,
                              ),
                            ),
                          ),
                      ],
                    )
                  : groups.isEmpty
                  ? const SizedBox()
                  : _UsulBox(
                      groups: groups,
                      onTap: _openUsulReference,
                      onGuide: _openUsulGuide,
                      lampPanel: _usulLampPanel,
                      scale: 1.5,
                    ),
            ),
          );
        },
      ),
    );

    return Row(
      key: const ValueKey('landscape-reader'),
      textDirection: TextDirection.rtl,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasFarsh) margin(true),
        Expanded(child: Center(child: print)),
        if (hasUsul) margin(false),
      ],
    );
  }

  /// [child] pinched, zoomed and turned at its edges.
  Widget _zoomable(Size size, Widget child) => MushafZoom(
    controller: _zoom,
    onEdgeTurn: widget.onEdgeTurn,
    onDoubleTap: widget.onDoubleTap,
    onPinchChanged: (active) {
      _pinching = active;
      _syncZoom();
    },
    child: SizedBox.fromSize(size: size, child: child),
  );

  /// The printed page filling the screen: the header line (surah, juz), the
  /// framed 15 lines spread over the height, and the hamesh beside it with
  /// each note level with its line. Notes that do not fit continue below,
  /// and the page then leaves a little room for them at the bottom.
  Widget _printedPage(
    List<Ayah> ayahs,
    List<MushafLine> lines,
    Size size,
    bool narrow,
  ) {
    final entries = _showFarshMargins
        ? _hameshEntries(ayahs)
        : const <HameshEntry>[];
    // The hamesh takes room beside the page only when it has notes; the
    // page otherwise has the whole width, and its text the largest size.
    final withHamesh = entries.isNotEmpty;
    final sides = widget.showHamesh;
    final usul = sides
        ? _usulNotes(
            [
              for (final l in lines)
                if (l is TextLine) ...l.words,
            ],
            widget.variants,
            widget.settings,
            widget.quran,
          )
        : const <_UsulGroup>[];
    final signature = [
      widget.page,
      widget.quran.edition,
      size.width,
      size.height,
      widget.settings.fontSize,
      for (final e in entries)
        '${e.ayah.number}:${e.word}:${e.readings.length}',
    ].join('|');
    if (signature != _splitFor) {
      // As measured before for this page and these readings: no second
      // build to measure it again.
      _split = _splits[signature];
      _splitFor = signature;
    }
    final split = _split ?? entries.length;
    final overflow = split < entries.length;

    const outer = 4.0, header = 22.0;
    final spanCount = lines.fold(0, (n, l) => n + l.span);
    final normalLine =
        (size.height -
            2 * outer -
            header -
            2 * OrnamentFrame.insetOf(_opening) -
            _PageFrame.numberHeight) /
        spanCount;
    // Less than two printed lines, without a second
    // height reduction when a margin overflows.
    // None: the page as tall as the screen, the usul below it, reached by
    // scrolling or by «الأصول» in its header (the user, 2026-12-06).
    const reserve = 0.0;
    assert(normalLine.isFinite);
    final pageHeight = size.height - reserve;
    // One outer margin, following the side of the printed page. The rest
    // of the width belongs to the mushaf, including on narrow phones.
    final marginWidth = withHamesh
        ? (size.width * 0.16).clamp(52.0, 104.0)
        : 0.0;
    final rightPage = widget.quran.isRightPage(widget.page);
    final rightWidth = rightPage ? marginWidth : 0.0;
    final leftWidth = rightPage ? 0.0 : marginWidth;
    final pageWidth = size.width - rightWidth - leftWidth;
    _reportHeaderMiddle(leftWidth + pageWidth / 2);
    // Full screen: no bands at the sides, the text has the whole width.
    // Printed: the frame out to the sheet's edge, in line with the tables
    // under it, the paper's 1 cm its only margin (the user, 2027-01-02).
    final across = OrnamentFrame.printThin != null ? 0.5 : outer;
    final textWidth =
        pageWidth - 2 * across - 2 * OrnamentFrame.sideInset(sides, _opening);
    final textHeight =
        pageHeight -
        2 * outer -
        header -
        2 * OrnamentFrame.insetOf(_opening) -
        _PageFrame.numberHeight;
    final mushafLines = MushafLines(
      lines: lines,
      centered: widget.quran.isCentered(widget.page),
      quran: widget.quran,
      wordBuilder: _word,
      onTapNearest: widget.onWordTap,
      onEndTap: widget.onAyahEndTap,
      display: _display,
      marker: _marker,
      basmala: _basmala,
      hafsScale: _pageQcf ? hafsInPrint : 1,
      partitionBand: sides ? OrnamentFrame.sideInset(sides, _opening) : null,
      partitionRight: widget.quran.isRightPage(widget.page),
      wordMarker: _nativeNumbering ? _wordMarker : null,
      wordGap: _wordGap,
      height: textHeight,
    );
    final first = ayahs.first;
    final page = Padding(
      padding: EdgeInsets.symmetric(
        vertical: outer,
        horizontal: sides ? across : 0,
      ),
      child: Column(
        children: [
          SizedBox(
            height: header,
            child: _PageHeader(
              juzKey: _juzName,
              surah: widget.quran.surah(first.surah).nameAr,
              juz: first.juz,
              // The usul are told below the page; the header points there.
              onUsul: usul.isEmpty ? null : _showUsul,
            ),
          ),
          Expanded(
            child: _PageFrame(
              squares: _riwayaStrip(),
              page: widget.page,
              opening: _opening,
              sides: sides,
              onNumberTap: widget.onPageNumberTap,
              child: mushafLines,
            ),
          ),
        ],
      ),
    );
    final usulBox = usul.isEmpty
        ? null
        : Padding(
            // Room under the last asl for the lamp, its light reaching it
            // (the user, 2026-12-09).
            padding: const EdgeInsets.fromLTRB(4, 1, 4, 6 + Lamp.height),
            child: _UsulBox(
              groups: usul,
              onTap: _openUsulReference,
              onGuide: _openUsulGuide,
              lampPanel: _usulLampPanel,
              evidence: _printEvidence ? _usulEvidenceOf : null,
              evidenceStar: _printEvidence ? _usulEvidenceStar : null,
            ),
          );
    // Printed with the evidence: each farsh of the page with its bayts, under
    // the usul and theirs (the user, 2026-12-18).
    final farshEvidence = !_printEvidence || entries.isEmpty
        ? null
        : Padding(
            key: const ValueKey('print-farsh-evidence'),
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'أدلة الفرش',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: MushafColors.green,
                  ),
                ),
                for (final e in entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: _EntryView(
                      entry: e,
                      onTap: _openReference,
                      compact: false,
                      scale: 1.1,
                      surahNames: [
                        for (final s in widget.quran.surahs) s.nameAr,
                      ],
                    ),
                  ),
              ],
            ),
          );
    if (!withHamesh) {
      if (usulBox == null) return _captured(page);
      return SingleChildScrollView(
        controller: _scroll,
        physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
        child: _captured(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                key: const ValueKey('mushaf-print'),
                height: pageHeight,
                child: page,
              ),
              usulBox,
            ],
          ),
        ),
      );
    }

    // Vertical position of each note: the middle of its word's line.
    final lineHeight = mushafLines.metrics(textWidth).lineHeight;
    // The printed line each word is on (a Shamarly header takes two).
    final lineOf = <int, int>{};
    var at = 0;
    for (final line in lines) {
      if (line is TextLine) {
        for (final (a, w) in line.words) {
          lineOf[VariantRepository.key(a.surah, a.number, w)] = at;
        }
      }
      at += line.span;
    }
    final top = outer + header + OrnamentFrame.insetOf(_opening);
    final shown = entries.sublist(0, split);
    final tops = [
      for (final e in shown)
        math.max(
          0.0,
          top +
              lineHeight * 0.5 +
              (lineOf[VariantRepository.key(
                        e.ayah.surah,
                        e.ayah.number,
                        e.word,
                      )] ??
                      0) *
                  lineHeight,
        ),
    ];

    return SingleChildScrollView(
      controller: _scroll,
      physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
      child: _captured(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: pageHeight,
              child: _MarginPage(
                page: SizedBox(
                  key: const ValueKey('mushaf-print'),
                  width: pageWidth,
                  height: pageHeight,
                  child: page,
                ),
                rightWidth: rightWidth,
                leftWidth: leftWidth,
                entries: shown,
                tops: tops,
                onTap: _openReference,
                onFit: (fit) => _setSplit(signature, fit),
              ),
            ),
            if (overflow)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 1, 4, 4),
                child: KeyedSubtree(
                  key: const ValueKey('bottom-notes'),
                  child: _HameshBox(
                    title: 'تتمة الهامش',
                    entries: entries.sublist(split),
                    onTap: _openReference,
                    columns: narrow ? 3 : 4,
                  ),
                ),
              ),
            ?usulBox,
            ?farshEvidence,
          ],
        ),
      ),
    );
  }

  bool get _printEvidence => widget.printStyle == PrintStyle.evidence;

  /// Printed with the evidence: which row shows each bayt, the first to
  /// cite it; anew for each page and size of the notes.
  final _claims = EvidenceClaims();

  @override
  void didUpdateWidget(MushafPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page ||
        oldWidget.printScale != widget.printScale ||
        oldWidget.printUsulBoost != widget.printUsulBoost ||
        oldWidget.printStyle != widget.printStyle) {
      _claims.clear();
      _ordering = 0;
    }
  }

  /// The frames left to watch the evidence's order in, after a build.
  int _ordering = 0;
  bool _watching = false;

  /// Printed with the evidence: after each frame drawn, the rows citing
  /// bayts put in the order they are read, and drawn again if that moves a
  /// number or a bayt.
  void _orderEvidence() {
    _ordering = 40;
    if (_watching) return;
    _watching = true;
    void after(Duration _) {
      if (!mounted || _ordering-- <= 0 || _claims.resolves >= 20) {
        _watching = false;
        return;
      }
      if (_claims.resolve(_readingRank)) setState(() {});
      WidgetsBinding.instance.addPostFrameCallback(after);
    }

    WidgetsBinding.instance.addPostFrameCallback(after);
  }

  /// Where [box] is read on the printed page: its sheet; above the two
  /// columns below (0), in the right one (1) or the left (2); then from the
  /// top down, and from the right.
  List<double>? _readingRank(RenderBox box) {
    final sheet = widget.captureKey?.currentContext?.findRenderObject();
    if (sheet is! RenderBox || !sheet.hasSize) return null;
    final at = box.localToGlobal(Offset.zero, ancestor: sheet);
    final high = sheet.size.width * _a4;
    var region = 0;
    RenderObject child = box;
    for (var o = box.parent; o != null && o != sheet; o = o.parent) {
      if (o is _RenderSheetFlow && o._columns > 1 && child is RenderBox) {
        region = 1 + o.columnOf(child);
        break;
      }
      if (o is _RenderEqualColumns) {
        var i = 0;
        for (
          var c = o.firstChild;
          c != null && c != child;
          c = o.childAfter(c)
        ) {
          i++;
        }
        region = 1 + i;
        break;
      }
      child = o;
    }
    return [(at.dy / high).floorToDouble(), region.toDouble(), at.dy, -at.dx];
  }

  /// The page opened in the app with the readers printed, shown as Hafs:
  /// a [PageLink] (the user, 2026-12-28).
  String get _pageLink => PageLink.of(
    widget.page,
    widget.settings.selected.where(widget.variants.available.contains),
  );

  /// The row of [readings]' bayts, as [_usulEvidenceOf] keys it.
  static ValueKey<String>? _usulEvidenceKey(List<Variant> readings) {
    final v = readings
        .where((v) => v.riwayaId != hafsId && v.rule != 'ayah_count')
        .firstOrNull;
    if (v == null) return null;
    return ValueKey(
      'print-usul-evidence:${v.surah}:${v.ayah}:${v.word}:'
      '${v.shownDescription}',
    );
  }

  /// Printed: a star by the readers of [readings], the numbers of the bayts
  /// they point at, shown before (the user, 2026-12-28).
  Widget? _usulEvidenceStar(List<Variant> readings) {
    final key = _usulEvidenceKey(readings);
    if (key == null) return null;
    return _EvidenceStar(
      claims: _claims,
      owner: key,
      size: 9 * _noteScale * (_printSmall ? 1.6 * widget.printUsulBoost : 1),
    );
  }

  /// An asl's row printed with its bayts under it, shown at once.
  Widget? _usulEvidenceOf(List<Variant> readings, double width) {
    final told = [
      for (final v in readings)
        // The ayahs' count is not of the two poems.
        if (v.riwayaId != hafsId && v.rule != 'ayah_count') v,
    ];
    if (told.isEmpty) return null;
    final v = told.first;
    final words = widget.quran.ayah(v.surah, v.ayah).words;
    if (v.word >= words.length) return null;
    // Printed small: drawn wider and shrunk to its cell, its bayts as small
    // as the rest.
    final k = _printSmall ? _evidenceShrink * widget.printUsulBoost : 1.0;
    final key = _usulEvidenceKey(readings)!;
    // Only «راجع دليل» to the bayts of the row just above: not again.
    if (_printEvidence && _claims.quiet(key)) return null;
    final evidence = _UsulEvidence(
      key: key,
      readers: told,
      word: words[v.word],
      after: words.skip(v.word + 1).toList(),
      surahNames: [for (final s in widget.quran.surahs) s.nameAr],
      hidden: false,
      width: width / k,
      claims: _printEvidence ? _claims : null,
      placeOf: (r) {
        final at = widget.quran.ayah(r.surah, r.ayah).words;
        return r.word < at.length
            ? (at[r.word], at.skip(r.word + 1).toList())
            : (words[v.word], words.skip(v.word + 1).toList());
      },
    );
    // A short bayt drawn larger, across its cell (the user, 2026-12-27).
    // No larger than the bayts of the largest size (the user, 2026-12-27:
    // «وضع حد اقصي لحجم الخط»).
    final grow = (_evidenceMost / k).clamp(1.0, 1.6);
    return k == 1 ? evidence : _shrunk(evidence, width, k, grow: grow);
  }

  /// The evidence printed small, by the notes' size.
  double get _evidenceShrink => _noteScale * 0.7;

  /// The most the usul's bayts grow to: a little over the largest size's.
  static const _evidenceMost = 0.7 * 0.7 * 1.15;

  /// [child] laid out [k] times as narrow as wide, [width], and shrunk to it.
  static Widget _shrunk(
    Widget child,
    double width,
    double k, {
    double grow = 1,
  }) => SizedBox(
    width: width,
    child: _Shrunk(k, grow: grow, child: child),
  );

  /// Scrolls down to the usul of the page.
  void _showUsul() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.maxScrollExtent,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  /// Called by the side hamesh after layout with how many notes fit.
  void _setSplit(String signature, int fit) {
    // Measured once; afterwards only fewer (a font loaded late makes the
    // notes taller), or the notes between the margin and the box below
    // would be shown in neither.
    if (signature != _splitFor || _split != null && fit >= _split!) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && signature == _splitFor && _split != fit) {
        if (_splits.length > 300) _splits.remove(_splits.keys.first);
        _splits[signature] = fit;
        setState(() => _split = fit);
      }
    });
  }

  /// The mushaf's manhaj of the riwaya shown, below its first pages when
  /// printed (the user, 2026-12-19).
  List<(Widget?, List<Widget>, Set<int>)> _manhajParts() {
    final manhaj = manhajOf(
      widget.settings.displayed,
      widget.settings.selected,
    );
    final parts = manhajOnPage(manhaj, widget.page);
    if (parts.isEmpty) return const [];
    final scale = _noteScale * 1.45;
    final ink = MushafColors.ink;
    final head = Container(
      color: const Color(0xFFE9DCC0),
      padding: EdgeInsets.symmetric(horizontal: 6 * scale, vertical: 3 * scale),
      child: Text(
        widget.page == 1 ? manhaj!.$1 : '${manhaj!.$1} (تتمة)',
        style: TextStyle(
          fontSize: 11 * scale,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF7A4B00),
        ),
      ),
    );
    return [
      (
        head,
        [
          for (final (title, words) in parts)
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 6 * scale,
                vertical: 2 * scale,
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$title: ',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF7A4B00),
                      ),
                    ),
                    TextSpan(text: words),
                  ],
                ),
                style: TextStyle(fontSize: 9 * scale, color: ink, height: 1.5),
              ),
            ),
        ],
        const <int>{},
      ),
    ];
  }

  Widget _flowingText(List<Ayah> ayahs, bool narrow) {
    final s = widget.settings;
    final scale = s.mode == DisplayMode.hamesh && narrow ? 0.8 : 1.0;
    final textStyle = TextStyle(
      fontFamily: 'Hafs',
      fontSize: s.fontSize * scale,
      height: 2.0,
      color: MushafColors.ink,
    );
    final blocks = <Widget>[];
    var spans = <InlineSpan>[];
    void flush() {
      if (spans.isEmpty) return;
      blocks.add(
        Text.rich(
          TextSpan(children: spans),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
          style: textStyle,
        ),
      );
      spans = [];
    }

    for (final ayah in ayahs) {
      if (ayah.number == 1) {
        flush();
        blocks.add(
          SurahBanner(title: 'سورة ${widget.quran.surah(ayah.surah).nameAr}'),
        );
        if (ayah.surah != 1 && ayah.surah != 9) {
          blocks.add(
            Text(
              widget.quran.basmala,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: textStyle,
            ),
          );
        }
      }
      _addAyah(ayah, spans);
    }
    flush();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: blocks,
    );
  }

  void _addAyah(Ayah ayah, List<InlineSpan> out) {
    final s = widget.settings;
    final selected = s.selected.where(widget.variants.isLoaded).toList();
    final replace = s.mode == DisplayMode.replace && selected.length == 1;
    void addEnd(int word) {
      final end = _wordMarker(ayah, word);
      if (end != null) out.add(TextSpan(text: '${end.text} '));
    }

    for (var w = 0; w < ayah.words.length; w++) {
      if (w == 0 && (ayah.rubStart != null || ayah.juzStart)) {
        out.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: PartitionMarker(
              key: ValueKey('partition:${ayah.surah}:${ayah.number}'),
              ayah: ayah,
              fontSize: s.fontSize,
            ),
          ),
        );
      }
      final m = _mark(ayah, w);
      final tap = _recognizer(ayah, w);
      final underline = m.mutashabih ? _mutashabihStyle : null;
      final source = s.displayed == null
          ? null
          : _displayWord(ayah, w, qcf: false)?.text ?? '';
      if (source == '') {
        if (_nativeNumbering) addEnd(w);
        continue;
      }
      final baseWord = source ?? ayah.words[w];

      // A reading given only as a description cannot replace the word.
      final replaceable = m.all.where((v) => v.canReplaceText);
      if (source == null && replace && replaceable.isNotEmpty) {
        final v = replaceable.first;
        if (v.word == w && v.text.isNotEmpty) {
          final shownHere = s.kinds.contains(v.kind);
          out.add(
            TextSpan(
              text: '${v.text} ',
              recognizer: tap,
              style: TextStyle(
                fontFamily: riwayaById(v.riwayaId).fontFamily ?? 'Hafs',
                color: shownHere ? ReadingColors.of(v) : null,
                backgroundColor: shownHere
                    ? ReadingColors.of(v).withAlpha(24)
                    : null,
              ),
            ),
          );
        }
        if (_nativeNumbering) addEnd(w);
        continue;
      }

      if (m.shown.every((v) => v.isMarginNote)) {
        out
          ..add(
            TextSpan(
              text: baseWord,
              recognizer: tap,
              style: (underline ?? const TextStyle()).copyWith(color: m.color),
            ),
          )
          ..add(const TextSpan(text: ' '));
        if (_nativeNumbering) addEnd(w);
        continue;
      }

      final color = m.color ?? MushafColors.ink;
      out.add(
        TextSpan(
          text: baseWord,
          recognizer: tap,
          style: (underline ?? const TextStyle()).copyWith(
            color: color,
            backgroundColor: color.withAlpha(28),
          ),
        ),
      );
      if (m.colors.length > 1 && s.mode != DisplayMode.inline) {
        out.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.top,
            child: _Dots(colors: m.colors),
          ),
        );
      }
      if (s.mode == DisplayMode.inline) {
        // Each distinct reading once, at the first word it covers.
        final seen = <String>{};
        for (final v in m.shown.where((v) => v.word == w)) {
          final text = v.marginText.isNotEmpty ? v.marginText : v.text;
          if (!seen.add(text)) continue;
          out.add(
            TextSpan(
              text: ' ${text.isEmpty ? '—' : text}',
              recognizer: tap,
              style: TextStyle(
                fontFamily: riwayaById(v.riwayaId).fontFamily ?? 'Hafs',
                fontSize: s.fontSize * 0.62,
                color: ReadingColors.of(v),
              ),
            ),
          );
        }
      }
      out.add(const TextSpan(text: ' '));
      if (_nativeNumbering) addEnd(w);
    }
    if (!_nativeNumbering) {
      out.add(TextSpan(text: '${arabicDigits(ayah.number)} '));
    }
  }

  /// A clear, solid line under the words a mutashabih shares.
  /// The soft highlight behind the words a mutashabih shares.
  static Color get _mutashabihGlow =>
      MushafColors.gold.withAlpha(MushafColors.isDark ? 70 : 60);

  static TextStyle get _mutashabihStyle =>
      TextStyle(backgroundColor: _mutashabihGlow);

  /// The selected riwayat's readings of a Hafs word, its colour (the qiraa's
  /// colour, or [MushafColors.multi] when several qiraat differ) and whether
  /// it belongs to a mutashabih.
  ({
    List<Variant> all,
    List<Variant> shown,
    List<Color> colors,
    Color? color,
    bool mutashabih,
  })
  _mark(Ayah ayah, int w) {
    final s = widget.settings;
    final r = _readingsAt(widget.variants, s, ayah, w);
    return (
      all: r.all,
      shown: r.shown,
      colors: r.colors,
      color: r.color,
      // Never printed: the PDF without the mutashabihat's highlight (the
      // user, 2026-12-18).
      mutashabih:
          s.showMutashabihat &&
          widget.captureKey == null &&
          widget.mutashabihat.isShared(ayah.surah, ayah.number, w),
    );
  }

  /// What a word shows on a printed line. When one riwaya is shown in full
  /// (replace), its reading takes the place of the Hafs word(s); readings
  /// given only as a description keep the Hafs word, with the imala sign
  /// under its letter when read with imala.
  ({String text, String font})? _display(Ayah ayah, int w) {
    final shown = _displayWord(ayah, w, qcf: _pageQcf);
    if (shown == null || shown.font.startsWith('QCF_')) return shown;
    // The mim after a mim al-jam' joined with its waw: not merged into it.
    final apart = withMimSilah(
      widget.variants,
      widget.settings.displayed,
      ayah,
      w,
      shown.text,
    );
    final text =
        const {
          null,
          'hisham',
          'ibn_dhakwan',
        }.contains(widget.settings.displayed)
        ? spacedAwa(apart)
        : apart;
    if (!(_letterReadings(ayah, w)?.any(_spacedImala) ?? false)) {
      return (text: text, font: shown.font);
    }
    return (text: spacedImalaSigns(text), font: shown.font);
  }

  /// The shown riwaya's own imala of word [w], whose sign is drawn.
  static Variant? _ownImala(Iterable<Variant> base, int w) => base
      .where(
        (v) =>
            v.word == w &&
            v.isImala &&
            !v.isStoppingTaqlil &&
            // Nor a stop's own imala (مُوسَى ٱلۡكِتَٰبَ، the feminine ha):
            // its letter coloured, no sign (the user, 2026-11-12).
            !v.stopOnly &&
            v.rule != 'imala_ha' &&
            !v.fathPreferred,
      )
      .firstOrNull;

  ({String text, String font})? _displayWord(
    Ayah ayah,
    int w, {
    required bool qcf,
  }) {
    final isYaqub = const {
      'ruways',
      'rawh',
    }.contains(widget.settings.displayed);
    // The big idgham drawn, Ya'qub's and al-Susi's: the first word's last
    // letter bare, the next one's first doubled, into the next ayah too
    // (فِيه هُّدٗى، ٱلرَّحِيم ۝ مَّلِكِ) (the user, 2026-11-26). Not one within
    // a word (خَلَقكُّمۡ), written by its own text, nor the next ayah's word
    // told with its first (noBand).
    final kabirDrawn = isYaqub || widget.settings.displayed == 'susi';
    bool pairKabir(Variant v, int at) =>
        v.word == at && v.rule == 'idgham_kabir' && v.text.isEmpty && !v.noBand;
    final ownKabir = kabirDrawn
        ? _baseAt(
            widget.variants,
            widget.settings,
            ayah,
            w,
          ).where((v) => pairKabir(v, w)).firstOrNull
        : null;
    final previousAyah = w > 0
        ? ayah
        : ayah.number > 1
        ? widget.quran.ayah(ayah.surah, ayah.number - 1)
        // Into the surah before, joined without the basmala (ٱلۡفَجۡر لَّمۡ،
        // القدر ٥ والبينة ١; the user, 2026-12-07).
        : ayah.surah > 1
        ? widget.quran.ayah(
            ayah.surah - 1,
            widget.quran.surahs[ayah.surah - 2].ayahCount,
          )
        : null;
    final previousWord = w > 0 ? w - 1 : (previousAyah?.words.length ?? 0) - 1;
    final previousKabir = kabirDrawn && previousAyah != null
        ? _baseAt(
            widget.variants,
            widget.settings,
            previousAyah,
            previousWord,
          ).where((v) => pairKabir(v, previousWord)).firstOrNull
        : null;
    final nextWord = w + 1 < ayah.words.length
        ? ayah.words[w + 1]
        : ayah.number < widget.quran.surahs[ayah.surah - 1].ayahCount
        ? widget.quran.ayah(ayah.surah, ayah.number + 1).words.first
        : '';
    // Abu 'Amr's separated madd short too, for both his narrators (إِلَّا
    // أَن; the user, 2026-11-27).
    final abuAmr = const {
      'duri_abuamr',
      'susi',
    }.contains(widget.settings.displayed);
    final shortMadd =
        (isYaqub || abuAmr) &&
        ((RegExp(r'^[ءأإؤئآ]').hasMatch(nextWord) &&
                withoutSeparatedMaddSign(ayah.words[w]) != ayah.words[w]) ||
            withoutJoinedSeparatedMaddSign(ayah.words[w]) != ayah.words[w] ||
            _baseAt(
              widget.variants,
              widget.settings,
              ayah,
              w,
            ).any(isYaqubSeparatedMadd));
    final stoppingMadd = _baseAt(
      widget.variants,
      widget.settings,
      ayah,
      w,
    ).where((v) => ruwaysHasratiMaddText(v, ayah.words[w]) != null).firstOrNull;
    // Hafs's kasra for two sakins before a hamzat wasl (بَلِ ٱدَّٰرَكَ) is a
    // sukun again when the riwaya shown reads a hamzat qat' (بَلۡ أَدۡرَكَ).
    final clashKasra =
        widget.settings.displayed != null &&
        w + 1 < ayah.words.length &&
        nextWord.startsWith('ٱ') &&
        RegExp(r'ِ[ۖ-ۭ]*$').hasMatch(ayah.words[w]) &&
        RegExp('^[أإآ]')
            .hasMatch(_writtenDisplayWord(ayah, w + 1, qcf: false)?.text ?? '');
    // Read without Hafs's sakt (مَّرۡقَدِنَاۜ): its small sin is not written.
    final noSakt =
        widget.settings.displayed != null &&
        _baseAt(widget.variants, widget.settings, ayah, w).any(
          (v) =>
              v.word == w &&
              v.rule == 'no_sakt' &&
              // Read with the sakt as one face (مَالِيَهۡۜ هَلَكَ): its small sin
              // kept (the user, 2026-12-07).
              !v.description.startsWith('بوجهين'),
        );
    // Without the sakt, its idgham (مَن رَّاقٖ، بَل رَّانَ): the first word's
    // last letter bare, the next word's first letter doubled.
    bool saktIdgham(Ayah a, int i) =>
        i >= 0 &&
        widget.settings.displayed != null &&
        _baseAt(widget.variants, widget.settings, a, i).any(
          (v) =>
              v.word == i &&
              v.rule == 'no_sakt' &&
              v.description.contains('إدغام') &&
              // Not its idgham when the sakt is the other face (مَالِيَهۡۜ هَلَكَ).
              !v.description.startsWith('بوجهين'),
        );
    final ownSaktIdgham = saktIdgham(ayah, w);
    final previousSaktIdgham = w > 0 && saktIdgham(ayah, w - 1);
    final shown = _writtenDisplayWord(
      ayah,
      w,
      qcf:
          qcf &&
          !clashKasra &&
          !noSakt &&
          !previousSaktIdgham &&
          !shortMadd &&
          stoppingMadd == null &&
          ownKabir == null &&
          previousKabir == null,
    );
    if (shown == null) return null;
    var text = shown.text;
    // A farsh of several words drawn here, the big idgham within it
    // (وَٱلنُّجُوم مُّسَخَّرَٰتٍ، النحل ١٢): both, each word by the farsh,
    // the idgham between them (the user, 2026-12-31).
    final rowParts = text.split(' ');
    if (ownKabir != null && rowParts.length > 1) {
      final pair = ruwaysKabirText(ownKabir, rowParts[0], rowParts[1]);
      if (pair != null) {
        rowParts[0] = pair.first;
        rowParts[1] = pair.second;
      }
      for (var i = 1; i + 1 < rowParts.length; i++) {
        final inner = _baseAt(
          widget.variants,
          widget.settings,
          ayah,
          w + i,
        ).where((v) => pairKabir(v, w + i)).firstOrNull;
        if (inner == null) continue;
        final p = ruwaysKabirText(inner, rowParts[i], rowParts[i + 1]);
        if (p == null) continue;
        rowParts[i] = p.first;
        rowParts[i + 1] = p.second;
      }
      text = rowParts.join(' ');
    } else if (ownKabir != null) {
      final nextAyah = w + 1 < ayah.words.length
          ? ayah
          : ayah.number < widget.quran.surahs[ayah.surah - 1].ayahCount
          ? widget.quran.ayah(ayah.surah, ayah.number + 1)
          : ayah.surah < widget.quran.surahs.length
          ? widget.quran.ayah(ayah.surah + 1, 1)
          : null;
      if (nextAyah != null) {
        final nextW = nextAyah == ayah ? w + 1 : 0;
        final following =
            _writtenDisplayWord(nextAyah, nextW, qcf: false)?.text ??
            nextAyah.words[nextW];
        text = ruwaysKabirText(ownKabir, text, following)?.first ?? text;
        // The Name's ha merged, its vowel gone (ٱللّه هُّوَ): the shadda alone
        // over the lam, not the fatha the font draws without the vowel (the
        // user, 2026-12-01); its small alif fell onto the ha's middle (the
        // user, 2026-12-03).
        text = text.replaceFirst(
          RegExp(
            '^(ٱلل)(?:َّ|َّ)'
            r'(?=ه[ۖ-ۭ]*$)',
          ),
          'ٱللّ',
        );
        // Nor the pause sign over it, the two words joined (the user,
        // 2026-12-07).
        if (text.startsWith('ٱللّ')) {
          text = text.replaceFirst(RegExp(r'(?<=ه)[ۖ-ۜ]+$'), '');
        }
      }
    }
    if (previousKabir != null && previousAyah != null) {
      final previous =
          _writtenDisplayWord(previousAyah, previousWord, qcf: false)?.text ??
          previousAyah.words[previousWord];
      text = ruwaysKabirText(previousKabir, previous, text)?.second ?? text;
    }
    if (noSakt) text = text.replaceAll('ۜ', '');
    if (ownSaktIdgham) text = text.replaceFirst(RegExp(r'[ْۡ](?=[ۖ-ۜ]*$)'), '');
    if (previousSaktIdgham && !RegExp('^.ّ').hasMatch(text)) {
      text = '${text[0]}ّ${text.substring(1)}';
    }
    if (clashKasra) text = text.replaceFirst(RegExp(r'ِ(?=[ۖ-ۭ]*$)'), 'ۡ');
    if (stoppingMadd != null) {
      return (
        text: ruwaysHasratiMaddText(stoppingMadd, text)!,
        font: shown.font,
      );
    }
    return (
      text: shortMadd
          ? withoutJoinedSeparatedMaddSign(withoutSeparatedMaddSign(text))
          : text,
      font: shown.font,
    );
  }

  /// A word as typed, its final ya with or without dots one letter (فِى، فِي).
  static String _typedAlike(String word) =>
      word.replaceAll(RegExp('ى(?!ٰ)'), 'ي');

  ({String text, String font})? _writtenDisplayWord(
    Ayah ayah,
    int w, {
    required bool qcf,
  }) {
    final s = widget.settings;
    final source = widget.variants.sourceTextAt(
      s.displayed,
      ayah.surah,
      ayah.number,
      w,
    );
    final base = _baseAt(widget.variants, s, ayah, w);
    if (source != null &&
        s.displayed == 'warsh' &&
        _ruwaysTasheelAt(ayah, w) != null) {
      return (text: ayah.words[w], font: 'Hafs');
    }
    // «ٱلَّٰٓـِٔي» of Warsh as of Abu Ja'far, its row's rasm, not his text's.
    final last = base
        .where((v) => v.word == w && v.rule == 'hamza_mutatarrif')
        .firstOrNull;
    if (source != null && last != null && last.text.isNotEmpty) {
      return (text: last.text, font: 'Hafs');
    }
    // «ٱلۡهُدَى ٱاتِنَا» of Warsh as of Abu Ja'far and al-Susi, its row's rasm
    // (the user, 2026-11-29).
    final waslIbdal = base
        .where(
          (v) =>
              v.word == w &&
              v.rule == 'ibdal_single' &&
              v.text.startsWith('ٱا'),
        )
        .firstOrNull;
    if (source != null && waslIbdal != null) {
      return (text: waslIbdal.text, font: 'Hafs');
    }
    // A word of the riwaya's own text read as Hafs's, no reading on it: the
    // print's glyph (the user, 2026-11-21: Warsh's page too in the Madinah
    // print, the editable font only where it differs).
    final glyph = qcf ? (ayah.glyphs?[w]) : null;
    if (source != null &&
        glyph != null &&
        glyph.isNotEmpty &&
        // Not a glyph drawn for two words.
        (w + 1 >= ayah.words.length || ayah.glyphs![w + 1].isNotEmpty) &&
        source.isNotEmpty &&
        _typedAlike(source) == _typedAlike(ayah.words[w]) &&
        !base.any((v) => v.word <= w && w < v.word + v.count) &&
        _ownImala(base, w) == null &&
        _replacementAt(ayah, w) == null &&
        _letterReadings(ayah, w) == null &&
        _waslDammColor(ayah, w) == null &&
        !(w > 0 && _waslDammColor(ayah, w - 1) != null) &&
        _haDamirBefore(ayah, w) == null &&
        !_idghamAcrossAyah(ayah, w)) {
      return (text: glyph, font: QcfFonts.family(widget.page));
    }
    if (source != null) {
      final marked = base
          .map((v) => hamzaPairMaddText(v, source))
          .whereType<String>()
          .firstOrNull;
      if (source.isEmpty) return null;
      // Warsh's complete text writes يَٰعِبَادِے with the ya in the word's body.
      var written = base.any((v) => v.word == w && v.rule == 'ya_zaida')
          ? withSmallYa(marked ?? source)
          : marked ?? source;
      // Warsh's taqlil in his own text: the diamond, not the imala's dot
      // (the user, 2026-11-29); not the sign under the wasl alif begun with
      // kasra (اِ۪سْتَو۪ىٰ).
      if (s.displayed == 'warsh' &&
          base.any(
            (v) =>
                v.word == w &&
                v.isImala &&
                !v.fathPreferred &&
                v.description.contains('تقليل'),
          )) {
        written = warshTaqlil(written);
      }
      return (text: written, font: 'Hafs');
    }
    // The riwaya shown in place of Hafs: its reading takes the place of the
    // Hafs word(s).
    final firstRow = base.where((v) => v.canReplaceText).firstOrNull;
    // Two rows from this word, the shorter first (Khalaf's «ءَأَعۡجَمِيّٞ» and
    // his idgham «ءَأَعۡجَمِيّٞ وَّعَرَبِيّٞ», فصلت ٤٤): the longer drawn, the
    // word after it not lost, its first words the shorter's (the user,
    // 2026-12-01).
    final longest = firstRow == null || firstRow.word != w
        ? null
        : base
              .where((r) => r.canReplaceText && r.word == w)
              .reduce((a, b) => b.count > a.count ? b : a);
    final shorter =
        longest != null &&
            longest.count > firstRow!.count &&
            firstRow.text.isNotEmpty &&
            longest.text.split(' ').length == longest.count &&
            firstRow.text.split(' ').length == firstRow.count
        ? firstRow
        : null;
    final first = shorter != null ? longest : firstRow;
    // The farsh drawn with Khalaf's sakt on it, its own row without the sign
    // so the hamesh tells it with Khallad's (يُؤَدِّهۡۜ; the user, 2026-11-18).
    final v =
        (first != null && first.word == w && first.kind == VariantKind.farsh
            ? base
                  .where(
                    (r) =>
                        r.word == w &&
                        r.isSakt &&
                        r.canReplaceText &&
                        r.text.replaceAll('ۜ', '') == first.text,
                  )
                  .firstOrNull
            : null) ??
        first ??
        // Their separated madd short, written without Hafs's sign (يُؤَدِّهِۦ
        // إِلَيۡكَ، مَا أُوتِيتُمۡ): no colour nor note, the word as it is read.
        (_ashabSilah.contains(s.displayed)
            ? widget.variants
                  .at([s.displayed!], ayah.surah, ayah.number, w)
                  .where((v) => v.word == w && v.isQasr && v.text.isNotEmpty)
                  .firstOrNull
            : null);
    // A farsh of several words with Khalaf's idgham into one of them, that
    // word drawn alone (at a line's head, وَّغَيۡرِ of «صِنۡوَانٖ وَّغَيۡرِ», الرعد ٤):
    // the idgham's word, its letter doubled (the user, 2026-11-24).
    final into = v != null && v.kind == VariantKind.farsh && v.word < w
        ? base
              .where(
                (r) =>
                    r.rule == 'idgham_bila_ghunna' &&
                    r.canReplaceText &&
                    r.count == 2 &&
                    r.word == w - 1 &&
                    r.text.split(' ').length == 2,
              )
              .firstOrNull
        : null;
    if (into != null) return (text: into.text.split(' ')[1], font: 'Hafs');
    if (v != null) {
      // A chain of Khalaf's idgham (ظُلُمَٰتٞ وَّرَعۡدٞ، وَرَعۡدٞ وَّبَرۡقٞ): the row
      // that starts on a word already drawn with the one before it draws its
      // own words after that one, not none (the user, 2026-11-16).
      if (v.word != w && v.word < w && v.text.isNotEmpty) {
        final parts = v.text.split(' ');
        final drawnBefore = _baseAt(widget.variants, s, ayah, v.word).any(
          (r) =>
              r.canReplaceText &&
              r.word < v.word &&
              r.word + r.count - 1 >= v.word &&
              r.word + r.count - 1 < w,
        );
        if (drawnBefore && parts.length == v.count) {
          // Its own imala sign too (جَمِيعٗا وَّلَقَد جَّ۪آءَتۡهُمۡ, the user,
          // 2026-11-19).
          final imala = _ownImala(base, w);
          return (
            text: imala == null
                ? parts[w - v.word]
                : _signed(
                    imala,
                    parts[w - v.word],
                    imala.text.isEmpty ? null : imala.text,
                  ),
            font: 'Hafs',
          );
        }
      }
      if (v.word != w || v.text.isEmpty) return null;
      if (const {'ruways', 'rawh'}.contains(s.displayed) &&
          _replacementAt(ayah, w) != null) {
        return (text: ayah.words[w], font: 'Hafs');
      }
      // «يَٰصَٰلِحُ ٱئۡتِنَا»: Hafs's word, its hamza under the mark of the waw,
      // its seat a ya with its dots, as Warsh's «ٱيتِنَا».
      if (v.rule == 'ibdal_single' &&
          RegExp('^ٱ[وي]').hasMatch(v.text) &&
          _replacementAt(ayah, w) != null) {
        return (text: ayah.words[w].replaceFirst('ئ', 'ي'), font: 'Hafs');
      }
      if (_dadAsZa(ayah, w) != null) {
        return (text: ayah.words[w], font: 'Hafs');
      }
      var text = withNaqlVowel(v.text, ayah.words[w]);
      if (shorter != null && identical(v, first)) {
        text = [
          ...shorter.text.split(' '),
          ...text.split(' ').skip(shorter.count),
        ].join(' ');
      }
      // Its own word read with imala: the sign under it too, as under
      // Hafs's words (al-Kisa'i's «فَنَادَ۪ىٰهُ»); each word of a row of two
      // under its own (Khalaf al-'Ashir's «قَد جَّآءَ۪كُمُ»: the idgham of the
      // first, the imala of the second, the user, 2026-11-14).
      final parts = text.split(' ');
      if (v.count > 1 && parts.length == v.count) {
        for (var i = 0; i < parts.length; i++) {
          final at = i == 0 ? base : _baseAt(widget.variants, s, ayah, w + i);
          // A word of the row read with its own ibdal: drawn with it, its
          // first letter doubled still (al-Susi's «قَد جِّيتُكُم»; the user,
          // 2026-11-27), its usul each told apart.
          final ibdal = i == 0
              ? null
              : at
                    .where(
                      (r) =>
                          r.word == w + i &&
                          r.count == 1 &&
                          // Or its big idgham within it (وَلَقَد صَّدَقكُّمُ).
                          const {
                            'ibdal_single',
                            'idgham_kabir',
                          }.contains(r.rule) &&
                          r.text.isNotEmpty,
                    )
                    .firstOrNull;
          if (ibdal != null) {
            final doubled = RegExp(r'^.[ً-ْ]*ّ').hasMatch(parts[i]);
            parts[i] = doubled && !RegExp(r'^.[ً-ْ]*ّ').hasMatch(ibdal.text)
                ? '${ibdal.text[0]}ّ${ibdal.text.substring(1)}'
                : ibdal.text;
          }
          if (_ownImala(at, w + i) case final imala?) {
            parts[i] = _signed(
              imala,
              parts[i],
              imala.text.isEmpty ? null : imala.text,
            );
          }
        }
        text = parts.join(' ');
      } else if (_ownImala(base, w) case final imala?) {
        text = _signed(imala, text, imala.text.isEmpty ? null : imala.text);
      }
      return (
        text: _easedOnHafs.contains(s.displayed)
            ? _easedAsHafs(text, ayah.words[w], v.kind == VariantKind.hamza)
            : text,
        font: 'Hafs',
      );
    }
    // Drawn with the word before.
    if (glyph != null && glyph.isEmpty) return null;
    // The sign is the shown riwaya's own: a riwaya of the hamesh shades the
    // word, never marks Hafs's letters (the user, 2026-11-12).
    final imala = _ownImala(base, w);
    // The page font has no imala sign to add: such a word is drawn in the
    // Hafs font, with the sign under the letters the reading marks.
    if (imala != null) {
      return (text: _signed(imala, ayah.words[w], imala.text), font: 'Hafs');
    }
    if (_replacementAt(ayah, w) != null || _ruwaysTasheelAt(ayah, w) != null) {
      return (text: ayah.words[w], font: 'Hafs');
    }
    // Nor letters coloured apart.
    if (_letterReadings(ayah, w) != null ||
        _waslDammColor(ayah, w) != null ||
        w > 0 && _waslDammColor(ayah, w - 1) != null ||
        _haDamirBefore(ayah, w) != null ||
        // The other word of two hamzas, its hamza coloured.
        _pairHamzaAt(ayah, w, ayah.words[w]) != null ||
        _idghamAcrossAyah(ayah, w)) {
      return (text: ayah.words[w], font: 'Hafs');
    }
    if (glyph != null) return (text: glyph, font: QcfFonts.family(widget.page));
    return (text: ayah.words[w], font: 'Hafs');
  }

  /// General rules with a specific letter to colour. Compound hamza and
  /// silah readings keep both colours instead of a comparison rawi's colour.
  List<Variant>? _letterReadings(Ayah ayah, int w) {
    final s = widget.settings;
    final own = _baseAt(widget.variants, s, ayah, w);
    // Two words drawn as one by Khalaf's idgham (أَن يُّغَلَّ): the farsh of
    // the second too, in its colour on its letters (the user, 2026-11-18).
    final joined = own.any(
      (v) =>
          v.word == w &&
          v.count == 2 &&
          v.rule == 'idgham_bila_ghunna' &&
          v.canReplaceText,
    );
    final base = own;
    final next = joined && w + 1 < ayah.words.length
        ? [
            ..._readingsAt(
              widget.variants,
              s,
              ayah,
              w + 1,
            ).shown.where((v) => v.word == w + 1 && !v.isUsul),
            // And its own imala (وَلِيّٗا وَّكَفَىٰ: the fa green under its
            // sign, the user, 2026-11-19), where the two are drawn as one; not
            // in a chain, the second drawn on its own (وَرَحۡمَةٗ وَّبُشۡرَىٰ).
            if ((_writtenDisplayWord(ayah, w, qcf: false)?.text ?? '').contains(
              ' ',
            ))
              ..._baseAt(widget.variants, s, ayah, w + 1).where(
                (v) =>
                    v.word == w + 1 &&
                    (_ownImala([v], w + 1) != null ||
                        // And its ishmam (مُكَآءٗ وَّتَصۡدِيَةٗ: the sad in the
                        // ishmam's colour, the user, 2026-11-20), its sakt
                        // (وَّمَتَٰعٌۜ) and its ha's damma (وُّجُوهِهُمُ).
                        v.isUsul &&
                            const {
                              'ishmam_sad',
                              'ishmam',
                              'sakt',
                              'ha_damir',
                            }.contains(v.rule) &&
                            !v.stopOnly ||
                        // And its stop on the hamza, the hamza purple
                        // (فِرَٰشٗا وَّٱلسَّمَآءَ; the user, 2026-11-24).
                        v.rule == 'hisham_waqf'),
              ),
          ]
        : const <Variant>[];
    final readings =
        [
              ...next,
              // And the shown riwaya's own farsh read with imala (يَٰبُشۡرٰ۪يَ).
              ...base.where(
                (v) =>
                    !_readByAll(widget.variants, s, ayah, w, v) &&
                    (v.isUsul ||
                        v.isImala && _farshImala(v) ||
                        _shadedFarsh(v)),
              ),
              ..._readingsAt(widget.variants, s, ayah, w).shown,
            ]
            .where(
              (v) =>
                  (v.word == w ||
                      _shadedFarsh(v) ||
                      // A farsh of two words over this one, drawn apart
                      // (تَكُن فِتۡنَتُهُمۡ for Hamza's «يَكُن فِتۡنَتَهُمۡ»): its
                      // letters in the farsh colour beside the sakt (the user,
                      // 2026-11-19).
                      !v.isUsul && v.word < w && v.word + v.count > w ||
                      // The next word's first letter of Khalaf's idgham, and
                      // of the big idgham (the user, 2026-11-27).
                      v.rule == 'idgham_bila_ghunna' ||
                      v.rule == 'idgham_kabir' ||
                      // And of the small idgham of two words (لِّمَن، مَّن).
                      v.rule == 'idgham_saghir' &&
                          v.count == 2 &&
                          v.word == w - 1 ||
                      next.contains(v)) &&
                  !v.isMarginNote &&
                  !isRoutineMadd(v) &&
                  showYaqubMimExample(v, ayah.words[v.word]) &&
                  _showYaIdafa(v, ayah, widget.variants, s) &&
                  s.kinds.contains(v.kind),
            )
            .toList();
    bool targeted(Variant v) => _targetedAsl(v);
    final lexical = readings.any((v) => !v.isUsul);
    // The sakt before the hamza colours the word over any other asl
    // (عَلَيۡهُمۡۜ with its ha's damma; the user, 2026-11-18).
    final sakt = readings.any(
      (v) => v.isUsul && v.isSakt && v.description.contains('قبل الهمز'),
    );
    if (readings.isEmpty ||
        !sakt &&
            readings.any((v) => v.isUsul && !targeted(v)) &&
            // An asl of the whole word with one of a letter's own (Hamza's
            // «ءَاتَىٰنِيۡ», its ya quiet and its ta leaned): the word in the
            // first's colour, that letter in its own (the user, 2026-11-24).
            !readings.any(_letterAsl) ||
        // A farsh word alone is coloured whole; with a rule of its own
        // (نُوتِيهِمُ: its ibdal; وَٱلنَّبِيٓـِٕۧنَ: its badal) the rule's letter
        // takes the rule's colour, the rest the farsh colour.
        lexical &&
            !readings.any(
              (v) => v.isUsul || v.isImala && _farshImala(v) || _shadedFarsh(v),
            )) {
      return null;
    }
    // Tarqiq, taghliz and imala colour their letter alone, the rest of the
    // word in ink, or in the colour of its farsh (the whole word glows when
    // differences are alerted).
    return readings;
  }

  /// An asl drawn on one letter by its sign or colour: the imala, the
  /// ishmam, the tarqiq and taghliz, the lin's hamza, the badal.
  bool _letterAsl(Variant v) =>
      v.isUsul &&
      (v.isImala && !v.fathPreferred ||
          v.rule == 'ishmam' ||
          v.rule == 'ishmam_sad' ||
          v.isTarqiqOrTaghliz ||
          v.isLinHamz ||
          v.isBadal);

  /// An asl coloured on its own letters, not the whole word.
  bool _targetedAsl(Variant v) =>
      v.isUsul &&
      (v.isBadal ||
          v.rule == 'ishmam' ||
          v.rule == 'ishmam_sad' ||
          v.rule == 'ya_zaida' ||
          v.isLinHamz ||
          v.isImala && !v.fathPreferred ||
          v.isTarqiqOrTaghliz ||
          _naqlKind(v) != null ||
          isWarshRabbahuMadd(v) ||
          isWarshAnaMadd(v) ||
          v.rule == 'ikhfa' ||
          v.rule == 'first_sakin' ||
          // The stop on the hamza: its hamza alone (يَأۡمُرُكُم، not the
          // whole word; the user, 2026-11-18), the word's other letters left
          // to their rules (the nun of «أَن يَّكۡفُرُواْ»).
          v.rule == 'hisham_waqf' ||
          // The ha of the kinaya and the mim of the plural: their letter
          // alone (عَلَيۡهُمۡ's ha; the user, 2026-11-18).
          const {'ha_damir', 'mim_jam', 'ha_silah'}.contains(v.rule) ||
          RegExp('همز|تسهيل|صلة|إدغام|ادغام').hasMatch(v.description));

  Variant? _replacementAt(Ayah ayah, int w) =>
      !const {'warsh', 'ruways', 'rawh'}.contains(widget.settings.displayed) &&
          // Ashab al-Silah's ibdal too, in Warsh's circle (ٱلسُّفَهَآءُ أَلَآ).
          !_ashabSilah.contains(widget.settings.displayed) &&
          // Abu 'Amr's alike: a waw in a circle over the second hamza (the
          // user, 2026-11-26).
          !const {'duri_abuamr', 'susi'}.contains(widget.settings.displayed)
      ? null
      : [
              ..._baseAt(widget.variants, widget.settings, ayah, w),
              ..._readingsAt(widget.variants, widget.settings, ayah, w).shown,
            ]
            .where(
              (v) =>
                  v.word == w &&
                  v.riwayaId == widget.settings.displayed &&
                  v.hamzaReplacement != null &&
                  widget.settings.kinds.contains(v.kind),
            )
            .firstOrNull;

  /// The displayed riwaya reads the word's dad as a za' (بِظَنِينٖ for
  /// بِضَنِينٖ): the index of that letter, written as the rasm's dad with a
  /// small za' over it.
  int? _dadAsZa(Ayah ayah, int w) {
    if (widget.settings.displayed == null) return null;
    final v = _baseAt(
      widget.variants,
      widget.settings,
      ayah,
      w,
    ).where((v) => v.word == w && v.count == 1 && v.canReplaceText).firstOrNull;
    if (v == null) return null;
    final hafs = lettersOf(ayah.words[w]), own = lettersOf(v.text);
    if (hafs.length != own.length) return null;
    int? at;
    for (var i = 0; i < hafs.length; i++) {
      if (hafs[i][0] == own[i][0]) continue;
      if (at != null || hafs[i][0] != 'ض' || own[i][0] != 'ظ') return null;
      at = i;
    }
    return at;
  }

  /// Ruways's eased hamza, and Warsh's second hamza of two words (شُهَدَآءَ
  /// إِذۡ), drawn on Hafs's hamza with the circle; Warsh's own text writes it
  /// as a bare alif.
  Variant? _ruwaysTasheelAt(Ayah ayah, int w) =>
      !const {'ruways', 'warsh'}.contains(widget.settings.displayed)
      ? null
      : _baseAt(widget.variants, widget.settings, ayah, w)
            .where(
              (v) =>
                  v.word == w &&
                  (widget.settings.displayed == 'warsh'
                      // Not where his text writes the ibdal face (ٱلسَّمَآءَ آن).
                      ? v.rule == 'tasheel_pair' &&
                            !v.usulWays.any((w) => w.contains('إبدال'))
                      : const {
                          'tasheel_word',
                          'tasheel_pair',
                        }.contains(v.rule)) &&
                  v.description.contains('تسهيل') &&
                  widget.settings.kinds.contains(v.kind),
            )
            .firstOrNull;

  (int, String)? _easedHamzaAt(Ayah ayah, int w, String drawn) =>
      _easedOnHafs.contains(widget.settings.displayed) ||
          // Another reader's eased hamza on its seat with the same mark
          // (أبو عمرو «أَٰئِ۬نَّكُمۡ», the user, 2026-11-20).
          !const {'ruways', 'warsh'}.contains(widget.settings.displayed) &&
              RegExp('[ءؤئ][َُِ]?۬').hasMatch(drawn)
      ? _easedHamzaDot(
          drawn,
          ayah.words[w],
          initial: _baseAt(
            widget.variants,
            widget.settings,
            ayah,
            w,
          ).any((v) => v.word == w && _easesFirstHamza(v)),
        )
      : null;

  /// [text] in parts, each affected letter in the colour of its rule.
  List<(String, Color?)>? _letterParts(Ayah ayah, int w, String text) {
    final readings = _letterReadings(ayah, w);
    if (readings == null) return null;
    final letters = lettersOf(text);
    final colors = <int, Color>{};
    final priorities = <int, int>{};
    // The shown riwaya's own farsh is its text: in ink, unless compared.
    final farshColor = ReadingColors.ofReadings(
      readings
          .where(
            (v) =>
                !v.isUsul &&
                (v.riwayaId != widget.settings.displayed || _shadedFarsh(v)),
          )
          .toList(),
    );
    // وَعَذَابٍ before the next ayah's ٱرۡكُضۡ: its last letter with the tanween
    // alone, and the alif the tanween may stand on (مَحۡظُورًا، مَحْظُوراً).
    final tanweenColor = readings.any(_tanweenDamm) ? farshColor : null;
    if (farshColor != null && tanweenColor == null) {
      // Two words drawn as one (Khalaf's «كَثِيرٞ وَّمَنَٰفِعُ»): the farsh's
      // colour on its own word's letters alone (the user, 2026-11-18).
      final farshWords = {
        for (final v in readings)
          if (!v.isUsul)
            for (var k = v.word; k < v.word + v.count; k++) k,
      };
      var at = w;
      for (var i = 0; i < letters.length; i++) {
        if (letters[i].trim().isEmpty) {
          at++;
          continue;
        }
        if (farshWords.contains(at) || !text.contains(' ')) {
          colors[i] = farshColor;
        }
      }
    } else if (tanweenColor != null) {
      final at = letters.lastIndexWhere(_tanweenMark.hasMatch);
      final from = at > 0 && letters[at].startsWith('ا') ? at - 1 : at;
      for (var i = from; from >= 0 && i < letters.length; i++) {
        colors[i] = tanweenColor;
      }
    }
    // An asl of the whole word beside one of a letter's own (Hamza's
    // «ءَاتَىٰنِيۡ»): the word in the first's colour, the letter's rule marked
    // over it below (the user, 2026-11-24).
    final wholeAsl = readings
        .where((v) => v.isUsul && !_targetedAsl(v) && !v.isSakt)
        .toList();
    if (wholeAsl.isNotEmpty &&
        readings.any(_letterAsl) &&
        !readings.any((v) => v.isUsul && v.isSakt)) {
      // The colour the whole word had (of all its rules), kept.
      final color = ReadingColors.ofReadings(readings);
      for (var i = 0; color != null && i < letters.length; i++) {
        if (letters[i].trim().isNotEmpty) colors.putIfAbsent(i, () => color);
      }
    }
    // The sakt before the hamza (the user, 2026-11-18): its letters alone in
    // red, over any other rule. Within the word (ٱلۡۜأَرۡضِ، شَيۡۜءٍ), the
    // quiet letter and the hamza after it; at its end (عَذَابٌۜ، خَلَوۡاْۜ), the
    // last letter, the next word colouring its hamza. The rest keeps the
    // colour of its own rule, or the ink.
    final saktRow = readings
        .where(
          (v) => v.isUsul && v.isSakt && v.description.contains('قبل الهمز'),
        )
        .firstOrNull;
    final saktAt = <int>{};
    if (saktRow != null) {
      // Where the sign stands: in the shown text, or the row's own.
      var signed = letters;
      if (!text.contains('ۜ')) {
        final own = lettersOf(saktRow.text);
        if (own.length == letters.length) signed = own;
      }
      for (final (i, l) in signed.indexed) {
        if (!l.contains('ۜ')) continue;
        // The round sukun's alif or the tanween's (خَلَوۡاْۜ، عِوَجَاۜ): the
        // letter before it.
        final alif = l.startsWith('ا') && i > 0;
        saktAt.add(alif ? i - 1 : i);
        if (alif) saktAt.add(i);
        // The tanween's alif after the sign (قَلِيلًۜا): with its letter.
        if (i + 2 == signed.length && signed[i + 1].startsWith('ا')) {
          saktAt.add(i + 1);
        }
        if (i + 1 < signed.length &&
            RegExp('^[ءأإآؤئ]|^ـ?ٔ').hasMatch(signed[i + 1])) {
          saktAt.add(i + 1);
        }
      }
    }
    var priority = 0;
    (int, Color)? zaida;
    // The eased hamza's dot after a naql's alif (اَ۟لَٰهٞ): apart from the alif.
    Color? easedDot;
    // رَبَّهُۥٓ: the small waw and the madd sign, apart from the ha.
    Color? smallWaw;
    // The ishmam's dot over its letter.
    final ishmamAt = <int, Color>{};
    void mark(int? i, Color color, {bool badal = false}) {
      if (i == null || i < 0 || i >= letters.length) return;
      final rank = priority * 2 + (badal ? 1 : 0);
      if (rank < (priorities[i] ?? -1)) return;
      colors[i] = color;
      priorities[i] = rank;
    }

    // The letters a reading's imala falls on: those with the sign, or, in a
    // text without it (Hafs's word, a riwaya of the hamesh read with imala:
    // طُغۡيَٰنِهِمۡ), where the sign would go: that letter alone coloured, as
    // the qaf of a reading's ishmam (the user, 2026-11-12).
    Iterable<int> imalaLetters(Variant v) {
      // A stop's own imala, its letters by its own text (رَ۪ءَ۪ا ٱلۡقَمَرَ: the
      // hamza too, beside the joining's ra; the user, 2026-11-19).
      final own = v.stopOnly && v.text.contains(imalaSign)
          ? lettersOf(v.text)
          : null;
      if (own != null && own.length == letters.length) {
        return [
          for (final (i, l) in own.indexed)
            if (l.contains(imalaSign)) i,
        ];
      }
      // Warsh's own text with the taqlil's diamond (the user, 2026-11-29).
      final signed = text.contains(imalaSign) || text.contains(taqlilSign)
          ? letters
          : lettersOf(withImalaSign(text, v.text));
      if (signed.length != letters.length) return const [];
      return [
        for (final (i, l) in signed.indexed)
          if (l.contains(imalaSign) || l.contains(taqlilSign))
            i
          // A letter leaned by one face of two, coloured with no dot: the
          // combining grapheme joiner after it (كٓهي͏عٓصٓ's ya, Abu 'Amr; the
          // user, 2026-12-03).
          else if (i > 0 && l.contains('͏'))
            i - 1,
      ];
    }

    for (final v in readings) {
      priority = v.riwayaId == widget.settings.displayed ? 1 : 0;
      if (!v.isUsul) {
        // A farsh word read with imala: its letter green, in the farsh's
        // colour.
        if (v.isImala && _farshImala(v)) {
          for (final i in imalaLetters(v)) {
            if (!letters[i].startsWith('ا')) mark(i, MushafColors.green);
          }
        }
        continue;
      }
      // The sakt's letters told above, after every other rule.
      if (identical(v, saktRow)) continue;
      // The stop on the hamza: the hamza it falls on. After a separated
      // sakin (بَلۡ أَحۡيَآءٌ) the word's first; else every hamza after it
      // (يَأۡمُرُكُم، وَٱلۡأَرۡضِ، ٱلسَّمَآءِ، أُوْلَٰٓئِكَ's second).
      if (v.rule == 'hisham_waqf') {
        final hamza = RegExp('^ـ?[ءأإآؤئ]|ٔ|ٕ');
        // Within its own word, of two drawn as one (بِنَآءٗ وَّأَنزَلَ).
        var from = 0, to = letters.length;
        if (text.contains(' ')) {
          final space = letters.indexWhere((l) => l.trim().isEmpty);
          if (v.word == w) {
            to = space;
          } else {
            from = space + 1;
          }
        }
        if (v.usulKind == 'الوقف على الساكن المفصول') {
          // The word's first letter, after the idgham's doubled waw too.
          var at = from;
          if (at < to && !hamza.hasMatch(letters[at]) && v.word != w) at++;
          if (at < to && hamza.hasMatch(letters[at])) {
            mark(at, ReadingColors.of(v));
          }
        } else {
          for (var i = from + 1; i < to; i++) {
            if (hamza.hasMatch(letters[i])) mark(i, ReadingColors.of(v));
          }
        }
        continue;
      }
      // The ha's damma (عَلَيۡهُمۡ): the ha, in the colour of its chapter.
      // The plural's mim (عَلَيۡهِمُ ٱلذِّلَّةُ): the mim. «الهاء الثانية
      // والميم» (بِهِمُ ٱلۡأَسۡبَابُ): both.
      if (const {'ha_damir', 'mim_jam', 'ha_silah'}.contains(v.rule) &&
          !v.description.contains('صلة')) {
        // «إتباعًا لحركة الهاء» names the ha it follows, not a ha changed.
        final desc = v.description.replaceAll('لحركة الهاء', '');
        final ha = v.rule != 'mim_jam' || desc.contains('الهاء');
        final mim = v.rule == 'mim_jam' || desc.contains('والميم');
        if (ha) {
          final at = letters.lastIndexWhere((l) => l.startsWith('ه'));
          if (at >= 0) mark(at, ReadingColors.of(v));
        }
        if (mim) {
          final at = letters.lastIndexWhere((l) => l.startsWith('م'));
          if (at >= 0) mark(at, ReadingColors.of(v));
        }
        continue;
      }
      // «التقاء الساكنين»: the first quiescent's letter (قُلُ), or the
      // tanween's and the alif it may stand on (مَحۡظُورًا).
      if (v.rule == 'first_sakin') {
        final at = letters.lastIndexWhere(
          (l) => _tanweenMark.hasMatch(l) || RegExp('[ُِ]').hasMatch(l),
        );
        final from = at > 0 && letters[at].startsWith('ا') ? at - 1 : at;
        for (var i = from; from >= 0 && i < letters.length; i++) {
          mark(i, ReadingColors.of(v));
        }
        continue;
      }
      if (isWarshRabbahuMadd(v)) {
        smallWaw = ReadingColors.of(v);
        continue;
      }
      if (isWarshAnaMadd(v)) {
        mark(letters.length - 1, ReadingColors.of(v));
        continue;
      }
      if (v.rule == 'ishmam' || v.rule == 'ishmam_sad') {
        // The letter whose kasra is given a touch of damma: the qaf of
        // وَقِيلَ, not the waw before it.
        final kasra = letters.indexWhere((l) => l.contains('ِ'));
        final at = v.rule == 'ishmam_sad'
            ? letters.indexWhere((l) => l.startsWith('ص'))
            : kasra < 0
            ? 0
            : kasra;
        mark(at, ReadingColors.of(v));
        // Its sign, a dot over the letter, as the imala's under it, only in
        // the text of the riwaya that reads it; another's ishmam, told in the
        // hamesh, is its colour alone (the user, 2026-11-22).
        if (at >= 0 && v.riwayaId == widget.settings.displayed) {
          ishmamAt[at] = ReadingColors.of(v);
        }
        continue;
      }
      if (v.rule == 'ya_zaida') {
        // The added ya alone (دُعَآءِۦ); in Hafs's word, without it, the
        // letter it follows.
        final at = letters.lastIndexWhere((l) => l.contains('ۦ'));
        if (at >= 0 && priority >= (priorities[at] ?? 0)) {
          zaida = (at, ReadingColors.of(v));
        } else {
          mark(letters.length - 1, ReadingColors.of(v));
        }
        continue;
      }
      if (v.isStoppingTaqlil) {
        // تَرَٰٓءَا: its ra and hamza, written without the sign.
        if (v.description.contains('الراء والهمزة')) {
          mark(
            letters.indexWhere((l) => l.startsWith('ر')),
            MushafColors.green,
          );
          mark(
            letters.indexWhere((l) => l.startsWith('ء')),
            MushafColors.green,
          );
          continue;
        }
        var at = letters.lastIndexWhere((l) => l.startsWith('ى'));
        if (at < 0) at = letters.lastIndexWhere((l) => l.startsWith('ا'));
        mark(at < 0 ? null : at, MushafColors.green);
        continue;
      }
      if (v.isLinHamz) {
        for (final i in linHamzLetters(text)) {
          mark(i, MushafColors.green);
        }
        continue;
      }
      if (v.isTarqiqOrTaghliz) {
        // In Hafs's word the lam may read otherwise (يُصۡلِحَا for يَصَّٰلَحَا).
        final i = v.rule == 'tarqiq'
            ? raLetter(letters)
            : lamLetter(letters) ?? lamLetter(letters, anyVowel: true);
        mark(i, MushafColors.rule);
        continue;
      }
      // إِۦلَٰفِهِمۡ: the madd is the small ya on the hamza or the naql's alif,
      // that sign alone.
      if (v.isBadal &&
          RegExp('^[إا]').hasMatch(letters.first) &&
          letters.first.contains('ۦ')) {
        zaida = (0, MushafColors.green);
        continue;
      }
      final kind = v.isBadal ? null : _naqlKind(v);
      var i = v.isBadal
          // Not in Hafs's word without the hamza (ٱلنَّبِيِّـۧنَ); the
          // riwaya's own may have lost it to naql (اِ۬لَاخِرِ).
          ? (widget.settings.displayed != null ||
                    RegExp('[ءأإؤئٕٔ]').hasMatch(text)
                ? badalLetter(letters)
                : null)
          : kind == _Naql.alef
          ? 0
          : kind == _Naql.dropped
          ? null
          : naqlLetter(letters, last: kind == _Naql.last);
      // The eased hamza's alif (ءَا۬ـٰمَنتُم): the badal is the dagger alif
      // after it.
      if (v.isBadal &&
          i != null &&
          i + 1 < letters.length &&
          letters[i].contains('۬') &&
          letters[i + 1].contains('ٰ')) {
        i++;
      }
      if (v.isBadal || kind != null) {
        mark(
          i,
          v.isBadal ? MushafColors.green : ReadingColors.naql,
          badal: v.isBadal,
        );
      }
      // The waw of the madd with its alif (لِيَسُـۥٓـُٔواْ).
      if (v.isBadal &&
          i != null &&
          text.contains('ۥٓـ') &&
          letters[i].startsWith('و') &&
          i + 1 < letters.length &&
          letters[i + 1] == 'اْ') {
        mark(i + 1, MushafColors.green, badal: true);
      }
      final d = v.description;
      if (v.rule == 'hamza_wasl' && d.contains('نقل')) {
        final lam = letters.indexWhere((l) => l.startsWith('ل'));
        mark(lam < 0 ? null : lam, ReadingColors.naql);
      }
      if (v.isImala) {
        // Every letter with the sign (رَ۪ءَ۪ا: the ra and the hamza).
        for (final i in imalaLetters(v)) {
          mark(i, MushafColors.green);
        }
        // The feminine ha itself, with the letter before it (غِشَٰوَةٞ).
        if (v.rule == 'imala_ha') {
          final ha = letters.lastIndexWhere((l) => l.startsWith('ة'));
          if (ha >= 0) mark(ha, MushafColors.green);
        }
      }
      if (v.rule == 'ikhfa') {
        // The nun, or the tanween's letter and the alif it stands on
        // (نُزُلًا).
        final at = letters.lastIndexWhere(_tanweenMark.hasMatch);
        final from = at < 0
            ? letters.length - 1
            : at > 0 && letters[at].startsWith('ا')
            ? at - 1
            : at;
        for (var i = from; i < letters.length; i++) {
          mark(i, ReadingColors.of(v));
        }
      }
      // A hamza dropped or added has no letter of its own (مُسۡتَهۡزُونَ،
      // ٱلنَّبِيٓـِٕـۧنَ): the word in its colour, what else is coloured kept.
      if (v.kind == VariantKind.hamza &&
          kind == null &&
          !d.contains('نقل') &&
          (const {'hamza_zaida', 'hamza_hadhf'}.contains(v.rule) ||
              v.rule.isEmpty &&
                  !RegExp('إبدال|ابدال|تسهيل|تخفيف الهمزة|إسقاط')
                      .hasMatch(d))) {
        for (var i = 0; i < letters.length; i++) {
          if (!colors.containsKey(i)) mark(i, ReadingColors.hamza);
        }
      }
      if (RegExp('إبدال|ابدال|تسهيل|تخفيف الهمزة|إسقاط').hasMatch(d)) {
        final hafs = lettersOf(ayah.words[w]);
        final hamzas = [
          for (final (i, l) in hafs.indexed)
            if (_hamzaCluster(l)) i,
        ];
        final variant = lettersOf(v.text);
        // أَرَءَيۡتَ: its second hamza, or the letter Warsh writes it on (رَٰٓ).
        final araayta =
            v.rule == 'tasheel_word' &&
            d.contains('ألفًا خالصة مع المد المشبع');
        int at(bool Function(String) test) =>
            letters.indexed.skip(1).where((l) => test(l.$2)).firstOrNull?.$1 ??
            -1;
        final second = at(_hamzaCluster);
        // Hafs's word without the second hamza (أَشَهِدُواْ): no letter to mark.
        final noSecond =
            // Both kept (أَرَءَيۡتُمۡ of Ibn Kathir): as Hafs, no letter to colour.
            v.description == 'بتحقيق الهمزتين' ||
            v.rule == 'tasheel_word' &&
                !letters.first.contains('۟') &&
                // ءَا۬عۡجَمِيّٞ: its second hamza is the alif, eased or changed.
                !(v.riwayaId == 'warsh' && v.surah == 41 && v.ayah == 44) &&
                lettersOf(v.usulText).where(_hamzaCluster).length < 2;
        final target = noSecond
            ? null
            : araayta
            ? (second >= 0 ? second : at((l) => l.contains('ٰ')))
            // لِأَهَبَ: its hamza is within the word, the lam left alone.
            : const {'warsh', 'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
                  v.description == 'بإبدال الهمزة ياءً مفتوحة'
            ? _hamzaLetter(ayah.words[w])
            : v.rule == 'ibdal_waw' ||
                  v.rule == 'ibdal_ya' ||
                  v.rule == 'tasheel_pair'
            ? 0
            // The first of two from two words dropped or eased: the madd
            // before it, or the eased hamza, the word's last letter alone
            // (ٱلسُّفَهَا أَمۡوَٰلَكُمُ; the user, 2026-11-28).
            : v.rule == 'tasheel_pair_first'
            ? letters.length - 1
            // The second hamza, after the first (ءَآللَّهُ); the riwaya's own
            // text may write the two as one alif (آٰللَّهُ).
            : v.rule == 'tasheel_word' || v.rule == 'hamza_wasl'
            ? (letters.first.startsWith('ا') &&
                          letters.first.contains('ٰ') &&
                          letters.first.contains('ٓ') ||
                      // Or the second written as a dot after the first (أَ۟ذَا).
                      letters.first.contains('۟')
                  ? 0
                  : 1)
            : hamzas
                      .where(
                        (i) => i < variant.length && !_hamzaCluster(variant[i]),
                      )
                      .firstOrNull ??
                  hamzas.lastOrNull;
        if (v.rule == 'tasheel_word' &&
            target == 0 &&
            letters[0] == '\u0627\u064e\u06df') {
          easedDot = ReadingColors.hamza;
        } else {
          // The sakin hamza written as a dagger alif on the letter before
          // (يَسْتَٰخِرُونَ): one letter fewer than Hafs's word, that letter.
          final onDagger =
              v.rule == 'ibdal_single' &&
              target != null &&
              target > 0 &&
              letters.length == hafs.length - 1 &&
              letters[target - 1].contains('ٰ');
          mark(
            onDagger ? target - 1 : target,
            isWarshHamzaNaql(v) ? ReadingColors.naql : ReadingColors.hamza,
          );
          // Two hamzas in a word: both, the first too (ءَأَنذَرۡتَهُمۡ; the
          // user, 2026-11-28).
          if (v.rule == 'tasheel_word' &&
              target == 1 &&
              _hamzaCluster(letters.first)) {
            mark(0, ReadingColors.hamza);
          }
        }
      }
      if (d.contains('صلة')) {
        final base = d.contains('ميم') || d.contains('الميم') ? 'م' : 'ه';
        final at = letters.lastIndexWhere((l) => l.startsWith(base));
        mark(
          at < 0 ? null : at,
          base == 'ه' ? ReadingColors.haKinaya : ReadingColors.silah,
        );
      }
      if (v.rule == 'idgham_kabir') {
        // The big idgham: its two letters alone (ٱلۡكِتَٰبَ بِٱلۡحَقِّ: the ba of
        // each), the rest of the word shaded, not coloured (the user,
        // 2026-11-27).
        final bareAlif = RegExp(r'^[اى][ۖ-ۭ]*$');
        if (v.count == 1 && v.text.isNotEmpty) {
          // Within a word (خَلَقَكُمۡ، مَنَاسِكَكُمۡ): the qaf or kaf and the kaf.
          for (var i = 1; i < letters.length; i++) {
            if (letters[i].startsWith('ك') &&
                RegExp('^[قك]').hasMatch(letters[i - 1])) {
              mark(i - 1, ReadingColors.kabirIdgham);
              mark(i, ReadingColors.kabirIdgham);
              break;
            }
          }
        } else if (w == v.word && !v.noBand) {
          // (Not the next ayah's first word told with the ayah before it,
          // ٱلرَّحِيمِ ۝ مَّلِكِ: its first letter, not its last.)
          // The Name (ٱللَّهُ هُوَ): coloured whole, its ligature kept and its
          // vowel whole (the user, 2026-12-07).
          if (RegExp(r'^ٱللّ?َ?ّ?َ?ه').hasMatch(letters.join())) {
            for (var i = 0; i < letters.length; i++) {
              mark(i, ReadingColors.kabirIdgham);
            }
            continue;
          }
          var last = letters.length - 1;
          while (last > 0 && bareAlif.hasMatch(letters[last])) {
            last--;
          }
          mark(last, ReadingColors.kabirIdgham);
        } else {
          // The next word's first letter; after the article, the one it
          // merges into (ٱلرَّحِيمِ ۝ مَٰلِكِ، قِيلَ لَهُمُ).
          var first = 0;
          if (letters.isNotEmpty && letters.first.startsWith('ٱ')) {
            first = letters.length > 2 && letters[2].contains('ّ') ? 2 : 1;
          }
          mark(first, ReadingColors.kabirIdgham);
        }
        continue;
      }
      if (v.rule == 'idgham_bila_ghunna') {
        // Khalaf's idgham without ghunna (مَن يَّقُولُ، غِشَٰوَةٞ وَّلَهُمۡ): the
        // nun or the letter with the tanween, and the next word's first.
        // The two words drawn as one: the letters on each side of the space.
        final space = letters.indexWhere((l) => l.trim().isEmpty);
        if (space > 0) {
          var last = space - 1;
          while (last > 0 && RegExp(r'^[اى][ۖ-ۭ]*$').hasMatch(letters[last])) {
            last--;
          }
          mark(last, ReadingColors.idghamBilaGhunna);
          mark(space + 1, ReadingColors.idghamBilaGhunna);
        } else if (w == v.word) {
          // Each word drawn apart: the first's last letter, the second's
          // first.
          var last = letters.length - 1;
          while (last > 0 && RegExp(r'^[اى][ۖ-ۭ]*$').hasMatch(letters[last])) {
            last--;
          }
          mark(last, ReadingColors.idghamBilaGhunna);
        } else {
          mark(0, ReadingColors.idghamBilaGhunna);
        }
      } else if (RegExp('إدغام|ادغام').hasMatch(d) &&
          // Qalun's «ٱلنَّبِيِّ إِلَّآ»: its idgham in joining told, the word
          // under the hamza added, in its colour (the user, 2026-11-30).
          v.rule != 'hamza_zaida') {
        final merged = const {'hisham', 'ibn_dhakwan'}.contains(v.riwayaId)
            ? _mergedLetters(d, letters)
            : null;
        final into = _idghamLetters(d);
        // The two words drawn as one (لَّقَد سَّمِعَ): the merged letter
        // before the space and the one it merges in after it, not the
        // first word's own doubled letter.
        final space = letters.indexWhere((l) => l.trim().isEmpty);
        var last = letters.length - 1;
        while (last > 0 && RegExp(r'^[اى][ۖ-ۭ]*$').hasMatch(letters[last])) {
          last--;
        }
        // Two words merged, as the big idgham: their two letters alone, the
        // rest of the two shaded (فَيَغۡفِر لِّمَن، وَيُعَذِّب مَّن: the ra and
        // the lam, the ba and the mim; the user, 2026-11-27).
        final pair = merged == null && v.count == 2;
        if (pair &&
            space > 0 &&
            space + 1 < letters.length &&
            (into == null ||
                letters[space - 1].startsWith(into.$1) &&
                    letters[space + 1].startsWith(into.$2))) {
          mark(space - 1, ReadingColors.idgham);
          mark(space + 1, ReadingColors.idgham);
        } else if (pair &&
            space < 0 &&
            w == v.word &&
            (into == null || letters[last].startsWith(into.$1))) {
          mark(last, ReadingColors.idgham);
        } else if (pair &&
            space < 0 &&
            w != v.word &&
            letters.isNotEmpty &&
            (into == null || letters.first.startsWith(into.$2))) {
          mark(0, ReadingColors.idgham);
        } else if (merged == null &&
            into != null &&
            space > 0 &&
            space + 1 < letters.length &&
            letters[space - 1].startsWith(into.$1) &&
            letters[space + 1].startsWith(into.$2)) {
          mark(space - 1, ReadingColors.idgham);
          mark(space + 1, ReadingColors.idgham);
        } else if (merged != null) {
          for (final i in merged) {
            mark(i, ReadingColors.idgham);
          }
        } else if (into != null && letters.last.startsWith(into.$1)) {
          // Into the next word (حُرِّمَت ظُّهُورُهَا): this word's last
          // letter; the next word colours its first.
          mark(letters.length - 1, ReadingColors.idgham);
        } else if (_withinWord(letters, into) case final i?) {
          // Within the word (لَّبِثتُّمۡ): the two letters, not its first
          // doubled one, the lam (the user, 2026-11-15).
          mark(i, ReadingColors.idgham);
          mark(i + 1, ReadingColors.idgham);
        } else if (letters.first.contains('ّ')) {
          mark(0, ReadingColors.idgham);
        }
      }
    }
    // A chain of Khalaf's idgham (بَيِّنَةٖ وَّمَن ۝ وَمَن يُّبَدِّلۡ): the piece's
    // last word merged into the next as well, its last letter coloured (the
    // user, 2026-11-18).
    final spaces = letters.where((l) => l.trim().isEmpty).length;
    if (spaces > 0) {
      final lastWord = w + spaces;
      final chained =
          [
            ..._baseAt(widget.variants, widget.settings, ayah, lastWord),
            ..._readingsAt(
              widget.variants,
              widget.settings,
              ayah,
              lastWord,
            ).shown,
          ].any(
            (v) =>
                v.word == lastWord &&
                v.rule == 'idgham_bila_ghunna' &&
                widget.settings.kinds.contains(v.kind),
          );
      if (chained) {
        var last = letters.length - 1;
        while (last > 0 && RegExp(r'^[اى][ۖ-ۭ]*$').hasMatch(letters[last])) {
          last--;
        }
        priority = 1;
        mark(last, ReadingColors.idghamBilaGhunna);
      }
    }
    if (saktRow != null) {
      final red = ReadingColors.of(saktRow);
      for (final i in saktAt) {
        colors[i] = red;
      }
    }
    if (colors.isEmpty && zaida == null && smallWaw == null) return null;
    // The displayed narrator owns overlapping letters. Within that narrator,
    // badal retains its agreed priority over naql independently of row order.
    return [
      for (final (i, l) in letters.indexed)
        if (ishmamAt.containsKey(i)) ...[
          (l, colors[i]),
          (ishmamSign, ishmamAt[i]),
        ] else if (i == zaida?.$1) ...[
          (l.substring(0, l.indexOf('ۦ')), colors[i]),
          (l.substring(l.indexOf('ۦ')), zaida!.$2),
        ] else if (smallWaw != null && l.contains('\u06e5')) ...[
          (l.substring(0, l.indexOf('\u06e5')), colors[i]),
          (l.substring(l.indexOf('\u06e5')), smallWaw),
        ] else if (easedDot != null && l == '\u0627\u064e\u06df') ...[
          ('\u0627\u064e', colors[i]),
          ('\u06df', easedDot),
          // The sajda sign keeps the ink of the text (\u0648\u064e\u0671\u0642\u06e1\u062a\u064e\u0631\u0650\u0628\u06e9).
        ] else if (l.endsWith('\u06e9')) ...[
          (l.substring(0, l.length - 1), colors[i]),
          ('\u06e9', null),
        ] else
          (l, colors[i]),
    ];
  }

  /// The word the word before is merged into (حُرِّمَت ظُّهُورُهَا، قَد
  /// ضَّلُّواْ), or Abu Ja'far's nun hidden before (قَوۡلًا غَيۡرَ): its first
  /// letter in the rule's colour, the rest in ink.
  /// The ha damma of the word before, for the mim before this word's sakin
  /// (لِإِخۡوَٰنِهُمُ ٱلَّذِينَ): told on both words, for every reader who reads
  /// it (the user, 2026-11-17).
  Variant? _haDamirBefore(Ayah ayah, int w) {
    if (w == 0 || !ayah.words[w].startsWith('ٱ')) return null;
    final s = widget.settings;
    return [
          ..._baseAt(widget.variants, s, ayah, w - 1).where((v) => v.isUsul),
          ..._readingsAt(widget.variants, s, ayah, w - 1).shown,
        ]
        .where(
          (v) =>
              v.word == w - 1 &&
              v.rule == 'ha_damir' &&
              // The damma the sakin brings, not the reader's own (Hamza's
              // «عَلَيۡهُمُ ٱلَّذِيٓ»: the word alone, the user, 2026-11-24).
              v.description.contains('قبل الساكن') &&
              s.kinds.contains(v.kind) &&
              _glows([v]),
        )
        .firstOrNull;
  }

  /// The sakin the ha damma before meets, in its colour: the wasl alif and
  /// the lam of «ٱل» (ٱلَّذِينَ), or the wasl alif and the letter with the sukun
  /// (ٱثۡنَيۡنِ).
  /// The sakt at the end of the word before (عَذَابٌۜ أَلِيمٌ، قَدِيرٌۜ ۝
  /// أَلَمۡ): this word's hamza in its colour, over the stop's (the user,
  /// 2026-11-18).
  Color? _saktInto(Ayah ayah, int w, String text) {
    if (!RegExp('^[ءأإآ]').hasMatch(text)) return null;
    final prevAyah = w > 0
        ? ayah
        : ayah.number > 1
        ? widget.quran.ayah(ayah.surah, ayah.number - 1)
        : null;
    if (prevAyah == null) return null;
    final prev = w > 0 ? w - 1 : prevAyah.words.length - 1;
    final s = widget.settings;
    final sakt =
        [
              ..._baseAt(
                widget.variants,
                s,
                prevAyah,
                prev,
              ).where((v) => v.isUsul),
              ..._readingsAt(widget.variants, s, prevAyah, prev).shown,
            ]
            .where(
              (v) =>
                  v.word == prev &&
                  v.isSakt &&
                  v.description.contains('قبل الهمز') &&
                  s.kinds.contains(v.kind) &&
                  RegExp(r'ۜ(?:ا[ْ۟]?)?[^ء-ي]*$').hasMatch(v.text),
            )
            .firstOrNull;
    return sakt == null ? null : ReadingColors.of(sakt);
  }

  /// Two hamzas from two words (ٱلسُّفَهَآءَ أَمۡوَٰلَكُمُ، ٱلسُّفَهَآءُ أَلَآ): the
  /// other word's hamza alone in the hamza's colour, the rest in ink (the
  /// user, 2026-11-28): after the first dropped or eased, this word's first
  /// hamza; before the second changed or eased, this word's last.
  int? _pairHamzaAt(Ayah ayah, int w, String text) {
    bool pair(Variant v) =>
        usulOf(v).any((l) => l.startsWith('الهمزتان من كلمتين'));
    List<Variant> at(int i) => i < 0 || i >= ayah.words.length
        ? const []
        : [
                ..._readingsAt(widget.variants, widget.settings, ayah, i).shown,
                ...?_letterReadings(ayah, i),
              ]
              .where(
                (v) => v.word == i && widget.settings.kinds.contains(v.kind),
              )
              .toList();
    final letters = lettersOf(text);
    final before = at(w - 1)
        .where((v) => v.rule == 'tasheel_pair_first')
        .toList();
    if (before.isNotEmpty && _glows(before)) {
      final i = letters.indexWhere(_hamzaCluster);
      return i < 0 ? null : i;
    }
    final next = at(w + 1)
        .where((v) => pair(v) && v.rule != 'tasheel_pair_first')
        .toList();
    if (next.isNotEmpty && _glows(next)) {
      final i = letters.lastIndexWhere(_hamzaCluster);
      return i < 0 ? null : i;
    }
    return null;
  }

  List<(String, Color?)>? _haDamirInto(Ayah ayah, int w, String text) {
    final ha = _haDamirBefore(ayah, w);
    if (ha == null) return null;
    final letters = lettersOf(text);
    var last = letters.length > 1 && letters[1].startsWith('ل')
        ? 1
        // The quiet letter after the wasl: with its sukun, or bare where the
        // nun hides into the next (ٱنقَلَبُواْ: its alif wasl and nun alone;
        // the user, 2026-11-25).
        : letters.indexWhere(
            (l) =>
                RegExp('[ْۡ]').hasMatch(l) ||
                !RegExp('[ً-ّٰ]').hasMatch(l.substring(1)),
            1,
          );
    if (last < 0) last = 0;
    final color = ReadingColors.of(ha);
    return [
      for (final (i, l) in letters.indexed) (l, i <= last ? color : null),
    ];
  }

  /// Khalaf's idgham without ghunna from the ayah before into this ayah's
  /// first word (بِبَعِيدٖ ۝ وَّٱسۡتَغۡفِرُواْ): drawn in the Hafs font, so its
  /// letter is doubled and coloured, not the print's glyph (the user,
  /// 2026-11-23).
  bool _idghamAcrossAyah(Ayah ayah, int w) =>
      _idghamAcrossAyahRows(ayah, w).isNotEmpty;

  /// Two words drawn as one by Khalaf's idgham (إِحۡسَٰنٗا وَّتَوۡفِيقًا), its
  /// asl put out: the one of them glowing by an asl of its own, alone (the
  /// user, 2026-11-24). Its share of the drawn width from the right (the
  /// first) or the left (the second); null for the whole.
  ({bool right, double share})? _glowingPart(
    Ayah ayah,
    int w,
    String drawn,
    String font,
    double fontSize,
  ) {
    final space = drawn.indexOf(' ');
    if (space < 0 || w + 1 >= ayah.words.length) return null;
    final s = widget.settings;
    List<Variant> rowsAt(int i) => {
      ..._baseAt(widget.variants, s, ayah, i),
      ..._readingsAt(widget.variants, s, ayah, i).shown,
    }.where((v) => v.word == i).toList();
    final first = rowsAt(w);
    final idgham = first
        .where((v) => v.rule == 'idgham_bila_ghunna' && v.count == 2)
        .toList();
    if (idgham.isEmpty || _glows(idgham)) return null;
    bool lit(List<Variant> rows) {
      final own = rows.where((v) => v.rule != 'idgham_bila_ghunna').toList();
      return own.isNotEmpty && _glows(own);
    }

    final one = lit(first), two = lit(rowsAt(w + 1));
    if (one == two) return null;
    double width(String text) => (TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontFamily: font, fontSize: fontSize, height: 1),
      ),
      textDirection: TextDirection.rtl,
    )..layout()).width;
    final whole = width(drawn);
    if (whole <= 0) return null;
    final share = width(
      one ? drawn.substring(0, space) : drawn.substring(space),
    );
    return (right: one, share: (share / whole).clamp(0.0, 1.0));
  }

  /// The rows of that idgham, told on the last word of the ayah before.
  List<Variant> _idghamAcrossAyahRows(Ayah ayah, int w) {
    if (w != 0 || ayah.number < 2) return const [];
    if (!RegExp('^[وي]').hasMatch(ayah.words[0])) return const [];
    final s = widget.settings;
    final prevAyah = widget.quran.ayah(ayah.surah, ayah.number - 1);
    final prev = prevAyah.words.length - 1;
    return [
          ..._baseAt(widget.variants, s, prevAyah, prev).where((v) => v.isUsul),
          ..._readingsAt(widget.variants, s, prevAyah, prev).shown,
        ]
        .where(
          (v) =>
              v.word == prev &&
              v.count == 1 &&
              v.rule == 'idgham_bila_ghunna' &&
              s.kinds.contains(v.kind),
        )
        .toList();
  }

  List<(String, Color?)>? _idghamInto(Ayah ayah, int w, String text) {
    final s = widget.settings;
    // The word before, the last of the ayah before at an ayah's head: the
    // nun hidden across it (نُزُلًا ۝ خَٰلِدِينَ).
    final prevAyah = w > 0
        ? ayah
        : ayah.number > 1
        ? widget.quran.ayah(ayah.surah, ayah.number - 1)
        : null;
    if (prevAyah == null) return null;
    final prev = w > 0 ? w - 1 : prevAyah.words.length - 1;
    final before = [
      ..._baseAt(widget.variants, s, prevAyah, prev).where((v) => v.isUsul),
      ..._readingsAt(widget.variants, s, prevAyah, prev).shown,
    ];
    final letters = lettersOf(text);
    // Khalaf's idgham without ghunna at the ayah's end (عَظِيمٞ ۝ وَّمِنَ):
    // the first letter doubled, in the rule's colour (the user, 2026-11-18).
    final merged = w > 0
        ? null
        : before
              .where(
                (v) =>
                    v.word == prev &&
                    v.count == 1 &&
                    v.rule == 'idgham_bila_ghunna' &&
                    s.kinds.contains(v.kind) &&
                    RegExp('^[وي]').hasMatch(letters.firstOrNull ?? ''),
              )
              .firstOrNull;
    if (merged != null) {
      final first = letters.first;
      // Doubled only in the text of its own reader (Khalaf's); another's
      // shown beside it (Khallad's رَّحِيمٞ ۝ وَقَٰتِلُوهُمۡ, the user, 2026-11-18)
      // colours the letter as Hafs's is, unchanged, as within an ayah.
      final own = merged.riwayaId == s.displayed;
      return [
        (
          !own || first.contains('ّ')
              ? first
              : '${first.substring(0, 1)}ّ${first.substring(1)}',
          ReadingColors.idghamBilaGhunna,
        ),
        for (final l in letters.skip(1)) (l, null),
      ];
    }
    final hidden = before
        .where(
          (v) =>
              v.word == prev &&
              v.rule == 'ikhfa' &&
              s.kinds.contains(v.kind) &&
              RegExp('^[خغ]').hasMatch(letters.firstOrNull ?? ''),
        )
        .firstOrNull;
    if (hidden != null) {
      return [
        for (final (i, l) in letters.indexed)
          (l, i == 0 ? ReadingColors.of(hidden) : null),
      ];
    }
    if (w == 0) return null;
    final into = before
        .where(
          (v) =>
              v.word == w - 1 &&
              v.count == 1 &&
              v.isUsul &&
              s.kinds.contains(v.kind) &&
              RegExp('إدغام|ادغام').hasMatch(v.description),
        )
        .map((v) => _idghamLetters(v.description))
        .where((xy) => xy != null && letters.first.startsWith(xy.$2))
        .firstOrNull;
    if (into == null) return null;
    return [
      for (final (i, l) in letters.indexed)
        (l, i == 0 ? ReadingColors.idgham : null),
    ];
  }

  /// A sakin or tanween read with a damma before a hamzat wasl (بِرَحۡمَةٍ
  /// ٱدۡخُلُواْ، أَنِ ٱقۡتُلُوٓاْ): the word's last letter and the wasl alif of
  /// the next word in the farsh's colour, the rest in ink.
  List<(String, Color?)>? _waslDamm(Ayah ayah, int w, String text) {
    final letters = lettersOf(text);
    final own = _waslDammColor(ayah, w);
    // The word before in the ayah before, too (مُّبِينٍ ۝ ٱقۡتُلُواْ).
    final before = w > 0
        ? ayah
        : ayah.number > 1
        ? widget.quran.ayah(ayah.surah, ayah.number - 1)
        : null;
    final into = before != null && RegExp('^[ٱا]').hasMatch(text)
        ? _waslDammColor(
            before,
            w > 0 ? w - 1 : before.words.length - 1,
            anyTanween: true,
          )
        : null;
    if (own == null && into == null) return null;
    return [
      for (final (i, l) in letters.indexed)
        (
          l,
          i == letters.length - 1 && own != null
              ? own
              : i == 0
              ? into
              : null,
        ),
    ];
  }

  /// [anyTanween]: the word after's alif coloured after a tanween of any
  /// vowel; the word's own last letter only after a kasra, its others told
  /// by its rule (مَحۡظُورًا).
  Color? _waslDammColor(Ayah ayah, int w, {bool anyTanween = false}) {
    // The word after, the next ayah's first at the ayah's end.
    final next = w + 1 < ayah.words.length
        ? ayah.words[w + 1]
        : ayah.number < widget.quran.surah(ayah.surah).ayahCount
        ? widget.quran.ayah(ayah.surah, ayah.number + 1).words.first
        : '';
    // A kasra; for the word after, a tanween of any vowel too, its alif
    // after it (فَتِيلًا ۝ ٱنظُرۡ، مَحۡظُورًا ۝ ٱنظُرۡ) (the user, 2026-11-14).
    final end = anyTanween
        ? RegExp(r'(ِ|[ًٌٍٖٗٞ][اى]?)[ۖ-ۭ]*$')
        : RegExp(r'[ٍِ][ۖ-ۭ]*$');
    if (!next.startsWith('ٱ') || !end.hasMatch(ayah.words[w])) {
      return null;
    }
    final s = widget.settings;
    final all = _readingsAt(
      widget.variants,
      s,
      ayah,
      w,
    ).shown.where((v) => v.word == w && s.kinds.contains(v.kind));
    // «التقاء الساكنين», in its colour; unless all the selected read it so.
    final usul = [
      ..._baseAt(widget.variants, s, ayah, w).where(
        (v) =>
            s.kinds.contains(v.kind) &&
            !_readByAll(widget.variants, s, ayah, w, v),
      ),
      ...all,
    ].where((v) => v.word == w && v.rule == 'first_sakin').firstOrNull;
    if (usul != null) return ReadingColors.of(usul);
    final shown = all.where((v) => !v.isUsul);
    final damm = [..._baseAt(widget.variants, s, ayah, w), ...shown].any(
      (v) =>
          v.word == w &&
          !v.isUsul &&
          v.description.contains('ضم') &&
          // The damma on the word's last letter, against the sakin after it
          // (قُلُ ٱدۡعُواْ), not one inside it (بِٱلۡقُسۡطَاسِ ٱلۡمُسۡتَقِيمِ).
          RegExp(r'[ٌُ][ۖ-ۭ]*$').hasMatch(v.text) &&
          // On a letter sakin but for the meeting (قُلِ، أَوِ، فَمَنِ، وَلَقَدِ،
          // وَقَالَتِ), not a case ending read otherwise (عَٰلِمُ ٱلۡغَيۡبِ).
          (v.description.contains('التقاء') ||
              RegExp(r'[نودلت][ً-ٰۖ-ۭ]*$').hasMatch(ayah.words[w])),
    );
    if (!damm) return null;
    return ReadingColors.ofReadings(
      shown.where((v) => v.riwayaId != s.displayed).toList(),
    );
  }

  /// [parts] (or [text] whole) drawn out by [kashida] tatweels.
  List<(String, Color?)>? _stretched(
    String text,
    List<(String, Color?)>? parts,
    int kashida,
  ) {
    if (kashida == 0) return parts;
    final letters = parts == null
        ? lettersOf(text)
        : [for (final (l, _) in parts) l];
    final drawn = withKashida(letters, kashida);
    return [
      for (final (i, l) in drawn.indexed)
        (l, parts == null ? null : parts[i].$2),
    ];
  }

  /// The ayah-end ornament: the printed one from the page font when loaded.
  ({String text, String font})? _marker(Ayah ayah) =>
      _pageQcf && ayah.endGlyph != null
      ? (text: ' ${ayah.endGlyph}', font: QcfFonts.family(widget.page))
      : null;

  String get _countingSystem =>
      AudioNumbering.displaySystemFor(widget.settings.displayed ?? 'hafs');
  bool get _nativeNumbering =>
      widget.quran.numbering != null && _countingSystem != 'kufi';

  ({String text, String font})? _wordMarker(Ayah ayah, int word) {
    final n = widget.quran.numbering?.markerAt(
      _countingSystem,
      ayah.surah,
      ayah.number,
      word,
    );
    return n == null ? null : (text: ' ${arabicDigits(n)}', font: 'Hafs');
  }

  /// One word of a printed line.
  /// Whether a word read so glows under the lamp: its farsh always, its usul
  /// unless every asl it is told under was put out.
  bool _glows(List<Variant> readings) {
    final unlit = widget.settings.unlitUsul;
    return unlit.isEmpty ||
        readings.isEmpty ||
        readings.any(
          (v) =>
              v.inHamesh ||
              usulKindsOf(v).any((k) => !unlit.contains(usulGuideLabel(k.$1))),
        );
  }

  /// The other word of two hamzas from two words (يَشَآءُ إِنَّهُۥ): it glows
  /// with the word its rule is told on, the two read as one.
  bool _pairGlows(Ayah ayah, int w) {
    bool pair(Variant v) =>
        usulOf(v).any((l) => l.startsWith('الهمزتان من كلمتين'));
    List<Variant> atIn(Ayah a, int i) => i < 0 || i >= a.words.length
        ? const []
        : [
            ..._readingsAt(widget.variants, widget.settings, a, i).shown,
            ...?_letterReadings(a, i),
          ].where((v) => v.word == i).toList();
    List<Variant> at(int i) => atIn(ayah, i);
    // Across an ayah's end, read joined (قَدِيرٌۜ ۝ أَلَمۡ): the last word of
    // the ayah before, the first of the next, in the same surah.
    final ayahBefore = w == 0 && ayah.number > 1
        ? widget.quran.ayah(ayah.surah, ayah.number - 1)
        : null;
    final ayahAfter =
        w + 1 == ayah.words.length &&
            ayah.number < widget.quran.surah(ayah.surah).ayahCount
        ? widget.quran.ayah(ayah.surah, ayah.number + 1)
        : null;
    List<Variant> wordBefore() => ayahBefore != null
        ? atIn(ayahBefore, ayahBefore.words.length - 1)
        : at(w - 1);
    List<Variant> wordAfter() =>
        ayahAfter != null ? atIn(ayahAfter, 0) : at(w + 1);
    // The pair's first word told on itself (أَوۡلِيَآءُ أُوْلَٰٓئِكَ): the word
    // before it is not of the pair.
    final next = at(w + 1)
        .where((v) => pair(v) && v.rule != 'tasheel_pair_first')
        .toList();
    final before = at(w - 1)
        .where((v) => v.rule == 'tasheel_pair_first')
        .toList();
    // «التقاء الساكنين»: the word after the meeting with it, the next ayah's
    // first at the ayah's end (فَتِيلًا ۝ ٱنظُرۡ) (the user, 2026-11-14).
    final prev = w > 0
        ? ayah
        : ayah.number > 1
        ? widget.quran.ayah(ayah.surah, ayah.number - 1)
        : null;
    if (prev != null && ayah.words[w].startsWith('ٱ')) {
      final p = w > 0 ? w - 1 : prev.words.length - 1;
      final sakin = _readingsAt(
        widget.variants,
        widget.settings,
        prev,
        p,
      ).shown.where((v) => v.word == p && v.rule == 'first_sakin').toList();
      if (sakin.isNotEmpty && _glows(sakin)) return true;
    }
    // The separated sakin and its hamza (عَذَابٌۜ أَلِيمٌ): the sakt told on the
    // first word, the stop on the second; each glows with the other, so the
    // two glow while either asl is lit (the user, 2026-11-17).
    final saktBefore = RegExp('^[ءأإآ]').hasMatch(ayah.words[w])
        ? wordBefore()
              .where(
                (v) =>
                    v.isSakt &&
                    RegExp(r'ۜ(?:ا[ْ۟]?)?[^ء-ي]*$').hasMatch(v.text),
              )
              .toList()
        : const <Variant>[];
    final stopAfter = wordAfter()
        .where(
          (v) =>
              v.rule == 'hisham_waqf' &&
              v.usulKind == 'الوقف على الساكن المفصول',
        )
        .toList();
    // Khalaf's idgham without ghunna at the ayah's end (مَّفۡرُوضٗا ۝
    // وَلَأُضِلَّنَّهُمۡ): the word merged into glows with the one told on
    // (the user, 2026-11-19).
    final idghamBefore =
        ayahBefore != null && RegExp('^[وي]').hasMatch(ayah.words[w])
        ? wordBefore()
              .where(
                (v) =>
                    v.rule == 'idgham_bila_ghunna' &&
                    v.count == 1 &&
                    v.word == ayahBefore.words.length - 1,
              )
              .toList()
        : const <Variant>[];
    if (saktBefore.isNotEmpty && _glows(saktBefore) ||
        idghamBefore.isNotEmpty && _glows(idghamBefore) ||
        stopAfter.isNotEmpty && _glows(stopAfter)) {
      return true;
    }
    return next.isNotEmpty && _glows(next) ||
        before.isNotEmpty && _glows(before);
  }

  /// A word on its printed line, on the line's one baseline whatever its
  /// font and size (the user, 2026-11-21).
  Widget _word(Ayah ayah, int w, double pageSize, [int kashida = 0]) {
    final word = _drawnWord(ayah, w, pageSize, kashida);
    final placed = _pageQcf ? MushafLines.onLine(word, pageSize) : word;
    // Another riwaya chosen: the words it changes give way to the new ones
    // as the reader chose in the menu (the user, 2026-11-25).
    final shown = _display(ayah, w);
    // Found by «الكشاف» under its beam (the user, 2026-11-26).
    return MetaData(
      metaData: WordTag(ayah, w),
      behavior: HitTestBehavior.translucent,
      child: WordSwapper(
        style: widget.settings.wordSwap,
        swapKey: ValueKey('${shown?.font}|${shown?.text}'),
        child: placed,
      ),
    );
  }

  Widget _drawnWord(Ayah ayah, int w, double pageSize, [int kashida = 0]) {
    final m = _mark(ayah, w);
    final shown = _display(ayah, w)!;
    // Not the page glyphs of the Madinah print: letters to colour and draw out.
    final hafsFont = !shown.font.startsWith('QCF_');
    // Among the print's words as large as theirs, with every sign drawn on it
    // (the sakt's, the hamza's) at its own size, in its place.
    final fontSize = hafsFont && _pageQcf ? pageSize * hafsInPrint : pageSize;
    final own = hafsFont
        ? _waslDamm(ayah, w, shown.text) ?? _letterParts(ayah, w, shown.text)
        : null;
    // Coloured for a rule of its own and hidden into as well (مِنۡ
    // خَطَٰيَٰهُمُۥ: its silah, and the kha Abu Ja'far's nun is hidden before).
    final into =
        hafsFont && (own == null || (own.isNotEmpty && own.first.$2 == null))
        ? _idghamInto(ayah, w, shown.text) ?? _haDamirInto(ayah, w, shown.text)
        : null;
    final saktInto = hafsFont ? _saktInto(ayah, w, shown.text) : null;
    final pairAt = hafsFont && saktInto == null
        ? _pairHamzaAt(ayah, w, shown.text)
        : null;
    final joined = own == null
        ? into
        : into == null || into.isEmpty
        ? own
        : [
            (
              // The letter doubled by the idgham into it (وَّمِنَ).
              into.first.$1.contains('ّ') && !own.first.$1.contains('ّ')
                  ? into.first.$1
                  : own.first.$1,
              into.first.$2,
            ),
            ...own.skip(1),
          ];
    // The hamza after a sakt at the word before's end, in the sakt's red.
    final coloured = pairAt != null
        ? [
            for (final (i, l)
                in (joined ??
                        [for (final l in lettersOf(shown.text)) (l, null)])
                    .indexed)
              (l.$1, i == pairAt ? ReadingColors.hamza : l.$2),
          ]
        : saktInto == null
        ? joined
        : [
            for (final (i, l)
                in (joined ??
                        [for (final l in lettersOf(shown.text)) (l, null)])
                    .indexed)
              (l.$1, i == 0 ? saktInto : l.$2),
          ];
    final parts = hafsFont ? _stretched(shown.text, coloured, kashida) : null;
    // Kashida groups may contain several base characters. Repainting a
    // stripped hamza seat must preserve their expanded colour alignment.
    final expanded = parts == null
        ? null
        : [
            for (final (text, color) in parts)
              for (final cluster in lettersOf(text)) (cluster, color),
          ];
    final replacement = _replacementAt(ayah, w);
    final ruwaysTasheel = _ruwaysTasheelAt(ayah, w);
    final drawnText = parts?.map((p) => p.$1).join() ?? shown.text;
    final eased = hafsFont ? _easedHamzaAt(ayah, w, drawnText) : null;
    final roundedTasheel =
        widget.settings.displayed == 'warsh' &&
        RegExp(r'^[اأ]َ[وي][ْۡ]۟').hasMatch(shown.text) &&
        _baseAt(
          widget.variants,
          widget.settings,
          ayah,
          w,
        ).any((v) => v.rule == 'tasheel_word');
    // A stop's taqlil puts the glow out, unless the word has a farsh too
    // («سُوٗى»: «بكسر السين» with the taqlil on the stop): the farsh wins
    // and the word glows (the user, 2026-12-16).
    final stopping =
        (_letterReadings(ayah, w)?.any((v) => v.isStoppingTaqlil) ?? false) &&
        !m.shown.any((v) => v.word == w && !v.isUsul && !v.stopOnly);
    // A stop's imala alone (رَءَا ٱلۡقَمَرَ، as مُوسَى ٱلۡكِتَٰبَ): its letters
    // coloured, the word not glowing; read so in the joining by another
    // (Shu'ba's ra), it glows (the user, 2026-12-29).
    final stopImala =
        (_letterReadings(
              ayah,
              w,
            )?.any((v) => v.stopOnly && v.isImala && !v.isStoppingTaqlil) ??
            false) &&
        !(_letterReadings(ayah, w)?.any((v) => v.isImala && !v.stopOnly) ??
            false) &&
        !m.shown.any((v) => v.word == w && !v.stopOnly);
    final alert = widget.settings.diffAlert;
    Widget ink(String drawn, [int? hiddenHamza]) {
      final style = TextStyle(
        fontFamily: shown.font,
        fontSize: fontSize,
        height: 1,
        color: coloured != null
            ? MushafColors.ink
            : m.color ?? MushafColors.ink,
      );
      Widget draw(double glow) => InkText(
        shown.text,
        key: ValueKey('word:${ayah.surah}:${ayah.number}:$w'),
        parts: hiddenHamza != null
            ? HamzaReplacementMark.hideHamza([
                for (final (i, l) in lettersOf(drawn).indexed)
                  (l, expanded?.elementAtOrNull(i)?.$2),
              ], hiddenHamza)
            : drawn == (parts?.map((p) => p.$1).join() ?? shown.text)
            ? parts
            : [
                for (final (i, l) in lettersOf(drawn).indexed)
                  (l, expanded?.elementAtOrNull(i)?.$2),
              ],
        style: style,
        glowFinalAlif: stopping,
        glowStrength: glow,
      );
      final child = draw(stopping && alert != null ? 1 : 0);
      // Read so only when stopping: the letter's colour tells it, with no
      // sign under it.
      return child;
    }

    final drawn = drawnText;
    Widget word = ink(drawn);
    // A small waw over an alif, its vowel over the waw (Abu 'Amr's «وُقِّتَتۡ»
    // on Hafs's «أُقِّتَتۡ», المرسلات ١١; the user, 2026-12-07).
    final highWaw = hafsFont ? drawn.indexOf('ࣳ') : -1;
    // The alif before it, Hafs's vowel of the hamza between them dropped.
    final wawAlif = highWaw > 0
        ? drawn.substring(0, highWaw).lastIndexOf('ا')
        : -1;
    if (wawAlif >= 0 &&
        RegExp('^[ً-ْ]*\$').hasMatch(drawn.substring(wawAlif + 1, highWaw))) {
      var rest = drawn.substring(highWaw + 1);
      final vowel = rest.isNotEmpty && 'َُِ'.contains(rest[0]) ? rest[0] : '';
      if (vowel.isNotEmpty) rest = rest.substring(1);
      word = CustomPaint(
        foregroundPainter: SmallOverAlif(
          'و$vowel',
          TextStyle(
            fontFamily: 'Hafs',
            fontSize: fontSize * .55,
            height: 1,
            color: coloured != null
                ? MushafColors.ink
                : m.color ?? MushafColors.ink,
          ),
          fontSize,
        ),
        child: ink(drawn.substring(0, wawAlif + 1) + rest),
      );
    }
    final yaBelow =
        hafsFont &&
        YaBelowMark.applies(drawn) &&
        _baseAt(
          widget.variants,
          widget.settings,
          ayah,
          w,
        ).any((v) => v.word == w && v.rule == 'hamza_mutatarrif');
    if (yaBelow) {
      word = YaBelowMark(
        text: drawn,
        style: TextStyle(fontFamily: 'Hafs', fontSize: fontSize, height: 1),
        color: expanded?.lastOrNull?.$2 ?? m.color ?? MushafColors.ink,
        builder: ink,
      );
    } else if (eased != null) {
      final (i, hamza) = eased;
      word = HamzaReplacementMark(
        text: drawn,
        offset: lettersOf(drawn).take(i).join().length,
        originalHamza: hamza,
        letter: '',
        // In the colour of its letter: in ink when nothing is compared.
        color: expanded?.elementAtOrNull(i)?.$2 ?? m.color ?? MushafColors.ink,
        style: TextStyle(fontFamily: 'Hafs', fontSize: fontSize, height: 1),
        builder: ink,
      );
    } else if (replacement != null) {
      final h = _hamzaLetter(ayah.words[w]);
      word = HamzaReplacementMark(
        text: drawn,
        offset: lettersOf(drawn).take(h).join().length,
        originalHamza: lettersOf(ayah.words[w])[h],
        letter: replacement.hamzaReplacement!,
        color: ReadingColors.of(replacement),
        style: TextStyle(fontFamily: 'Hafs', fontSize: fontSize, height: 1),
        builder: ink,
      );
    } else if (roundedTasheel || ruwaysTasheel != null) {
      final second = ruwaysTasheel?.rule != 'tasheel_pair';
      // The hamza eased, as Hafs writes it; or as the riwaya does, where
      // Hafs has none there (أَئِنَّكُمۡ for إِنَّكُمۡ).
      final hafsHamza = lettersOf(ayah.words[w])
          .elementAtOrNull(second ? 1 : 0);
      word = HamzaReplacementMark(
        text: drawn,
        offset: second ? lettersOf(drawn).first.length : 0,
        originalHamza:
            hafsHamza != null && RegExp('[ءأإآؤئ]').hasMatch(hafsHamza)
            ? hafsHamza
            : lettersOf(drawn).elementAtOrNull(second ? 1 : 0),
        letter: '',
        color: ReadingColors.hamza,
        style: TextStyle(fontFamily: 'Hafs', fontSize: fontSize, height: 1),
        builder: ink,
      );
    }
    final za = _dadAsZa(ayah, w);
    if (za != null) {
      word = LetterAboveMark(
        text: drawn,
        offset: lettersOf(drawn).take(za).join().length,
        letter: 'ظ',
        style: TextStyle(fontFamily: 'Hafs', fontSize: fontSize, height: 1),
        color: m.color ?? MushafColors.ink,
        child: word,
      );
    }
    if (m.mutashabih) {
      // A soft highlight over the word and its marks, without taking room.
      word = Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -1,
            right: -1,
            top: -fontSize * 0.28,
            bottom: -fontSize * 0.3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _mutashabihGlow,
                borderRadius: BorderRadius.circular(fontSize * 0.25),
              ),
            ),
          ),
          word,
        ],
      );
    }
    if (widget.ayahShade?.call(ayah) case final shade?
        when widget.shadeWord?.call(ayah, w) ?? true) {
      // Over the gaps between the words too, so the ayah reads as one.
      word = Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -fontSize * 0.2,
            right: -fontSize * 0.2,
            top: -fontSize * 0.3,
            bottom: -fontSize * 0.35,
            child: ColoredBox(
              key: ValueKey('ayah-shade:${ayah.surah}:${ayah.number}:$w'),
              color: shade,
            ),
          ),
          word,
        ],
      );
    }
    // A word every chosen riwaya reads alike (بِمُؤۡمِنِينَ for Khalaf and
    // Khallad) is coloured still, its rows dropped from the differences: it
    // glows by the shown riwaya's own rows, not as one with none.
    final told = [...m.shown, ...?_letterReadings(ayah, w)];
    final ownRows = told.isNotEmpty
        ? told
        : _baseAt(
            widget.variants,
            widget.settings,
            ayah,
            w,
          ).where((v) => v.word == w).toList();
    // One of two words drawn as one by the idgham, put out, glowing by an
    // asl of its own (وَلِيدٗا وَّلَبِثتَّ: the idgham of «لَبِثتَّ»).
    final part = alert != null && !stopping
        ? _glowingPart(ayah, w, drawnText, shown.font, fontSize)
        : null;
    if (alert != null &&
        !stopping &&
        !stopImala &&
        (part != null ||
            (m.color != null || coloured != null) &&
                // A word of no row of its own, its letter merged into from the
                // ayah before (رَّحِيمٞ ۝ وَّقَٰتِلُوهُمۡ): it glows with that
                // idgham, out when it is put out (the user, 2026-11-24).
                _glows(
                  ownRows.isNotEmpty ? ownRows : _idghamAcrossAyahRows(ayah, w),
                ) ||
            _pairGlows(ayah, w))) {
      // The sin of the sakt stands above the letters: the glow reaches it.
      word = _Alerting(
        top: drawnText.contains('ۜ') ? fontSize * .5 : 0,
        part: part,
        child: word,
      );
    }
    if (m.colors.length > 1 && widget.settings.mode == DisplayMode.highlight) {
      word = Stack(
        clipBehavior: Clip.none,
        children: [
          word,
          Positioned(top: -6, left: 0, child: _Dots(colors: m.colors)),
        ],
      );
    }
    // Every word opens its readings (or its ayah); held, its ayah.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onWordTap(ayah, _tappedWord(ayah, w)),
      onLongPress: widget.onAyahWordTap != null
          ? () => widget.onAyahWordTap!(ayah, w)
          : widget.onAyahTap == null
          ? null
          : () => widget.onAyahTap!(ayah),
      child: word,
    );
  }

  /// The word whose readings a touch on word [w] opens: the second of two
  /// drawn as one by Khalaf's idgham where it has a farsh (مِّن وِّلَٰيَتِهِم:
  /// «بكسر الواو» with its bayt, the idgham beside it, the user, 2026-11-20);
  /// its readings hold the idgham's row too.
  int _tappedWord(Ayah ayah, int w) {
    if (w + 1 >= ayah.words.length ||
        !(_writtenDisplayWord(ayah, w, qcf: false)?.text ?? '').contains(' ')) {
      return w;
    }
    final s = widget.settings;
    final farsh = widget.variants
        .at({...s.selected, ?s.displayed}, ayah.surah, ayah.number, w + 1)
        .any((v) => v.word == w + 1 && !v.isUsul);
    return farsh ? w + 1 : w;
  }

  /// A note of the hamesh tapped: where its readings are stated in the
  /// Shatibiyya and the Durrah.
  void _openReference(Ayah ayah, int w, [Set<String>? only]) {
    if (widget.onHameshTap case final tap?) return tap();
    if (widget.tapTaken?.call() ?? false) return;
    final here = _readingsAt(widget.variants, widget.settings, ayah, w).shown;
    // A note over two words (عَادٗا ٱلُّولَىٰ of Abu Ja'far) holds the readings
    // of its second word too (Qalun's ٱلُّؤۡلَىٰ).
    final end = here
        .where((v) => v.word == w)
        .fold(w + 1, (e, v) => v.word + v.count > e ? v.word + v.count : e);
    final readings = <Variant>[
      for (var i = w; i < end; i++)
        ...(i == w
                ? here
                : _readingsAt(widget.variants, widget.settings, ayah, i).shown)
            .where((v) => v.word == i),
    ];
    readings.addAll(
      _otherBodies(widget.variants, widget.settings, ayah, w, readings),
    );
    // The riwaya shown in place of Hafs, its own farsh told in the hamesh
    // beside Hafs's («الكل»): its evidence first, not Hafs's alone (the user,
    // 2026-12-02).
    final displayed = widget.settings.displayed;
    if (displayed != null && widget.variants.isLoaded(displayed)) {
      readings.insertAll(0, [
        for (var i = w; i < end; i++)
          for (final v in widget.variants.at(
            [displayed],
            ayah.surah,
            ayah.number,
            i,
          ))
            if (v.word == i &&
                !v.isUsul &&
                !v.stopOnly &&
                !readings.any(
                  (r) => r.riwayaId == v.riwayaId && r.word == v.word,
                ))
              v,
      ]);
    }
    // A line of the note tapped: the evidence of its readers alone; the
    // shown riwaya's with those reading as it does, its name merged in theirs
    // («أبو عمرو» for al-Duri with al-Susi shown).
    if (only != null &&
        displayed != null &&
        !only.contains(displayed) &&
        only.any(
          (id) =>
              readingText(
                widget.variants,
                id == hafsId ? null : id,
                ayah,
                w,
                end,
              ) ==
              readingText(widget.variants, displayed, ayah, w, end),
        )) {
      only = {...only, displayed};
    }
    if (only case final only?) {
      final mine = [
        ...readings.where((v) => only.contains(v.riwayaId)),
        // A reader told beside the note by his word alone (Hafs's «كقراءة
        // حفص»): his own reading, its evidence found by it.
        for (final id in only)
          if (!readings.any((v) => v.riwayaId == id))
            Variant(
              riwayaId: id,
              surah: ayah.surah,
              ayah: ayah.number,
              word: w,
              count: end - w,
              text: readingText(
                widget.variants,
                id == hafsId ? null : id,
                ayah,
                w,
                end,
              ),
              kind: VariantKind.farsh,
              rule: 'comparison',
            ),
      ];
      readings
        ..clear()
        ..addAll(mine);
    }
    if (readings.isEmpty) return;
    final shown = _display(ayah, w)?.font == 'Hafs'
        ? _display(ayah, w)!.text
        : ayah.words[w];
    ReferenceSheet.show(
      context,
      readings: readings,
      word: shown,
      hafs: ayah.words.sublist(w, end).join(' '),
      surah: ayah.surah,
      surahNames: [for (final s in widget.quran.surahs) s.nameAr],
      after: _wordsAfter(ayah, end),
    );
  }

  void _openUsulReference(_UsulItem item) {
    // An asl of the band opens its screen at once, the bars not let down,
    // put away by the same touch if down (the user, 2026-12-16).
    widget.tapTaken?.call();
    ReferenceSheet.show(
      context,
      readings: item.readings,
      word: item.text,
      surah: item.ayah.surah,
      surahNames: [for (final s in widget.quran.surahs) s.nameAr],
      after: _wordsAfter(item.ayah, item.word + 1),
    );
  }

  /// The lamp over an asl in the band, its name or its words: its evidence
  /// for all the readers chosen, each word's own (the user, 2026-12-09).
  Widget? _usulLampPanel(String chapter, List<_UsulGroup> of) {
    final readings = <Variant>[];
    final seen = <String>{};
    for (final g in of) {
      for (final i in g.items.values) {
        for (final r in [...i.readings, ...i.joined]) {
          final v = _ofAsl(r, g.label);
          if (v.riwayaId == hafsId ||
              v.rule == 'ayah_count' ||
              (_asHafsRest[r] ?? false)) {
            continue;
          }
          if (!seen.add(
            '${v.riwayaId}:${v.surah}:${v.ayah}:${v.word}:${v.shownDescription}',
          )) {
            continue;
          }
          readings.add(v);
        }
      }
    }
    if (readings.isEmpty) return null;
    final color = of.first.color;
    (String, List<String>) placeOf(Variant v) {
      final ayah = widget.quran.ayah(v.surah, v.ayah);
      return (
        v.word < ayah.words.length ? ayah.words[v.word] : '',
        _wordsAfter(ayah, v.word + 1),
      );
    }

    final (word, after) = placeOf(readings.first);
    return Column(
      key: ValueKey('lamp-usul-asl:$chapter'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'دليل ${_chapterTitle(chapter)}',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        ReadingEvidence(
          readings: readings,
          word: word,
          after: after,
          placeOf: placeOf,
          surahNames: [for (final s in widget.quran.surahs) s.nameAr],
          fontSize: 13,
        ),
      ],
    );
  }

  /// The Quran's words from [w] of the ayah to three ayat on, where a
  /// verse's evidence for the word before stops.
  List<String> _wordsAfter(Ayah ayah, int w) {
    final last = widget.quran.surah(ayah.surah).ayahCount;
    return [
      ...ayah.words.skip(w),
      for (var n = ayah.number + 1; n <= last && n <= ayah.number + 3; n++)
        ...widget.quran.ayah(ayah.surah, n).words,
    ];
  }

  /// A label of the key: the rule explained, for every selected riwaya that
  /// has it, the page's own first.
  void _openUsulGuide(_UsulGroup group) {
    // The asl's name: its screen, the asl explained with its evidence, at
    // once, the bars not let down (the user, 2026-12-16).
    widget.tapTaken?.call();
    final chapter = usulGuideLabel(group.label);
    UsulGuideSheet.show(
      context,
      label: group.label,
      riwayat: {
        for (final i in group.items.values) ...i.riwayat,
        for (final r in widget.settings.selected)
          if (usulOfRiwaya(
            widget.variants,
            widget.quran,
            r,
          ).containsKey(chapter))
            r,
      }.toList(),
      variants: widget.variants,
      quran: widget.quran,
    );
  }

  /// The notes of the words on this page (an ayah running over a page, as
  /// in the Shamarly print, has its other words on the next).
  List<HameshEntry> _hameshEntries(List<Ayah> ayahs) {
    final lines = widget.quran.lines(widget.page);
    final entries = _entriesOf(ayahs, widget.variants, widget.settings);
    if (lines == null) {
      return _ayahsTold(_togetherEntries(entries), [
        for (final a in ayahs)
          for (var w = 0; w < a.words.length; w++) (a, w),
      ]);
    }
    final here = {
      for (final l in lines)
        if (l is TextLine)
          for (final (a, w) in l.words)
            VariantRepository.key(a.surah, a.number, w),
    };
    return _ayahsTold(
      _togetherEntries([
        for (final e in entries)
          if (here.contains(
            VariantRepository.key(e.ayah.surah, e.ayah.number, e.word),
          ))
            e,
      ]),
      [
        for (final l in lines)
          if (l is TextLine) ...l.words,
      ],
    );
  }

  TapGestureRecognizer _recognizer(Ayah ayah, int word) {
    final r = TapGestureRecognizer()
      ..onTap = () => widget.onWordTap(ayah, word);
    _recognizers.add(r);
    return r;
  }
}

const _letterNames = {
  'باء': 'ب',
  'تاء': 'ت',
  'ثاء': 'ث',
  'جيم': 'ج',
  'دال': 'د',
  'ذال': 'ذ',
  'راء': 'ر',
  'زاي': 'ز',
  'سين': 'س',
  'شين': 'ش',
  'صاد': 'ص',
  'ضاد': 'ض',
  'طاء': 'ط',
  'ظاء': 'ظ',
  'فاء': 'ف',
  'قاف': 'ق',
  'كاف': 'ك',
  'لام': 'ل',
  'ميم': 'م',
  'نون': 'ن',
  'واو': 'و',
  'ياء': 'ي',
};

/// Where an idgham's merged letter stands right before the one it merges in,
/// that one doubled, inside the word (لَبِثتُّمۡ: ث then تّ); null if nowhere.
int? _withinWord(List<String> letters, (String, String)? into) {
  if (into == null) return null;
  for (var i = 0; i + 1 < letters.length; i++) {
    if (letters[i].startsWith(into.$1) &&
        letters[i + 1].startsWith(into.$2) &&
        letters[i + 1].contains('ّ')) {
      return i;
    }
  }
  // In Hafs's text, read with the izhar (أَتَّخَذۡتُمۡ for Warsh's
  // «اَتَّخَذتُّمْ»): the quiet letter and the one after it (the user,
  // 2026-11-29).
  for (var i = 0; i + 1 < letters.length; i++) {
    if (letters[i].startsWith(into.$1) &&
        RegExp('[ْۡ]').hasMatch(letters[i]) &&
        letters[i + 1].startsWith(into.$2)) {
      return i;
    }
  }
  return null;
}

/// The two letters an idgham names («بإدغام الدال في الضاد»: د and ض).
(String, String)? _idghamLetters(String description) {
  final m = RegExp(r'إدغام (?:ال)?(\S+) (?:في|ب) ?(?:ال)?(\S+)')
      .firstMatch(description);
  final x = _letterNames[m?[1]], y = _letterNames[m?[2]];
  return x == null || y == null ? null : (x, y);
}

/// The letters of an idgham told «بإدغام التاء في الصاد»: the merged letter
/// (the last of its word, or the one before the other with shadda) and the
/// word it is merged in, as the next word is coloured whole: «لَّهُدِّمَت
/// صَّوَٰمِعُ» colours the ta and «صَّوَٰمِعُ», not the lam of Hafs's own
/// idgham. Null when not told so.
List<int>? _mergedLetters(String description, List<String> letters) {
  final m = RegExp(r'إدغام (?:ال)?(\S+) (?:في|ب) ?(?:ال)?(\S+)')
      .firstMatch(description);
  final x = _letterNames[m?[1]], y = _letterNames[m?[2]];
  if (x == null || y == null) return null;
  // The letters without the space between two words read as one.
  final at = [
    for (final (i, l) in letters.indexed)
      if (l.trim().isNotEmpty) i,
  ];
  bool merges(int j) =>
      letters[at[j]].startsWith(y) && letters[at[j]].contains('ّ');
  final out = <int>[];
  for (var j = 0; j < at.length; j++) {
    if (!letters[at[j]].startsWith(x)) continue;
    if (at[j] == letters.length - 1) out.add(at[j]);
    if (j + 1 < at.length && merges(j + 1)) {
      out.add(at[j]);
      // The next word, when both are drawn as one.
      if (at[j + 1] > at[j] + 1) {
        for (
          var i = at[j + 1];
          i < letters.length && letters[i].trim().isNotEmpty;
          i++
        ) {
          out.add(i);
        }
      }
    }
  }
  return out;
}

/// [word] with the sign of [imala]'s reading: the imala's dot, or the
/// taqlil's diamond (the user, 2026-11-26).
String _signed(Variant imala, String word, [String? reading]) {
  final signed = withImalaSign(word, reading);
  return imala.description.contains('تقليل') ? asTaqlil(signed) : signed;
}

/// A usul imala, or a farsh word read with it (يَٰبُشۡرٰ۪يَ بالتقليل); not the
/// sign under a wasl alif begun with kasra (اَ۪تَّخَذتُّمُ), nor يُوح۪ىٰٓ for
/// نُوحِيٓ, whose taqlil is part of its farsh: the whole word in its colour.
bool _farshImala(Variant v) =>
    v.isUsul ||
    RegExp('إمالة|الإمالة|تقليل|التقليل').hasMatch(v.description) &&
        !v.description.startsWith('بالياء وتقليل');

/// Ibn Dhakwan's imala of the ra and the hamza (رَ۪ءَ۪اكَ), drawn apart so
/// that both signs are seen ([spacedImalaSigns]).
bool _spacedImala(Variant v) => v.riwayaId == 'ibn_dhakwan' && v.isImala;

/// The readings of the riwaya the mushaf shows ([ReaderSettings.displayed])
/// at a Hafs word; none when it shows Hafs.
List<Variant> _baseAt(
  VariantRepository variants,
  ReaderSettings s,
  Ayah ayah,
  int w,
) {
  final base = s.displayed;
  if (base == null || !variants.isLoaded(base)) return const [];
  return variants
      .at([base], ayah.surah, ayah.number, w)
      .where((v) => !v.readsAsHafs && !_irkabAsHafs(v) && !isRoutineMadd(v))
      .toList();
}

/// Fixed colours for general rules; narrator colours for farsh readings.
Color? _colorOf(List<Variant> readings) {
  return ReadingColors.ofReadings(readings);
}

bool _showYaIdafa(
  Variant v,
  Ayah ayah,
  VariantRepository variants,
  ReaderSettings s,
) {
  // Every riwaya's ya as Hafs reads it is no difference (إِنِّيٓ أَعۡلَمُ).
  if (v.rule != 'ya_idafa') return true;
  // Against Hafs's whatever riwaya is shown: the band alike with Ibn Wardan
  // shown as with Hafs (إِنِّيٓ أَخَافُ، المائدة ٢٨; the user, 2026-12-31).
  return showYaqubYaIdafaExample(v, ayah.words[v.word]);
}

/// How the other selected riwayat read a word, compared with the riwaya the
/// mushaf shows (Hafs, or [ReaderSettings.displayed]). Agreement with Hafs
/// is reconstructed when it differs from the displayed reading. Equal
/// readings are omitted; the base keeps its own usul colours.
_Readings _readingsAt(
  VariantRepository variants,
  ReaderSettings s,
  Ayah ayah,
  int w,
) => _readingsMemo.putIfAbsent((
  variants,
  s,
  ayah,
  w,
), () => _readingsOf(variants, s, ayah, w));

typedef _Readings = ({
  List<Variant> all,
  List<Variant> shown,
  List<Color> colors,
  Color? color,
});

/// The readings of each word, worked out once per build of the pages: a
/// word asks for them for its colour, its letters, the key and the hamesh.
final _readingsMemo = <(Object, Object, Ayah, int), _Readings>{};

_Readings _readingsOf(
  VariantRepository variants,
  ReaderSettings s,
  Ayah ayah,
  int w,
) {
  final base = _baseAt(variants, s, ayah, w);
  final all = compareReadings(
    repository: variants,
    ayah: ayah,
    word: w,
    displayed: s.displayed,
    selected: {...s.selected, if (s.compareHafs) hafsId},
  ).where((v) => !v.readsAsHafs && !_irkabAsHafs(v)).toList();
  if (s.displayed == null) {
    all.removeWhere((v) => _readByAll(variants, s, ayah, w, v));
  }
  // Source reminders remain visible when their own riwaya is the base, but
  // for it shown alone: its usul below the page, no hamesh.
  final alone =
      s.displayed != null &&
      !s.compareHafs &&
      {...s.selected, s.displayed}.length == 1;
  if (!alone) all.addAll(base.where((v) => v.isMarginNote));
  // A ya of the idafa or a small idgham the readers differ in: told under
  // its chapter (facesTold), not as a farsh in the hamesh, unless the word
  // has a farsh of its own besides (the user, 2026-11-30).
  // Over every word Hafs's row spans (مَا هِيَهۡ: the ha of the sakt on the
  // second, the user, 2026-11-30). The big idgham too, over either of its two
  // words: Hafs's izhar not told at all.
  bool toldAsUsul(Variant c) {
    if (c.rule != 'comparison') return false;
    final covering = [
      for (var k = c.word; k < c.word + c.count; k++)
        ...variants.at(
          {...s.selected, ?s.displayed},
          ayah.surah,
          ayah.number,
          k,
        ),
    ];
    final own = [
      for (final v in covering)
        if (v.word >= c.word && v.word < c.word + c.count) v,
    ];
    // Any usul, not those of the faced rules alone (the user, 2026-12-01).
    return (own.any((v) => v.isUsul && !v.stopOnly) ||
            covering.any((v) => v.rule == 'idgham_kabir')) &&
        !own.any((v) => !v.isUsul && v.rule != 'comparison');
  }

  all.removeWhere(toldAsUsul);
  // Warsh's «إِسۡرَٰٓءِيلَ» told below the page, under ترقيق الراء, not in the
  // hamesh (the user, 2026-11-29).
  all.removeWhere(
    (v) =>
        v.riwayaId == 'warsh' &&
        RegExp('لا ترقق راؤه.*أعجمي').hasMatch('${v.description} ${v.bookHow}'),
  );
  final shown = all
      .where(
        (v) =>
            s.kinds.contains(v.kind) &&
            !isRoutineMadd(v) &&
            showYaqubMimExample(v, ayah.words[v.word]) &&
            _showYaIdafa(v, ayah, variants, s),
      )
      .toList();
  final colors = [
    for (final id in shown.map((v) => v.riwayaId).toSet())
      ?ReadingColors.ofReadings(shown.where((v) => v.riwayaId == id).toList()),
  ];
  return (
    all: all,
    shown: shown,
    colors: colors,
    color:
        _colorOf(
          base
              .where(
                (v) =>
                    v.isUsul &&
                    !_readByAll(variants, s, ayah, w, v) &&
                    !isRoutineMadd(v) &&
                    showYaqubMimExample(v, ayah.words[v.word]) &&
                    _showYaIdafa(v, ayah, variants, s) &&
                    s.kinds.contains(v.kind),
              )
              .toList(),
        ) ??
        _colorOf(shown),
  );
}

/// Without Hafs to compare with, the mushaf's riwaya is compared with the
/// other selected ones only: a usul all of them read alike (their mim silah)
/// differs from none, so it is not coloured; the usul below the page tell it.
/// Shown alone, nothing of it is coloured.
bool _readByAll(
  VariantRepository variants,
  ReaderSettings s,
  Ayah ayah,
  int w,
  Variant v,
) {
  if (v.isMarginNote || s.compareHafs) return false;
  final readers = {...s.selected, ?s.displayed};
  // The mushaf in one riwaya alone: nothing to compare it with, its farsh
  // its text. Hafs's text with one riwaya selected is compared with it.
  if (readers.length < 2) return s.displayed != null;
  if (!v.isUsul) return false;
  // The small idgham of two words keeps its two letters coloured, as the big
  // one (وَيُعَذِّب مَّن of al-Duri and al-Susi alike; the user, 2026-11-27).
  if (v.rule == 'idgham_saghir' && v.count == 2) return false;
  final key = readingVariantKey(v);
  return readers.every(
    (id) => variants
        .at([id], ayah.surah, ayah.number, w)
        .any((o) => o.isUsul && o.word == w && readingVariantKey(o) == key),
  );
}

/// The usul of the page, by kind: each with its colour, and every word of
/// [words] it is read in, with who reads it so (الإمالة: «هُدَ۪ى» حمزة،
/// الكسائي). The page colours them; they are told once, below it.
List<_UsulGroup> _usulNotes(
  Iterable<(Ayah, int)> words,
  VariantRepository variants,
  ReaderSettings s,
  QuranRepository quran,
) {
  final groups = <String, _UsulGroup>{};
  final hasYaqub = {
    ...s.selected,
    ?s.displayed,
  }.any((id) => const {'ruways', 'rawh'}.contains(id));
  for (final (ayah, w) in words) {
    // Equal rule descriptions can still have different written examples
    // (e.g. Warsh's extended mim silah versus Ibn Kathir's). Do not use
    // the main text's comparison filter to choose the margin examples.
    for (final v in facesTold(
      istifhamTold(
        maddFarqTold(
          ajamiTold(
            majrahaTold(
              irkabTold(
                variants.forBand(
                  {...s.selected, ?s.displayed},
                  ayah.surah,
                  ayah.number,
                  w,
                ),
                ayah,
                w,
                s,
              ),
              ayah,
              w,
              s,
            ),
            ayah,
            w,
          ),
          ayah,
          w,
        ),
        ayah,
        w,
      ),
      ayah,
      w,
      s,
    )) {
      final told = v.usulKind == toldBeside;
      if (!s.kinds.contains(v.kind) ||
          v.word != w ||
          v.inHamesh ||
          v.riwayaId == hafsId &&
              !told &&
              v.bandNote != 'بالإدغام' &&
              !isHafsMajraha(v) &&
              !isHafsAjami(v) &&
              !isHafsMaddFarq(v) &&
              !isRepeatedIstifham(v) ||
          isRoutineMadd(v) ||
          !showYaqubMimExample(v, ayah.words[w]) ||
          // A ya read unlike Hafs told for all who read it, the shown
          // riwaya's fellows with it (وَجۡهِي: حمزة والكسائي وخلف العاشر, the
          // user, 2026-11-14).
          !told &&
              !(_showYaIdafa(v, ayah, variants, s) ||
                  showYaqubYaIdafaExample(v, ayah.words[w])) ||
          v.rule == 'naql_source' ||
          v.rule == 'hamza_source') {
        continue;
      }
      final kinds = usulKindsOf(v);
      // «كٓهيعٓصٓ ذِّكۡرُ» (مريم ١-٢) merged: one item of the two words for all
      // who merge them, not a reader's each with its own imala, nor ذِّكۡرُ
      // apart (the user, 2026-11-15).
      // «هَلَكَ» shaded with «مَالِيَهۡۜ» (الحاقة ٢٩) for its colour alone: told
      // once, with «مَالِيَهۡۜ» (the user, 2026-12-07).
      if (v.surah == 69 && v.ayah == 29 && v.word == 0 && v.rule == 'no_sakt') {
        continue;
      }
      final kafDhikr =
          v.surah == 19 &&
          (v.ayah == 1 || v.ayah == 2) &&
          v.word == 0 &&
          v.rule == 'idgham_saghir';
      final text = kafDhikr
          ? 'كٓهيعٓصٓ ذِّكۡرُ'
          : usulReadingText(
              v,
              ayah,
              variants,
              nextAyah: ayah.number < quran.surah(ayah.surah).ayahCount
                  ? quran.ayah(ayah.surah, ayah.number + 1)
                  : null,
              previousAyah: v.word == 0 && ayah.number > 1
                  ? quran.ayah(ayah.surah, ayah.number - 1)
                  : null,
            );
      for (final (label, _) in kinds) {
        // The silah of the mim told with it alone, the rest as Hafs's: not
        // Warsh's nor Abu Ja'far's «يَامُرُكُمُۥ» (البقرة ٦٧) (the user,
        // 2026-12-09).
        final word = label == 'صلة ميم الجمع' && !kafDhikr
            ? _silahAlone(ayah.words[w], text)
            : text;
        // The ha of the pronoun's damma one face, its own or the mim's, told
        // by «وصلًا فقط» and «وصلًا ووقفًا» beside the word: «عَلَيۡهُمُ
        // ٱلۡأَوَّلِينَ» of Hamza, Ya'qub and Khalaf one row (المائدة ١٠٧; the
        // user, 2027-01-01).
        final faces = v.rule == 'ha_damir'
            ? const <String>[]
            : ReadingColors.labelForRule(v.rule) != null ||
                  v.isLinHamz ||
                  v.rule == 'ya_zaida' ||
                  label.startsWith('الهمزتان من كلمتين') ||
                  label.contains('همز') &&
                      (v.usulWays.length > 1 ||
                          v.rule == 'tasheel_pair' ||
                          v.rule == 'tasheel_word')
            // Hisham's and Hamza's rawm with the madd one face to group by.
            ? [for (final w in v.usulWays) rawmMaddShared(w)]
            : const <String>[];
        // A verified reader's two hamzas told only in the row's wording.
        final ways =
            faces.isEmpty &&
                usulUnifiedRiwayat.contains(v.riwayaId) &&
                label.startsWith('الهمزتان من كلم') &&
                v.description.isNotEmpty
            ? [v.description.replaceFirst(RegExp('^ب'), '')]
            : faces;
        // Equal labels need separate groups when their permitted faces
        // differ (qasr / ishba', arid movement, or changed badal).
        final groupKey = '$label:${ways.join('|')}';
        final g = groups.putIfAbsent(
          groupKey,
          () => _UsulGroup(label, ReadingColors.forLabel(label)),
        );
        g.ways.addAll(ways);
        // One word however a reader's text marks its pause («رَّبِّهِمُۥۖ»),
        // or its font writes the sukun and the ya («مَعِے»، «مَعِي»).
        final same = word
            .replaceAll(RegExp('[ۖ-ۜ]'), '')
            // Nor its imala's sign, written in joining and not at the stop
            // (al-Susi's «يَرَ۪ى» and al-Duri's «يَرَى»).
            .replaceAll(RegExp('[۪ٜ]'), '')
            .replaceAll('ۡ', 'ْ')
            .replaceAll(RegExp('[ىے]'), 'ي')
            // Nor its madd, Qalun's short and Warsh's long (ٱلنَّبِيٓءُ إِنَّآ).
            .replaceAll(
              RegExp(label.startsWith('الهمزتان من كلمتين') ? 'ٓ' : r'(?!)'),
              '',
            )
            // Nor the silah of its mim, told in its own chapter: Warsh's
            // «يُوَاخِذُكُم» and Abu Ja'far's «يُوَاخِذُكُمُۥ بِمَا» one (المائدة
            // ٨٩; the user, 2027-01-01).
            .replaceAll(
              RegExp(label == 'صلة ميم الجمع' ? r'(?!)' : r'مُۥٓ?(?= |$)'),
              'م',
            )
            // Nor its dhal merged into the ta, told in its own chapter: one
            // silah of «أَتَّخَذۡتُمُۥ» for al-Bazzi and Abu Ja'far.
            .replaceAllMapped(
              RegExp('ذْ?ت([َُِ]?)ّ?([َُِ]?)'),
              (m) => 'ذت${m[1]}${m[2]}',
            );
        final item = g.items.putIfAbsent(
          kafDhikr
              ? 'kaf-dhikr'
              : hasYaqub
              // Told beside an item of its own (قالون: «ٱتَّخَذۡتُمُ» بالإظهار
              // apart from Rawh's merging, the user, 2026-12-06).
              ? 'yaqub:${v.stopOnly}:$same:${v.hamzaReplacement}'
                    '${label == 'التقليل' && v.description.contains('بخلف') ? ':khulf' : ''}'
                    '${told ? ':told' : ''}'
              // Al-Susi's stop and wasl by khulf, al-Duri's stop: one word
              // (يَرَى ٱلَّذِينَ) (the user, 2026-11-27).
              : '${ayah.surah}:${ayah.number}:$w:${v.stopOnly || v.bandNote.startsWith(_susiWaslKhulf)}:$same:${v.hamzaReplacement}'
                    // Hafs told beside (أَخَذۡتُمۡ) an item of his own, not
                    // one with the merging reader's (أَخَذتُّمۡ).
                    '${told ? ':told' : ''}'
                    // Qalun's two faces of «ٱلتَّوۡرَىٰةَ» a row of his own,
                    // not with Warsh's and Hamza's taqlil alone (the user,
                    // 2026-12-20).
                    '${v.fathPreferred ? ':fath' : ''}'
                    // Warsh's taqlil by khulf a row apart from Abu 'Amr's
                    // without it (عِيسَى، المائدة ١١٦; the user, 2027-01-01).
                    '${label == 'التقليل' && v.description.contains('بخلف') ? ':khulf' : ''}',
          () => _UsulItem(
            ayah,
            w,
            word,
            v.stopOnly,
            v.hamzaReplacement ??
                ((v.riwayaId == 'ruways' &&
                            const {
                              'tasheel_word',
                              'tasheel_pair',
                            }.contains(v.rule) &&
                            v.description.contains('تسهيل')) ||
                        v.riwayaId == 'warsh' &&
                            v.rule == 'tasheel_word' &&
                            RegExp(r'^[اأ]َ[وي][ْۡ]۟').hasMatch(word)
                    ? ''
                    : null),
          ),
        );
        item.riwayat.add(v.riwayaId);
        item.readings.add(v);
        // «كٓهيعٓصٓ ذِّكۡرُ» one place, though over two ayat: no «(معًا)» (the
        // user, 2026-11-22).
        if (!kafDhikr) {
          item.spots.add(VariantRepository.key(ayah.surah, ayah.number, w));
        }
      }
    }
  }
  // A word's places read by other readers told apart (the user,
  // 2026-12-02).
  for (final g in groups.values) {
    _splitByReaders(g, quran);
  }
  // Every usul: the chosen who read the word as Hafs, «بقية القراء», told
  // beside those who read it otherwise, by Hafs's way of the chapter
  // (وَٱلصَّٰبِـِٔينَ: «بقية القراء: إثبات الهمزة كحفص») (the user, 2026-12-01).
  _restTold(groups, variants, s);
  // Warsh's «إِسۡرَٰٓءِيلَ»: not in the hamesh, but a note after the words of
  // ترقيق الراء (the user, 2026-11-29).
  // And «عِمۡرَٰنَ» likewise (the user, 2026-12-01).
  if ({...s.selected, ?s.displayed}.contains('warsh') &&
      s.kinds.contains(VariantKind.usul)) {
    // «ملاحظة: (عِمْرَٰنَ) تفخم الراء ...»: the page's words of it first (the
    // user, 2026-12-29).
    String? noteOf(bool Function(String) of, String text) {
      // A word once, whatever its ending (إِسۡرَٰٓءِيلَ، إِسۡرَٰٓءِيلُ).
      final named = <String, String>{};
      for (final e in words) {
        final word = noteWord(e.$1.words[e.$2]);
        if (of(word)) {
          named.putIfAbsent(
            _lettersOf(word).replaceAll(RegExp('[وفب]?ال?'), ''),
            () => word,
          );
        }
      }
      return named.isEmpty
          ? null
          : 'ملاحظة: (${named.values.join('، ')}) $text';
    }

    final notes = [
      ?noteOf((w) => isIsrail(w) || isImran(w) || isIbrahim(w), _ajamiRaNote),
      ?noteOf(isTakrirRa, _takrirRaNote),
      ?noteOf(isIram, _iramNote),
      ?noteOf(isIstilaRa, _istilaRaNote),
    ];
    if (notes.isNotEmpty) {
      (groups.values.where((g) => g.label == 'ترقيق الراء').firstOrNull ??
              (groups['ترقيق الراء:'] = _UsulGroup(
                'ترقيق الراء',
                MushafColors.rule,
              )))
          .note = notes.join(
        '\n',
      );
    }
  }
  // Warsh's words of a hamza after a sound sakin joined to it, and
  // «إِسۡرَٰٓءِيلَ»: notes under مد البدل, the words not shaded (the user,
  // 2026-12-01).
  if ({...s.selected, ?s.displayed}.contains('warsh') &&
      s.kinds.contains(VariantKind.usul)) {
    final notes = <String>{
      for (final e in words)
        if (sakinHamzaWord(e.$1.words[e.$2]) case final name?)
          'ملحوظة: كلمة $name ليس بها بدل لورش، والسبب وقوع الهمزة بعد حرف ساكن '
              'صحيح متصل بها',
      if (words.any((e) => isIsrail(e.$1.words[e.$2]))) _israilBadalNote,
      for (final e in words)
        if (_lettersOf(e.$1.words[e.$2]).contains('ؤاخذ'))
          _yuakhidhNote(
            e.$1.words[e.$2]
                .replaceAll(RegExp('[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
                .replaceAll('ٱ', 'ا'),
          ),
    };
    if (notes.isNotEmpty) {
      final g =
          groups.values.where((g) => g.label == 'مد البدل').firstOrNull ??
          (groups['مد البدل:'] = _UsulGroup('مد البدل', MushafColors.green));
      g.note = [?g.note, ...notes].join('\n');
    }
  }
  // Warsh's «وَمَحۡيَايَ» (الأنعام ١٦٢): its ya by khulf and its alif leaned
  // by khulf, four faces told in a note under ياءات الإضافة (the user,
  // 2026-12-09).
  if ({...s.selected, ?s.displayed}.contains('warsh') &&
      s.kinds.contains(VariantKind.usul)) {
    final notes = <String>{
      for (final (ayah, w) in words)
        if (variants.at(['warsh'], ayah.surah, ayah.number, w) case final rows
            when rows.any(
                  (v) =>
                      v.rule == 'ya_idafa' && v.description.startsWith('بخلف'),
                ) &&
                rows.any(
                  (v) =>
                      v.rule != 'ya_idafa' &&
                      v.isImala &&
                      v.description.contains('بخلف'),
                ))
          'ملحوظة: لورش في «${noteWord(ayah.words[w])}» أربعة أوجه: وجهان بتقليل الألف '
              'مع إسكان ياء الإضافة وفتحها، ووجهان بفتح الألف مع إسكان ياء '
              'الإضافة وفتحها',
    };
    if (notes.isNotEmpty) {
      final g =
          groups.values.where((g) => g.label == 'ياءات الإضافة').firstOrNull ??
          (groups['ياءات الإضافة:'] = _UsulGroup(
            'ياءات الإضافة',
            MushafColors.green,
          ));
      g.note = [?g.note, ...notes].join('\n');
    }
  }
  // Warsh's «جملة الإيواء»: seven words of a hamza that is the word's fa he
  // keeps, told in a note under الهمز المفرد wherever one is on the page, the
  // word not shaded (the user, 2026-12-13).
  // The words named before it, «وَمَأْوَاهُمْ» (the user, 2026-12-14).
  final iwa = {
    for (final e in words)
      if (isIwaWord(e.$1.words[e.$2])) '«${noteWord(e.$1.words[e.$2])}»',
  };
  if ({...s.selected, ?s.displayed}.contains('warsh') &&
      s.kinds.contains(VariantKind.hamza) &&
      iwa.isNotEmpty) {
    const label = 'الهمز المفرد';
    final g =
        groups.values
            .where((g) => usulGuideLabel(g.label) == label)
            .firstOrNull ??
        (groups['$label:'] = _UsulGroup(label, ReadingColors.forLabel(label)));
    g.note = [?g.note, 'ملحوظة: ${iwa.join('، ')} $_iwaNote'].join('\n');
  }
  // A word on the page again in another ayah with the question's hamza or
  // without it, which readers read alike: its ayah told beside it, where it
  // is told once («أَئِنَّكُمۡ - آية ٢٩» beside «إِنَّكُمۡ» of ٢٨, العنكبوت; the
  // user, 2026-12-06).
  String plain(String word) => _lettersOf(word).replaceAll('ا', '');
  // «يَشَإِ ٱللَّهُ» and «يَشَأۡ يَجۡعَلۡهُ» (الأنعام ٣٩): one word, its hamza's seat
  // aside (the user, 2027-01-01).
  String seatless(String word) =>
      _bareOf(word).replaceAll(RegExp('[أإؤئ]'), 'ء');
  for (final g in groups.values) {
    for (final i in g.items.values) {
      final own = i.ayah.words[i.word];
      i.twinOnPage = words.any(
        (e) =>
            (e.$1.surah, e.$1.number, e.$2) !=
                (i.ayah.surah, i.ayah.number, i.word) &&
            seatless(e.$1.words[e.$2]) == seatless(own),
      );
      i.againOnPage = words.any(
        (e) =>
            (e.$1.surah, e.$1.number) != (i.ayah.surah, i.ayah.number) &&
            _bareOf(e.$1.words[e.$2]) == _bareOf(own) &&
            plain(e.$1.words[e.$2]) != plain(own),
      );
    }
  }
  // In the order the user set, the page's order within one rank.
  final counting = _ayahCounting(words, s, quran);
  final ordered = [?counting, ...groups.values].indexed.toList()
    ..sort((a, b) {
      final r = _chapterRank(a.$2.label).compareTo(_chapterRank(b.$2.label));
      return r != 0 ? r : a.$1.compareTo(b.$1);
    });
  return [for (final (_, g) in ordered) g];
}

/// The new asl after the usul (the user, 2026-12-01).
const ayahCountLabel = 'الإختلاف في عد الآي';

/// Where the chosen readers, the shown one among them, count an ayah's end
/// otherwise than Hafs on these words: those alike in it on one row, by
/// their words and their own ayah number; Hafs and those reading as he does
/// not told (the user, 2026-12-01).
///
/// Counted where Hafs does not: its last three words, then its number
/// (﴿صِرَٰطَ ٱلَّذِينَ أَنۡعَمۡتَ عَلَيۡهِمۡ ٦﴾). Not counted where Hafs does:
/// those three words, dots for the rest of the ayah, its last two words
/// where it ends, then its number. Al-Fatiha's basmala, not counted by those
/// who do not count it, told alone.
_UsulGroup? _ayahCounting(
  Iterable<(Ayah, int)> words,
  ReaderSettings s,
  QuranRepository quran,
) {
  final numbering = quran.numbering;
  if (numbering == null || !s.kinds.contains(VariantKind.usul)) return null;
  final readers = {...s.selected, ?s.displayed}.where((r) => r != hafsId);
  const kufi = 'kufi';
  final systems = {
    for (final r in readers) r: AudioNumbering.displaySystemFor(r),
  };
  if (systems.values.every((v) => v == kufi)) return null;
  // The ayah's number, which the print's font draws in its end sign.
  String end(int n) => ' ${arabicDigits(n)}';
  final g = _UsulGroup(ayahCountLabel, MushafColors.green);
  for (final (ayah, w) in words) {
    final hafs = numbering.markerAt(kufi, ayah.surah, ayah.number, w) != null;
    // Each reader unlike Hafs here, by what his row tells.
    final rows =
        <String, (String text, String how, String where, List<String> who)>{};
    for (final r in readers) {
      final system = systems[r]!;
      final own = numbering.markerAt(system, ayah.surah, ayah.number, w);
      if ((own != null) == hafs) continue;
      final start = math.max(0, w - 2);
      final three = ayah.words.sublist(start, w + 1).join(' ');
      final String text;
      final String how;
      // Where his ayah ends, told beside the face (لم يعدّها رأس آية).
      var where = '';
      if (own != null) {
        text = '$three${end(own)}';
        how = 'عدّها رأس آية';
      } else if (ayah.surah == 1 && ayah.number == 1) {
        // The basmala whole.
        text = ayah.words.join(' ');
        how = 'لم يعدّ البسملة آية';
      } else {
        final next = numbering.nextEnd(system, ayah.surah, ayah.number, w);
        if (next == null) continue;
        final at = quran.ayah(ayah.surah, next.at.ayah);
        final from = math.max(0, next.at.word - 1);
        final last = at.words.sublist(from, next.at.word + 1).join(' ');
        // Hafs's words and his number; the reader's ayah beside the face
        // (the user, 2026-12-01).
        text = '$three${end(ayah.number)}';
        where = '$three ... $last${end(next.number)}';
        how = 'لم يعدّها رأس آية';
      }
      (rows['$how|$text|$where'] ??= (text, how, where, <String>[])).$4.add(r);
    }
    for (final MapEntry(key: key, value: (text, how, where, who))
        in rows.entries) {
      final item = g.items['${ayah.surah}:${ayah.number}:$w:$key'] = _UsulItem(
        ayah,
        w,
        text,
        false,
        null,
      );
      for (final r in who) {
        item.riwayat.add(r);
        item.readings.add(
          Variant(
            riwayaId: r,
            surah: ayah.surah,
            ayah: ayah.number,
            word: w,
            count: 1,
            text: text,
            kind: VariantKind.usul,
            description: how,
            rule: 'ayah_count',
            usulText: where,
          ),
        );
      }
    }
  }
  return g.items.isEmpty ? null : g;
}

/// In each verified chapter's table, beside each word told, the chosen who
/// have no reading of their own there: told by Hafs's way of the chapter
/// ([hafsWayIn]), as he reads.
/// The readings [_restTold] adds, those reading the word as Hafs: no
/// evidence of the asl in the lamp (قِيلَ لَهُمۡ: the idgham's bayts alone,
/// the user, 2026-12-09).
final _asHafsRest = Expando<bool>();

void _restTold(
  Map<String, _UsulGroup> groups,
  VariantRepository variants,
  ReaderSettings s,
) {
  final readers = {
    ...s.selected,
    ?s.displayed,
    if (s.displayed == null || s.compareHafs) hafsId,
  };
  for (final g in groups.values) {
    if (!_isUnifiedGroup(g)) continue;
    final chapter = usulGuideLabel(g.label);
    for (final MapEntry(key: key, value: i) in g.items.entries.toList()) {
      if (i.stopOnly ||
          i.readings.isEmpty ||
          i.readings.any((v) => v.usulKind == toldBeside || v.stopOnly)) {
        continue;
      }
      final first = i.readings.first;
      final count = first.count;
      final ayah = i.ayah;
      final w = i.word;
      if (w + count > ayah.words.length) continue;
      // Told already beside it (facesTold).
      final spot = VariantRepository.key(ayah.surah, ayah.number, w);
      if (g.items.values.any(
        (o) =>
            o.readings.any((v) => v.usulKind == toldBeside) &&
            o.spots.contains(spot),
      )) {
        continue;
      }
      // Who reads the word otherwise in any way is not «as Hafs».
      final busy = {
        for (final v in variants.forBand(readers, ayah.surah, ayah.number, w))
          if (!v.stopOnly) v.riwayaId,
        ...i.riwayat,
      };
      final rest = readers.difference(busy);
      if (rest.isEmpty) continue;
      final hafs = ayah.words.sublist(w, w + count).join(' ');
      final note = hafsWayIn(chapter, g.label, first, hafs);
      if (note == null) continue;
      final told = _UsulItem(ayah, w, hafs, false, null);
      for (final id in rest) {
        told.riwayat.add(id);
        final v = Variant(
          riwayaId: id,
          surah: ayah.surah,
          ayah: ayah.number,
          word: w,
          count: count,
          text: hafs,
          kind: first.kind,
          description: note,
          rule: first.rule,
          usulKind: toldBeside,
        );
        _asHafsRest[v] = true;
        told.readings.add(v);
      }
      told.spots
        ..clear()
        ..addAll(i.spots);
      g.items['$key:rest'] = told;
    }
  }
}

/// Hafs's «ءَا۬عۡجَمِيّٞ» (فصلت ٤٤) in the band.
bool isHafsAjami(Variant v) =>
    v.riwayaId == hafsId && v.surah == 41 && v.ayah == 44 && v.word == 8;

/// «ءَا۬عۡجَمِيّٞ» (فصلت ٤٤) under «الهمزتان من كلمة»: wherever a chosen reader
/// is told in it, Hafs's own row under it, «بتسهيل الثانية» (the user,
/// 2026-11-25).
@visibleForTesting
Iterable<Variant> ajamiTold(Iterable<Variant> rows, Ayah ayah, int w) {
  if (ayah.surah != 41 || ayah.number != 44 || w != 8) return rows;
  final list = rows.toList();
  if (!list.any((v) => v.word == 8 && v.rule == 'tasheel_word')) return list;
  return [
    ...list,
    Variant(
      riwayaId: hafsId,
      surah: 41,
      ayah: 44,
      word: 8,
      count: 1,
      text: ayah.words[8],
      kind: VariantKind.hamza,
      description: 'بتسهيل الثانية',
      rule: 'tasheel_word',
      usulWays: const ['تسهيل الثانية'],
    ),
  ];
}

/// The two faces of «مد الفرق» Hafs reads too (ءَآلذَّكَرَيۡنِ، ءَآللَّهُ).
const _hafsMaddFarqWays = [
  'تسهيل همزة الوصل بلا إدخال',
  'إبدال همزة الوصل ألفًا مع المد المشبع (٦ حركات)',
];

/// Hafs's row of «مد الفرق» in the band.
bool isHafsMaddFarq(Variant v) =>
    v.riwayaId == hafsId &&
    v.rule == 'hamza_wasl' &&
    v.usulWays.join('|') == _hafsMaddFarqWays.join('|');

/// «ءَآلذَّكَرَيۡنِ» (الأنعام ١٤٣-١٤٤) and words like it under «مد الفرق»:
/// Hafs with the reader who reads its two faces as he does (ورش، حفص; the
/// user, 2026-12-09).
@visibleForTesting
/// «الاستفهام المكرر» where a chosen reader is told: Hafs's own row too, his
/// question at both, the two words written «أَءِذَا، أَءِنَّا» (الرعد ٥ and the
/// rest he questions twice; the user, 2026-12-13).
@visibleForTesting
Iterable<Variant> istifhamTold(Iterable<Variant> rows, Ayah ayah, int w) {
  final at = '${ayah.surah}:${ayah.number}:$w';
  final i = repeatedIstifham.toList().indexOf(at);
  // «إِنَّكُمۡ ... أَئِنَّكُمۡ» (العنكبوت ٢٨-٢٩): Hafs's first a statement.
  if (i < 0 || ayah.surah == 29) return rows;
  final list = rows.toList();
  if (list.any((v) => v.riwayaId == hafsId && v.word == w) ||
      !list.any((v) => v.word == w && isRepeatedIstifham(v))) {
    return list;
  }
  final pair = repeatedIstifham.toList().sublist(i - i % 2, i - i % 2 + 2);
  // The other word in the next ayah (النازعات ١٠-١١): «أَءِذَا» of ١١.
  String bare(String place) {
    final [s, a, n] = place.split(':').map(int.parse).toList();
    final word = s == ayah.surah && a == ayah.number
        ? ayah.words[n]
        : place == '79:11:0'
        ? 'أَءِذَا'
        : 'أَءِنَّا';
    return word.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '');
  }

  final names = [for (final p in pair) bare(p)];
  return [
    ...list,
    Variant(
      riwayaId: hafsId,
      surah: ayah.surah,
      ayah: ayah.number,
      word: w,
      count: 1,
      text: ayah.words[w],
      kind: VariantKind.hamza,
      description: 'بالاستفهام مع التحقيق',
      rule: 'tasheel_word',
      usulWays: [
        'الاستفهام في الأولى والثانية بالتحقيق في '
            '${names.map((t) => '«$t»').join(' و')}',
      ],
    ),
  ];
}

Iterable<Variant> maddFarqTold(Iterable<Variant> rows, Ayah ayah, int w) {
  final list = rows.toList();
  final of = list
      .where(
        (v) =>
            v.word == w &&
            v.riwayaId != hafsId &&
            v.rule == 'hamza_wasl' &&
            v.usulWays.join('|') == _hafsMaddFarqWays.join('|'),
      )
      .firstOrNull;
  if (of == null || list.any((v) => v.riwayaId == hafsId)) return list;
  return [
    ...list,
    Variant(
      riwayaId: hafsId,
      surah: ayah.surah,
      ayah: ayah.number,
      word: w,
      count: of.count,
      text: of.text,
      kind: of.kind,
      description: of.description,
      rule: of.rule,
      usulWays: of.usulWays,
    ),
  ];
}

/// [v] as told under [label] alone, for its evidence: Warsh's «وَتَاب۪ىٰ»
/// (التوبة ٨) its ibdal under the ibdal, its taqlil under the taqlil; a naql
/// with a taqlil likewise (the user, 2026-12-09).
Variant _ofAsl(Variant v, String label) {
  // «ءَآلۡـَٰٔنَ» (يونس) under النقل: its naql's evidence, not مد الفرق's.
  if (label == 'النقل' && v.rule == 'hamza_wasl') {
    return Variant(
      riwayaId: v.riwayaId,
      surah: v.surah,
      ayah: v.ayah,
      word: v.word,
      count: v.count,
      text: v.text,
      kind: v.kind,
      description: v.description,
      rule: 'naql',
    );
  }
  final d = v.description;
  if (!d.contains('، ') || d.startsWith('بخلف')) return v;
  final imala = label == 'التقليل' || label == 'الإمالة';
  final parts = d.split('، ');
  bool leans(String p) => RegExp('تقليل|إمالة').hasMatch(p);
  final keep = [
    for (final p in parts)
      if (leans(p) == imala) p,
  ];
  if (keep.isEmpty || keep.length == parts.length) return v;
  return Variant(
    riwayaId: v.riwayaId,
    surah: v.surah,
    ayah: v.ayah,
    word: v.word,
    count: v.count,
    text: imala ? v.text : v.text.replaceAll('۪', ''),
    kind: imala ? VariantKind.usul : v.kind,
    description: keep.join('، '),
    rule: imala ? '' : v.rule,
    stopOnly: v.stopOnly,
    usulText: v.usulText,
    usulWays: v.usulWays,
  );
}

/// Hafs's «مَجۡر۪ىٰهَا» (هود ٤١) in the band.
bool isHafsMajraha(Variant v) =>
    v.riwayaId == hafsId &&
    v.surah == 11 &&
    v.ayah == 41 &&
    v.word == 5 &&
    v.isImala;

/// «مَجۡر۪ىٰهَا» (هود ٤١) told under the imala with Hafs among those who lean
/// it, when his text is the page's or he is compared: «وَحَفْصُهُمْ يُوَالِي
/// بِمَجْرَاهَا» (the user, 2026-11-23).
@visibleForTesting
Iterable<Variant> majrahaTold(
  Iterable<Variant> rows,
  Ayah ayah,
  int w,
  ReaderSettings s,
) {
  if (ayah.surah != 11 || ayah.number != 41 || w != 5) return rows;
  if (s.displayed != null && !s.compareHafs) return rows;
  return [
    ...rows,
    Variant(
      riwayaId: hafsId,
      surah: 11,
      ayah: 41,
      word: 5,
      count: 1,
      text: ayah.words[5],
      kind: VariantKind.usul,
      description: 'بإمالة الألف',
      rule: '',
    ),
  ];
}

/// «ٱرۡكَب مَّعَنَا» (هود ٤٢) merged as Hafs merges it: no colour on the page
/// (the user, 2026-12-02).
bool _irkabAsHafs(Variant v) =>
    v.rule == 'idgham_saghir' &&
    v.surah == 11 &&
    v.ayah == 42 &&
    v.description == 'بإدغام الباء في الميم';

/// «ٱرۡكَب مَّعَنَا» (هود ٤٢) under the idgham: where the chosen readers
/// differ in it, every one of them told, «(بالإظهار)» or «(بالإدغام)», Hafs
/// too; where they agree, not told at all. This word alone, not a rule for
/// the others (the user, 2026-11-22).
@visibleForTesting
Iterable<Variant> irkabTold(
  Iterable<Variant> rows,
  Ayah ayah,
  int w,
  ReaderSettings s,
) {
  if (ayah.surah != 11 || ayah.number != 42 || w != 13) return rows;
  bool irkab(Variant v) => v.word == 13 && v.rule == 'idgham_saghir';
  final list = rows.toList();
  final own = list.where(irkab).toList();
  // Hafs among them when his text is the page's or he is compared.
  final hafs = s.displayed == null || s.compareHafs;
  final chosen = {...s.selected, ?s.displayed}..remove(hafsId);
  String face(Variant? v) =>
      v == null || v.description == 'بإدغام الباء في الميم'
      ? 'idgham'
      : v.description == 'بالإظهار'
      ? 'izhar'
      : 'both';
  final faces = {
    for (final id in chosen)
      face(own.where((v) => v.riwayaId == id).firstOrNull),
    if (hafs) 'idgham',
  };
  final rest = list.where((v) => !irkab(v));
  // Read as Hafs's by one chosen (Abu 'Amr's idgham): told for both, Hafs
  // and he, «(بالإدغام)» (the user, 2026-12-02).
  final asHafs =
      faces.length == 1 && faces.contains('idgham') && own.isNotEmpty;
  if (!asHafs && faces.length < 2 && !faces.contains('both')) return rest;
  Variant told(Variant v, String note) => Variant(
    riwayaId: v.riwayaId,
    surah: v.surah,
    ayah: v.ayah,
    word: v.word,
    count: v.count,
    text: v.text,
    kind: v.kind,
    description: v.description,
    rule: v.rule,
    certified: v.certified,
    usulWays: v.usulWays,
    usulKind: v.usulKind,
    bandNote: note,
  );
  return [
    ...rest,
    for (final v in own) face(v) == 'idgham' ? told(v, 'بالإدغام') : v,
    if (hafs)
      Variant(
        riwayaId: hafsId,
        surah: 11,
        ayah: 42,
        word: 13,
        count: 2,
        text: 'ٱرۡكَب مَّعَنَا',
        kind: VariantKind.usul,
        description: 'بإدغام الباء في الميم',
        rule: 'idgham_saghir',
        bandNote: 'بالإدغام',
      ),
  ];
}

/// A chapter's title with one unbroken line under it, the space between its
/// words too (ياءات الإضافة، مد البدل): the font's underline breaks there
/// (the user, 2026-11-30).
Widget _underlined(bool on, Color color, Widget child) => !on
    ? child
    : DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: color, width: 0.8)),
        ),
        child: child,
      );

/// Whether [i]'s word is told in [g] more than once for one reader, by
/// different rulings at different places (مُوسَىٰ - آية ٥١، مُوسَىٰ - آية ٥٣).
String _anyAlif(String letters) => letters.replaceAll(RegExp('[أإآٱ]'), 'ا');

/// A word's vowels in order, its sukun of either sign.
String _vowelsOf(String word) =>
    word.replaceAll('ۡ', 'ْ').replaceAll(RegExp('[^ً-ْ]'), '');

bool _repeatedFor(_UsulGroup g, _UsulItem i) {
  final alike = [
    for (final (o, _) in _together(_placesApart(g.items.values)))
      // Warsh's «اِنِّيَ» after the naql one word with «إِنِّيَ».
      // Not one of other vowels: «ءَامَنُواْ (جميعًا)» beside «ءَامِنُواْ» with no
      // ayah (the user, 2026-12-31).
      if (_anyAlif(_lettersOf(o.text)) == _anyAlif(_lettersOf(i.text)) &&
          _vowelsOf(o.text) == _vowelsOf(i.text))
        o,
  ];
  // By another ruling: a reader's two places told alike (قَد جَّآءَكُمۡ of
  // المائدة ١٥ twice for Hisham) are one «(معًا)» with no ayah (the user,
  // 2026-12-31).
  final seen = <String, String>{};
  for (final o in alike) {
    for (final id in o.riwayat) {
      final ruling = [
        o.stopOnly,
        for (final v in o.readings)
          if (v.riwayaId == id) v.description,
      ].join('|');
      final before = seen[id];
      if (before != null && before != ruling) return true;
      seen[id] = ruling;
    }
  }
  return false;
}

/// A reader's face told beside the others' in their chapter, not a row of his
/// own data ([facesTold]).
const toldBeside = 'told-beside';

/// The line-first print glyphs whose ink stands out past their advance on
/// the line's start, in ems: of all 1,639 lines begun with a waw, measured
/// from the QCF V2 page fonts (2026-12-01), only these two.
const _lineStartOverhang = {'6:138:0': .34, '16:49:0': .12};

/// The rules whose faces change the word's vowel or build (إِنِّيَ، ٱتَّخَذتُّمُ):
/// told as usul, each reader beside the word, never a farsh in the hamesh.
/// The single hamza's ibdal too: those who keep it told beside (فَٱسۡتَـٔۡذَنُوكَ:
/// «الدوري، حفص: بإثبات الهمزة وعدم إبدالها», the user, 2026-12-01).
const _facedRules = {
  'ya_idafa',
  'idgham_saghir',
  'ha_damir',
  'ha_sakt',
  'ibdal_single',
  'hamza_zaida',
};

/// A row of a faced rule; of the added hamza only «هُزُؤٗا», Hafs's «بالواو»
/// beside it (the user, 2026-12-01).
bool _faced(Variant v) =>
    _facedRules.contains(v.rule) &&
    (v.rule != 'hamza_zaida' || isHuzuwan(v.text));

/// Where the readers on the page differ in a ya of the idafa or a small
/// idgham, every one of them told beside the word in its chapter: Hafs, or
/// the riwaya shown, or one of the hamesh, «إِنِّيٓ (بإسكان ياء الإضافة)
/// (حفص)» beside «إِنِّيَ (بفتح ياء الإضافة) (ورش)», «أَتَّخَذۡتُمۡ (بالإظهار)
/// (حفص)» beside «(بإدغام الذال في التاء) (ورش)» (the user, 2026-11-30).
@visibleForTesting
Iterable<Variant> facesTold(
  Iterable<Variant> rows,
  Ayah ayah,
  int w,
  ReaderSettings s,
) {
  final list = rows.toList();
  // «ٱرۡكَب مَّعَنَا» told by its own (irkabTold).
  if (ayah.surah == 11 && ayah.number == 42 && w == 13) return list;
  final readers = {
    ...s.selected,
    ?s.displayed,
    if (s.displayed == null ||
        s.compareHafs ||
        // «يَلۡهَثۚ ذَّٰلِكَ» (الأعراف ١٧٦): Hafs always beside (the user,
        // 2026-12-09).
        ayah.surah == 7 && ayah.number == 176 && w == 19)
      hafsId,
  };
  final lahath = ayah.surah == 7 && ayah.number == 176 && w == 19;
  for (final rule in _facedRules) {
    final own = list
        .where((v) => v.word == w && v.rule == rule && !v.stopOnly && _faced(v))
        .toList();
    if (own.isEmpty) continue;
    final count = own.first.count;
    if (w + count > ayah.words.length) continue;
    final missing = readers.difference({
      for (final v in own) v.riwayaId,
      // Only who keeps the hamza: not one easing or dropping it otherwise
      // there (a naql, a tasheel, a farsh of the word).
      if (rule == 'ibdal_single')
        for (final v in list)
          if (v.word <= w &&
              v.word + v.count > w &&
              !v.stopOnly &&
              (v.kind == VariantKind.hamza || v.kind == VariantKind.farsh))
            v.riwayaId,
    });
    if (missing.isEmpty) continue;
    // «كٓهيعٓصٓ ذِّكۡرُ» (مريم ١-٢): Hafs's izhar told after the idgham's readers,
    // «(أبو عمرو)، ولحفص الإظهار», not a reader of the row (the user,
    // 2026-12-03).
    if (rule == 'idgham_saghir' &&
        ayah.surah == 19 &&
        ayah.number <= 2 &&
        w == 0 &&
        missing.contains(hafsId)) {
      missing.remove(hafsId);
      if (missing.isEmpty) continue;
    }
    // Hafs never told beside a small idgham he reads otherwise (ٱتَّخَذۡتُمُ:
    // «روح: بإدغام الذال في التاء» alone; the user, 2026-12-06).
    // But «يَلۡهَثۚ ذَّٰلِكَ» (الأعراف ١٧٦): «بإدغام الثاء في الذال» beside the
    // izhar (the user, 2026-12-09).
    if (rule == 'idgham_saghir' &&
        !(ayah.surah == 7 && ayah.number == 176 && w == 19)) {
      missing.remove(hafsId);
      if (missing.isEmpty) continue;
    }
    // Those without a row read as Hafs: told only where one with a row
    // reads otherwise (Ya'qub's «إِنِّيٓ» quiet as Hafs's is no difference).
    final String note;
    if (rule == 'ya_idafa') {
      final hafsOpen = RegExp('يَ[ۖ-ۭ]*\$').hasMatch(ayah.words[w + count - 1]);
      if (!own.any((v) => v.description.contains('فتح') != hafsOpen)) continue;
      note = hafsOpen ? 'بفتح ياء الإضافة' : 'بإسكان ياء الإضافة';
    } else if (rule == 'ha_sakt') {
      // Ya'qub's ha of the sakt dropped in joining (مَا هِيَهۡ): Hafs's kept
      // (the user, 2026-11-30).
      if (!own.any((v) => v.description.contains('حذف'))) continue;
      note = 'بإثبات الهاء وصلًا ووقفًا';
    } else if (rule == 'ha_damir') {
      // Hafs's ha by its own vowel (بِهِمُ ٱلۡأَسۡبَابُ، عَلَيۡهِمۡ): told where a
      // reader's differs (the user, 2026-11-30).
      final hafsDamma = RegExp('هُ').hasMatch(ayah.words[w]);
      if (!own.any((v) => v.description.contains('بضم') != hafsDamma)) {
        continue;
      }
      note = hafsDamma ? 'بضم الهاء' : 'بكسر الهاء';
    } else if (rule == 'ibdal_single') {
      note = 'بإثبات الهمزة وعدم إبدالها';
    } else if (rule == 'hamza_zaida') {
      note = 'بالواو';
    } else if (lahath) {
      // «يَلۡهَثۚ ذَّٰلِكَ» (الأعراف ١٧٦): Hafs's idgham named (the user,
      // 2026-12-09).
      note = 'بإدغام الثاء في الذال';
    } else {
      note = own.every((v) => v.description == 'بالإظهار')
          ? 'بالإدغام'
          : 'بالإظهار';
    }
    for (final id in missing) {
      list.add(
        Variant(
          riwayaId: id,
          surah: ayah.surah,
          ayah: ayah.number,
          word: w,
          count: count,
          text: ayah.words.sublist(w, w + count).join(' '),
          kind: rule == 'ibdal_single' || rule == 'hamza_zaida'
              ? VariantKind.hamza
              : VariantKind.usul,
          description: note,
          rule: rule,
          // «يَلۡهَثۚ ذَّٰلِكَ»: Hafs a row of his own, «(بالإدغام)» beside it
          // (the user, 2026-12-09).
          usulKind: lahath ? '' : toldBeside,
          bandNote: lahath
              ? 'بالإدغام'
              : rule == 'ya_idafa'
              ? ''
              : note,
        ),
      );
    }
  }
  return list;
}

/// The readers verified so far share one set of chapters: their rules are
/// told by chapter, kind, then a table of the word, reader and face.
bool _isUnifiedGroup(_UsulGroup g) => g.items.values.every(
  (i) =>
      i.riwayat.every(usulUnifiedRiwayat.contains) ||
      // Abu 'Amr's «ٱلَّٰٓـِٔي», told with theirs.
      i.readings.every((v) => v.rule == 'hamza_mutatarrif'),
);

/// Below this a phone's margin has no room for three columns: a table's row
/// is then told in one column.
const _tableMinWidth = 200.0;

/// A rule's table: the word and the reader as wide as they need, up to their
/// share of a narrow margin, and the face all the rest.
const _tightColumns = <int, TableColumnWidth>{
  0: MinColumnWidth(IntrinsicColumnWidth(), FractionColumnWidth(0.34)),
  1: MinColumnWidth(IntrinsicColumnWidth(), FractionColumnWidth(0.2)),
  2: FlexColumnWidth(),
};

typedef _UsulRow = (_UsulGroup, List<_UsulItem>, List<String>, String);

/// How many names [ids] are told by: a qari for all his riwayat, else each
/// riwaya ([readersAr]).
int _readerUnits(List<String> ids) {
  var n = 0;
  for (final q in qiraat) {
    final of = [
      for (final r in q.riwayat)
        if (ids.contains(r.id)) r.id,
    ];
    if (of.isEmpty) continue;
    n += of.length == q.riwayat.length ? 1 : of.length;
  }
  return n;
}

/// A rule's table: its fields set apart by a visible line and a small gap.
const _cellPadding = EdgeInsets.symmetric(horizontal: 4, vertical: 2);
TableBorder get _tableBorder =>
    TableBorder.all(color: MushafColors.gold.withAlpha(220), width: 0.8);

/// The place of a riwaya in the app's list of the readers.
/// A riwaya's place among a table's rows: Hafs after the others.
int _tableRank(String id) => id == hafsId ? 1 << 20 : _riwayaRank(id);

int _riwayaRank(String id) {
  var rank = 0;
  for (final q in qiraat) {
    for (final r in q.riwayat) {
      if (r.id == id) return rank;
      rank++;
    }
  }
  return rank;
}

class _UsulGroup {
  _UsulGroup(this.label, this.color);

  final String label;
  final Color color;
  final items = <String, _UsulItem>{};
  final ways = <String>{};

  /// Told after its words (ترقيق الراء: «ملحوظة: كلمة إسرائيل ...»).
  String? note;
}

/// The tasheel dot of Ashab al-Silah in [item]'s text, as on the page: the
/// text with its eased hamza in Hafs's place, the offset of the dot and
/// Hafs's hamza there.
(String, int, String)? _usulEasedDot(_UsulItem item) =>
    _easedDotIn(item.text, item.ayah, item.word, item.readings);

/// [text], read at [word] of [ayah] by [readings], with its tasheel dot. Its
/// words are Hafs's own from [from], or else beginning where their first
/// letters agree (هَٰؤُلَآ۟ إِن from the first of the pair, شُهَدَآءَ إِذۡ to the
/// second).
(String, int, String)? _easedDotIn(
  String text,
  Ayah ayah,
  int word,
  List<Variant> readings, {
  int? from,
}) {
  final words = text.split(' ');
  final hafs = ayah.words;
  String head(String w) => w.isEmpty
      ? ''
      : RegExp('[اأإآٱء]').hasMatch(w[0])
      ? 'ا'
      : w[0];
  var start = from ?? word;
  for (var s = word - words.length + 1; from == null && s <= word; s++) {
    if (s < 0) continue;
    if ([
      for (final (k, w) in words.indexed)
        head(w) == head(hafs.elementAtOrNull(s + k) ?? ''),
    ].every((same) => same)) {
      start = s;
      break;
    }
  }
  final hamza = readings.any((v) => v.kind == VariantKind.hamza);
  final initial = readings.any(_easesFirstHamza);
  var offset = 0;
  for (final (k, w) in words.indexed) {
    final own = hafs.elementAtOrNull(start + k) ?? '';
    words[k] = _easedAsHafs(w, own, hamza);
    final dot = _easedHamzaDot(
      words[k],
      own,
      initial: initial && start + k == word,
    );
    if (dot != null) {
      final (i, h) = dot;
      return (
        words.join(' '),
        offset + lettersOf(words[k]).take(i).join().length,
        h,
      );
    }
    offset += words[k].length + 1;
  }
  return null;
}

/// [shown] in [style], the hamza at [hidden] kept for its room but unseen
/// under the dot that takes its place.
Widget _withHiddenHamza(String shown, int? hidden, TextStyle style) =>
    hidden == null
    ? QuranWordText(shown, style: style)
    : Text.rich(
        TextSpan(
          children: [
            for (final (part, color) in HamzaReplacementMark.hideHamza([
              (shown, null),
            ], hidden))
              TextSpan(
                text: part,
                style: TextStyle(color: color),
              ),
          ],
        ),
        textDirection: TextDirection.rtl,
        style: style,
      );

/// The surahs opening with separate letters; al-Shura's second ayah too.
const _openingSurahs = {
  2, 3, 7, 10, 11, 12, 13, 14, 15, 19, 20, 26, 27, 28, 29, 30, 31, 32, //
  36, 38, 40, 41, 42, 43, 44, 45, 46, 50, 68,
};

bool _openingLetters(Ayah ayah, int word) =>
    word == 0 &&
    _openingSurahs.contains(ayah.surah) &&
    (ayah.number == 1 || ayah.surah == 42 && ayah.number == 2);

/// Whether [i]'s imala names its leaned letters with when they are leaned
/// (بإمالة الراء فقط وصلًا، بإمالة الراء والهمزة وقفًا، بإمالة الهمزة فقط وقفًا).
bool _leanedLettersTold(_UsulItem i) =>
    i.readings.isNotEmpty &&
    i.readings.every(
      (v) =>
          RegExp(
            r'^بإمالة (الراء|الهمزة)( فقط| والهمزة) (وقفًا|وصلًا)( وبالفتح وصلًا)?$',
          ).hasMatch(v.description) ||
          // Abu 'Amr's hamza alone (the user, 2026-11-29).
          RegExp(r'^بإمالة الهمزة فقط وقفًا( ووصلًا| وبالفتح وصلًا)$')
              .hasMatch(v.description),
    );

/// The descriptions of [readings], each once; with its readers when the
/// readings are not told alike.
List<(String, String?)> _descriptionsOf(List<Variant> readings) {
  final by = <String, List<String>>{};
  for (final v in readings) {
    if (v.shownDescription.isEmpty) continue;
    (by[v.shownDescription] ??= []).add(v.riwayaId);
  }
  return [
    for (final MapEntry(key: d, value: ids) in by.entries)
      (d, by.length > 1 ? readersAr(ids, const []) : null),
  ];
}

/// When the ha of the pronoun is read with the damma (ha_damir): «وصلًا فقط»
/// where it follows the mim before a sakin, «وصلًا ووقفًا» where it is the
/// reader's own; with its readers when they differ.
List<(String, String?)> _haDamirNotes(List<Variant> readings) {
  final by = <String, List<String>>{};
  for (final v in readings) {
    if (v.rule != 'ha_damir' || v.usulKind == toldBeside) continue;
    final d = v.description.contains('قبل الساكن')
        ? 'وصلًا فقط'
        : 'وصلًا ووقفًا';
    (by[d] ??= []).add(v.riwayaId);
  }
  // The reader's own damma first (وصلًا ووقفًا: حمزة، يعقوب، then وصلًا فقط:
  // خلف العاشر; the user, 2027-01-01).
  final order = ['وصلًا ووقفًا', 'وصلًا فقط'];
  return [
    for (final d in order)
      if (by[d] case final ids?)
        (d, by.length > 1 ? readersAr(ids, const []) : null),
  ];
}

/// [g]'s words whose places are read by other readers told apart, each by
/// its own, not as one «(معًا)» of all of them («إِنِّيَ» of الأنعام ١٤ for
/// Nafi' and Abu Ja'far, of ١٥ for Ibn Kathir and Abu 'Amr too; the user,
/// 2026-12-02).
void _splitByReaders(_UsulGroup g, QuranRepository quran) {
  for (final MapEntry(:key, value: item) in [...g.items.entries]) {
    if (item.spots.length < 2) continue;
    final byPlace = <int, List<Variant>>{};
    for (final v in item.readings) {
      (byPlace[VariantRepository.key(v.surah, v.ayah, v.word)] ??= []).add(v);
    }
    final readers = {
      for (final MapEntry(:key, :value) in byPlace.entries)
        key: ({for (final v in value) v.riwayaId}.toList()..sort()).join('|'),
    };
    if (readers.values.toSet().length < 2) continue;
    g.items.remove(key);
    final alike = <String, _UsulItem>{};
    for (final MapEntry(key: place, value: rows) in byPlace.entries) {
      final first = rows.first;
      final told = alike.putIfAbsent(
        readers[place]!,
        () =>
            _UsulItem(
                quran.ayah(first.surah, first.ayah),
                first.word,
                item.text,
                item.stopOnly,
                item.replacement,
              )
              // Its word in another place of the page: the next word tells
              // which («إِنِّيٓ أُمِرۡتُ»، «إِنِّيٓ أَخَافُ»، الأنعام ١٤-١٥; the user,
              // 2027-01-01).
              ..twinOnPage = true
              ..againOnPage = item.againOnPage,
      );
      told.spots.add(place);
      told.riwayat.addAll(rows.map((v) => v.riwayaId));
      told.readings.addAll(rows);
      told.ways.addAll(item.ways);
    }
    for (final MapEntry(key: who, value: told) in alike.entries) {
      g.items['$key:$who'] = told;
    }
  }
}

/// [items], one told over several places parted into each place where
/// another is told over only some of them: Warsh's «اِنِّيَ» of الأنعام ١٤
/// and ١٥ joined to Qalun's of ١٤ alone, and to Ibn Kathir's of ١٥ (the
/// user, 2026-12-02).
List<_UsulItem> _placesApart(Iterable<_UsulItem> items) {
  final all = items.toList();
  bool partly(_UsulItem a, _UsulItem b) =>
      a.spots.any(b.spots.contains) &&
      !(a.spots.length == b.spots.length && a.spots.containsAll(b.spots));
  return [
    for (final i in all)
      if (i.spots.length < 2 || !all.any((j) => j != i && partly(i, j)))
        i
      else
        for (final spot in i.spots)
          if (i.readings.where(
                (v) => VariantRepository.key(v.surah, v.ayah, v.word) == spot,
              )
              case final rows when rows.isNotEmpty)
            _UsulItem(
                // Its ayah, as another item of that place has it.
                [i.ayah, for (final j in all) j.ayah].firstWhere(
                  (y) =>
                      y.surah == rows.first.surah &&
                      y.number == rows.first.ayah,
                  orElse: () => i.ayah,
                ),
                rows.first.word,
                i.text,
                i.stopOnly,
                i.replacement,
              )
              ..spots.clear()
              ..spots.add(spot)
              ..riwayat.addAll(rows.map((v) => v.riwayaId))
              ..readings.addAll(rows)
              ..ways.addAll(i.ways)
              // Its word in another place of the page (إِنِّيٓ أُمِرۡتُ،
              // إِنِّيٓ أَخَافُ).
              ..twinOnPage = true
              ..againOnPage = i.againOnPage,
  ];
}

/// Qalun's two faces of «ٱلتَّوۡرَىٰةَ», the fath preferred: an item apart
/// from the taqlil alone of Warsh and Hamza (the user, 2026-12-20).
Iterable<_UsulItem> _fathApart(_UsulItem i) {
  final fath = [
    for (final v in i.readings)
      if (v.fathPreferred && v.usulKind != toldBeside) v,
  ];
  if (fath.isEmpty || fath.length == i.readings.length) return [i];
  _UsulItem part(List<Variant> rows) =>
      _UsulItem(i.ayah, i.word, i.text, i.stopOnly, i.replacement)
        ..spots.addAll(i.spots)
        ..riwayat.addAll(rows.map((v) => v.riwayaId))
        ..readings.addAll(rows)
        ..ways.addAll(i.ways)
        ..twinOnPage = i.twinOnPage
        ..againOnPage = i.againOnPage;
  return [
    part(fath),
    part([
      for (final v in i.readings)
        if (!fath.contains(v)) v,
    ]),
  ];
}

/// The leaned letters of «رَءَا» and «تَرَٰٓءَا» told by each wording a row of
/// its own: Abu 'Amr's «رَءَا ٱلۡقَمَرَ» with his «رَءَا ٱلشَّمۡسَ» (بإمالة الهمزة فقط
/// وقفًا وبالفتح وصلًا), not beside Ibn Dhakwan's and al-Kisa'i's (الأنعام
/// ٧٧-٧٨; the user, 2027-01-02).
Iterable<_UsulItem> _leanedApart(_UsulItem i) {
  if (!_leanedLettersTold(i)) return [i];
  final by = <String, List<Variant>>{};
  for (final v in i.readings) {
    (by[v.description] ??= []).add(v);
  }
  if (by.length < 2) return [i];
  return [
    for (final rows in by.values)
      _UsulItem(i.ayah, i.word, i.text, i.stopOnly, i.replacement)
        ..spots.addAll(i.spots)
        ..riwayat.addAll(rows.map((v) => v.riwayaId))
        ..readings.addAll(rows)
        ..ways.addAll(i.ways)
        ..twinOnPage = i.twinOnPage
        ..againOnPage = i.againOnPage,
  ];
}

class _UsulItem {
  _UsulItem(this.ayah, this.word, this.text, this.stopOnly, this.replacement);

  final Ayah ayah;
  final int word;
  final String text;
  final bool stopOnly;
  final String? replacement;
  final riwayat = <String>{};
  final readings = <Variant>[];
  final ways = <String>{};

  /// The readings of the items joined to its row in a table ([_tableData]).
  final joined = <Variant>{};

  /// Its word on the page again in another ayah ([_usulNotes]).
  bool againOnPage = false;

  /// Its word, by its letters, elsewhere on the page too ([_usulNotes]):
  /// the word after it told in ink, to tell which (إِنِّيَ أَخَافُ, المائدة ٢٨;
  /// the user, 2026-12-28).
  bool twinOnPage = false;

  /// The places it stands for, read alike (معًا، جميعًا).
  late final spots = {VariantRepository.key(ayah.surah, ayah.number, word)};
}

/// Hafs's [hafs] with its last mim joined (يَأۡمُرُكُمُۥ), where [reading]
/// joins it; else [reading].
String _silahAlone(String hafs, String reading) {
  final m = RegExp(r'مۡ([ۖ-ۜ]?)$').firstMatch(hafs);
  if (m == null || !RegExp('مُ[ۥو]').hasMatch(reading)) return reading;
  // Its madd before a hamza kept (عَلَيۡهِمُۥٓ, the user, 2026-12-01).
  final madd = RegExp('[ۥو]ٓ').hasMatch(reading) ? 'ٓ' : '';
  return '${hafs.substring(0, m.start)}مُۥ$madd';
}

/// A word's letters and hamzas alone, its vowels, madd and signs aside.
String _letterKey(String text) => text
    .replaceAll(RegExp('[ً-ٕٓ-ٰۖ-ۭـࣰ-ࣲ]'), '')
    .replaceAll(RegExp('[ىے]'), 'ي')
    .replaceAll(RegExp('[ٱإآ]'), 'ا');

/// A word without its pause signs, its rasm and vowels as they are.
String _withoutPause(String text) => text.replaceAll(RegExp('[ۖ-ۛ]'), '');

/// A word of the Quran in a note's plain font: its Quranic sukun the
/// common one, its letters joined (وَمَحْيَايَ, the user, 2026-12-10).
String noteWord(String word) =>
    word.replaceAll('ۡ', 'ْ').replaceAll(RegExp('[ۖ-ۜ]'), '');

/// «(معًا)» after a word told in two places alike, «(جميعًا)» in more, in
/// brackets (the user, 2026-11-20).
String togetherNote(int places) => switch (places) {
  < 2 => '',
  2 => ' (معًا)',
  _ => ' (جميعًا)',
};

/// A word as it is told alike: its first letter's shadda aside, the idgham of
/// the word before it (لَبِثتَّ ... بَل لَّبِثتَّ, البقرة ٢٥٩, the user,
/// 2026-11-20); the shadda before its vowel and the sukun as one sign,
/// however the marks were typed. Nothing else: a word told together must be
/// alike in everything, its last vowel too (إِبۡرَٰهَٰمَ apart from
/// إِبۡرَٰهَٰمُ, the user, 2026-11-21).
String _toldAlike(String text) => _withoutPause(text)
    .replaceAll('ْ', 'ۡ')
    // The tanween as the next word has it, shown, merged or hidden (وَلَدٗا،
    // وَلَدًا), one reading (the user, 2026-11-24).
    .replaceAll(RegExp('[ࣰٗ]'), 'ً')
    .replaceAll(RegExp('[ࣱٞ]'), 'ٌ')
    .replaceAll(RegExp('[ࣲٖ]'), 'ٍ')
    .replaceAll(RegExp('[ۭۢ]'), '')
    .replaceFirstMapped(
      RegExp('^([^ً-ْٰۡ])([ً-ِۡ]*)ّ'),
      (m) => '${m[1]}${m[2]}',
    )
    .replaceAllMapped(RegExp('([ً-ِ])ّ'), (m) => 'ّ${m[1]}');

/// [items] each told once, with how many places read it alike: the same
/// word, the same readers, the same rule and wording (هَدَىٰنَا ... هَدَىٰنَا،
/// الأعراف ٤٣, the user, 2026-11-20).
List<(_UsulItem, int)> _together(Iterable<_UsulItem> items) {
  final out = <String, (_UsulItem, Set<int>)>{};
  for (final i in items) {
    final key = [
      // A last sukun aside: «قَد جَّآءَكُمۡ» and «قَد جَّآءَكُم» (المائدة ١٥)
      // one, «(معًا)» (the user, 2026-12-31).
      // The madd sign before a hamza after it aside, as in the hamesh:
      // «ءَامَنُواْ ... ءَامَنُوٓاْ» (المائدة ٥١، ٥٣) one, «(جميعًا)» (the user,
      // 2027-01-01).
      _toldAlike(i.text)
          .replaceAll(RegExp('ۡ(?= |\$)'), '')
          .replaceAll('\u0653', '')
          // The mim of the plural moved for the sakin after it aside:
          // «يُؤَاخِذُكُمُ ٱللَّهُ» and «يُؤَاخِذُكُم بِمَا» (المائدة ٨٩) one,
          // «(معًا)» (the user, 2027-01-01).
          .replaceAll(RegExp('(?<=[كهت][ُِ]م)ُ(?= |\$)'), '')
          .replaceAll(RegExp('(?<=م)ُۥٓ?(?= |\$)'), ''),
      i.stopOnly,
      i.replacement == null ? null : _toldAlike(i.replacement!),
      (i.riwayat.toList()..sort()).join(','),
      ({
        for (final v in i.readings)
          '${v.riwayaId}=${v.rule}=${v.description}=${v.usulWays.join('|')}',
      }.toList()..sort()).join(';'),
      (i.ways.toList()..sort()).join(';'),
    ].join('#');
    (out[key] ??= (i, {})).$2.addAll(i.spots);
  }
  return [for (final (i, spots) in out.values) (i, spots.length)];
}

/// The hamesh's notes each told once, a word read alike in several places
/// on its first with «معًا» or «جميعًا»: the same word and the same readings
/// (the user, 2026-11-20).
List<HameshEntry> _togetherEntries(List<HameshEntry> entries) {
  // The madd sign before a hamza after it aside, the madd told in the usul:
  // «فَتَبَيَّنُواْ ... فَتَبَيَّنُوٓاْۚ» (النساء ٩٤) one word (the user, 2026-12-30).
  String alike(String text) => _toldAlike(text).replaceAll('\u0653', '');
  final out = <String, HameshEntry>{};
  for (final e in entries) {
    final key = [
      alike(e.hafs),
      ({
        for (final v in e.readings)
          // Read as Hafs, whether told so or its madd's length dropped from
          // its wording (بالقصر), told in the usul.
          '${v.riwayaId}=${v.kind.name}=${alike(v.text)}='
              '${v.description.isEmpty ? 'كقراءة حفص' : v.description}=${v.count}',
      }.toList()..sort()).join(';'),
    ].join('#');
    final seen = out[key];
    if (seen == null) {
      out[key] = e;
    } else {
      seen.together++;
    }
  }
  return _raaytaJoined(out.values.toList());
}

/// «أَرَءَيۡتُمۡ» and «أَرَءَيۡتَكُمۡ» on one page, each reader's wording the
/// same: one row of the farsh, the words side by side (الأنعام ٤٦-٤٧; the
/// user, 2027-01-01).
List<HameshEntry> _raaytaJoined(List<HameshEntry> entries) {
  bool raayta(HameshEntry e) =>
      e.together == 1 &&
      e.readings.every((v) => v.kind == VariantKind.farsh) &&
      RegExp('^[فو]?أف?رءيت').hasMatch(_bareOf(e.hafs));
  String wordings(HameshEntry e) => ({
    for (final v in e.readings) '${v.riwayaId}=${v.description}',
  }.toList()..sort()).join(';');
  final out = <HameshEntry>[];
  for (final e in entries) {
    final i = !raayta(e)
        ? -1
        : out.indexWhere((o) => raayta(o) && wordings(o) == wordings(e));
    if (i < 0) {
      out.add(e);
      continue;
    }
    final o = out[i];
    out[i] = HameshEntry(o.ayah, o.word, '${o.hafs} - ${e.hafs}', o.color, [
      for (final v in o.readings)
        Variant(
          riwayaId: v.riwayaId,
          surah: v.surah,
          ayah: v.ayah,
          word: v.word,
          count: v.count,
          text: [
            v.text,
            ?e.readings
                .where((x) => x.riwayaId == v.riwayaId)
                .firstOrNull
                ?.text,
          ].join(' - '),
          kind: v.kind,
          description: v.description,
          rule: v.rule,
        ),
    ]);
  }
  return out;
}

/// Hamesh entries of [ayahs] in page order: one per word where a reading
/// of the selected riwayat starts. The same word read the same way again on
/// the page is listed once.
/// The word of each selected reader who does not read a rule of the shown
/// reader's that changes its body (النَّبِيٓـِٕينَ, for those who read it without
/// the hamza).
List<Variant> _otherBodies(
  VariantRepository variants,
  ReaderSettings s,
  Ayah ayah,
  int w,
  List<Variant> told,
) =>
    otherBodyNotes(
          variants,
          ayah,
          w,
          s.displayed,
          {
            ...s.selected.where((id) => variants.isLoaded(id)),
            if (s.compareHafs) hafsId,
          }.where((id) => id != s.displayed),
          told,
        )
        .where(
          (v) =>
              !_abuAmrAlike(variants, s, v) && !_usulOnlyApart(variants, s, v),
        )
        .toList();

/// The shown riwaya and [v]'s reader apart at its word by their usul alone
/// (Abu Ja'far's «فَٱدَّٰرَٰتُمُۥ» shown, Warsh's hamza): no row of his in the
/// hamesh, the usul told below the page (the user, 2026-12-01).
bool _usulOnlyApart(VariantRepository variants, ReaderSettings s, Variant v) {
  List<Variant> rows(String id) => [
    for (var k = v.word; k < v.word + v.count; k++)
      ...variants.at([id], v.surah, v.ayah, k).where((r) => !r.stopOnly),
  ];
  final shown = s.displayed == null ? const <Variant>[] : rows(s.displayed!);
  final own = v.riwayaId == hafsId ? const <Variant>[] : rows(v.riwayaId);
  return [...shown, ...own].any((r) => r.isUsul) &&
      ![...shown, ...own].any((r) => !r.isUsul);
}

/// The other narrator of Abu 'Amr beside the one shown, reading the word
/// alike but for al-Susi's ibdal (نُؤۡتِيهِمۡ، نُوتِيهِمۡ): no row of his, the
/// ibdal told under its asl below (the user, 2026-11-28).
bool _abuAmrAlike(VariantRepository variants, ReaderSettings s, Variant v) {
  const abuAmr = {'duri_abuamr', 'susi'};
  if (!abuAmr.contains(s.displayed) ||
      !abuAmr.contains(v.riwayaId) ||
      v.riwayaId == s.displayed ||
      v.isUsul) {
    return false;
  }
  return variants.at([s.displayed!], v.surah, v.ayah, v.word).any((own) {
    if (own.isUsul || own.description != v.description) return false;
    final (duri, susi) = v.riwayaId == 'susi' ? (own, v) : (v, own);
    return duri.text == susi.text || _bySusiIbdal(duri, susi);
  });
}

/// Abu 'Amr's iskan of «يَأۡمُرُكُمۡ، بَارِئِكُمۡ» and their like, al-Duri's
/// ikhtilas his second face: both narrators chosen, one line for Abu 'Amr,
/// «بإسكان الراء، وللدوري وجه باختلاس ضمة الراء» (2026-12-28: «والإسكان هو المقدّم» dropped) on
/// al-Duri's word; each alone, his own (the user, 2026-11-26).
List<Variant> _abuAmrIskan(List<Variant> rows) {
  final twoFaces = RegExp(r'^بوجهين: إسكان (.+)، وهو المقدّم؛ أو (اختلاس .+)$');
  final duri = rows
      .where(
        (v) =>
            v.riwayaId == 'duri_abuamr' &&
            !v.isUsul &&
            twoFaces.hasMatch(v.description),
      )
      .firstOrNull;
  if (duri == null) return rows;
  final susi = rows
      .where(
        (v) =>
            v.riwayaId == 'susi' &&
            !v.isUsul &&
            v.word == duri.word &&
            v.description.startsWith('بإسكان'),
      )
      .firstOrNull;
  if (susi == null) return rows;
  final m = twoFaces.firstMatch(duri.description)!;
  final told =
      'بإسكان ${m[1]}، وللدوري وجه ب${m[2]}'
      '${_bySusiIbdal(duri, susi) ? _withSusiIbdal : ''}';
  Variant as(Variant v) => Variant(
    riwayaId: v.riwayaId,
    surah: v.surah,
    ayah: v.ayah,
    word: v.word,
    count: v.count,
    text: duri.text,
    kind: v.kind,
    description: told,
    rule: v.rule,
    certified: v.certified,
    stopOnly: v.stopOnly,
    hamesh: v.hamesh,
  );
  return [
    for (final v in rows)
      if (identical(v, duri) || identical(v, susi)) as(v) else v,
  ];
}

/// [_abuAmrIskan] where al-Duri or al-Susi is the riwaya shown, his word in
/// the body and the other's beside it: the shown one's row brought in, the
/// one line for Abu 'Amr told in the sequential view too (the user,
/// 2026-12-28); left out where nothing merges.
List<Variant> _abuAmrIskanShown(
  VariantRepository variants,
  ReaderSettings settings,
  Ayah ayah,
  int w,
  List<Variant> rows,
) {
  final shown = settings.displayed;
  if (shown != 'duri_abuamr' && shown != 'susi') return _abuAmrIskan(rows);
  final other = shown == 'susi' ? 'duri_abuamr' : 'susi';
  bool farsh(Variant v, String id) =>
      v.riwayaId == id && v.word == w && !v.isUsul && !v.stopOnly;
  if (!rows.any((v) => farsh(v, other)) || rows.any((v) => farsh(v, shown!))) {
    return _abuAmrIskan(rows);
  }
  final extra = [
    for (final v in variants.at([shown!], ayah.surah, ayah.number, w))
      if (farsh(v, shown)) v,
  ];
  if (extra.isEmpty) return _abuAmrIskan(rows);
  final merged = _abuAmrIskan([...rows, ...extra]);
  return merged.any((v) => extra.any((e) => identical(e, v)))
      ? _abuAmrIskan(rows)
      : merged;
}

/// Told after Abu 'Amr's word where al-Susi reads it with his ibdal.
// «والإبدال للسوسي» (the user, 2026-12-07).
const _withSusiIbdal = '، والإبدال للسوسي';

/// Whether al-Susi's [susi] is al-Duri's [duri] with its hamza changed
/// (نُوتِهۡ، نُؤۡتِهۡ).
bool _bySusiIbdal(Variant duri, Variant susi) {
  String seatless(String t) => t
      // al-Susi's alif for the hamza, the dagger one where Hafs has none
      // (يَٰلِتۡكُمۡ).
      .replaceAll('ٰ', 'ا')
      .replaceAll(RegExp('[ً-ٰٓ-ٕۖ-ۭ]'), '')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll(RegExp('[أآ]'), 'ا');
  // A hamza al-Susi changed, not his big idgham's shadda (نُّوَلِّهۡ).
  int hamzas(String t) => RegExp('[ءأإؤئآ]').allMatches(t).length;
  return duri.text != susi.text &&
      hamzas(susi.text) < hamzas(duri.text) &&
      seatless(duri.text) == seatless(susi.text);
}

/// The readers who change a still hamza: Warsh (its fa, «يَامُرُكُمۡ», the user,
/// 2026-12-25), al-Susi and Abu Ja'far.
const _ibdalReaders = {'warsh', 'susi', 'ibn_wardan', 'ibn_jammaz'};

/// A farsh read alike, al-Susi's or Abu Ja'far's word with the hamza
/// changed (نُؤۡتِهۡ، نُوتِهۡ؛ دَأۡبٗا، دَابٗا): one line, the hamza's word,
/// «بإسكان الهمزة، والإبدال للسوسي وأبي جعفر»; the ibdal kept under its asl
/// below (the user, 2026-11-27, 2026-11-28).
List<Variant> _abuAmrIbdal(List<Variant> rows) {
  // Abu Ja'far's «بالنون وإبدال الهمزة» one with Warsh's and al-Susi's
  // «بالنون» (نُوتِيهِمۡ، النساء ١٥٢; the user, 2026-12-31).
  String plain(String d) =>
      d.replaceFirst(RegExp(r' وإبدال الهمزة(?: (?:واوًا|ياءً|ألفًا))?$'), '');
  // A farsh, or a hamza told with one (Abu Ja'far's «بالنون وإبدال الهمزة»).
  bool farshOrTold(Variant v) =>
      !v.isUsul || plain(v.description) != v.description;
  for (final changed in rows.where(
    (v) => _ibdalReaders.contains(v.riwayaId) && farshOrTold(v),
  )) {
    final base = rows
        .where(
          (v) =>
              !_ibdalReaders.contains(v.riwayaId) &&
              !v.isUsul &&
              v.word == changed.word &&
              v.count == changed.count &&
              v.description == plain(changed.description) &&
              // A still hamza changed, not Warsh's naql (ٱلۡأَنۢبِئَآءَ).
              RegExp('[أؤئ][ْۡ]').hasMatch(v.text) &&
              _bySusiIbdal(v, changed),
        )
        .firstOrNull;
    if (base == null) continue;
    bool isChanged(Variant v) =>
        _ibdalReaders.contains(v.riwayaId) &&
        farshOrTold(v) &&
        v.word == changed.word &&
        v.count == changed.count &&
        (v.text == changed.text || _bySusiIbdal(base, v)) &&
        plain(v.description) == plain(changed.description);
    final who = {
      for (final v in rows)
        if (isChanged(v)) v.riwayaId,
    };
    final abuJafar = who.containsAll(const ['ibn_wardan', 'ibn_jammaz'])
        ? 'أبي جعفر'
        : who.contains('ibn_wardan')
        ? 'ابن وردان'
        : who.contains('ibn_jammaz')
        ? 'ابن جماز'
        : null;
    // «والإبدال للسوسي وأبي جعفر»: the lam once, al-Susi first (the user,
    // 2026-12-07, 2026-12-29).
    final names = [
      if (who.contains('warsh')) 'ورش',
      if (who.contains('susi')) 'السوسي',
      ?abuJafar,
    ];
    final first = names.first.startsWith('ال')
        ? 'ل${names.first.substring(1)}'
        : 'ل${names.first}';
    // The letter it is changed to: «وبإبدال الهمزة واوًا» (the user,
    // 2026-12-31).
    final letter = switch (RegExp('[ؤئأ](?=[ْۡ])').firstMatch(base.text)?[0]) {
      'ؤ' => ' واوًا',
      'ئ' => ' ياءً',
      'أ' => ' ألفًا',
      _ => '',
    };
    final told =
        // A farsh not of the hamza: «وبإبدال الهمزة للسوسي» (يُؤۡتِيهِ بالياء،
        // النساء ١١٤, the user, 2026-12-31).
        '${base.description}، ${base.description.contains('الهمز') ? 'والإبدال' : 'وبإبدال الهمزة$letter'} ${[first, ...names.skip(1)].join(' و')}';
    Variant as(Variant v) => Variant(
      riwayaId: v.riwayaId,
      surah: v.surah,
      ayah: v.ayah,
      word: v.word,
      count: v.count,
      text: base.text,
      kind: v.kind,
      description: told,
      rule: v.rule,
      certified: v.certified,
      stopOnly: v.stopOnly,
      hamesh: v.hamesh,
    );
    // Those who read it as the hamza's word told with them in one line
    // (أبو عمرو وحمزة وخلف «يُؤۡتِيهِ بالياء، والإبدال للسوسي»).
    bool alike(Variant v) =>
        isChanged(v) ||
        !_ibdalReaders.contains(v.riwayaId) &&
            !v.isUsul &&
            v.word == base.word &&
            v.count == base.count &&
            // The silah of the mim told in the usul: Qalun and Ibn Kathir
            // with al-Kisa'i (يَأۡمُرُكُمُۥ، يَأۡمُرُكُمۡ؛ آل عمران ٨٠).
            withoutFarshUsul(v.text) == withoutFarshUsul(base.text) &&
            v.description == base.description;
    return _abuAmrIbdal([for (final v in rows) alike(v) ? as(v) : v]);
  }
  return rows;
}

/// Warsh's word told «…، والنقل لورش» with Qalun's: Qalun's word, one line
/// of Nafi' (ٱلۡأَنۢبِئَآءَ، النساء ١٥٥; the user, 2026-12-31).
List<Variant> _naqlAsQalun(List<Variant> rows) => [
  for (final v in rows)
    if (v.riwayaId == 'warsh' && v.description.endsWith('والنقل لورش'))
      switch (rows
          .where(
            (q) =>
                q.riwayaId == 'qalun' &&
                q.word == v.word &&
                q.count == v.count &&
                q.description == v.description,
          )
          .firstOrNull) {
        final q? => Variant(
          riwayaId: v.riwayaId,
          surah: v.surah,
          ayah: v.ayah,
          word: v.word,
          count: v.count,
          text: q.text,
          kind: v.kind,
          description: v.description,
          rule: v.rule,
          certified: v.certified,
          stopOnly: v.stopOnly,
          hamesh: v.hamesh,
        ),
        null => v,
      }
    else
      v,
];

/// Hafs beside an ikhtilas (al-Duri's «وَأَرِنَا»): his row told with its own
/// vowel, «بكسر الراء», not bare (the user, 2026-11-27).
List<Variant> _hafsAgainstIkhtilas(List<Variant> rows) {
  final ikhtilas = rows.where((v) => v.rule == 'ikhtilas').firstOrNull;
  if (ikhtilas == null) return rows;
  final m = RegExp(r'^باختلاس (كسرة|ضمة|فتحة) (.+)$')
      .firstMatch(ikhtilas.description);
  if (m == null) return rows;
  final told =
      '${const {'كسرة': 'بكسر', 'ضمة': 'بضم', 'فتحة': 'بفتح'}[m[1]]} ${m[2]}';
  return [
    for (final v in rows)
      // Its reader's own row tells it: no bare comparison row beside it.
      if (v.riwayaId == ikhtilas.riwayaId &&
          v.rule == 'comparison' &&
          v.description.isEmpty)
        ...const <Variant>[]
      // Hafs, and in «العشر» those who read as he does: the vowel told.
      else if (v.riwayaId != ikhtilas.riwayaId &&
          v.description.isEmpty &&
          v.word == ikhtilas.word &&
          RegExp(
            '${m[2] == 'الراء' ? 'ر' : ''}'
            '${ikhtilas.description.contains('كسرة') ? 'ِ' : 'ُ'}',
          ).hasMatch(v.text))
        Variant(
          riwayaId: v.riwayaId,
          surah: v.surah,
          ayah: v.ayah,
          word: v.word,
          count: v.count,
          text: v.text,
          kind: v.kind,
          description: told,
          rule: v.rule,
          certified: v.certified,
          hamesh: v.hamesh,
        )
      else
        v,
  ];
}

List<HameshEntry> _entriesOf(
  List<Ayah> ayahs,
  VariantRepository variants,
  ReaderSettings settings, {
  HameshEntry Function(HameshEntry)? alike,
}) {
  final out = <HameshEntry>[];
  final seen = <String>{};
  for (final ayah in ayahs) {
    for (var w = 0; w < ayah.words.length; w++) {
      final m = _readingsAt(variants, settings, ayah, w);
      // Usul are told once by their colour, in the page's key; beside the
      // farsh, only what the certified source states.
      final own = m.shown
          .where(
            (v) =>
                v.word == w &&
                v.inHamesh &&
                !_abuAmrAlike(variants, settings, v),
          )
          .toList();
      // A reader's idgham into the next word, told in the usul, where he has
      // a farsh of the word too (فَيَغۡفِرۡ، وَيُعَذِّبۡ، البقرة ٢٨٤): his farsh
      // alone in the hamesh, the word alone (the user, 2026-12-17).
      var starting = _hafsAgainstIkhtilas(
        _naqlAsQalun(
          _abuAmrIbdal(
            _abuAmrIskanShown(variants, settings, ayah, w, [
              ...own,
              ..._otherBodies(variants, settings, ayah, w, m.shown),
            ]),
          ),
        ),
      );
      // «عرض الفرش للكل»: the shown riwaya's own farsh told though every
      // chosen riwaya reads as it (لِفِتۡيَتِهِ with al-Susi shown, al-Duri
      // beside him; the user, 2026-12-02).
      if (starting.isEmpty) starting = _shownFarsh(variants, settings, ayah, w);
      if (starting.isEmpty) continue;
      final withFarsh = {
        for (final v in starting)
          if (!v.isUsul && v.word == w) v.riwayaId,
      };
      final alone = [
        for (final v in starting)
          if (!(v.isUsul &&
              v.rule.startsWith('idgham') &&
              withFarsh.contains(v.riwayaId)))
            v,
      ];
      if (alone.isNotEmpty) starting = alone;
      final end = starting
          .map((v) => v.word + v.count)
          .reduce((a, b) => a > b ? a : b);
      // The word as shown on the page: Hafs, or the riwaya shown.
      // Or both words of a farsh across two ayahs (يسٓ وَٱلۡقُرۡءَانِ), once.
      final hafs =
          starting.where(_farshAcrossAyahs).firstOrNull?.usulText ??
          readingText(variants, settings.displayed, ayah, w, end);
      // With its vowels: «زَكَرِيَّآءَ» then «زَكَرِيَّآءُ» are two notes.
      final key = [
        hafs,
        for (final v in starting) '${v.riwayaId}=${v.text}=${v.description}',
      ].join('|');
      // Each place told in its own line, a reading repeated on the page too
      // (the user, 2026-11-14); a farsh across two ayahs once.
      if (starting.any(_farshAcrossAyahs) && !seen.add(key)) continue;
      final entry = HameshEntry(
        ayah,
        w,
        spacedAwa(hafs),
        (own.isEmpty ? m.color : ReadingColors.ofReadings(starting)) ??
            m.color ??
            MushafColors.ink,
        starting,
      );
      // «عرض الفرش للكل»: the shown riwaya and those reading as it told too
      // (the user, 2026-12-01).
      out.add(
        alike != null
            ? alike(entry)
            : settings.farshShow == FarshShow.all
            ? withAlike(
                entry,
                variants,
                settings,
                withHafs: settings.displayed == null || settings.compareHafs,
              )
            : entry,
      );
    }
  }
  return _joinedPlaces(out, variants);
}

/// Two places of one ayah told in one row of the hamesh, a dash between
/// them, each reader by his reading of the two and «في الأولى …، وفي الثانية
/// …» («لَا تَحۡسَبَنَّ - فَلَا تَحۡسَبَنَّهُم»، آل عمران ١٨٨; the user,
/// 2026-12-30). Each place by its words, from and to.
/// More than two: each place named by its words in each reader's wording.
const _joined = <String, List<(int, int)>>{
  '3:188': [(0, 2), (12, 14)],
  // «وَقَٰتَلُواْ وَقُتِلُواْ» (آل عمران ١٩٥), the two side by side: no dash.
  '3:195': [(24, 25), (25, 26)],
  // «نَزَّلَ - أَنزَلَ» (النساء ١٣٦; the user, 2026-12-31).
  '4:136': [(8, 9), (13, 14)],
  // «وَٱلۡعَيۡنَ - وَٱلۡأَنفَ - وَٱلۡأُذُنَ بِٱلۡأُذُنِ - وَٱلسِّنَّ - وَٱلۡجُرُوحَ» (المائدة
  // ٤٥), each word's face for every reader (the user, 2026-12-31).
  '5:45': [(6, 7), (8, 9), (10, 12), (12, 13), (14, 15)],
  // «نَحۡشُرُهُمۡ - نَقُولُ» (الأنعام ٢٢), Ya'qub's «بالياء في الكلمتين» (the
  // user, 2027-01-01).
  '6:22': [(1, 2), (4, 5)],
  // «نُكَذِّبَ - وَنَكُونَ» (الأنعام ٢٧; the user, 2027-01-01).
  '6:27': [(10, 11), (13, 14)],
  // «أَنَّهُۥ - فَأَنَّهُۥ» (الأنعام ٥٤; the user, 2027-01-01).
  '6:54': [(13, 14), (24, 25)],
  // «وَلِتَسۡتَبِينَ سَبِيلُ» (الأنعام ٥٥; the user, 2027-01-01).
  '6:55': [(3, 4), (4, 5)],
  // «تَجۡعَلُونَهُۥ - تُبۡدُونَهَا - وَتُخۡفُونَ» (الأنعام ٩١), Ibn Kathir's and Abu
  // 'Amr's «بالياء في الجميع» (the user, 2027-01-02).
  '6:91': [(25, 26), (27, 28), (28, 29)],
  // «فَصَّلَ - حَرَّمَ» (الأنعام ١١٩; the user, 2027-01-02).
  '6:119': [(10, 11), (13, 14)],
};

List<HameshEntry> _joinedPlaces(
  List<HameshEntry> entries,
  VariantRepository variants,
) {
  for (final MapEntry(:key, value: places) in _joined.entries) {
    bool at(HameshEntry e, (int, int) span) =>
        '${e.ayah.surah}:${e.ayah.number}' == key &&
        e.word >= span.$1 &&
        e.word < span.$2;
    final found = [
      for (var k = 0; k < entries.length; k++)
        if (places.any((span) => at(entries[k], span))) k,
    ];
    if (found.length < 2) continue;
    final i = found.first;
    final a = entries[i];
    final ayah = a.ayah;
    final (first, second) = (places.first, places.last);
    // A place named by its letters, without the vowels: «والعين».
    String nameOf((int, int) span) => ayah.words
        .sublist(span.$1, span.$2)
        .join(' ')
        .replaceAll('ٱ', 'ا')
        .replaceAll(RegExp('[\u064B-\u065F\u0670\u06D6-\u06ED]'), '');
    String wordingOf(String id, (int, int) span) => {
      for (var k = span.$1; k < span.$2; k++)
        for (final v in variants.at([id], ayah.surah, ayah.number, k))
          if (!v.isUsul && !v.stopOnly && v.description.isNotEmpty)
            v.description,
    }.join('، ');
    final all = [for (final k in found) ...entries[k].readings];
    const asHafs = 'كقراءة حفص';
    final dash = places.length == 2 && second.$1 == first.$2 ? ' ' : ' - ';
    final readings = [
      for (final id in {for (final v in all) v.riwayaId})
        if (all.firstWhere((v) => v.riwayaId == id) case final v)
          Variant(
            riwayaId: id,
            surah: ayah.surah,
            ayah: ayah.number,
            word: a.word,
            count: 1,
            text: [
              for (final span in places)
                readingText(
                  variants,
                  id == hafsId ? null : id,
                  ayah,
                  span.$1,
                  span.$2,
                ),
            ].join(dash),
            kind: VariantKind.farsh,
            rule: v.rule,
            description: () {
              if (id == hafsId) return v.description;
              if (places.length > 2) {
                final told = [for (final span in places) wordingOf(id, span)];
                if (told.every((w) => w.isEmpty)) return asHafs;
                // One wording in every place: «بالياء في الجميع».
                if (told.every((w) => w == told.first)) {
                  return '${told.first} في الجميع';
                }
                return [
                  for (var k = 0; k < places.length; k++)
                    '${nameOf(places[k])} '
                        '${told[k].isEmpty ? asHafs : told[k]}',
                ].join('، ');
              }
              final one = wordingOf(id, first), two = wordingOf(id, second);
              if (one.isEmpty && two.isEmpty) return asHafs;
              if (one == two) return '$one في الكلمتين';
              return 'في الأولى ${one.isEmpty ? asHafs : one}، '
                  'وفي الثانية ${two.isEmpty ? asHafs : two}';
            }(),
          ),
    ];
    // Warsh's naql in the places an asl: Qalun's words and wording, one row
    // of Nafi' (المائدة ٤٥; the user, 2026-12-31).
    final qalun = readings.where((v) => v.riwayaId == 'qalun').firstOrNull;
    final w = readings.indexWhere((v) => v.riwayaId == 'warsh');
    if (places.length > 2 &&
        qalun != null &&
        w >= 0 &&
        readings[w].description.replaceAll(' مع النقل', '') ==
            qalun.description) {
      final v = readings[w];
      readings[w] = Variant(
        riwayaId: v.riwayaId,
        surah: v.surah,
        ayah: v.ayah,
        word: v.word,
        count: v.count,
        text: qalun.text,
        kind: v.kind,
        description: qalun.description,
        rule: v.rule,
      );
    }
    entries[i] =
        HameshEntry(
            ayah,
            a.word,
            [
              for (final span in places)
                ayah.words.sublist(span.$1, span.$2).join(' '),
            ].join(dash),
            a.color,
            readings,
          )
          ..together = a.together
          ..placeReadings = places.length > 2 ? all : null
          ..places = places;
    for (final k in found.skip(1).toList().reversed) {
      entries.removeAt(k);
    }
  }
  return entries;
}

/// The shown riwaya's farsh at [w], where «عرض الفرش للكل» is chosen and
/// another riwaya is chosen beside it; none otherwise.
List<Variant> _shownFarsh(
  VariantRepository variants,
  ReaderSettings s,
  Ayah ayah,
  int w,
) {
  final shown = s.displayed;
  if (s.farshShow != FarshShow.all || shown == null) return const [];
  if ({...s.selected, shown}.length == 1 && !s.compareHafs) return const [];
  return [
    for (final v in variants.at([shown], ayah.surah, ayah.number, w))
      if (v.word == w &&
          !v.isUsul &&
          !v.stopOnly &&
          v.inHamesh &&
          !v.readsAsHafs &&
          v.description.isNotEmpty)
        v,
  ];
}

/// Warsh's لَأَتَوْهَا (الأحزاب 14), its rasm as Hafs's: shaded in its own text
/// too, the difference being only in the reading.
/// And its يسٓ وَٱلۡقُرۡءَانِ, read as one with the idgham.
bool _shadedFarsh(Variant v) =>
    v.description == 'بحذف المد الطبيعي بعد الهمزة' ||
    // «لَأَتَوۡهَا» of Ashab al-Silah: written as Hafs's, read short.
    v.description == 'بقصر الهمزة' ||
    // «ضَعۡفٖ ... ضَعۡفٗا» (الروم ٥٤): Hafs's two ways, Shu'ba's and Hamza's
    // fatha alone, the same letters (the user, 2026-11-15).
    v.description == 'بفتح الضاد وجهًا واحدًا' ||
    // ٱلۡغَنِيُّ ٱلۡحَمِيدُ (الحديد 24), without هُوَ.
    v.description == 'بحذف هو' ||
    _farshAcrossAyahs(v) ||
    _tanweenDamm(v);

bool _farshAcrossAyahs(Variant v) => !v.isUsul && v.usulText.contains(' ');

/// Warsh's tanween read with a damma in wasl, before the next ayah: the book's
/// wording (مُّنِيبٍ «ضم التنوين وصلاً») or the reviewed one.
bool _tanweenDamm(Variant v) =>
    v.riwayaId == 'warsh' &&
    (v.description == 'بالضم في الوصل' || v.description.contains('ضم التنوين'));

final _tanweenMark = RegExp('[ً-ٍٖٗٞ]');

enum _Naql { lam, last, dropped, alef }

bool _hamzaCluster(String letter) =>
    letter.isNotEmpty && ('ءأإؤئآ'.contains(letter[0]) || letter.contains('ٔ'));

/// How a reading is naql: the hamza's vowel given to the lam of al, or to
/// the last letter of the word, or the hamza dropped after it; null when
/// it is something else.
_Naql? _naqlKind(Variant v) => switch (v.description) {
  'بنقل حركة الهمزة إليها' => _Naql.last,
  'بحذف الهمزة' => _Naql.dropped,
  'بنقل حركة الهمزة إلى الساكن قبلها وصلاً' => _Naql.alef,
  final d
      when v.rule == 'naql' &&
          d.startsWith('بنقل حركة الهمزة إلى الساكن قبلها') =>
    _Naql.alef,
  // With another rule told after it (ٱلۡأَعۡلَىٰ: «، بالتقليل»).
  final d
      when v.rule == 'naql' && d.startsWith('بنقل حركة الهمزة إلى اللام،') =>
    _Naql.lam,
  // «ٱلۡـَٰٔنَ» with its beginning's two faces (the user, 2026-12-29).
  final d when v.rule == 'naql' && d.startsWith('بالنقل وصلًا ووقفًا') =>
    _Naql.lam,
  // The alef left of a hamza whose vowel went to the word before (اُخَرَ).
  'بتخفيف الهمزة' when RegExp(r'^ا[َ-ِ]?[ء-ي]').hasMatch(v.text) => _Naql.alef,
  final d
      when RegExp(r'^(بفتح اللام و)?ب?نقل حركة الهمزة إلى اللام( والقصر)?$')
          .hasMatch(d) =>
    _Naql.lam,
  _ => null,
};

/// The hamesh's few words on a reading: the riwaya file's explanation
/// (بفتح النون وتشديد الجيم), else the certified source's wording.
String _brief(Variant v) => v.shownDescription;

/// The part of a wording told of several usul that belongs to [label]'s:
/// «بنقل حركة الهمزة إلى اللام، بالتقليل بخلف» is «بنقل حركة الهمزة إلى
/// اللام» under the naql, «بالتقليل بخلف» under the taqlil (وَٱلۡأُنثَىٰ, the
/// user, 2026-12-01); a wording of one asl as it is.
String _ownPart(String description, String label) {
  // A wording of one asl's two faces is whole («كِلۡتَا»: وقفًا بوجهين: التقليل
  // ...، أو الفتح ...).
  if (description.contains('بوجهين') && !description.contains('؛')) {
    return description;
  }
  final parts = description
      .replaceAll(' والتقليل', '، بالتقليل')
      .split('، ')
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.length < 2) return description;
  final mark = label == 'التقليل'
      ? 'تقليل'
      : label == 'النقل'
      ? 'نقل'
      : label == 'صلة ميم الجمع'
      ? 'صلة'
      : label.contains('همز')
      ? 'همز'
      : null;
  if (mark == null) return description;
  final own = [
    for (final p in parts)
      // What follows the asl's own wording, part of it («ويجوز الابتداء
      // لهما ...» of «ٱلۡـَٰٔنَ»; the user, 2026-12-29).
      // Nor what it is in wasl («أما وصلًا فله فيهما الفتح فقط» of Warsh's
      // «رَءَا ٱلۡقَمَرَ»; the user, 2027-01-02).
      if (p.contains(mark) || p.startsWith('ويجوز') || p.startsWith('أما ')) p,
  ];
  if (own.isEmpty || own.length == parts.length) return description;
  final joined = own.join('، ');
  return joined.startsWith('ب') ? joined : 'ب$joined';
}

/// Whether [word] ends in a stilled raa (وَنُكَفِّرْ، فَيَغْفِرْ).
bool _stilledRaa(String word) => RegExp('ر[ْۡ][ۖ-ۜ]*\$').hasMatch(word.trim());

const _stilledRaaNote = 'ورش يسكن الراء فترقق كبقية القراء لأن ما قبلها مكسور';

/// Whether [word] ends in a raa after a kasra, a sakin ya, or a sakin
/// letter after a kasra (خَبِيرٞ، خَيۡرٞ، ذِكۡرٞ، كَافِرٞ), so read soft at the
/// stop by all; not one stopped on with an alif (خَبِيرٗا).
bool endsInSoftRaa(String word) {
  final letters = <(String, String)>[];
  for (final c in word.runes.map(String.fromCharCode)) {
    final mark = RegExp('[ً-ٰٟۖ-ۭ]').hasMatch(c);
    if (c == 'ـ') continue;
    if (mark && letters.isNotEmpty) {
      letters.last = (letters.last.$1, letters.last.$2 + c);
    } else if (!mark) {
      letters.add((c, ''));
    }
  }
  final n = letters.length;
  if (n < 2 || letters[n - 1].$1 != 'ر') return false;
  final (before, marks) = letters[n - 2];
  if (marks.contains('ِ')) return true;
  final sakin = !RegExp('[ً-ُِّ]').hasMatch(marks);
  return sakin && (before == 'ي' || (n > 2 && letters[n - 3].$2.contains('ِ')));
}

String arabicDigits(int n) => n
    .toString()
    .split('')
    .map((d) => String.fromCharCode(0x0660 + int.parse(d)))
    .join();

/// Ornamented mushaf border around the Hafs text, with the page number.
class _PageFrame extends StatelessWidget {
  const _PageFrame({
    required this.page,
    this.opening = false,
    required this.child,
    this.onNumberTap,
    this.sides = true,
    this.squares = const [],
    this.compact = false,
    this.numberInside = false,
  });

  final int page;
  final bool sides;

  /// Printed small: the number in the frame's lower band, no line of its
  /// own under it (the user, 2026-12-18).
  final bool numberInside;

  /// An opening page: its frame illuminated, the text in a window.
  final bool opening;

  /// Turned: the number's line no taller than it must be, the text the
  /// larger (the user, 2026-11-13).
  final bool compact;
  final Widget child;
  final VoidCallback? onNumberTap;

  /// The riwayat chosen, all on the frame's upper band, on a wheel turned by
  /// the finger: the one in its circle is the one shown (the user,
  /// 2026-11-14).
  final List<_FrameRiwaya> squares;

  /// A square across a band reaches the line inside it.
  static const squareDepth = OrnamentFrame.band + 3;

  /// How far a raised square stands out of its band, down into the page.
  static const squareLift = 7.0;

  /// Space outside the border, including a visible gap above the number.
  static const numberHeight = 30.0;
  static const numberGap = 6.0;

  /// The number's line when [compact]: just clear of a raised square.
  static const compactNumberHeight = 22.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: LayoutBuilder(
            builder: (context, box) {
              const corner = OrnamentFrame.band + 2;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  OrnamentFrame(
                    key: ValueKey('mushaf-ornament-$page'),
                    sides: sides,
                    opening: opening,
                    child: child,
                  ),
                  if (numberInside)
                    Positioned(
                      bottom: 0.5,
                      left: 0,
                      right: 0,
                      height: OrnamentFrame.band - 1,
                      child: Center(
                        child: Container(
                          width: OrnamentFrame.band - 1,
                          height: OrnamentFrame.band - 1,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: MushafColors.green,
                              width: 0.8,
                            ),
                          ),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 1.5),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Transform.translate(
                              // Hafs sets its digits low in the line.
                              offset: const Offset(
                                0,
                                -OrnamentFrame.band * 0.22,
                              ),
                              child: _number(inside: true),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Printed: no readers' tabs on the frame (the user,
                  // 2027-01-02).
                  if (squares.isNotEmpty &&
                      !numberInside &&
                      OrnamentFrame.printThin == null)
                    Positioned(
                      top: 0,
                      left: corner,
                      right: corner,
                      child: _RiwayatWheel(
                        key: const ValueKey('frame-riwayat'),
                        riwayat: squares,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        if (!numberInside)
          SizedBox(
            height: compact ? compactNumberHeight : numberHeight,
            child: _number(),
          ),
      ],
    );
  }

  Widget _number({bool inside = false}) => Padding(
    padding: EdgeInsets.only(
      top: inside
          ? 0
          : compact
          ? squareLift
          : numberGap,
    ),
    child: Center(
      child: GestureDetector(
        onTap: onNumberTap,
        child: Text(
          arabicDigits(page),
          key: ValueKey('page-number-$page'),
          style: TextStyle(
            fontFamily: 'Hafs',
            // Hafs otherwise combines digits into ayah ornaments.
            fontFeatures: const [
              FontFeature.disable('liga'),
              FontFeature.disable('rlig'),
              FontFeature.disable('calt'),
            ],
            fontSize: inside
                ? OrnamentFrame.band * 1.5
                : compact
                ? 13
                : 18,
            height: inside
                ? 1.0
                : compact
                ? 1.1
                : 1.2,
            color: MushafColors.ink,
          ),
        ),
      ),
    ),
  );
}

/// The height of a band's row of riwayat, a raised square's lift with it.
const _riwayatBar = _PageFrame.squareDepth + _PageFrame.squareLift;

/// How far below its band the wheel of the riwayat still takes a touch.
const _wheelReach = 16.0;

/// A riwaya on the frame's wheel: its square, its length along the band,
/// whether the page shows it, and what shows it.
typedef _FrameRiwaya = ({
  _FrameSquare square,
  double width,
  bool shown,
  VoidCallback select,
});

/// A riwaya's square, built along its bar ([Axis.horizontal]) and [depth]
/// across it, raised towards [grow].
typedef _FrameSquare = Widget Function(
  Axis axis,
  double depth,
  AxisDirection grow,
);

/// All the riwayat chosen on the frame's upper band, on a wheel: a circle in
/// its middle, and the riwaya that comes to rest in it is the one the page
/// shows (the user, 2026-11-14). Dragged, they turn round and round, the last
/// coming in again after the first; a riwaya tapped is brought into it. With
/// two, the other stands beside it and turns to the other side.
class _RiwayatWheel extends StatefulWidget {
  const _RiwayatWheel({super.key, required this.riwayat});

  final List<_FrameRiwaya> riwayat;

  @override
  State<_RiwayatWheel> createState() => _RiwayatWheelState();
}

class _RiwayatWheelState extends State<_RiwayatWheel>
    with SingleTickerProviderStateMixin {
  /// Which riwaya is in the circle, between one and the next as it turns.
  late final _turn = AnimationController.unbounded(vsync: this);
  bool _dragging = false;

  /// The riwaya last brought into the circle under the finger.
  int? _passing;

  /// The riwaya in the circle waiting to be shown, the finger still on it.
  Timer? _resting;

  /// How long a riwaya rests in the circle under the finger before the page
  /// shows it.
  static const restBeforeShown = Duration(milliseconds: 300);

  /// While the finger turns the wheel: a riwaya come well into the circle
  /// and resting there a moment is shown, the finger not yet lifted (the
  /// user, 2026-11-15). Passed over as the finger goes on, the page is not
  /// drawn again for it: drawing each one stopped the wheel on a phone, a
  /// riwaya at a time (the user, 2026-11-15).
  void _chooseInCircle() {
    if (_count == 0) return;
    final at = _turn.value;
    if ((at - at.roundToDouble()).abs() > .3) {
      _resting?.cancel();
      return;
    }
    final i = _nearest(at);
    if (i == _passing) return;
    _passing = i;
    _resting?.cancel();
    _resting = Timer(restBeforeShown, () {
      if (!mounted || !_dragging || _nearest(_turn.value) != i) return;
      if (i != _shown) widget.riwayat[i].select();
    });
  }

  int get _count => widget.riwayat.length;

  int get _shown => math.max(0, widget.riwayat.indexWhere((r) => r.shown));

  /// Each riwaya's place along the band: as wide as the longest name.
  double get _slot =>
      widget.riwayat.map((r) => r.width).fold(0.0, math.max) + 4;

  @override
  void initState() {
    super.initState();
    _turn.value = _shown.toDouble();
  }

  @override
  void didUpdateWidget(_RiwayatWheel old) {
    super.didUpdateWidget(old);
    // Shown from elsewhere (the riwayat chosen anew): turned to it, the
    // nearer way round.
    if (_dragging || _turn.isAnimating || _count == 0) return;
    if (_nearest(_turn.value) == _shown) return;
    _settle(_turn.value + _way(_turn.value, _shown), choose: false);
  }

  @override
  void dispose() {
    _resting?.cancel();
    _turn.dispose();
    super.dispose();
  }

  /// The riwaya at [at] round the wheel.
  int _nearest(double at) => at.round() % _count;

  /// From [at] to riwaya [i], the shorter way round.
  double _way(double at, int i) {
    var by = (i - at) % _count;
    if (by > _count / 2) by -= _count;
    return by;
  }

  void _settle(double target, {bool choose = true}) {
    _turn
        .animateTo(
          target,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        )
        .whenComplete(() {
          if (!mounted || !choose || _count == 0) return;
          final i = _nearest(_turn.value);
          if (i != _shown) widget.riwayat[i].select();
        });
  }

  @override
  Widget build(BuildContext context) {
    final slot = _slot;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(
        // A little below the band too: a touch near a riwaya, not right on
        // it, turns the wheel and not the page (the user, 2026-11-15).
        height: _riwayatBar + _wheelReach,
        child: LayoutBuilder(
          builder: (context, box) {
            final middle = box.maxWidth / 2;
            return RawGestureDetector(
              behavior: HitTestBehavior.opaque,
              gestures: {
                HorizontalDragGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                      HorizontalDragGestureRecognizer
                    >(HorizontalDragGestureRecognizer.new, (r) {
                      // Before the page's turn (10), after a tap's tremble.
                      r.gestureSettings = const DeviceGestureSettings(
                        touchSlop: 4,
                      );
                      r.onDown = (_) {
                        if (_turn.isAnimating) _turn.stop();
                      };
                      r.onStart = (_) {
                        _passing = _shown;
                        setState(() => _dragging = true);
                      };
                      // They follow the finger: to the right, those on the left in.
                      r.onUpdate = (d) {
                        _turn.value += d.delta.dx / slot;
                        _chooseInCircle();
                      };
                      r.onEnd = (d) {
                        setState(() => _dragging = false);
                        _settle(
                          (_turn.value + (d.primaryVelocity ?? 0) / slot * .15)
                              .roundToDouble(),
                        );
                      };
                      r.onCancel = () {
                        setState(() => _dragging = false);
                        _settle(_turn.value.roundToDouble());
                      };
                    }),
              },
              child: AnimatedBuilder(
                animation: _turn,
                builder: (context, _) {
                  // Each one's place from the circle, the nearer way round;
                  // the farthest drawn first.
                  final places = [
                    for (var i = 0; i < _count; i++)
                      (i: i, d: _way(_turn.value, i)),
                  ]..sort((a, b) => b.d.abs().compareTo(a.d.abs()));
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // The riwayat kept within the band, the arrow above it.
                      Positioned.fill(
                        child: ClipRect(
                          child: Stack(
                            children: [
                              for (final (:i, :d) in places)
                                if ((d * slot).abs() < middle + slot)
                                  Positioned(
                                    key: ValueKey('frame-wheel-$i'),
                                    top: 0,
                                    bottom: 0,
                                    // The next to the left, as the text runs.
                                    left: middle - d * slot - slot / 2,
                                    width: slot,
                                    child: Opacity(
                                      // Clear all round, to be seen and turned (the user,
                                      // 2026-11-14).
                                      opacity: 1,
                                      child: Transform.scale(
                                        scale: 1 - .03 * math.min(d.abs(), 2),
                                        alignment: Alignment.topCenter,
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          // Tapped, turned into the circle.
                                          onTap: () => _settle(
                                            _turn.value + _way(_turn.value, i),
                                          ),
                                          child: IgnorePointer(
                                            child: Align(
                                              alignment: Alignment.topCenter,
                                              child: SizedBox(
                                                height: _riwayatBar,
                                                child: Center(
                                                  child: widget.riwayat[i]
                                                      .square(
                                                        Axis.horizontal,
                                                        _PageFrame.squareDepth,
                                                        AxisDirection.down,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                      // The circle the riwaya shown stands in.
                      Positioned(
                        top: 0,
                        height: _PageFrame.squareDepth,
                        left: middle - slot / 2 - 1,
                        width: slot + 2,
                        child: IgnorePointer(
                          child: Container(
                            key: const ValueKey('frame-riwayat-circle'),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(_riwayatBar),
                              border: Border.all(
                                color: MushafColors.gold,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: MushafColors.gold.withAlpha(110),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // An arrow over the circle: the riwaya shown (the
                      // user, 2026-11-14).
                      Positioned(
                        top: -11,
                        left: middle - 9,
                        width: 18,
                        height: 12,
                        child: const IgnorePointer(
                          child: CustomPaint(
                            key: ValueKey('frame-riwayat-arrow'),
                            painter: _ShownArrow(),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The line above the frame, as printed: surah name on the right, juz on
/// the left.
class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.surah,
    required this.juz,
    this.onUsul,
    this.juzKey,
    this.mark = false,
  });

  final String surah;

  /// Printed: «مصحف خذ الكتاب بقوة», small, between the surah and the juz
  /// (the user, 2026-12-28).
  final bool mark;

  /// On the juz's name, to find where it stands.
  final Key? juzKey;
  final int juz;

  /// Shows the usul of the page, told below it; null when it has none.
  final VoidCallback? onUsul;

  static const _juzNames = [
    'الأول', 'الثاني', 'الثالث', 'الرابع', 'الخامس', 'السادس', 'السابع', //
    'الثامن', 'التاسع', 'العاشر', 'الحادي عشر', 'الثاني عشر', 'الثالث عشر',
    'الرابع عشر', 'الخامس عشر', 'السادس عشر', 'السابع عشر', 'الثامن عشر',
    'التاسع عشر', 'العشرون', 'الحادي والعشرون', 'الثاني والعشرون',
    'الثالث والعشرون', 'الرابع والعشرون', 'الخامس والعشرون',
    'السادس والعشرون', 'السابع والعشرون', 'الثامن والعشرون',
    'التاسع والعشرون', 'الثلاثون',
  ];

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Hafs',
      fontSize: 15,
      height: 1.1,
      color: MushafColors.ink,
    );
    final surahText = 'سورة $surah', juzText = 'الجزء ${_juzNames[juz - 1]}';
    // A long surah and juz together (الزخرف، الجزء الخامس والعشرون) made
    // smaller to fit the line, room kept between them for the mark (the
    // user, 2027-01-02).
    return LayoutBuilder(
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        double width(String t) => (TextPainter(
          text: TextSpan(text: t, style: style),
          textDirection: TextDirection.rtl,
          textScaler: scaler,
        )..layout()).width;
        final room = box.maxWidth - 20 - (mark ? 60 : 8);
        final need = width(surahText) + width(juzText);
        final fitted = need > room && room > 0
            ? style.copyWith(fontSize: style.fontSize! * room / need)
            : style;
        return _headerRow(context, surahText, juzText, fitted);
      },
    );
  }

  Widget _headerRow(
    BuildContext context,
    String surahText,
    String juzText,
    TextStyle style,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Text(surahText, style: style),
          Expanded(
            child: mark
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: _HeadMark(),
                  )
                : onUsul == null
                ? const SizedBox()
                : Align(
                    // Clear of the arrow of the riwayat, in the middle.
                    alignment: const AlignmentDirectional(.78, 0),
                    child: InkWell(
                      onTap: onUsul,
                      child: Text(
                        'الأصول ↓',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                          color: MushafColors.green,
                        ),
                      ),
                    ),
                  ),
          ),
          Text(juzText, key: juzKey, style: style),
        ],
      ),
    );
  }
}

/// A fixed, readable margin for the visible section of a landscape page.
class _LandscapeMargin extends StatefulWidget {
  const _LandscapeMargin({super.key, required this.child, required this.farsh});

  final Widget child;
  final bool farsh;

  @override
  State<_LandscapeMargin> createState() => _LandscapeMarginState();
}

class _LandscapeMarginState extends State<_LandscapeMargin> {
  final _scroll = ScrollController(keepScrollOffset: false);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    key: ValueKey(
      widget.farsh ? 'landscape-farsh-margin' : 'landscape-usul-margin',
    ),
    color: MushafColors.goldLight.withAlpha(35),
    child: Scrollbar(
      controller: _scroll,
      child: SingleChildScrollView(
        key: ValueKey(
          widget.farsh ? 'landscape-farsh-scroll' : 'landscape-usul-scroll',
        ),
        controller: _scroll,
        primary: false,
        padding: const EdgeInsets.all(5),
        child: widget.child,
      ),
    ),
  );
}

/// One outer margin; the measured remainder continues below the print.
class _SequentialNote {
  const _SequentialNote(
    this.ayah,
    this.word,
    this.farsh,
    this.child, [
    this.rank = 0,
    this.weight = 3,
    this.groups,
  ]);

  /// An asl's groups: printed small, those below the page one table.
  final List<_UsulGroup>? groups;

  /// About how tall it is, in lines: the columns below the page evened.
  final double weight;
  final Ayah ayah;
  final int word;
  final bool farsh;
  final Widget child;

  /// After the others: 1 the sakt before the hamza, 2 the stop on it.
  final int rank;
  int get position => VariantRepository.key(ayah.surah, ayah.number, word);
}

class _SequentialMarginPage extends StatefulWidget {
  const _SequentialMarginPage({
    super.key,
    required this.notes,
    required this.tops,
    required this.page,
    required this.right,
    required this.rail,
    required this.height,
    required this.zoomed,
    this.section = '',
    this.capture,
    this.columns = 1,
    this.together,
    this.usulParts,
    this.intro = const [],
    this.packed = false,
    this.evidence = false,
    this.mark,
  });

  /// Printed: the notes one under another from the top of the margin, no
  /// room left between them, those that do not fit below the page.
  final bool packed;

  /// The tables below with their evidence, weighed with it.
  final bool evidence;

  /// Printed: the app's name, faint, over the notes beside the page's head.
  final Widget? mark;

  /// The usul below the page in one table, when given.
  final Widget Function(List<_UsulGroup> groups)? together;

  /// Printed: the usul's parts [width] wide, for the farsh and the usul
  /// below the page in one flow of [columns] columns.
  final List<(Widget?, List<Widget>, Set<int>)> Function(
    BuildContext context,
    double width,
    List<_UsulGroup> groups,
  )?
  usulParts;

  /// Printed below the notes: the mushaf's manhaj, each part framed.
  final List<(Widget?, List<Widget>, Set<int>)> intro;
  final String section;

  /// The notes below the page in so many columns side by side.
  final int columns;

  /// Around the page and the notes below it: a picture of it for the PDF.
  final Widget Function(Widget)? capture;
  final List<_SequentialNote> notes;
  final List<double> tops;
  final Widget page;
  final bool right, zoomed;
  final double rail, height;
  @override
  State<_SequentialMarginPage> createState() => _SequentialMarginPageState();
}

class _SequentialMarginPageState extends State<_SequentialMarginPage> {
  Set<int>? _fit;

  /// Printed: where the notes beside the page end, the flow below going on
  /// from there in that column.
  double? _besideEnd;

  bool get _flowBeside =>
      widget.usulParts != null && widget.packed && widget.columns == 2;

  void _onBottom(double y) {
    if (_besideEnd != null && (_besideEnd! - y).abs() < 0.5) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (_besideEnd == null || (_besideEnd! - y).abs() >= 0.5)) {
        setState(() => _besideEnd = y);
      }
    });
  }

  /// The groups below in the right column, the rest in the left; for the
  /// groups named in [_sign], the taller column's height of each split
  /// tried in [_tried].
  int _split = 1;
  String? _sign;
  final _tried = <int, double>{};

  /// The columns' heights drawn as they are: a group moved to the shorter
  /// while that lowers the taller, else back to the best split tried.
  void _balance(List<double> heights, int count) {
    final k = _split;
    _tried[k] = heights.reduce(math.max);
    final next = heights[0] > heights[1] + 0.5
        ? k - 1
        : heights[1] > heights[0] + 0.5
        ? k + 1
        : k;
    var to = k;
    if (next != k && next >= 1 && next < count && !_tried.containsKey(next)) {
      to = next;
    } else {
      to = _tried.entries.reduce((a, b) => b.value < a.value ? b : a).key;
    }
    if (to == k) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _split == k) setState(() => _split = to);
    });
  }

  /// The notes not beside the page, in order, the first half in the right
  /// column and the rest in the left one.
  Widget _below(Set<int> shown, {List<double>? starts}) {
    // Printed: all the farsh in their order, then the usul, down the right
    // column and on down the left, sheet after sheet (the user,
    // 2026-12-19: «اولا كتابة كل الفرش بالترتيب ثم نبدأ بالأصول»).
    if (widget.usulParts case final usulParts?) {
      final notes = [
        for (var i = 0; i < widget.notes.length; i++)
          if (!shown.contains(i)) widget.notes[i],
      ];
      final farsh = [
        for (final n in notes)
          if (n.groups == null) n.child,
      ];
      // The usul in the order the user set (2026-12-30), not the page's.
      final groups = [
        for (final (_, g)
            in ([for (final n in notes) ...?n.groups].indexed.toList()
              ..sort((a, b) {
                final r = _chapterRank(a.$2.label)
                    .compareTo(_chapterRank(b.$2.label));
                return r != 0 ? r : a.$1.compareTo(b.$1);
              })))
          g,
      ];
      return LayoutBuilder(
        builder: (context, box) {
          // The two columns touching, a thick rule between them (the user,
          // 2026-12-21: «الصاق الجدولين في المنتصف ببعض مع فاصل بينهما سميك»).
          const gap = 1.0;
          final cols = widget.columns;
          // The column beside the page as wide as the farsh over it, to
          // the page's frame; the other the rest (the user, 2027-01-02).
          final widths = cols == 2 && starts != null && widget.packed
              ? () {
                  // Inside the flow's own 2 from the sheet's edge.
                  final beside = widget.rail + 2;
                  final other = box.maxWidth - beside - gap;
                  return widget.right ? [beside, other] : [other, beside];
                }()
              : null;
          // Each part drawn for the narrower, fitting either.
          final width =
              widths?.reduce(math.min) ??
              (box.maxWidth - gap * (cols - 1)) / cols;
          final usul = groups.isEmpty
              ? const <(Widget?, List<Widget>, Set<int>)>[]
              : usulParts(context, width, groups);
          return _SheetFlow(
            sheet: _PrintSheets.of(context),
            parts: [
              for (final f in farsh) (null, [f], const <int>{}),
              ...usul,
              ...widget.intro,
            ],
            framed: [
              for (final _ in farsh) false,
              for (final _ in usul) true,
              for (final _ in widget.intro) true,
            ],
            gap: 2,
            columns: cols,
            columnGap: gap,
            starts: cols == 2 ? starts : null,
            widths: widths,
          );
        },
      );
    }
    final together = widget.together;
    if (together != null) {
      final notes = [
        for (var i = 0; i < widget.notes.length; i++)
          if (!shown.contains(i)) widget.notes[i],
      ];
      // In [widget.columns] tables side by side, each asl to the one
      // shortest yet (the user, 2026-12-18).
      // By each kind of an asl, the kinds of «الوقف على الهمز» shared out
      // too, the asl's name over each part.
      final all = [for (final n in notes) ...?n.groups];
      final cols = List.generate(widget.columns, (_) => <_UsulGroup>[]);
      if (widget.columns == 2 && all.length > 1) {
        // In their order, the first in the right column and the rest in
        // the left: the split guessed by the weights, then moved a group at
        // a time by the heights drawn until the taller is the shortest.
        final told = <String>{};
        final weights = [
          for (final g in all)
            _MushafPageState._weightOf(
              [g],
              evidence: widget.evidence,
              told: told,
            ),
        ];
        final sign = [for (final g in all) g.label].join('|');
        if (sign != _sign) {
          _sign = sign;
          _tried.clear();
          final total = weights.fold(0.0, (a, b) => a + b);
          var (best, run) = (1, 0.0);
          var least = double.infinity;
          for (var k = 1; k < all.length; k++) {
            run += weights[k - 1];
            final high = math.max(run, total - run);
            if (high < least) (least, best) = (high, k);
          }
          _split = best;
        }
        final k = _split.clamp(1, all.length - 1);
        cols[0].addAll(all.take(k));
        cols[1].addAll(all.skip(k));
      } else {
        final sums = List.filled(widget.columns, 0.0);
        for (final g in all) {
          var c = 0;
          for (var k = 1; k < cols.length; k++) {
            if (sums[k] < sums[c]) c = k;
          }
          cols[c].add(g);
          sums[c] += _MushafPageState._weightOf([g], evidence: widget.evidence);
        }
      }
      final farsh = [
        for (final n in notes)
          if (n.groups == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1),
              child: n.child,
            ),
      ];
      final sheet = _PrintSheets.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Printed: no farsh cut at a sheet's edge (the user, 2026-12-19).
          if (sheet != null && farsh.isNotEmpty)
            _SheetFlow(
              sheet: sheet,
              parts: [
                for (final f in farsh) (null, [f], const <int>{}),
              ],
              gap: 0,
              frame: false,
            )
          else
            ...farsh,
          // The shorter drawn down to the other's end (the user,
          // 2026-12-18).
          _EqualColumns(
            gap: 3,
            onHeights: widget.columns == 2 && all.length > 1
                ? (h) => _balance(h, all.length)
                : null,
            children: [
              for (final groups in cols)
                groups.isEmpty ? const SizedBox() : together(groups),
            ],
          ),
        ],
      );
    }
    final rest = [
      for (var i = 0; i < widget.notes.length; i++)
        if (!shown.contains(i))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: widget.notes[i].child,
          ),
    ];
    final columns = widget.columns.clamp(1, rest.isEmpty ? 1 : rest.length);
    if (columns == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rest,
      );
    }
    // Each note in its order to the column shortest yet, by its weight.
    final weights = [
      for (var i = 0; i < widget.notes.length; i++)
        if (!shown.contains(i)) widget.notes[i].weight,
    ];
    final cols = List.generate(columns, (_) => <Widget>[]);
    final sums = List.filled(columns, 0.0);
    for (final (i, note) in rest.indexed) {
      var c = 0;
      for (var k = 1; k < columns; k++) {
        if (sums[k] < sums[c]) c = k;
      }
      cols[c].add(note);
      sums[c] += weights[i];
    }
    return Row(
      textDirection: TextDirection.rtl,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var c = 0; c < columns; c++) ...[
          if (c > 0) const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: cols[c],
            ),
          ),
        ],
      ],
    );
  }

  @override
  void didUpdateWidget(_SequentialMarginPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section != widget.section) _fit = null;
  }

  void _onFit(Set<int> fit) {
    // Measured once; afterwards only fewer (a font loaded late), or a note
    // would be shown neither beside the page nor below it.
    if (_fit != null && fit.length >= _fit!.length) return;
    final section = widget.section;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          (_fit == null || fit.length < _fit!.length) &&
          widget.section == section) {
        setState(() => _fit = fit);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = _fit ?? {for (var i = 0; i < widget.notes.length; i++) i};
    final more = shown.length < widget.notes.length || widget.intro.isNotEmpty;
    // Printed in two columns: the flow from the page's top, the column
    // beside it begun under the notes there (the user, 2026-12-19).
    final beside = _besideEnd;
    final flowUp =
        widget.usulParts != null &&
        widget.packed &&
        widget.columns == 2 &&
        beside != null &&
        more;
    final notesBox = SizedBox(
      height: widget.height,
      child: ClipRect(
        key: ValueKey(
          widget.right ? 'sequential-right-margin' : 'sequential-left-margin',
        ),
        child: CustomMultiChildLayout(
          delegate: _SequentialNotesLayout(
            widget.notes,
            widget.tops,
            shown,
            _onFit,
            widget.right,
            widget.rail,
            widget.packed,
            _onBottom,
            _flowBeside,
          ),
          children: [
            LayoutId(id: 'page', child: widget.page),
            if (widget.mark case final mark?) LayoutId(id: 'mark', child: mark),
            for (final i in shown)
              LayoutId(id: i, child: widget.notes[i].child),
          ],
        ),
      ),
    );
    if (flowUp) {
      // Right under the page's frame and its corners (the user,
      // 2027-01-02: «بدأ الصف الأيمن من اسفل البرواز الاسفل مباشرة»).
      final under = widget.height - 1;
      final side = beside + 1;
      return SingleChildScrollView(
        key: const ValueKey('sequential-reader'),
        primary: false,
        physics: widget.zoomed ? const NeverScrollableScrollPhysics() : null,
        child: (widget.capture ?? (c) => c)(
          Stack(
            children: [
              notesBox,
              Padding(
                key: const ValueKey('sequential-bottom-notes'),
                // The column away from the page out to the sheet's edge,
                // in line with the notes over it (the user, 2027-01-02).
                padding: widget.right
                    ? const EdgeInsets.only(right: 2)
                    : const EdgeInsets.only(left: 2),
                child: _below(
                  shown,
                  starts: widget.right ? [side, under] : [under, side],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return SingleChildScrollView(
      key: const ValueKey('sequential-reader'),
      primary: false,
      physics: widget.zoomed ? const NeverScrollableScrollPhysics() : null,
      child: (widget.capture ?? (c) => c)(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: widget.height,
              child: ClipRect(
                key: ValueKey(
                  widget.right
                      ? 'sequential-right-margin'
                      : 'sequential-left-margin',
                ),
                child: CustomMultiChildLayout(
                  delegate: _SequentialNotesLayout(
                    widget.notes,
                    widget.tops,
                    shown,
                    _onFit,
                    widget.right,
                    widget.rail,
                    widget.packed,
                    _onBottom,
                    _flowBeside,
                  ),
                  children: [
                    LayoutId(id: 'page', child: widget.page),
                    if (widget.mark case final mark?)
                      LayoutId(id: 'mark', child: mark),
                    for (final i in shown)
                      LayoutId(id: i, child: widget.notes[i].child),
                  ],
                ),
              ),
            ),
            if (shown.length < widget.notes.length || widget.intro.isNotEmpty)
              Padding(
                key: const ValueKey('sequential-bottom-notes'),
                padding: EdgeInsets.all(widget.packed ? 2 : 6),
                child: _below(shown),
              ),
          ],
        ),
      ),
    );
  }
}

/// Columns side by side, right to left, each as wide and as high as the
/// highest of them.
/// «مصحف خذ الكتاب بقوة» faint over the printed sheet, a watermark (the user,
/// 2026-12-18).
/// Over the notes beside the page's head: a code opening the page in the
/// app with its readers, its farsh and usul with it, and what a star's number
/// is (the user, 2026-12-28).
class _PrintMark extends StatelessWidget {
  const _PrintMark({this.link, this.starNote = false});

  /// What the code opens, a [PageLink]; none, no code.
  final String? link;

  /// The note on the evidence's stars.
  final bool starNote;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 9,
      fontWeight: FontWeight.w600,
      color: MushafColors.green,
      height: 1.2,
    );
    return Align(
      key: const ValueKey('print-mark'),
      alignment: AlignmentDirectional.centerEnd,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (link case final link?)
              Container(
                key: const ValueKey('print-page-code'),
                color: Colors.white,
                padding: const EdgeInsets.all(1.5),
                child: QrImageView(
                  data: link,
                  size: 44,
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.white,
                  errorCorrectionLevel: QrErrorCorrectLevel.M,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Color(0xFF1B3A2A),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF1B3A2A),
                  ),
                ),
              ),
            if (starNote) ...[
              // The code first, then the note (the user, 2026-12-29).
              if (link != null) const SizedBox(width: 8),
              Text('أيُّ رقمٍ داخل ', style: style),
              SizedBox.square(
                dimension: 15,
                child: CustomPaint(painter: _StarPainter(MushafColors.star)),
              ),
              Text(
                ' فهو رقم الدليل؛ فليُراجَع الدليلُ الذي يحمل هذا الرقم',
                key: const ValueKey('print-star-note'),
                style: style,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// «مصحف خذ الكتاب بقوة», small, in the printed page's head.
class _HeadMark extends StatelessWidget {
  const _HeadMark();

  @override
  Widget build(BuildContext context) => Center(
    key: const ValueKey('print-head-mark'),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.menu_book_rounded,
            size: 8,
            color: MushafColors.green.withAlpha(110),
          ),
          const SizedBox(width: 2),
          Text(
            'مصحف «خذ الكتاب بقوة»',
            style: TextStyle(
              fontSize: 7,
              fontWeight: FontWeight.bold,
              color: MushafColors.green.withAlpha(110),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A table's row printed as [wide], or as [stacked] where [wide] is taller
/// than two lines of [probe] (the user, 2026-12-27).
class _FitRow extends MultiChildRenderObjectWidget {
  _FitRow({
    required Widget wide,
    required Widget stacked,
    required Widget probe,
  }) : super(children: [wide, stacked, probe]);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFitRow();
}

class _RenderFitRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, MultiChildLayoutParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, MultiChildLayoutParentData> {
  /// Told one part under another.
  bool stacked = false;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! MultiChildLayoutParentData) {
      child.parentData = MultiChildLayoutParentData();
    }
  }

  RenderBox get _shown => stacked ? childAfter(firstChild!)! : firstChild!;

  @override
  void performLayout() {
    final wide = firstChild!;
    final tall = childAfter(wide)!;
    final probe = childAfter(tall)!;
    // Drawn down to the foot of its column (a height at least, or fixed):
    // as it was.
    // Every child laid out, the one not drawn too: one left out keeps a
    // stale layout that the framework trips over when it is taken away.
    final loose = BoxConstraints(maxWidth: constraints.maxWidth);
    if (constraints.hasTightHeight || constraints.minHeight > 0) {
      (stacked ? tall : wide).layout(constraints, parentUsesSize: true);
      (stacked ? wide : tall).layout(loose, parentUsesSize: true);
      probe.layout(loose, parentUsesSize: true);
      size = constraints.constrain(_shown.size);
      return;
    }
    probe.layout(loose, parentUsesSize: true);
    wide.layout(constraints, parentUsesSize: true);
    final pad = _cellPadding.vertical;
    final line = probe.size.height - pad;
    stacked = wide.size.height > pad + 2 * line + 1.5;
    tall.layout(stacked ? constraints : loose, parentUsesSize: true);
    size = constraints.constrain(_shown.size);
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      context.paintChild(_shown, offset);

  // Only the one drawn: the other may not be laid out.
  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) =>
      visitor(_shown);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _shown.hitTest(result, position: position);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {}
}

/// A row told one part under another: [words] over [face], [readers] beside
/// both at most 0.3 of the width, as wide as their names; the row as high
/// as the taller side, laid out and measured, the lower cells stretched down
/// to its foot.
class _StackedCells extends MultiChildRenderObjectWidget {
  _StackedCells({
    required Widget words,
    required Widget face,
    required Widget readers,
  }) : super(children: [words, face, readers]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStackedCells(Directionality.of(context));

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderStackedCells renderObject,
  ) => renderObject.direction = Directionality.of(context);
}

class _RenderStackedCells extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, MultiChildLayoutParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, MultiChildLayoutParentData> {
  _RenderStackedCells(this._direction);

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! MultiChildLayoutParentData) {
      child.parentData = MultiChildLayoutParentData();
    }
  }

  @override
  void performLayout() {
    final words = firstChild!;
    final face = childAfter(words)!;
    final readers = childAfter(face)!;
    final width = constraints.maxWidth;
    readers.layout(BoxConstraints(maxWidth: width * 0.3), parentUsesSize: true);
    final side = readers.size.width;
    final rest = math.max(0.0, width - side);
    words.layout(BoxConstraints.tightFor(width: rest), parentUsesSize: true);
    face.layout(BoxConstraints.tightFor(width: rest), parentUsesSize: true);
    final natural = math.max(
      words.size.height + face.size.height,
      readers.size.height,
    );
    final height = constraints.hasTightHeight
        ? constraints.maxHeight
        : constraints.constrainHeight(natural);
    // Down to the row's foot.
    face.layout(
      BoxConstraints.tightFor(
        width: rest,
        height: math.max(face.size.height, height - words.size.height),
      ),
      parentUsesSize: true,
    );
    readers.layout(
      BoxConstraints.tightFor(width: side, height: height),
      parentUsesSize: true,
    );
    // The readers first, at the row's start (the user, 2026-12-29).
    final rtl = _direction == TextDirection.rtl;
    final cells = rtl ? 0.0 : side;
    (words.parentData! as MultiChildLayoutParentData).offset = Offset(cells, 0);
    (face.parentData! as MultiChildLayoutParentData).offset = Offset(
      cells,
      words.size.height,
    );
    (readers.parentData! as MultiChildLayoutParentData).offset = Offset(
      rtl ? rest : 0,
      0,
    );
    size = constraints.constrain(Size(width, height));
  }

  @override
  double computeMinIntrinsicHeight(double width) => _heightFor(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightFor(width);

  double _heightFor(double width) {
    final words = firstChild!;
    final face = childAfter(words)!;
    final readers = childAfter(face)!;
    final side = math.min(
      readers.getMaxIntrinsicWidth(double.infinity),
      width * 0.3,
    );
    final rest = math.max(0.0, width - side);
    return math.max(
      words.getMaxIntrinsicHeight(rest) + face.getMaxIntrinsicHeight(rest),
      readers.getMaxIntrinsicHeight(side),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Al-Duri's big idgham, his alone where al-Susi's is his rule (بَيَّت طَّآئِفَةٞ،
/// النساء ٨١): «أبو عمرو (والدوري وافق السوسي في هذا الموضع)» (the user,
/// 2026-12-30).
String _duriWithSusi(String names, List<String> readers, String label) {
  if (label != 'الإدغام الكبير' ||
      !readers.contains('duri_abuamr') ||
      !readers.contains('susi')) {
    return names;
  }
  return names.replaceFirst(
    RegExp('أبو[ \u00A0]عمرو'),
    'أبو\u00A0عمرو (والدوري وافق السوسي في هذا الموضع)',
  );
}

/// Each reader's name kept on one line, «أبو جعفر» never cut between two
/// (the user, 2026-12-27): its spaces unbreaking, those after «،» not, nor
/// the one before «عن» (الدوري / عن أبي عمرو, too wide for its column whole;
/// 2026-12-28).
String _wholeNames(String names) =>
    names.replaceAllMapped(RegExp('(?<!،) (?!عن )'), (_) => '\u00A0');

/// Cells side by side, right to left, their widths found for the lowest
/// line: each as narrow as that height lets it be, what is left shared by
/// [flex] (the user, 2026-12-27).
class _FitCells extends MultiChildRenderObjectWidget {
  const _FitCells({required this.flex, required super.children});

  final List<int> flex;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFitCells(flex);

  @override
  void updateRenderObject(BuildContext context, _RenderFitCells r) =>
      r.flex = flex;
}

class _RenderFitCells extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, MultiChildLayoutParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, MultiChildLayoutParentData> {
  _RenderFitCells(this._flex);

  List<int> _flex;
  set flex(List<int> v) {
    if (listEquals(v, _flex)) return;
    _flex = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! MultiChildLayoutParentData) {
      child.parentData = MultiChildLayoutParentData();
    }
  }

  /// The widths for [w] across.
  List<double> _widths(List<RenderBox> kids, double w) {
    final n = kids.length;
    final flex = [for (var i = 0; i < n; i++) i < _flex.length ? _flex[i] : 1];
    final all = flex.fold(0, (a, b) => a + b);
    List<double> share(List<double> base) {
      final left = w - base.fold(0.0, (a, b) => a + b);
      return [for (var i = 0; i < n; i++) base[i] + left * flex[i] / all];
    }

    final natural = [
      for (final k in kids) k.getMaxIntrinsicWidth(double.infinity) + 0.5,
    ];
    if (natural.fold(0.0, (a, b) => a + b) <= w) return share(natural);
    final least = [
      // A hair over: at its exact width a word may still break.
      for (final k in kids) k.getMinIntrinsicWidth(double.infinity) + 0.5,
    ];
    double high(int i, double width) => kids[i].getMaxIntrinsicHeight(width);
    // The narrowest [i] may be and stay within [h]; none if not even on
    // one line.
    double narrowest(int i, double h) {
      if (high(i, natural[i]) > h + 0.01) return double.infinity;
      var lo = least[i], hi = natural[i];
      if (high(i, lo) <= h + 0.01) return lo;
      for (var k = 0; k < 14; k++) {
        final mid = (lo + hi) / 2;
        if (high(i, mid) <= h + 0.01) {
          hi = mid;
        } else {
          lo = mid;
        }
      }
      return hi;
    }

    final byFlex = share(List.filled(n, 0));
    var lo = [for (var i = 0; i < n; i++) high(i, natural[i])]
        .fold(0.0, math.max);
    var hi = [for (var i = 0; i < n; i++) high(i, byFlex[i])]
        .fold(0.0, math.max);
    List<double>? best;
    double sum(List<double> ws) => ws.fold(0.0, (a, b) => a + b);
    final atHi = [for (var i = 0; i < n; i++) narrowest(i, hi)];
    if (sum(atHi) > w) return byFlex;
    best = atHi;
    for (var k = 0; k < 14 && hi - lo > 0.5; k++) {
      final mid = (lo + hi) / 2;
      final ws = [for (var i = 0; i < n; i++) narrowest(i, mid)];
      if (sum(ws) <= w) {
        best = ws;
        hi = mid;
      } else {
        lo = mid;
      }
    }
    return share(best!);
  }

  @override
  void performLayout() {
    final kids = getChildrenAsList();
    final w = constraints.maxWidth;
    final widths = _widths(kids, w);
    var h = 0.0;
    for (final (i, k) in kids.indexed) {
      k.layout(BoxConstraints.tightFor(width: widths[i]), parentUsesSize: true);
      h = math.max(h, k.size.height);
    }
    h = math.max(h, constraints.minHeight);
    // Right to left, each down to the line's foot.
    var x = w;
    for (final (i, k) in kids.indexed) {
      k.layout(
        BoxConstraints.tightFor(width: widths[i], height: h),
        parentUsesSize: true,
      );
      x -= widths[i];
      (k.parentData! as MultiChildLayoutParentData).offset = Offset(x, 0);
    }
    size = constraints.constrain(Size(w, h));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// A part's head drawn beside its rows in a [_SheetFlow], one cell down
/// them, [share] of the width, on [color] (the user, 2026-12-27).
class _SideHead extends StatelessWidget {
  const _SideHead({
    required this.share,
    required this.color,
    required this.child,
  });

  final double share;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Printed: the picture [sheet] is cut into A4 sheets, its width across.
class _PrintSheets extends InheritedWidget {
  const _PrintSheets({required this.sheet, required super.child});

  final GlobalKey sheet;

  static GlobalKey? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PrintSheets>()?.sheet;

  @override
  bool updateShouldNotify(_PrintSheets old) => old.sheet != sheet;
}

/// Parts one under another, each a head and its rows, kept off the lines
/// the printed picture is cut at: a row that would be cut moved whole to
/// the next sheet, its part's head told again over it, each part framed on
/// each sheet (the user, 2026-12-19: «تجنب ان يقسم من منتصف الكلمة»).
/// Given a height, the last row drawn down to it.
/// Temporary: the sheet flow's layout told on the console.
bool debugSheetFlow = false;

class _SheetFlow extends MultiChildRenderObjectWidget {
  _SheetFlow({
    required this.sheet,
    required List<(Widget?, List<Widget>, Set<int>)> parts,
    required this.gap,
    this.frame = true,
    List<bool>? framed,
    this.columns = 1,
    this.columnGap = 4,
    this.starts,
    this.widths,
  }) : roles = [
         for (final (p, (head, rows, sticky)) in parts.indexed) ...[
           if (head != null) ...[(p, 0), (p, 1)],
           for (var r = 0; r < rows.length; r++)
             (p, sticky.contains(r) ? 3 : 2),
         ],
       ],
       framed = framed ?? [for (final _ in parts) frame],
       sides = [
         for (final (head, _, _) in parts)
           head is _SideHead ? (head.share, head.color) : null,
       ],
       super(
         children: [
           for (final (head, rows, _) in parts) ...[
             if (head != null) ...[head, head],
             ...rows,
           ],
         ],
       );

  final GlobalKey? sheet;

  /// Each child's part, and whether it is the head (0), the head told
  /// again atop the next column or sheet (1), a row (2), or a row kept with
  /// the next (3: a kind's name over its rows).
  final List<(int, int)> roles;
  final double gap;
  final bool frame;

  /// Each part framed or not.
  final List<bool> framed;

  /// Each part's head in a column of its own beside its rows, one cell down
  /// them on each sheet (its share of the width and its colour), or over
  /// them (null) (the user, 2026-12-27).
  final List<(double, Color)?> sides;

  /// Side by side, right to left: the right one filled down to the
  /// sheet's foot, then the left, then the next sheet's; on the last
  /// sheet the columns of even height (the user, 2026-12-19: «يرجي
  /// استغلال المساحات»).
  final int columns;
  final double columnGap;

  /// Where each column begins on the first sheet: the one beside the page
  /// under the farsh there, the other under the page (the user,
  /// 2026-12-19: «يوجد مساحة كافية في الاسفل يمكن استغلالها»).
  final List<double>? starts;

  /// Each column's width, the right one first, where they differ: the one
  /// beside the page as wide as the farsh over it (the user, 2027-01-02).
  final List<double>? widths;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSheetFlow(sheet, roles, gap, framed, columns, columnGap)
        ..starts = starts
        ..widths = widths
        ..sides = sides;

  @override
  void updateRenderObject(BuildContext context, _RenderSheetFlow r) => r
    ..sheet = sheet
    ..roles = roles
    ..gap = gap
    ..framed = framed
    ..columns = columns
    ..columnGap = columnGap
    ..starts = starts
    ..widths = widths
    ..sides = sides;
}

class _RenderSheetFlow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EqualColumnsData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EqualColumnsData> {
  _RenderSheetFlow(
    this._sheet,
    this._roles,
    this._gap,
    this._framed,
    this._columns,
    this._columnGap,
  );

  GlobalKey? _sheet;
  set sheet(GlobalKey? v) {
    if (v == _sheet) return;
    _sheet = v;
    markNeedsLayout();
  }

  List<(int, int)> _roles;
  set roles(List<(int, int)> v) {
    if (listEquals(v, _roles)) return;
    _roles = v;
    markNeedsLayout();
  }

  double _gap;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  List<bool> _framed;
  set framed(List<bool> v) {
    if (listEquals(v, _framed)) return;
    _framed = v;
    markNeedsPaint();
  }

  int _columns;
  set columns(int v) {
    if (v == _columns) return;
    _columns = v;
    markNeedsLayout();
  }

  double _columnGap;
  set columnGap(double v) {
    if (v == _columnGap) return;
    _columnGap = v;
    markNeedsLayout();
  }

  List<double>? _starts;
  set starts(List<double>? v) {
    if (listEquals(v, _starts)) return;
    _starts = v;
    markNeedsLayout();
  }

  List<double>? _widths;
  set widths(List<double>? v) {
    if (listEquals(v, _widths)) return;
    _widths = v;
    markNeedsLayout();
  }

  /// Each column's left edge, the right one first, as last laid out.
  var _xs = <double>[];

  List<(double, Color)?> _sides = const [];
  set sides(List<(double, Color)?> v) {
    if (listEquals(v, _sides)) return;
    _sides = v;
    markNeedsLayout();
  }

  /// A part's head beside its rows: each cell of it, the head drawn in it.
  final _sideCells = <(Rect, Color, RenderBox)>[];

  /// A part's head over its rows, where it was a side one: its colour.
  final _headFills = <(Rect, Color)>[];

  /// Where each part begins in its column: (column, top).
  final _partTops = <(int, double)>[];

  /// Where this was drawn in the picture last, and its sheets' height.
  double? _top, _high;

  /// The heads told again, where; each part's frame in each column.
  final _again = <RenderBox, List<Offset>>{};
  final _frames = <Rect>[];
  final _shown = <RenderBox>{};

  /// The column [child] is drawn in, 0 the right one.
  int columnOf(RenderBox child) =>
      (child.parentData! as _EqualColumnsData).column;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EqualColumnsData) {
      child.parentData = _EqualColumnsData();
    }
  }

  @override
  void performLayout() {
    final w = constraints.maxWidth;
    final cols = math.max(1, _columns);
    final even = (w - _columnGap * (cols - 1)) / cols;
    final widths = _widths;
    double cwOf(int c) =>
        widths != null && c < widths.length ? widths[c] : even;
    // The narrowest column's, the heads' least share measured by it.
    final cw = widths == null ? even : widths.fold(even, math.min);
    final kids = getChildrenAsList();
    // A part with a row told one part under another: its head over its
    // rows, across, not beside them (the user, 2026-12-27).
    final across = <int>{};
    // The head's cell no narrower than its longest word, never a word cut
    // over two lines (the user, 2026-12-27).
    final wider = <int, double>{};
    for (final (k, c) in kids.indexed) {
      final (p, role) = _roles[k];
      if (role != 0 || p >= _sides.length || _sides[p] == null) continue;
      final least = (c.getMinIntrinsicWidth(double.infinity) + 0.5) / cw;
      wider[p] = math.min(0.4, math.max(_sides[p]!.$1, least));
    }
    (double, Color)? sideOf(int p) {
      if (p >= _sides.length || across.contains(p)) return null;
      final side = _sides[p];
      return side == null ? null : (wider[p] ?? side.$1, side.$2);
    }

    // Each child laid out as wide as the column it is in.
    final laidIn = <RenderBox, int>{};
    void layoutIn(int k, int col) {
      final c = kids[k];
      final (p, role) = _roles[k];
      final side = sideOf(p);
      final width = cwOf(col);
      c.layout(
        side == null
            ? BoxConstraints.tightFor(width: width)
            : role < 2
            // The head in its column, as tall as its words.
            ? BoxConstraints(maxWidth: width * side.$1)
            : BoxConstraints.tightFor(width: width * (1 - side.$1)),
        parentUsesSize: true,
      );
      laidIn[c] = col;
    }

    void layoutAll() {
      for (var k = 0; k < kids.length; k++) {
        layoutIn(k, 0);
      }
    }

    void fit(RenderBox? b, int col) {
      if (b == null || widths == null || laidIn[b] == col) return;
      if (cwOf(col) == cwOf(laidIn[b] ?? 0)) {
        laidIn[b] = col;
        return;
      }
      layoutIn(kids.indexOf(b), col);
    }

    layoutAll();
    for (final (k, c) in kids.indexed) {
      final p = _roles[k].$1;
      // The row under its coloured line: the fitted row inside.
      RenderObject? r = c;
      while (r is RenderObjectWithChildMixin<RenderBox> &&
          r is! _RenderFitRow) {
        r = r.child;
      }
      if (sideOf(p) != null && r is _RenderFitRow && r.stacked) across.add(p);
    }
    if (across.isNotEmpty) layoutAll();
    const margin = 3.0;
    final top = _top, high = _high;
    final paged = top != null && high != null && high >= 50;
    // The first cut below this one's top, in its terms.
    final cut1 = paged ? ((top / high).floor() + 1) * high - top : 0.0;
    final starts = _starts;
    double startOf(int c) =>
        starts == null || c >= starts.length ? 0 : starts[c];
    double regionTop(int s, [int? c]) => s == 0
        ? (c == null
              ? (starts == null
                    ? 0
                    : starts.take(cols).fold(double.infinity, math.min))
              : startOf(c))
        : !paged
        ? 0
        : cut1 + (s - 1) * high + margin;
    double regionBottom(int s) =>
        !paged ? double.infinity : cut1 + s * high - margin;
    double xOf(int c) {
      var x = w;
      for (var k = 0; k <= c; k++) {
        x -= cwOf(k) + (k > 0 ? _columnGap : 0);
      }
      return x;
    }

    _xs = [for (var c = 0; c < cols; c++) xOf(c)];
    // A column begun low on the first sheet, under the page or its notes,
    // too short for [h] where a whole sheet's column is not: there it is
    // moved on, not cut at the sheet's foot (the user, 2026-12-21: page 1's
    // «الصراط» cut).
    bool shortRegion(int s, int c, double h) =>
        paged &&
        s == 0 &&
        regionBottom(0) - regionTop(0, c) < high - 2 * margin - 0.5 &&
        h <= high - 2 * margin;

    // Laid out with the last sheet [last]'s columns cut at [cap]; false if
    // that leaves some for a sheet after it.
    var end = 0.0;
    var lastSheet = 0;
    bool place({int? last, double? cap, bool commit = false}) {
      if (commit) {
        _again.clear();
        _frames.clear();
        _shown.clear();
        _sideCells.clear();
        _headFills.clear();
        _partTops.clear();
      }
      var (s, c, y) = (0, 0, startOf(0));
      end = 0;
      var fits = true;
      double bottom() => s == last && cap != null
          ? math.min(cap, regionBottom(s))
          : regionBottom(s);
      // To the next column, or the next sheet's first.
      void next() {
        c++;
        if (c == cols) {
          c = 0;
          s++;
          if (last != null && s > last) fits = false;
        }
        y = regionTop(s, c);
      }

      void put(RenderBox b, double at) {
        fit(b, c);
        if (!commit) return;
        final role = _roles[kids.indexOf(b)];
        if (role.$2 < 2 && across.contains(role.$1)) {
          _headFills.add((
            Rect.fromLTWH(xOf(c), at, cwOf(c), b.size.height),
            _sides[role.$1]!.$2,
          ));
        }
        final d = b.parentData! as _EqualColumnsData;
        d.offset = Offset(xOf(c), at);
        d.column = c;
        _shown.add(b);
      }

      var i = 0;
      while (i < kids.length) {
        final p = _roles[i].$1;
        if (y > regionTop(s, c) + 0.5) y += _gap;
        final side = sideOf(p);
        final sideHead = side == null || _roles[i].$2 != 0 ? null : kids[i];
        final head = side != null || _roles[i].$2 != 0 ? null : kids[i];
        final again = head == null ? null : kids[i + 1];
        fit(head, c);
        fit(sideHead, c);
        fit(again, c);
        if (_roles[i].$2 == 0) i += 2;
        var from = y;
        var rows = 0;
        void close() {
          // The head's cell no shorter than its words: the rows' last
          // drawn down to it.
          if (sideHead != null && rows > 0 && y - from < sideHead.size.height) {
            y = from + sideHead.size.height;
          }
          if (commit && _framed[p]) {
            _frames.add(Rect.fromLTWH(xOf(c), from, cwOf(c), y - from));
          }
          if (commit) _partTops.add((c, from));
          if (commit && sideHead != null && rows > 0) {
            final sw = cwOf(c) * side!.$1;
            _sideCells.add((
              Rect.fromLTWH(xOf(c) + cwOf(c) - sw, from, sw, y - from),
              side.$2,
              sideHead,
            ));
          }
        }

        if (head != null && i >= kids.length ||
            head != null && _roles[i].$1 != p) {
          // A head without rows.
          if (y + head.size.height > bottom() &&
              (y > regionTop(s, c) + 0.5 ||
                  shortRegion(s, c, head.size.height))) {
            next();
            fit(head, c);
          }
          from = y;
          put(head, y);
          y += head.size.height;
        }
        while (i < kids.length && _roles[i].$1 == p) {
          final row = kids[i];
          fit(row, c);
          // Kept with the rows after it while each is kept with the next (a
          // sub-asl's band, its row, that row's bayts): the band never left
          // alone at a column's foot (the user, 2026-12-27).
          var withNext = 0.0;
          for (
            var j = i;
            _roles[j].$2 == 3 && j + 1 < kids.length && _roles[j + 1].$1 == p;
            j++
          ) {
            fit(kids[j + 1], c);
            withNext += kids[j + 1].size.height;
          }
          i++;
          final lead = rows == 0 && head != null ? head.size.height : 0.0;
          var h = math.max(
            lead + row.size.height + withNext,
            rows == 0 && sideHead != null ? sideHead.size.height : 0.0,
          );
          // Moved to another column: laid out as wide as it, its height anew.
          void refit() {
            if (widths == null) return;
            fit(row, c);
            // The head already put in the column before keeps its width.
            if (rows == 0) fit(head, c);
            if (rows == 0) fit(sideHead, c);
            fit(again, c);
            var more = 0.0;
            for (
              var j = i - 1;
              _roles[j].$2 == 3 &&
                  j + 1 < kids.length &&
                  _roles[j + 1].$1 == p;
              j++
            ) {
              fit(kids[j + 1], c);
              more += kids[j + 1].size.height;
            }
            h = math.max(
              (rows == 0 && head != null ? head.size.height : 0.0) +
                  row.size.height +
                  more,
              rows == 0 && sideHead != null ? sideHead.size.height : 0.0,
            );
          }

          if (y + h > bottom() + 0.01 &&
              (y > regionTop(s, c) + 0.5 || shortRegion(s, c, h))) {
            if (rows > 0) close();
            next();
            refit();
            from = y;
            if (rows > 0 && again != null) {
              if (commit) {
                (_again[again] ??= []).add(Offset(xOf(c), y));
                if (across.contains(p)) {
                  _headFills.add((
                    Rect.fromLTWH(xOf(c), y, cwOf(c), again.size.height),
                    _sides[p]!.$2,
                  ));
                }
              }
              y += again.size.height;
            }
          }
          // Still too tall for the short room it was moved to (the column
          // under the page): on again, to a whole sheet's column.
          while (rows == 0 &&
              y + h > bottom() + 0.01 &&
              shortRegion(s, c, h) &&
              s == 0) {
            next();
            refit();
            from = y;
          }
          if (rows == 0 && head != null) {
            from = y;
            put(head, y);
            y += head.size.height;
          }
          put(row, y);
          y += row.size.height;
          rows++;
          // The lowest of any column on the last sheet, not only where the
          // part ended: a part begun in one column and ended higher in the
          // next left the first one's foot uncounted, and the columns were
          // evened short of it.
          if (s > lastSheet) {
            lastSheet = s;
            end = y;
          } else if (s == lastSheet && y > end) {
            end = y;
          }
        }
        close();
        if (s > lastSheet || s == lastSheet && y > end) {
          lastSheet = s;
          end = y;
        }
        end = math.max(end, s == lastSheet ? y : end);
      }
      return fits;
    }

    // First as far as it goes; then the last sheet's columns as short as
    // they can be, each of even height.
    lastSheet = 0;
    place();
    final last = lastSheet;
    double? cap;
    if (cols > 1) {
      var lo = regionTop(last);
      var hi = math.min(end, regionBottom(last));
      if (hi.isInfinite) hi = end;
      for (var k = 0; k < 24 && hi - lo > 0.5; k++) {
        final mid = (lo + hi) / 2;
        lastSheet = 0;
        if (place(last: last, cap: mid)) {
          hi = mid;
        } else {
          lo = mid;
        }
      }
      cap = hi;
    }
    lastSheet = 0;
    final okFinal = place(last: cols > 1 ? last : null, cap: cap, commit: true);
    if (debugSheetFlow && cols > 1) {
      debugPrint(
        'flow top=$top high=$high cut1=$cut1 starts=$_starts last=$last cap=$cap fits=$okFinal end=$end lastSheet=$lastSheet',
      );
    }
    // On each sheet the shorter columns drawn down to the tallest: their
    // last row longer, empty below (the user, 2026-12-19; on every sheet,
    // the one with the page too, 2026-12-21: «مع مراعاة تساوي الصفين في
    // الأصول في الصفحة التي فيها صورة المصحف»).
    int sheetOf(double dy) =>
        !paged || dy < cut1 ? 0 : ((dy - cut1) / high).floor() + 1;
    for (var sh = 0; cols > 1 && sh <= last; sh++) {
      final ends = <int, RenderBox>{};
      for (final c in _shown) {
        final d = c.parentData! as _EqualColumnsData;
        if (sheetOf(d.offset.dy + 0.5) != sh) continue;
        final had = ends[d.column];
        if (had == null ||
            d.offset.dy + c.size.height >
                (had.parentData! as _EqualColumnsData).offset.dy +
                    had.size.height) {
          ends[d.column] = c;
        }
      }
      double bottomOf(RenderBox c) =>
          (c.parentData! as _EqualColumnsData).offset.dy + c.size.height;
      final to = ends.values.map(bottomOf).fold(0.0, math.max);
      for (final c in ends.values) {
        final b = bottomOf(c);
        if (to - b < 0.5) continue;
        final d = c.parentData! as _EqualColumnsData;
        c.layout(
          // At least so high, not fixed: a fixed size makes the row its own
          // layout's bound, grown later past its foot unseen by the flow.
          BoxConstraints(
            minWidth: c.size.width,
            maxWidth: c.size.width,
            minHeight: c.size.height + to - b,
          ),
          parentUsesSize: true,
        );
        for (var k = 0; k < _sideCells.length; k++) {
          final (r, color, h) = _sideCells[k];
          if ((r.right - d.offset.dx - cwOf(d.column)).abs() < 0.5 &&
              (r.bottom - b).abs() < 0.5) {
            _sideCells[k] = (
              Rect.fromLTRB(r.left, r.top, r.right, to),
              color,
              h,
            );
          }
        }
        for (var k = 0; k < _frames.length; k++) {
          final f = _frames[k];
          if ((f.left - d.offset.dx).abs() < 0.5 &&
              (f.bottom - b).abs() < 0.5) {
            _frames[k] = Rect.fromLTRB(f.left, f.top, f.right, to);
          }
        }
      }
    }
    // The last sheet's room under its columns shared by their rows, each a
    // little taller, down to the sheet's foot (the user, 2026-12-27: «وزع
    // الفراغ علي صفوف الورقة الاخيرة»); two parts side by side brought near
    // each other by it set on one line (the user, 2026-12-27: «يرجي جعلهما
    // في نفس المستوي تماما»).
    // Every sheet so, not the last alone: each column down to the sheet's
    // foot, the columns even (the user, 2027-01-02: «مع مراعاة المساواة بين
    // الصفوف السفلية وترك فقط 1 سم من الاسفل»).
    for (var sheet = 0; paged && sheet <= last; sheet++) {
      final foot = regionBottom(sheet);
      final roleOf = {for (final (k, c) in kids.indexed) c: _roles[k].$2};
      double topOf(RenderBox c) =>
          (c.parentData! as _EqualColumnsData).offset.dy;
      List<RenderBox> hereOf(int col) => [
        for (final c in _shown)
          if ((c.parentData! as _EqualColumnsData).column == col &&
              sheetOf(topOf(c) + 0.5) == sheet)
            c,
      ];
      final heres = [for (var col = 0; col < cols; col++) hereOf(col)];
      final rowsOf = [
        for (final here in heres)
          [
            for (final c in here)
              if ((roleOf[c] ?? 0) >= 2) c,
          ],
      ];
      final ends = [
        for (final here in heres)
          here.map((c) => topOf(c) + c.size.height).fold(0.0, math.max),
      ];
      // The tops set: from where it is to where it goes, in each column.
      final anchors = [
        for (var col = 0; col < cols; col++) <(double, double)>[],
      ];
      // Parts side by side are not set on one line: each column printed
      // straight on (the user, 2026-12-27: «اطبع مباشرة بغض النظر عن
      // الاصل في العمود الموازي»).
      for (var col = 0; col < cols; col++) {
        final here = heres[col], rows = rowsOf[col];
        if (rows.isEmpty || foot.isInfinite) continue;
        final room = foot - ends[col];
        if (room < 1 && anchors[col].isEmpty) continue;
        // Each row's own extra height: even between the set tops.
        final extra = <RenderBox, double>{};
        final marks = [
          ...(anchors[col]..sort((p, q) => p.$1.compareTo(q.$1))),
          (ends[col] + 0.5, math.max(foot, ends[col]) + 0.5),
        ];
        var (from, at) = (double.negativeInfinity, double.negativeInfinity);
        var ok = true;
        for (final (y, to) in marks) {
          final inside = [
            for (final r in rows)
              if (topOf(r) >= from - 0.5 && topOf(r) < y - 0.5) r,
          ];
          final grow = from.isInfinite ? to - y : (to - at) - (y - from);
          if (grow < -0.01 || (inside.isEmpty && grow > 0.5)) {
            ok = false;
            break;
          }
          for (final r in inside) {
            extra[r] = inside.isEmpty ? 0 : math.max(0, grow) / inside.length;
          }
          (from, at) = (y, to);
        }
        if (!ok) {
          // As before: the room shared evenly.
          extra.clear();
          if (room < 1) continue;
          for (final r in rows) {
            extra[r] = room / rows.length;
          }
        }
        final rowTops = [for (final r in rows) (topOf(r), extra[r] ?? 0.0)];
        double shift(double y) =>
            rowTops.where((t) => t.$1 < y - 0.5).fold(0.0, (s, t) => s + t.$2);
        final x0 = xOf(col);
        bool inColumn(double dx) =>
            dx >= x0 - 0.5 && dx <= x0 + cwOf(col) + 0.5;
        bool onLast(Rect r) => sheetOf(r.top + 0.5) == sheet;
        for (final c in here) {
          final d = c.parentData! as _EqualColumnsData;
          final top = d.offset.dy;
          d.offset = Offset(d.offset.dx, top + shift(top));
          final e = extra[c] ?? 0;
          if ((roleOf[c] ?? 0) >= 2 && e > 0) {
            c.layout(
              BoxConstraints(
                minWidth: c.size.width,
                maxWidth: c.size.width,
                minHeight: c.size.height + e,
              ),
              parentUsesSize: true,
            );
          }
        }
        for (final MapEntry(key: _, value: at) in _again.entries) {
          for (var k = 0; k < at.length; k++) {
            if (inColumn(at[k].dx) && sheetOf(at[k].dy + 0.5) == sheet) {
              at[k] = Offset(at[k].dx, at[k].dy + shift(at[k].dy));
            }
          }
        }
        Rect moved(Rect r) => Rect.fromLTRB(
          r.left,
          r.top + shift(r.top),
          r.right,
          r.bottom + shift(r.bottom),
        );
        for (var k = 0; k < _frames.length; k++) {
          final f = _frames[k];
          if (inColumn(f.center.dx) && onLast(f)) _frames[k] = moved(f);
        }
        for (var k = 0; k < _sideCells.length; k++) {
          final (r, color, h) = _sideCells[k];
          if (inColumn(r.center.dx) && onLast(r)) {
            _sideCells[k] = (moved(r), color, h);
          }
        }
        for (var k = 0; k < _headFills.length; k++) {
          final (r, color) = _headFills[k];
          if (inColumn(r.center.dx) && onLast(r)) {
            _headFills[k] = (moved(r), color);
          }
        }
      }
    }
    var tall = 0.0;
    for (final c in _shown) {
      final d = c.parentData! as _EqualColumnsData;
      tall = math.max(tall, d.offset.dy + c.size.height);
    }
    for (final MapEntry(key: c, value: at) in _again.entries) {
      for (final o in at) {
        tall = math.max(tall, o.dy + c.size.height);
      }
    }
    size = constraints.constrain(Size(w, tall));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // Where it is in the picture now: laid out again if that moved.
    final sheet = _sheet?.currentContext?.findRenderObject();
    if (sheet is RenderBox && sheet.hasSize) {
      final top = localToGlobal(Offset.zero, ancestor: sheet).dy;
      final high = sheet.size.width * _a4;
      if (_top == null ||
          (top - _top!).abs() > 0.5 ||
          (high - (_high ?? 0)).abs() > 0.5) {
        _top = top;
        _high = high;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (attached) markNeedsLayout();
        });
      }
    }
    for (final (r, color) in _headFills) {
      context.canvas.drawRect(r.shift(offset), Paint()..color = color);
    }
    for (final c in _shown) {
      context.paintChild(
        c,
        offset + (c.parentData! as _EqualColumnsData).offset,
      );
    }
    for (final MapEntry(key: c, value: at) in _again.entries) {
      for (final o in at) {
        context.paintChild(c, offset + o);
      }
    }
    // A head beside its rows: its colour down the cell, a rule between it
    // and them, its name in the middle.
    for (final (r, color, head) in _sideCells) {
      final cell = r.shift(offset);
      context.canvas.drawRect(cell, Paint()..color = color);
      context.canvas.drawRect(
        Rect.fromLTWH(cell.left, cell.top, 1, cell.height),
        Paint()..color = MushafColors.gold,
      );
      context.paintChild(
        head,
        Offset(
          cell.right - head.size.width,
          cell.center.dy - head.size.height / 2,
        ),
      );
    }
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = MushafColors.gold;
    for (final f in _frames) {
      context.canvas.drawRect(f.shift(offset).deflate(0.5), pen);
    }
    // Between the columns, where a table is, a thick rule filling the gap.
    if (_columns > 1 && _columnGap > 0) {
      final rule = Paint()..color = MushafColors.gold;
      // In print three quarters as thick, in the gap's middle (the user,
      // 2027-01-02: «يرجي تقليله قليلا اي 3 ارباع السمك الحالي»).
      final thick = OrnamentFrame.printThin == null
          ? _columnGap
          : _columnGap * 0.75;
      for (final f in _frames) {
        for (var c = 1; c < _columns && c < _xs.length; c++) {
          final x = _xs[c - 1] - _columnGap + (_columnGap - thick) / 2;
          context.canvas.drawRect(
            Rect.fromLTRB(x, f.top, x + thick, f.bottom).shift(offset),
            rule,
          );
        }
      }
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final c in _shown.toList().reversed) {
      final at = (c.parentData! as _EqualColumnsData).offset;
      final hit = result.addWithPaintOffset(
        offset: at,
        position: position,
        hitTest: (r, p) => c.hitTest(r, position: p),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final at = (child.parentData! as _EqualColumnsData).offset;
    final again = _again[child];
    final o = _shown.contains(child) || again == null ? at : again.first;
    transform.translateByDouble(o.dx, o.dy, 0, 1);
  }
}

class _EqualColumns extends MultiChildRenderObjectWidget {
  const _EqualColumns({required this.gap, this.onHeights, super.children});

  final double gap;

  /// Told each column's own height, before the shorter is drawn down.
  final void Function(List<double>)? onHeights;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEqualColumns(gap)..onHeights = onHeights;

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderEqualColumns renderObject,
  ) => renderObject
    ..gap = gap
    ..onHeights = onHeights;
}

class _EqualColumnsData extends ContainerBoxParentData<RenderBox> {
  /// In a [_RenderSheetFlow], the column it is drawn in, 0 the right one.
  int column = 0;
}

class _RenderEqualColumns extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EqualColumnsData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EqualColumnsData> {
  _RenderEqualColumns(this._gap);

  double _gap;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  void Function(List<double>)? onHeights;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EqualColumnsData) {
      child.parentData = _EqualColumnsData();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    if (childCount == 0) {
      size = constraints.constrain(Size(width, 0));
      return;
    }
    final w = (width - _gap * (childCount - 1)) / childCount;
    var high = 0.0;
    final heights = <double>[];
    var child = firstChild;
    while (child != null) {
      child.layout(BoxConstraints.tightFor(width: w), parentUsesSize: true);
      heights.add(child.size.height);
      high = math.max(high, child.size.height);
      child = childAfter(child);
    }
    onHeights?.call(heights);
    child = firstChild;
    var x = width - w;
    while (child != null) {
      // Not quite tight: a child laid out tight would not tell this when
      // it grows (a font loaded late), and the heights would stay old.
      child.layout(
        BoxConstraints(
          minWidth: w,
          maxWidth: w,
          minHeight: high,
          maxHeight: high + 1e-3,
        ),
        parentUsesSize: true,
      );
      (child.parentData! as _EqualColumnsData).offset = Offset(x, 0);
      x -= w + _gap;
      child = childAfter(child);
    }
    size = constraints.constrain(Size(width, high));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Give farsh its printed-line position first; origins fill the remaining
/// gaps as whole groups. Neither a crowded group nor a late note pushes
/// an earlier farsh note away from its Quran line.
class _SequentialNotesLayout extends MultiChildLayoutDelegate {
  _SequentialNotesLayout(
    this.notes,
    this.tops,
    this.shown,
    this.onFit,
    this.right,
    this.rail,
    this.packed, [
    this.onBottom,
    this.farshOnly = false,
  ]);

  /// Packed: only the farsh beside the page, the usul all in the flow.
  final bool farshOnly;

  /// Packed: where the notes beside the page end.
  final ValueChanged<double>? onBottom;
  final List<_SequentialNote> notes;
  final List<double> tops;
  final Set<int> shown;
  final ValueChanged<Set<int>> onFit;
  final bool right;
  final double rail;
  final bool packed;

  @override
  void performLayout(Size size) {
    layoutChild(
      'page',
      BoxConstraints.tightFor(
        width: math.max(1.0, size.width - rail),
        height: size.height,
      ),
    );
    positionChild('page', Offset(right ? 0 : rail, 0));
    // Over the notes, beside the page's head: never on its ayahs.
    if (hasChild('mark')) {
      layoutChild(
        'mark',
        BoxConstraints.tightFor(width: math.max(1.0, rail - 4), height: 24),
      );
      positionChild('mark', Offset(right ? size.width - rail + 2 : 2, 1));
    }
    // Printed, the notes beside the page close against it and the sheet's
    // edge (the user, 2026-12-21: «ازالة الهامش في المنتصف بين صفحة
    // المصحف والهامش»).
    final packedInset = packed ? 2.0 : 0.0;
    // And over the page's own blank edge, against its frame.
    final overPage = packed ? 4.0 : 0.0;
    final heights = {
      for (final i in shown)
        i: layoutChild(
          i,
          BoxConstraints(
            maxWidth: math.max(1.0, rail - 4 + 2 * packedInset + overPage),
          ),
        ).height,
    };
    final placed = <int, double>{};
    if (packed) {
      // In order, each just under the one before; one too tall left for
      // below the page, a shorter one after it still put in.
      // From the frame's top to its bottom, level with it, under the
      // page's head (4 + 22; the user, 2026-12-18).
      // All the farsh in their order, then the usul, from the top; the
      // first that does not fit and all after it below the page (the user,
      // 2026-12-19: «اولا كتابة كل الفرش بالترتيب ثم نبدأ بالأصول»).
      var y = 26.0;
      final order = [
        ...(shown.where((i) => notes[i].farsh).toList()..sort()),
        if (!farshOnly)
          ...(shown.where((i) => !notes[i].farsh).toList()..sort()),
      ];
      for (final i in order) {
        if (y + heights[i]! > size.height - 4) break;
        placed[i] = y;
        y += heights[i]! + 1;
      }
      for (final i in shown) {
        positionChild(
          i,
          Offset(
            right
                ? size.width - rail + 2 - packedInset - overPage
                : 2 - packedInset,
            placed[i] ?? size.height + heights[i]!,
          ),
        );
      }
      onFit(placed.keys.toSet());
      onBottom?.call(y);
      return;
    }
    // Each note's middle on the middle of its word's line.
    final wanted = {
      for (final i in shown) i: math.max(0.0, tops[i] - heights[i]! / 2),
    };
    // In the order of the words: a note of the same line as the one before
    // it (يُجَٰزَىٰٓ … ٱلۡكَفُورُ) goes just under it, not below the page.
    final lexical = shown.where((i) => notes[i].farsh).toList()..sort();
    final order = <int>[];
    var bottom = 0.0;
    for (final i in lexical) {
      var y = math.max(wanted[i]!, bottom);
      // Too far below its line (نتقبل … أحسن … ونتجاوز on one line): the
      // notes stacked just above it rise into the free room above them,
      // each still within a line of its own.
      final need = y - wanted[i]! - 63;
      if (need > 0) {
        // How far each note above must move: what the gap under it
        // cannot absorb.
        final moves = <int, double>{};
        var rise = need;
        var edge = y;
        var fits = true;
        for (final j in order.reversed) {
          rise -= edge - (placed[j]! + heights[j]! + 3);
          if (rise <= 0) break;
          if (rise > placed[j]! - math.max(0.0, wanted[j]! - 63)) {
            fits = false;
            break;
          }
          moves[j] = rise;
          edge = placed[j]!;
        }
        if (fits) {
          moves.forEach((j, d) => placed[j] = placed[j]! - d);
          y -= need;
        }
      }
      // Still beside its line; farther away, below the page.
      if (y + heights[i]! > size.height || y - wanted[i]! >= 64) continue;
      placed[i] = y;
      order.add(i);
      bottom = y + heights[i]! + 3;
    }
    for (final i in shown.where((i) => !notes[i].farsh)) {
      var y = 2.0;
      for (final j
          in placed.keys.toList()
            ..sort((a, b) => placed[a]!.compareTo(placed[b]!))) {
        if (y + heights[i]! + 3 <= placed[j]!) break;
        y = math.max(y, placed[j]! + heights[j]! + 3);
      }
      if (y + heights[i]! <= size.height) placed[i] = y;
    }
    for (final i in shown) {
      positionChild(
        i,
        Offset(
          right ? size.width - rail + 2 : 2,
          placed[i] ?? size.height + heights[i]!,
        ),
      );
    }
    onFit(placed.keys.toSet());
  }

  @override
  bool shouldRelayout(_SequentialNotesLayout old) => true;
}

/// Portrait notes follow their printed lines and report how many fit.
class _MarginPage extends StatelessWidget {
  const _MarginPage({
    required this.page,
    required this.rightWidth,
    required this.leftWidth,
    required this.entries,
    required this.tops,
    required this.onTap,
    required this.onFit,
  });

  final List<HameshEntry> entries;
  final Widget page;
  final double rightWidth, leftWidth;
  final List<double> tops;
  final NoteTap onTap;
  final ValueChanged<int> onFit;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: CustomMultiChildLayout(
        delegate: _NotesLayout(tops, onFit, rightWidth, leftWidth),
        children: [
          LayoutId(id: 'page', child: page),
          for (final (i, e) in entries.indexed)
            LayoutId(
              id: i,
              child: KeyedSubtree(
                key: ValueKey('side-note-$i'),
                child: _EntryView(entry: e, onTap: onTap, compact: true),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotesLayout extends MultiChildLayoutDelegate {
  _NotesLayout(this.tops, this.onFit, this.rightWidth, this.leftWidth);

  final List<double> tops;
  final ValueChanged<int> onFit;
  final double rightWidth, leftWidth;

  @override
  void performLayout(Size size) {
    layoutChild(
      'page',
      BoxConstraints.tightFor(
        width: size.width - rightWidth - leftWidth,
        height: size.height,
      ),
    );
    positionChild('page', Offset(leftWidth, 0));
    final heights = [
      for (var i = 0; i < tops.length; i++)
        layoutChild(
          i,
          BoxConstraints(maxWidth: math.max(rightWidth, leftWidth) - 4),
        ).height,
    ];
    final columns = [<int>[], <int>[]]; // right, then left
    final used = [0.0, 0.0];
    var fit = tops.length;
    for (var i = 0; i < tops.length; i++) {
      final rightFits = rightWidth > 0 && used[0] + heights[i] <= size.height;
      final leftFits = leftWidth > 0 && used[1] + heights[i] <= size.height;
      if (!rightFits && !leftFits) {
        fit = i;
        break;
      }
      final c = rightFits && (!leftFits || used[0] <= used[1]) ? 0 : 1;
      columns[c].add(i);
      used[c] += heights[i] + 3;
    }
    for (var c = 0; c < columns.length; c++) {
      final positions = <int, double>{};
      var bottom = 0.0;
      for (final i in columns[c]) {
        // Its middle on the middle of its word's line.
        positions[i] = math.max(tops[i] - heights[i] / 2, bottom);
        bottom = positions[i]! + heights[i] + 3;
      }
      // Float late notes upwards when there is free space in the margin.
      var limit = size.height;
      for (final i in columns[c].reversed) {
        final y = math.min(positions[i]!, limit - heights[i]);
        positionChild(i, Offset(c == 0 ? size.width - rightWidth + 2 : 2, y));
        limit = y - 3;
      }
    }
    for (var i = fit; i < tops.length; i++) {
      positionChild(i, Offset(0, size.height + heights[i]));
    }
    onFit(fit);
  }

  @override
  bool shouldRelayout(_NotesLayout old) => true;
}

/// Notes in a box (the continuation below the page), in columns.
/// A word that differs from Hafs, glowing still while the lamp of
/// «تنبيه الاختلافات» is lit.
class _Alerting extends StatelessWidget {
  const _Alerting({required this.child, this.top = 0, this.part});

  final Widget child;

  /// How far above the word the glow reaches: over the sin of the sakt.
  final double top;

  /// One word of two drawn as one: its side and share of the width.
  final ({bool right, double share})? part;

  static BoxDecoration get _glow => BoxDecoration(
    borderRadius: BorderRadius.circular(6),
    boxShadow: [
      BoxShadow(
        color: MushafColors.gold.withAlpha(150),
        blurRadius: 8,
        spreadRadius: 1,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => part != null
      ? Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: -top,
              bottom: 0,
              child: Align(
                alignment: part!.right
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: part!.share,
                  heightFactor: 1,
                  child: DecoratedBox(decoration: _glow),
                ),
              ),
            ),
            child,
          ],
        )
      : top == 0
      ? DecoratedBox(decoration: _glow, child: child)
      : Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: -top,
              bottom: 0,
              child: DecoratedBox(decoration: _glow),
            ),
            child,
          ],
        );
}

/// The usul of the page below it: each kind in its colour, then every word
/// read with it and who reads it so. Tapping a word opens its readings.
class _UsulBox extends StatelessWidget {
  const _UsulBox({
    required this.groups,
    required this.onTap,
    this.onGuide,
    this.scale = 1,
    this.compact = false,
    this.evidence,
    this.evidenceStar,
    this.lampPanel,
    this.grid = false,
    this.fill = false,
  });

  final List<_UsulGroup> groups;

  /// Given a height, the last row drawn down to it: two tables side by side
  /// ending alike (the user, 2026-12-18).
  final bool fill;

  /// A table across, its word, readers and face side by side, however
  /// narrow (printed small, the user, 2026-12-18).
  final bool grid;

  /// On the page: an asl's panel for the lamp, over its name or its words,
  /// its evidence for all the readers chosen (the user, 2026-12-09).
  final Widget? Function(String chapter, List<_UsulGroup> of)? lampPanel;

  Widget _lampTagged(String chapter, List<_UsulGroup> of, Widget child) {
    final panel = lampPanel;
    if (panel == null) return child;
    final first = [for (final g in of) ...g.items.values].firstOrNull;
    if (first == null) return child;
    return MetaData(
      metaData: PanelTag(
        'usul:$chapter:${first.ayah.surah}:${first.ayah.number}:${first.word}',
        () => panel(chapter, of),
      ),
      behavior: HitTestBehavior.translucent,
      child: child,
    );
  }

  final ValueChanged<_UsulItem> onTap;
  final ValueChanged<_UsulGroup>? onGuide;

  /// In the lamp: a row's evidence, a line of its own under it (the user,
  /// 2026-12-08).
  final Widget? Function(List<Variant> readings, double width)? evidence;

  /// Printed: the numbers of the bayts a row's readings point at, told
  /// before, in a star beside its readers; no «راجع دليل» line (the user,
  /// 2026-12-28).
  final Widget? Function(List<Variant> readings)? evidenceStar;
  final double scale;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('usul-notes'),
      padding: compact
          ? const EdgeInsets.all(3)
          : grid
          ? const EdgeInsets.all(1.5)
          : const EdgeInsets.fromLTRB(8, 4, 8, 6),
      decoration: BoxDecoration(
        color: MushafColors.goldLight.withAlpha(60),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: MushafColors.gold.withAlpha(160)),
      ),
      // One table for every asl, its columns alike (the user, 2026-12-01);
      // the rules told one under another where the band is narrow.
      child: LayoutBuilder(
        builder: (context, box) =>
            compact || !grid && evidence == null && box.maxWidth < _gridMinWidth
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _rules(),
              )
            : _grid(
                context,
                box.maxWidth,
                stretch: fill && box.hasBoundedHeight,
              ),
      ),
    );
  }

  /// Below this the band tells its rules one under another.
  static const _gridMinWidth = 320.0;

  /// The columns of the one table: the word, its readers, their face, and
  /// those told beside them with theirs.
  static const _gridFlex = _tellRest ? [25, 15, 28, 13, 19] : [25, 15, 40];
  // Printed: the readers wider, the ways narrower, no row tall for its
  // readers wrapped and its ways half empty (the user, 2026-12-19).
  static const _printFlex = [24, 24, 32];

  /// The column of the asl's name, before its rows (the user, 2026-12-08).
  static const _nameFlex = 17;

  /// The columns of «بقية القراء» and their face, put away for now (the
  /// user, 2026-12-01): true brings them back.
  static const _tellRest = false;

  /// An asl's own colour, calm, behind its rows; its head a little deeper.
  static Color _tint(Color c, {bool head = false, bool sub = false}) =>
      Color.alphaBlend(
        c.withAlpha(
          head
              ? 58
              : sub
              ? 42
              : 26,
        ),
        MushafColors.paper,
      );

  Widget _gridCell(
    int flex,
    Widget? child, {
    bool first = false,
    bool apart = false,
  }) => Expanded(
    flex: flex,
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: first
            ? null
            : BorderDirectional(
                start: BorderSide(
                  color: MushafColors.gold.withAlpha(apart ? 255 : 200),
                  width: apart ? 2 : 0.8,
                ),
              ),
      ),
      child: Padding(
        padding: _gridPadding,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );

  /// One line of the table printed: its cells' widths shared by what is in
  /// them, the line as low as it can be; a column with room gives it to
  /// one wrapped (the user, 2026-12-27).
  Widget _gridFitLine(Color color, List<int> flex, List<Widget> cells) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          border: Border(
            top: BorderSide(
              color: MushafColors.gold.withAlpha(200),
              width: 0.8,
            ),
          ),
        ),
        child: _FitCells(
          flex: flex,
          children: [
            for (final (i, c) in cells.indexed)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: i == 0
                      ? null
                      : BorderDirectional(
                          start: BorderSide(
                            color: MushafColors.gold.withAlpha(200),
                            width: 0.8,
                          ),
                        ),
                ),
                child: Padding(
                  padding: _gridPadding,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: 1,
                    heightFactor: 1,
                    child: c,
                  ),
                ),
              ),
          ],
        ),
      );

  /// One line of the table, as high as its longest cell: every word shown,
  /// wrapped within its cell (the user, 2026-12-01).
  Widget _gridLine(Color color, List<Widget> cells) => IntrinsicHeight(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        border: Border(
          top: BorderSide(color: MushafColors.gold.withAlpha(200), width: 0.8),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: cells,
      ),
    ),
  );

  /// Every asl in one table: its name and a word on it over its rows, its
  /// kinds under it in a smaller hand, each asl on its own calm colour.
  /// Printed in columns: the asls' parts, each its name and rows, for a
  /// [_SheetFlow] of the farsh and the usul together.
  List<(Widget?, List<Widget>, Set<int>)> sheetParts(
    BuildContext context,
    double width,
  ) {
    final into = <(Widget?, List<Widget>, Set<int>)>[];
    _grid(context, width, into: into);
    return into;
  }

  Widget _grid(
    BuildContext context,
    double width, {
    bool stretch = false,
    List<(Widget?, List<Widget>, Set<int>)>? into,
  }) {
    final chapters = <String, List<_UsulGroup>>{};
    for (final g in groups) {
      final chapter = _isUnifiedGroup(g) ? usulGuideLabel(g.label) : g.label;
      (chapters[chapter] ??= []).add(g);
    }
    final flex = into != null ? _printFlex : _gridFlex;
    final all = flex.reduce((a, b) => a + b);
    // Each asl its own table, an empty line between them; the columns of
    // all alike (the user, 2026-12-01).
    final tables = <Widget>[];
    // Printed narrow: the rows kept off the sheets' edges, the asl's name
    // again over those moved to the next sheet (the user, 2026-12-19).
    final sheet = into != null
        ? _PrintSheets.of(context) ?? GlobalKey()
        : grid && width < _gridMinWidth
        ? _PrintSheets.of(context)
        : null;
    final parts = <(Widget?, List<Widget>, Set<int>)>[];
    for (final MapEntry(key: chapter, value: of) in chapters.entries) {
      final lines = <Widget>[];
      final sticky = <int>{};
      final color = of.first.color;
      final tint = _tint(color);
      final labels = {for (final g in of) g.label}.toList();
      if (chapter == 'الوقف على الهمز') {
        int rank(String l) {
          final at = waqfHamzaKinds.indexWhere((k) => l.endsWith('($k)'));
          return at < 0 ? waqfHamzaKinds.length : at;
        }

        labels.sort((a, b) => rank(a).compareTo(rank(b)));
      }
      final alone = labels.length == 1 && labels.single == chapter;
      // The asl's name in a first column of its own, one cell down all its
      // rows; no head line of its name and definition over them (the user,
      // 2026-12-08).
      final nameCell = InkWell(
        key: ValueKey(alone ? 'usul-guide:$chapter' : 'usul-chapter:$chapter'),
        onTap: onGuide == null ? null : () => onGuide!(of.first),
        child: _gridName(chapter, color),
      );
      for (final label in labels) {
        final kinds = [
          for (final g in of)
            if (g.label == label) g,
        ];
        // A sub-asl set apart from the words: its own deeper band, a mark
        // before it (the user, 2026-12-01).
        if (label != chapter && label.length > chapter.length + 2) {
          // Printed: kept on the sheet of the row under it.
          sticky.add(lines.length);
          lines.add(
            _gridLine(_tint(color, sub: true), [
              _gridCell(
                all,
                InkWell(
                  key: ValueKey('usul-guide:$label'),
                  onTap: onGuide == null ? null : () => onGuide!(kinds.first),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_left, size: 12 * scale, color: color),
                      // Its line under the words, not through their
                      // letters as the font's underline (the user,
                      // 2026-12-28).
                      Flexible(
                        child: Container(
                          padding: EdgeInsets.only(bottom: 0.5 * scale),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: color.withAlpha(140),
                                width: 0.6 * scale,
                              ),
                            ),
                          ),
                          child: Text(
                            '${label.substring(chapter.length + 2, label.length - 1)}:',
                            style: TextStyle(
                              fontSize: 8.5 * scale,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                first: true,
              ),
            ]),
          );
        }
        final data = _tableData(kinds);
        for (final (n, row) in data.rows.indexed) {
          final (g, items, readers, faces) = row;
          final told = data.told(row);
          final beside = data.beside[n];
          final cited = [
            for (final i in items)
              for (final v in [...i.readings, ...i.joined])
                if (readers.contains(v.riwayaId)) _ofAsl(v, g.label),
          ];
          final star = evidenceStar?.call(cited);
          Widget face() => told
              ? _gridFace(g, _restFace(readers, faces), keyed: false)
              : _countWhere(items) != null
              ? _countFace(g, faces, _countWhere(items)!, items.first.ayah)
              : _gridFace(g, faces);
          Widget who() {
            final names = told
                ? _restWho(readers)
                : _gridReaders(readers, label: g.label);
            final at = star;
            if (at == null || sheet != null) return names;
            return Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 3 * scale,
              children: [names, at],
            );
          }

          // Printed: the evidence's star at the end, beside the face (the
          // user, 2026-12-29).
          Widget faceStar() {
            final at = star;
            if (at == null) return face();
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: face()),
                SizedBox(width: 3 * scale),
                at,
              ],
            );
          }

          // Printed: a row of more than two lines told one part under
          // another across the table, its words, then its face, then its
          // readers; its asl's name then over it (the user, 2026-12-27).
          if (sheet != null) {
            lines.add(
              // A new row of the asl set apart by a line of its colour, the
              // lines within it gold (the user, 2026-12-27).
              Container(
                foregroundDecoration: BoxDecoration(
                  border: Border(top: BorderSide(color: color, width: 1.1)),
                ),
                child: _FitRow(
                  // Its columns as wide as their words need, the row as low
                  // as it can be (the user, 2026-12-27).
                  // The readers last, at the row's end (the user,
                  // 2026-12-27).
                  // The readers first, then the words, then the face (the
                  // user, 2026-12-29).
                  wide: _gridFitLine(
                    tint,
                    [flex[1], flex[0], flex[2]],
                    [who(), _gridWords(g, items, faces), faceStar()],
                  ),
                  // The words over the face, the readers one cell down
                  // beside both, as wide as their names (the user,
                  // 2026-12-27).
                  // Its height measured, not estimated: the estimate fell a
                  // few points short of some rows, their words over the
                  // line under them (the user, 2026-12-28).
                  stacked: _StackedCells(
                    words: _gridLine(tint, [
                      _gridCell(all, _gridWords(g, items, faces), first: true),
                    ]),
                    face: _gridLine(tint, [
                      _gridCell(all, faceStar(), first: true),
                    ]),
                    readers: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tint,
                        border: BorderDirectional(
                          top: BorderSide(
                            color: MushafColors.gold.withAlpha(200),
                            width: 0.8,
                          ),
                          end: BorderSide(
                            color: MushafColors.gold.withAlpha(200),
                            width: 0.8,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: _gridPadding,
                        child: Center(widthFactor: 1, child: who()),
                      ),
                    ),
                  ),
                  probe: Padding(
                    padding: _gridPadding,
                    child: Text(
                      'ا',
                      style: TextStyle(
                        fontFamily: 'Hafs',
                        fontSize: 12 * scale,
                      ),
                    ),
                  ),
                ),
              ),
            );
          } else {
            lines.add(
              _gridLine(tint, [
                _gridCell(flex[0], _gridWords(g, items, faces), first: true),
                _gridCell(flex[1], who()),
                _gridCell(
                  flex[2],
                  told
                      ? _gridFace(g, _restFace(readers, faces), keyed: false)
                      : _countWhere(items) != null
                      ? _countFace(
                          g,
                          faces,
                          _countWhere(items)!,
                          items.first.ayah,
                        )
                      : _gridFace(g, faces),
                ),
                if (_tellRest) ...[
                  _gridCell(
                    _gridFlex[3],
                    beside == null ? null : _restWho(beside.$1),
                    apart: true,
                  ),
                  _gridCell(
                    _gridFlex[4],
                    beside == null
                        ? null
                        : _gridFace(
                            g,
                            _restFace(beside.$1, beside.$2),
                            keyed: false,
                          ),
                  ),
                ],
              ]),
            );
          }
          if (evidence?.call(cited, width * all / (all + _nameFlex) - 12)
              case final ev?) {
            // Printed: the row kept on the sheet and column of its bayts,
            // not they at the top of the next without it (the user,
            // 2026-12-27).
            if (sheet != null && lines.isNotEmpty) sticky.add(lines.length - 1);
            // One cell across: no measuring of its height ahead (a bayt's
            // wrapped words measured short).
            lines.add(
              _GoneIfEmpty(
                below: _cellPadding.vertical + 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tint,
                    border: Border(
                      top: BorderSide(
                        color: MushafColors.gold.withAlpha(200),
                        width: 0.8,
                      ),
                    ),
                  ),
                  child: Padding(padding: _gridPadding, child: ev),
                ),
              ),
            );
          }
        }
        for (final g in kinds) {
          if (g.note == null) continue;
          lines.add(
            _gridLine(tint, [
              _gridCell(
                all,
                Text(
                  g.note!,
                  key: const ValueKey('usul-note'),
                  style: TextStyle(fontSize: 8.5 * scale, color: g.color),
                ),
                first: true,
              ),
            ]),
          );
        }
      }
      // Narrow, printed small: the asl's name over its rows, the rows the
      // whole width.
      // Printed: the asl's name a cell beside its rows, down all of them,
      // not a line over them; the room for a larger hand (the user,
      // 2026-12-27).
      if (sheet != null) {
        parts.add((
          _SideHead(
            share: _nameFlex / (all + _nameFlex),
            color: _tint(color, head: true),
            child: Padding(padding: _gridPadding, child: nameCell),
          ),
          lines,
          sticky,
        ));
        continue;
      }
      if (grid && width < _gridMinWidth) {
        tables.add(
          _lampTagged(
            chapter,
            of,
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: MushafColors.gold, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ColoredBox(
                    color: _tint(color, head: true),
                    child: Padding(padding: _gridPadding, child: nameCell),
                  ),
                  // A chapter of no rows (all told elsewhere) has no last.
                  ...lines.take(lines.isEmpty ? 0 : lines.length - 1),
                  // Flexible either way, of no flex unless stretched: the
                  // same tree measured and stretched, the evidence's state
                  // kept (the user, 2026-12-18).
                  if (lines.isNotEmpty)
                    Flexible(
                      flex: stretch && chapter == chapters.keys.last ? 1 : 0,
                      fit: FlexFit.tight,
                      child: lines.last,
                    ),
                ],
              ),
            ),
          ),
        );
        continue;
      }
      tables.add(
        _lampTagged(
          chapter,
          of,
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: MushafColors.gold, width: 1),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: _nameFlex,
                    child: ColoredBox(
                      color: _tint(color, head: true),
                      child: Padding(
                        padding: _gridPadding,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: nameCell,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: all,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: BorderDirectional(
                          start: BorderSide(color: MushafColors.gold, width: 1),
                        ),
                      ),
                      // The last line down to the bottom of the asl's long
                      // name, its colour and columns on under it (مد البدل,
                      // the user, 2026-12-09).
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // A chapter of no rows (all told elsewhere) has no last.
                          ...lines.take(lines.isEmpty ? 0 : lines.length - 1),
                          if (lines.isNotEmpty) Expanded(child: lines.last),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (sheet != null) {
      if (into != null) {
        into.addAll(parts);
        return const SizedBox.shrink();
      }
      return _SheetFlow(sheet: sheet, parts: parts, gap: 3 * scale);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!grid) ...[
          Text(
            'الأصول',
            style: TextStyle(
              fontSize: 8 * scale,
              fontWeight: FontWeight.bold,
              color: MushafColors.green,
            ),
          ),
          const SizedBox(height: 2),
        ],
        for (final (n, table) in tables.indexed) ...[
          if (n > 0) SizedBox(height: (grid ? 3 : 9) * scale),
          if (n == tables.length - 1)
            Flexible(flex: stretch ? 1 : 0, fit: FlexFit.tight, child: table)
          else
            table,
        ],
      ],
    );
  }

  /// An asl's name in its cell, and right beside it a hand pointing at it
  /// (the user, 2026-12-01, 2026-12-08).
  Widget _gridName(String chapter, Color color) {
    final titleStyle = TextStyle(
      fontSize: 10 * scale,
      fontWeight: FontWeight.bold,
      color: color,
    );
    final hintStyle = TextStyle(
      fontFamilyFallback: const [
        'Noto Color Emoji',
        'Apple Color Emoji',
        'Segoe UI Emoji',
      ],
      fontSize: 7.5 * scale,
      fontWeight: FontWeight.bold,
      color: color,
    );
    final name = _underlined(
      onGuide != null,
      color,
      Text(
        // Printed small: the asl's name alone, «مد البدل» without what is
        // in brackets after it (the user, 2026-12-18).
        '${grid && chapter == 'مد البدل' ? chapter : _chapterTitle(chapter)}:',
        style: titleStyle,
      ),
    );
    if (onGuide == null) return name;
    // Right beside the name, the hand pointing at it, on one line; no «اضغط
    // هنا للمزيد» (the user, 2026-12-08).
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: name),
        Text(' 👉', key: ValueKey('usul-more:$chapter'), style: hintStyle),
      ],
    );
  }

  Widget _gridWords(_UsulGroup g, List<_UsulItem> items, [String? face]) {
    final all = _together(items);
    final shared = _sharedNotes(g, all, true);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (n, (i, places)) in all.indexed) ...[
          if (n > 0)
            Text(
              // Told by their bayts: «و» before the last (the user, 2026-12-23).
              usulEvidenceKey != null && n == all.length - 1 ? ' و ' : '، ',
              style: TextStyle(fontSize: 9 * scale, color: g.color),
            ),
          _item(
            g,
            i,
            named: false,
            places: places,
            inTable: true,
            rowFace: face,
            shared: shared,
          ),
        ],
        if (shared.isNotEmpty) _sharedText(g, shared),
      ],
    );
  }

  /// Where a reader's ayah ends, an end Hafs counts not counted by him.
  static String? _countWhere(List<_UsulItem> items) {
    final v = items.first.readings.firstOrNull;
    return v != null && v.rule == 'ayah_count' && v.usulText.isNotEmpty
        ? v.usulText
        : null;
  }

  /// «لم يعدّها رأس آية» and beside it his ayah to its end: its first words,
  /// dots, its last words and his number (﴿إِنَّمَا نَحۡنُ مُصۡلِحُونَ … لَا
  /// يَشۡعُرُونَ ١١﴾).
  Widget _countFace(_UsulGroup g, String faces, String where, Ayah ayah) =>
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _gridFace(g, faces),
          // «لم يعدّها رأس آية، ولكن الآية (… )» (the user, 2026-12-01).
          Text(
            '، ولكن الآية ',
            style: TextStyle(fontSize: 8.5 * scale, color: g.color),
          ),
          // Word by word, the brackets and the dots each held to a word,
          // never on a line of their own (the user, 2026-12-19: «رفع القوس
          // بعد الايه»).
          for (final (n, part) in where.split(' ... ').indexed)
            for (final (i, word) in part.trim().split(' ').indexed)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (n == 0 && i == 0)
                    Text(
                      '(',
                      style: TextStyle(fontSize: 9 * scale, color: g.color),
                    ),
                  if (n > 0 && i == 0)
                    Text(
                      '… ',
                      style: TextStyle(
                        fontSize: 11 * scale,
                        color: g.color,
                        fontFamilyFallback: const ['Arial', 'Roboto'],
                      ),
                    ),
                  _usulWord(_UsulItem(ayah, 0, word, false, null), g.color),
                  if (n == where.split(' ... ').length - 1 &&
                      i == part.trim().split(' ').length - 1)
                    Text(
                      ')',
                      style: TextStyle(fontSize: 9 * scale, color: g.color),
                    )
                  else
                    SizedBox(width: 3 * scale),
                ],
              ),
        ],
      );

  Widget _gridReaders(List<String> readers, {String label = ''}) => Text(
    _duriWithSusi(_wholeNames(readersAr(readers, const [])), readers, label),
    style: TextStyle(fontSize: 8.5 * scale, color: MushafColors.ink),
  );

  Widget _gridFace(_UsulGroup g, String faces, {bool keyed = true}) => Text(
    faces,
    key: !keyed
        ? null
        : ValueKey(
            g.label.startsWith('الهمزتان من كلمة (')
                ? 'hamza-word-ways'
                : 'hamza-ways:${g.label}:${g.ways.join('|')}',
          ),
    style: TextStyle(
      fontSize: 8.5 * scale,
      height: grid ? 1.15 : 1.3,
      color: g.color,
    ),
  );

  /// The cells' padding: printed, a little space only over and under their
  /// words, for a larger hand (the user, 2026-12-28).
  EdgeInsets get _gridPadding =>
      grid ? const EdgeInsets.fromLTRB(4, 0.5, 4, 2) : _cellPadding;

  /// The rules told: a rule with no kinds or faces on its line; the others
  /// under the name of their chapter, each kind with its table.
  List<Widget> _rules() {
    final rules = <Widget>[];
    final told = <String>{};
    for (final g in groups) {
      if (!_isUnifiedGroup(g)) {
        rules.add(_lampTagged(g.label, [g], _plain(g, first: rules.isEmpty)));
        continue;
      }
      final chapter = usulGuideLabel(g.label);
      if (!told.add(chapter)) continue;
      final of = [
        for (final o in groups)
          if (_isUnifiedGroup(o) && usulGuideLabel(o.label) == chapter) o,
      ];
      // A chapter whose word tells Hafs beside the reader (أَخَذتُّمۡ) keeps
      // its table even for one row, the reader and Hafs in their columns
      // (the user, 2026-12-01).
      final besideHafs = of.any(
        (o) => o.items.values.any(
          (i) => i.readings.any((v) => v.usulKind == toldBeside),
        ),
      );
      // A face the chapter's name does not tell (لَّعۡنَهۡ: «الوقف بالهاء على
      // تاء التأنيث المرسومة تاء مفتوحة» under «الوقف على مرسوم الخط») keeps
      // its table, its face in its column as in the organized hamesh (the
      // user, 2026-12-27).
      bool toldByName(_UsulGroup o) => o.items.values.every(
        (i) => i.readings.every((v) {
          final face = v.description.replaceFirst(RegExp('^ب'), '');
          return face.isEmpty ||
              o.label.contains(face) ||
              face.contains(o.label);
        }),
      );
      if (!besideHafs &&
          of.every(
            (o) => o.label == chapter && o.ways.isEmpty && toldByName(o),
          )) {
        for (final o in of) {
          rules.add(_lampTagged(o.label, [o], _plain(o, first: rules.isEmpty)));
        }
      } else {
        rules.add(
          _lampTagged(chapter, of, _chapter(chapter, of, first: rules.isEmpty)),
        );
      }
    }
    return rules;
  }

  Widget _chapter(String chapter, List<_UsulGroup> of, {required bool first}) {
    final labels = {for (final g in of) g.label}.toList();
    // The kinds of «الوقف على الهمز» in the guide's order.
    if (chapter == 'الوقف على الهمز') {
      int rank(String l) {
        final at = waqfHamzaKinds.indexWhere((k) => l.endsWith('($k)'));
        return at < 0 ? waqfHamzaKinds.length : at;
      }

      labels.sort((a, b) => rank(a).compareTo(rank(b)));
    }
    final alone = labels.length == 1 && labels.single == chapter;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (first && !compact)
            Text(
              'الأصول',
              style: TextStyle(
                fontSize: 8 * scale,
                fontWeight: FontWeight.bold,
                color: MushafColors.green,
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              key: ValueKey(
                alone ? 'usul-guide:$chapter' : 'usul-chapter:$chapter',
              ),
              onTap: onGuide == null ? null : () => onGuide!(of.first),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: of.first.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: _underlined(
                      onGuide != null,
                      of.first.color,
                      Text(
                        '${_chapterTitle(chapter)}:',
                        style: TextStyle(
                          fontSize: 10 * scale,
                          fontWeight: FontWeight.bold,
                          color: of.first.color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final label in labels)
            Padding(
              padding: EdgeInsetsDirectional.only(start: 10 * scale, top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (label != chapter)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: InkWell(
                        key: ValueKey('usul-guide:$label'),
                        onTap: onGuide == null
                            ? null
                            : () => onGuide!(
                                of.firstWhere((g) => g.label == label),
                              ),
                        child: Text(
                          '${label.substring(chapter.length + 2, label.length - 1)}:',
                          style: TextStyle(
                            fontSize: 9 * scale,
                            fontWeight: FontWeight.bold,
                            color: of.first.color,
                          ),
                        ),
                      ),
                    ),
                  _table([
                    for (final g in of)
                      if (g.label == label) g,
                  ]),
                  // A chapter's note under its table (إسرائيل under ترقيق الراء).
                  for (final g in of)
                    if (g.label == label && g.note != null)
                      Text(
                        g.note!,
                        key: const ValueKey('usul-note'),
                        style: TextStyle(fontSize: 8.5 * scale, color: g.color),
                      ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The word, its reader and the face, a row for each reader's own; in the
  /// order of the readers' list.
  /// Khallad's sakt on the article and on «شيء», of two faces.
  static bool _khalladSakt(_UsulGroup g) =>
      g.label == 'السكت قبل الهمز' &&
      g.ways.join('|') == khalladSaktWays.join('|');

  /// A rule's rows: the word, its readers and the face, and those told
  /// beside each row (by its index).
  ({
    List<_UsulRow> rows,
    Map<int, (List<String>, String)> beside,
    bool Function(_UsulRow) told,
  })
  _tableData(List<_UsulGroup> of) {
    bool haDamir(_UsulItem i) =>
        i.readings.isNotEmpty && i.readings.every((v) => v.rule == 'ha_damir');
    final rows = <_UsulRow>[];
    for (final g in of) {
      // One word of one face, however each reader's text writes it.
      final places = <String, (_UsulItem, Set<String>)>{};
      for (final i in _placesApart(
        g.items.values.expand(_fathApart).expand(_leanedApart),
      )) {
        final place = places.putIfAbsent(
          // One word for all who share it, the madd of one reader's text too
          // (\u0635\u0644\u0629 \u0645\u064a\u0645 \u0627\u0644\u062c\u0645\u0639 before a hamza: \u0648\u0631\u0634\u060c \u0642\u0627\u0644\u0648\u0646\u060c \u0627\u0628\u0646 \u0643\u062b\u064a\u0631\u060c \u0623\u0628\u0648 \u062c\u0639\u0641\u0631 in
          // one row, the user, 2026-12-01).
          '${(i.spots.toList()..sort()).join(',')}:${i.stopOnly}:'
          // Hafs told beside (facesTold) never one with the reader's face.
          '${i.readings.every((v) => v.usulKind == toldBeside)}:'
          '${i.readings.any((v) => v.fathPreferred)}:'
          // Warsh's taqlil by khulf apart from Abu 'Amr's (عِيسَى، المائدة
          // ١١٦; the user, 2027-01-01).
          '${g.label == 'التقليل' && i.readings.any((v) => v.description.contains('بخلف'))}:'
          // Its letters and hamza: Warsh's «أَرۡجِهِۦ» never told under Ibn
          // Kathir's «أَرۡجِـٔۡهُۥ» (the user, 2026-12-03).
          // Under هاء الكناية alone: one ibdal of Warsh's «أَلَآ» and Ruways's
          // «وَلَآ» stays one row.
          // The ha's damma by its whole word, its time told beside each
          // reader: «عَلَيۡهُمُ ٱلۡأَوَّلِينَ» of Hamza, Ya'qub and Khalaf apart
          // from al-Kisa'i's «عَلَيۡهُمُ ٱلۡأَوۡلَيَٰنِ» (المائدة ١٠٧; the user,
          // 2027-01-01).
          '${haDamir(i)
              ? _toldAlike(i.text)
              : g.label == 'هاء الكناية'
              ? _letterKey(i.text)
              : ''}:'
          // Told by its wording: each wording a row of its own (\u0647\u064e\u0670\u0653\u0623\u064e\u0646\u062a\u064f\u0645\u06e1).
          '${!haDamir(i) && (g.ways.isEmpty || _khalladSakt(g)) ? _ownPart(i.readings.first.description, g.label) : ''}',
          () => (i..joined.clear(), {}),
        );
        place.$2.addAll(i.riwayat);
        // The readings of those joined to its row, their evidence under it
        // (Abu Ja'far's «يَامُرُكُمُۥ» with al-Susi's; the user, 2026-12-09).
        if (!identical(place.$1, i)) place.$1.joined.addAll(i.readings);
        // Its word as written with the madd, where one reader's has it; with
        // no silah where one reader has none, the silah a row of its own
        // (ابن كثير ورويس: «ءَا۬نتُمۡ», the user, 2026-12-15).
        final noSilah =
            g.label != 'صلة ميم الجمع' &&
            i.text.isNotEmpty &&
            !i.text.contains('ۥ') &&
            place.$1.text.contains('ۥ') &&
            !i.text.endsWith('ٓ') &&
            !place.$1.text.endsWith('ٓ');
        if (noSilah || i.text.endsWith('ٓ') && !place.$1.text.endsWith('ٓ')) {
          final key = places.entries
              .firstWhere((e) => identical(e.value, place))
              .key;
          places[key] = (
            i
              ..joined.clear()
              ..joined.addAll([
                for (final v in [...place.$1.readings, ...place.$1.joined])
                  if (!i.readings.contains(v)) v,
              ]),
            place.$2,
          );
        }
      }
      final byRow = <String, (List<_UsulItem>, List<String>, String)>{};
      for (final (i, readers) in places.values) {
        final ordered = readers.toList()
          ..sort((a, b) => _riwayaRank(a).compareTo(_riwayaRank(b)));
        // Told by its faces, or else by the wording of its row.
        // Numbered where there are several; one told as it is.
        final told =
            i.readings.every((v) => v.usulKind == toldBeside) ||
                i.readings.every((v) => v.fathPreferred)
            ? i.readings.first.description.replaceFirst(RegExp('^ب'), '')
            : _khalladSakt(g)
            ? 'بوجهين: السكت، وعدم السكت وهو المقدّم'
            : g.ways.length == 1
            ? g.ways.single
            : g.ways.isNotEmpty
            ? numberedWays(g.ways)
            : _ownPart(
                // The ha's own damma before the mim's, its row joined (حمزة
                // ويعقوب before خلف العاشر, المائدة ١٠٧; the user, 2027-01-01).
                haDamir(i)
                    ? ([...i.readings, ...i.joined]
                                  .where(
                                    (v) =>
                                        !v.description.contains('قبل الساكن'),
                                  )
                                  .firstOrNull ??
                              i.readings.first)
                          .description
                    : i.readings.first.description,
                g.label,
              ).replaceFirst(RegExp('^ب'), '');
        // Warsh's raa at the end of the word after a kasra, a sakin ya, or a
        // sakin after a kasra: his own in wasl only, all read it soft at the
        // stop (خَبِيرٞ بَصِيرٞ), these words a row of their own (the user,
        // 2026-12-01).
        final faces = rawmMaddOf(
          g.label == 'ترقيق الراء' &&
                  told == 'ترقيق الراء' &&
                  endsInSoftRaa(i.text) &&
                  !_stilledRaa(i.text)
              ? '$told وصلًا، أما وقفًا فيرققها جميع الرواة'
              : told,
          ordered,
        );
        // A word a row, or by its bayts: those alike in one row.
        final bayts = usulRowPerWord && usulEvidenceKey != null
            ? usulEvidenceKey!([
                for (final v in [...i.readings, ...i.joined])
                  if (readers.contains(v.riwayaId) &&
                      v.riwayaId != hafsId &&
                      v.rule != 'ayah_count')
                    _ofAsl(v, g.label),
              ])
            : null;
        final where = bayts != null && bayts.isNotEmpty
            ? 'bayts $bayts:'
            : usulRowPerWord
            ? '${i.ayah.surah}:${i.ayah.number}:${i.word}:'
            : '';
        byRow
            .putIfAbsent(
              '$where${ordered.join(',')}:$faces:${_khalladSakt(g) ? i.readings.first.description : ''}',
              () => ([], ordered, faces),
            )
            .$1
            .add(i);
      }
      for (final (all, readers, faces) in byRow.values) {
        // One word of a row in two places, its last sukun aside: one item,
        // «(معًا)» («قَد جَّآءَكُمۡ»، «قَد جَّآءَكُم»، المائدة ١٥; the user,
        // 2026-12-31).
        final byText = <String, _UsulItem>{};
        final items = <_UsulItem>[];
        for (final i in all) {
          // «فَقَد جَّآءَكُم» (المائدة ١٩) one with «قَد جَّآءَكُم» (١٥) too (the user,
          // 2026-12-31).
          final text = _toldAlike(i.text)
              .replaceAll(RegExp('ۡ(?= |\$)'), '')
              .replaceFirst(RegExp('^[فو]َ(?=[^ ]+ )'), '');
          final seen = byText[text];
          if (seen != null &&
              i.stopOnly == seen.stopOnly &&
              !i.spots.any(seen.spots.contains) &&
              i.readings.every((v) => v.usulKind != toldBeside) &&
              seen.readings.every((v) => v.usulKind != toldBeside)) {
            seen.spots.addAll(i.spots);
            seen.readings.addAll(i.readings);
            seen.joined.addAll(i.joined);
            continue;
          }
          byText[text] = i;
          items.add(i);
        }
        // Al-Susi's two faces: «الإدغام الكبير وله فيهما الاختلاس» (the
        // user, 2026-12-28), «فيه» for one word, «فيها» for more than two.
        final told = faces == 'وجهين: الإدغام الكبير؛ أو الاختلاس'
            ? 'الإدغام الكبير وله ${switch (items.length) {
                1 => 'فيه',
                2 => 'فيهما',
                _ => 'فيها',
              }} الاختلاس'
            // Al-Bazzi's ha al-sakt (فَلِمَهۡ): «بخلف عنه» before its two
            // faces (the user, 2026-12-28).
            : g.label == 'هاء السكت' &&
                  readers.length == 1 &&
                  readers.single == 'bazzi' &&
                  faces.startsWith('1-')
            ? 'بخلف عنه: $faces'
            // Warsh's «شَيۡءٖ»، «سَوۡءَةَ»: «وجهان:» before its faces (the user,
            // 2026-12-28).
            : g.label == LinHamz.regular.label && faces.startsWith('1-')
            ? 'وجهان: $faces'
            : faces;
        // Warsh's taqlil by khulf: «(بخلف)» beside the word, not in its face
        // too (عِيسَى، المائدة ١١٦; the user, 2027-01-01).
        rows.add((
          g,
          items,
          readers,
          // And in its face, in brackets: «التقليل (بخلف)», «(بخلف للجميع)» of
          // several words (وَمُوسَىٰ، وَيَحۡيَىٰ، وَعِيسَىٰ; the user, 2027-01-02).
          g.label == 'التقليل' && RegExp(r' بخلف$').hasMatch(told)
              ? '${told.replaceFirst(RegExp(r' بخلف$'), '')} '
                    '(بخلف${items.length > 1 ? ' للجميع' : ''})'
              : told,
        ));
      }
    }
    // In the order of the page, a word's rows together (أَتُمِدُّونَنِ of each
    // reader, then ءَاتَىٰنِ); each word's in the order of the readers.
    int at((_UsulGroup, List<_UsulItem>, List<String>, String) r) {
      final i = r.$2.first;
      return (i.ayah.surah * 1000 + i.ayah.number) * 1000 + i.word;
    }

    // Hamza's stop on the article and on the separated sakin: Khalaf's and
    // Khallad's one row, their faces, and Khalaf's other face, the sakt,
    // beside them (the user, 2026-11-12).
    if (const {
      'الوقف على الهمز (الوقف على لام التعريف)',
      'الوقف على الهمز (الوقف على الساكن المفصول)',
    }.contains(of.first.label)) {
      String places(List<_UsulItem> items) =>
          (items
                  .map((i) => '${i.ayah.surah}:${i.ayah.number}:${i.word}')
                  .toList()
                ..sort())
              .join(',');
      for (final khalaf in [...rows]) {
        if (khalaf.$3.length != 1 || khalaf.$3.single != 'khalaf_hamzah') {
          continue;
        }
        final khallad = rows
            .where(
              (r) =>
                  r.$3.length == 1 &&
                  r.$3.single == 'khallad' &&
                  places(r.$2) == places(khalaf.$2),
            )
            .firstOrNull;
        // Khalaf's faces Khallad's and the sakt.
        if (khallad == null ||
            [...khallad.$1.ways, 'السكت'].join('|') !=
                khalaf.$1.ways.join('|')) {
          continue;
        }
        final at = rows.indexOf(khalaf);
        rows
          ..[at] = (
            khallad.$1,
            khalaf.$2,
            const ['khalaf_hamzah', 'khallad'],
            '${khallad.$4}${khallad.$4.contains('؛') ? '؛' : '،'} '
                'ولخلف وجه آخر بالسكت',
          )
          ..remove(khallad);
      }
    }
    // Hamza's sakt on the article and on «شيء», both narrators chosen:
    // Khalaf's row, and Khallad's face without it beside (the user,
    // 2026-11-24).
    if (of.first.label == 'السكت قبل الهمز') {
      String places(List<_UsulItem> items) =>
          (items
                  .map((i) => '${i.ayah.surah}:${i.ayah.number}:${i.word}')
                  .toList()
                ..sort())
              .join(',');
      for (final khallad in [...rows]) {
        if (!_khalladSakt(khallad.$1) ||
            khallad.$3.length != 1 ||
            khallad.$3.single != 'khallad') {
          continue;
        }
        final khalaf = rows
            .where(
              (r) =>
                  r.$1.ways.isEmpty &&
                  r.$3.length == 1 &&
                  r.$3.single == 'khalaf_hamzah' &&
                  places(r.$2) == places(khallad.$2),
            )
            .firstOrNull;
        if (khalaf == null) continue;
        final at = rows.indexOf(khalaf);
        rows
          ..[at] = (
            khalaf.$1,
            khalaf.$2,
            const ['khalaf_hamzah', 'khallad'],
            '${khalaf.$4}، ولخلاد وجه آخر بعدم السكت وهو المقدّم',
          )
          ..remove(khallad);
      }
    }
    // Abu 'Amr's idgham of two faces for al-Duri (نَّغۡفِر لَّكُمۡ), both
    // narrators chosen: al-Susi's row, al-Duri's izhar beside it (the user,
    // 2026-11-26).
    if (of.first.label == 'الإدغام') {
      String places(List<_UsulItem> items) =>
          (items
                  .map((i) => '${i.ayah.surah}:${i.ayah.number}:${i.word}')
                  .toList()
                ..sort())
              .join(',');
      for (final duri in [...rows]) {
        if (duri.$3.length != 1 ||
            duri.$3.single != 'duri_abuamr' ||
            duri.$1.ways.join('|') != 'الإدغام، وهو المقدّم|الإظهار') {
          continue;
        }
        final susi = rows
            .where(
              (r) =>
                  r.$3.length == 1 &&
                  r.$3.single == 'susi' &&
                  r.$1.ways.isEmpty &&
                  places(r.$2) == places(duri.$2),
            )
            .firstOrNull;
        if (susi == null) continue;
        final at = rows.indexOf(susi);
        rows
          ..[at] = (
            susi.$1,
            susi.$2,
            const ['duri_abuamr', 'susi'],
            '${susi.$4}، وللدوري وجه بالإظهار، والإدغام المقدّم له',
          )
          ..remove(duri);
      }
    }
    rows.sort((a, b) {
      final place = at(a).compareTo(at(b));
      return place != 0
          ? place
          // Hafs under the readers told (ءَا۬عۡجَمِيّٞ, the user, 2026-11-25).
          : _tableRank(a.$3.first).compareTo(_tableRank(b.$3.first));
    });
    // A reader told beside the others (facesTold: Hafs's izhar of يَغۡفِرۡ
    // لَهُمۡ): in their row, two columns of his own after a thicker line (the
    // user, 2026-12-01).
    bool toldRow((_UsulGroup, List<_UsulItem>, List<String>, String) r) =>
        r.$2.every((i) => i.readings.every((v) => v.usulKind == toldBeside));
    // Each of the told's words by the row of that word (Hafs's izhar of
    // قَدۡ سَلَفَ and of مَضَتۡ سُنَّتُ, one row of his, beside each).
    String spot(_UsulItem i) => '${i.ayah.surah}:${i.ayah.number}:${i.word}';
    int hostOf(_UsulItem i) => rows.indexWhere(
      (o) => !toldRow(o) && o.$2.any((x) => spot(x) == spot(i)),
    );
    final kept = [
      for (final r in rows)
        if (!toldRow(r) || r.$2.any((i) => hostOf(i) < 0)) r,
    ];
    // By the index of its row in [kept].
    final beside = <int, (List<String>, String)>{};
    for (final r in rows) {
      if (!toldRow(r) || kept.contains(r)) continue;
      for (final i in r.$2) {
        final host = kept.indexOf(rows[hostOf(i)]);
        final (readers, faces) = beside[host] ?? (<String>[], '');
        beside[host] = (
          {...readers, ...r.$3}.toList(),
          faces.isEmpty || faces == r.$4 ? r.$4 : '$faces، ${r.$4}',
        );
      }
    }
    rows
      ..clear()
      ..addAll(kept);
    if (!_tellRest) {
      rows.removeWhere(toldRow);
      beside.clear();
    }
    return (rows: rows, beside: beside, told: toldRow);
  }

  /// Those told beside a row: named where they are one or two readers or
  /// qurra, else «بقية القراء» (the user, 2026-12-01).
  Widget _restWho(List<String> who) => Text(
    _readerUnits(who) <= 2
        ? _wholeNames(readersAr(who, const []))
        : 'بقية القراء',
    key: _readerUnits(who) <= 2 ? null : const ValueKey('usul-rest'),
    style: TextStyle(fontSize: 8.5 * scale, color: MushafColors.ink),
  );

  /// Their face: «كحفص» after it, unless Hafs is told alone.
  static String _restFace(List<String> who, String faces) =>
      who.length == 1 && who.single == hafsId
      ? (faces == 'الواو' ? 'بالواو' : faces)
      : '$faces كحفص';

  Widget _table(List<_UsulGroup> of) {
    final data = _tableData(of);
    final rows = data.rows;
    final beside = data.beside;
    final toldRow = data.told;
    Widget cell(Widget child) => Padding(padding: _cellPadding, child: child);
    Widget wordsOf(_UsulGroup g, List<_UsulItem> items) {
      final all = _together(items);
      final shared = _sharedNotes(g, all, true);
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (n, (i, places)) in all.indexed) ...[
            if (n > 0)
              Text(
                '، ',
                style: TextStyle(fontSize: 9 * scale, color: g.color),
              ),
            _item(
              g,
              i,
              named: false,
              places: places,
              inTable: true,
              shared: shared,
            ),
          ],
          if (shared.isNotEmpty) _sharedText(g, shared),
        ],
      );
    }

    Widget face(_UsulGroup g, String faces) => Text(
      faces,
      key: ValueKey(
        g.label.startsWith('الهمزتان من كلمة (')
            ? 'hamza-word-ways'
            : 'hamza-ways:${g.label}:${g.ways.join('|')}',
      ),
      style: TextStyle(fontSize: 8.5 * scale, height: 1.3, color: g.color),
    );
    Widget reader(List<String> readers, [String label = '']) => Text(
      _duriWithSusi(readersAr(readers, const []), readers, label),
      style: TextStyle(fontSize: 8.5 * scale, color: MushafColors.ink),
    );
    Widget toldFace(_UsulGroup g, String faces) => Text(
      faces,
      style: TextStyle(fontSize: 8.5 * scale, height: 1.3, color: g.color),
    );
    Widget restOf(List<String> who, String faces) => _restWho(who);
    // The thicker line before the reader told beside.
    final apart = BorderSide(color: MushafColors.gold, width: 2);
    Widget besideCell(Widget? child, {bool first = false}) => TableCell(
      verticalAlignment: TableCellVerticalAlignment.fill,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: first ? BorderDirectional(start: apart) : null,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: child == null ? const SizedBox.shrink() : cell(child),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < _tableMinWidth
          ? Table(
              border: _tableBorder,
              children: [
                for (final (n, (g, items, readers, faces)) in rows.indexed)
                  TableRow(
                    children: [
                      cell(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            wordsOf(g, items),
                            toldRow(rows[n])
                                ? restOf(readers, faces)
                                : reader(readers, g.label),
                            toldRow(rows[n])
                                ? toldFace(g, _restFace(readers, faces))
                                : face(g, faces),
                            if (beside[n] case (final who, final how)) ...[
                              Divider(
                                height: 6,
                                thickness: apart.width,
                                color: apart.color,
                              ),
                              restOf(who, how),
                              toldFace(g, _restFace(who, how)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            )
          : Table(
              columnWidths: beside.isEmpty
                  ? _tightColumns
                  : const {
                      0: MinColumnWidth(
                        IntrinsicColumnWidth(),
                        FractionColumnWidth(0.28),
                      ),
                      1: MinColumnWidth(
                        IntrinsicColumnWidth(),
                        FractionColumnWidth(0.16),
                      ),
                      2: FlexColumnWidth(),
                      3: MinColumnWidth(
                        IntrinsicColumnWidth(),
                        FractionColumnWidth(0.12),
                      ),
                      4: MinColumnWidth(
                        IntrinsicColumnWidth(),
                        FractionColumnWidth(0.18),
                      ),
                    },
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: _tableBorder,
              children: [
                for (final (n, (g, items, readers, faces)) in rows.indexed)
                  TableRow(
                    children: [
                      cell(wordsOf(g, items)),
                      cell(
                        toldRow(rows[n])
                            ? restOf(readers, faces)
                            : reader(readers, g.label),
                      ),
                      cell(
                        toldRow(rows[n])
                            ? toldFace(g, _restFace(readers, faces))
                            : face(g, faces),
                      ),
                      if (beside.isNotEmpty) ...[
                        besideCell(
                          beside[n] == null
                              ? null
                              : restOf(beside[n]!.$1, beside[n]!.$2),
                          first: true,
                        ),
                        besideCell(
                          beside[n] == null
                              ? null
                              : toldFace(
                                  g,
                                  _restFace(beside[n]!.$1, beside[n]!.$2),
                                ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
    );
  }

  Widget _plain(_UsulGroup g, {required bool first}) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 2,
          children: [
            if (first && !compact)
              Text(
                'الأصول',
                style: TextStyle(
                  fontSize: 8 * scale,
                  fontWeight: FontWeight.bold,
                  color: MushafColors.green,
                ),
              ),
            InkWell(
              key: ValueKey('usul-guide:${g.label}'),
              onTap: onGuide == null ? null : () => onGuide!(g),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: g.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: _underlined(
                      onGuide != null,
                      g.color,
                      Text(
                        '${_chapterTitle(g.label)}:',
                        style: TextStyle(
                          fontSize: 9 * scale,
                          fontWeight: FontWeight.bold,
                          color: g.color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // The words the same readers share, their readers named once:
            // first what several share, then each reader's own.
            for (final (items, readers) in _byReaders(g.items.values))
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final (n, (i, places)) in _together(items).indexed) ...[
                    if (n > 0)
                      Text(
                        '، ',
                        style: TextStyle(fontSize: 9 * scale, color: g.color),
                      ),
                    _item(
                      g,
                      i,
                      named: false,
                      places: places,
                      shared: _sharedNotes(g, _together(items), false),
                    ),
                  ],
                  if (_sharedNotes(g, _together(items), false) case final shared
                      when shared.isNotEmpty)
                    _sharedText(g, shared),
                  Text(
                    ' (${readersAr(readers, const [])})',
                    style: TextStyle(
                      fontSize: 8.5 * scale,
                      color: MushafColors.ink,
                    ),
                  ),
                ],
              ),
            if (g.note != null)
              Text(
                g.note!,
                key: const ValueKey('usul-note'),
                style: TextStyle(fontSize: 8.5 * scale, color: g.color),
              ),
          ],
        ),
        if (g.ways.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 1, bottom: 1),
            child: Text(
              numberedWays(g.ways),
              key: ValueKey(
                g.label.contains('في كلمة') ||
                        g.label.startsWith('الهمزتان من كلمة (')
                    ? 'hamza-word-ways'
                    : 'hamza-ways:${g.label}:${g.ways.join('|')}',
              ),
              style: TextStyle(
                fontSize: 9 * scale,
                height: 1.3,
                color: g.color,
              ),
            ),
          ),
      ],
    ),
  );

  /// [items] by the readers who read them, in the page's order: the sets of
  /// several readers first, by their first reader, then each one's own.
  List<(List<_UsulItem>, List<String>)> _byReaders(Iterable<_UsulItem> items) {
    final sets = <String, (List<_UsulItem>, List<String>)>{};
    for (final i in items) {
      final readers = i.riwayat.toList()
        ..sort((a, b) => _riwayaRank(a).compareTo(_riwayaRank(b)));
      sets.putIfAbsent(readers.join(','), () => ([], readers)).$1.add(i);
    }
    // Those told beside the others (facesTold) after them: the reader's own
    // face first, Hafs's after it (the user, 2026-11-30).
    bool told(List<_UsulItem> items) =>
        items.every((i) => i.readings.every((v) => v.usulKind == toldBeside));
    return sets.values.toList()..sort((a, b) {
      final after = (told(a.$1) ? 1 : 0) - (told(b.$1) ? 1 : 0);
      if (after != 0) return after;
      final many = (b.$2.length > 1 ? 1 : 0) - (a.$2.length > 1 ? 1 : 0);
      if (many != 0) return many;
      return _riwayaRank(a.$2.first).compareTo(_riwayaRank(b.$2.first));
    });
  }

  /// Al-Susi's ra leaned at the stop and in joining by khulf, al-Duri's at the
  /// stop alone, both chosen (يَرَى ٱلَّذِينَ): «وقفًا لأبي عمرو، وللسوسي وصلًا
  /// بخلف عنه» (the user, 2026-11-27).
  static String? _susiWithDuri(String note, _UsulItem i) {
    if (!note.startsWith(_susiWaslKhulf) ||
        !i.readings.any((v) => v.riwayaId == 'duri_abuamr' && v.stopOnly)) {
      return null;
    }
    return 'وقفًا لأبي عمرو، وللسوسي وصلًا بخلف عنه'
        '${note.substring(_susiWaslKhulf.length)}';
  }

  /// A dispute of some of the word's readers, not all: told of them by name
  /// (ءَاتِيكَ (بخلف عن خلاد) (حمزة): Khalaf leans it alone, the user,
  /// 2026-11-24).
  static String _khulfOf(String note, _UsulItem i) {
    const khulf = 'بخلف عنه';
    if (!note.startsWith(khulf)) return note;
    final own = [
      for (final id in i.riwayat)
        if (i.readings.any((v) => v.riwayaId == id && v.bandNote == note)) id,
    ];
    if (own.length == i.riwayat.length) return note;
    return 'بخلف عن ${readersAr(own, const [])}'
        '${note.substring(khulf.length)}';
  }

  Widget _togetherText(_UsulGroup g, _UsulItem i, int places) => Text(
    togetherNote(places),
    key: ValueKey(
      'usul-together:${g.label}:${i.ayah.surah}:${i.ayah.number}:${i.word}:$places',
    ),
    style: TextStyle(
      fontSize: 9 * scale,
      fontWeight: FontWeight.w600,
      color: g.color,
    ),
  );

  /// Whether [i]'s next word is told after it, its word elsewhere on the
  /// page too.
  static bool _nextTold(_UsulItem i, int places) =>
      places == 1 &&
      i.twinOnPage &&
      !i.text.trim().contains(' ') &&
      i.word + 1 < i.ayah.words.length;

  Widget _item(
    _UsulGroup g,
    _UsulItem i, {
    bool named = true,
    int places = 1,
    bool inTable = false,
    String? rowFace,
    Set<String> shared = const {},
  }) => InkWell(
    key: ValueKey(
      'usul-reference:${g.label}:${i.ayah.surah}:${i.ayah.number}:${i.word}:${i.riwayat.join(',')}'
      // A word told twice, in joining and at the stop (Hamza's «رَ۪ءَا
      // ٱلۡقَمَرَ» and «ر۪ء۪ا» at the stop).
      '${i.readings.any((v) => !v.stopOnly && v.description.endsWith('وصلًا')) ? ':wasl' : ''}',
    ),
    onTap: () => onTap(i),
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: _withoutShared(shared, [
        // An ayah's end not counted: its words, dots in an ordinary hand for
        // the rest of the ayah (the print's font has none), then its last
        // words and number (the user, 2026-12-01).
        if (i.readings.any((v) => v.rule == 'ayah_count') &&
            i.text.contains(' ... '))
          for (final (n, part) in i.text.split(' ... ').indexed) ...[
            if (n > 0)
              Text(
                ' … ',
                style: TextStyle(
                  fontSize: 11 * scale,
                  color: g.color,
                  fontFamilyFallback: const ['Arial', 'Roboto'],
                ),
              ),
            _usulWord(_UsulItem(i.ayah, i.word, part, false, null), g.color),
          ]
        else
          _usulWord(i, g.color),
        // Its word elsewhere on the page too: the next word in ink, not
        // coloured, only to tell which (إِنِّيَ أَخَافُ; the user, 2026-12-28).
        if (_nextTold(i, places))
          Text(
            ' ${i.ayah.words[i.word + 1]}',
            key: ValueKey(
              'usul-next:${g.label}:${i.ayah.surah}:${i.ayah.number}:${i.word}',
            ),
            style: TextStyle(
              fontFamily: 'Hafs',
              fontSize: 12 * scale,
              color: MushafColors.ink,
            ),
          ),
        // A word told more than once in the chapter, each by its own ruling:
        // its ayah beside it (مُوسَىٰ - آية ٥١، مُوسَىٰ - آية ٥٣ (وقفًا فقط), the
        // user, 2026-11-29). Not in the farsh.
        // A reader told the word twice, each by another ruling; not several
        // readers each once at the same places (إِنِّيٓ for Hafs beside
        // Warsh's, the user, 2026-11-30).
        // Not where the next word tells which (مُوسَىٰ أَرۡبَعِينَ, not «مُوسَىٰ
        // أَرۡبَعِينَ - آية ٥١»; the user, 2026-12-28).
        if ((_repeatedFor(g, i) || (places == 1 && i.againOnPage)) &&
            !_nextTold(i, places))
          Text(
            ' - آية ${arabicDigits(i.ayah.number)}',
            key: ValueKey(
              'usul-ayah:${g.label}:${i.ayah.surah}:${i.ayah.number}:${i.word}',
            ),
            style: TextStyle(fontSize: 8.5 * scale, color: g.color),
          ),
        // Right after the word, before what is told of it (عِمۡرَٰنَ (معًا)
        // (بخلف عنه), the user, 2026-11-21).
        if (places > 1) _togetherText(g, i, places),
        // How the ya is read (يَدِي: بإسكان ياء الإضافة).
        // With more told of the word, its own wording (تَأۡمُرُوٓنِّيَ: بفتح الياء
        // وتشديد النون مع المد المشبع).
        // Not of a ya told by three faces, its row telling them (al-Susi's
        // «فَبَشِّرۡ عِبَادِ», الزمر ١٧, the user, 2026-12-07).
        if (i.readings.any((v) => v.rule == 'ya_idafa') &&
            !i.readings.any(
              (v) =>
                  v.rule == 'ya_idafa' &&
                  v.description.startsWith('بثلاثة أوجه'),
            ))
          Text(
            // Its two faces in its row, «بخلف» beside it (وَمَحۡيَايَ for
            // Warsh, the user, 2026-12-09).
            ' (${i.readings.any((v) => v.rule == 'ya_idafa' && v.description.startsWith('بخلف')) ? 'بخلف' : i.readings.where((v) => v.rule == 'ya_idafa' && RegExp('^بفتح الياء و').hasMatch(v.description)).firstOrNull?.description ?? (i.readings.any((v) => v.rule == 'ya_idafa' && v.description.contains('فتح'))
                          ? 'بفتح ياء الإضافة'
                          : i.readings.where((v) => v.rule == 'ya_idafa').every((v) => v.description == _yaWithMadd)
                          ? _yaWithMadd
                          : 'بإسكان ياء الإضافة')}'
            // A second face of one of them (رَبِّيَ: ولقالون وجه ثانٍ بإسكان الياء).
            '${{for (final v in i.readings)
              if (v.rule == 'ya_idafa' && v.description.contains('، ول')) v.description.substring(v.description.indexOf('، ول'))}.join()})',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // The added ya read in the wasl and dropped in the stop, told beside
        // the word (يَهۡدِيَنِۦ، الكهف ٢٤, the user, 2026-12-03).
        if (i.readings.any((v) => v.rule == 'ya_zaida') &&
            i.readings
                .where((v) => v.rule == 'ya_zaida')
                .every((v) => v.description == _yaZaidaWasl))
          Text(
            ' (إثبات الياء الزائدة وصلًا وحذفها وقفًا)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // Abu Ja'far's ya of the zawaid, in wasl alone (ٱلدَّاعِۦ، دَعَانِۦ).
        // Not where its face is told already (يَهۡدِيَنِۦ: إثبات الياء وصلاً فقط).
        if (i.readings.any(
              (v) =>
                  v.rule == 'ya_zaida' &&
                  const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId),
            ) &&
            !i.readings.any((v) => v.usulWays.any((w) => w.contains('وصل'))))
          Text(
            ' (وصلًا فقط)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // How the opening letters are read, whatever the chapter (الٓمٓ:
        // بالسكت على كل حرف، الٓرۚ: بإمالة الراء), by each reader if they differ.
        // Which letters of رَءَا and تَرَٰٓءَا are leaned, and when (بإمالة الراء
        // والهمزة وقفًا، بإمالة الهمزة فقط وقفًا), by each reader if they differ.
        if (!i.readings.any((v) => v.rule == 'ayah_count') &&
            (_openingLetters(i.ayah, i.word) || _leanedLettersTold(i)))
          for (final (d, readers) in _descriptionsOf([
            // The idgham told under its own chapter, not again here (كٓهيعٓصٓ
            // ذِّكۡرُ, the user, 2026-12-03).
            for (final v in i.readings)
              if (g.label != 'الإدغام' ||
                  (v.rule != 'idgham_saghir' && v.usulKind != toldBeside))
                v,
          ]))
            // «بالإمالة» alone says no more than the chapter (حمٓ, the user,
            // 2026-11-16).
            if (!(d == 'بالإمالة' && readers == null) &&
                // Nor what its row's face says already (رَءَا ٱلشَّمۡسَ:
                // «إمالة الراء والهمزة وقفًا» under it; the user, 2026-12-29).
                !(readers == null &&
                    rowFace != null &&
                    d.replaceFirst(RegExp('^ب'), '') == rowFace.trim()))
              Text(
                readers == null ? ' ($d)' : ' ($d: $readers)',
                style: TextStyle(fontSize: 9 * scale, color: g.color),
              ),
        // The letters merged, beside the word under الإدغام (أَتَّخَذۡتُمۡ
        // (بإدغام الذال في التاء), the user, 2026-11-29), by each reader if
        // they differ.
        if (g.label == 'الإدغام')
          for (final (d, readers) in _descriptionsOf([
            for (final v in i.readings)
              if (v.bandNote.isEmpty &&
                  RegExp(r'^بإدغام \S+ في \S+$').hasMatch(v.shownDescription))
                v,
          ]))
            Text(
              readers == null ? ' ($d)' : ' ($d) ($readers)',
              style: TextStyle(fontSize: 9 * scale, color: g.color),
            ),
        if (g.label == 'الإدغام' &&
            i.ayah.surah == 19 &&
            i.ayah.number <= 2 &&
            i.word == 0 &&
            i.readings.any((v) => v.rule == 'idgham_saghir'))
          Text(
            ' (${readersAr({for (final v in i.readings)
              if (v.rule == 'idgham_saghir') v.riwayaId}.toList(), const [])})، ولحفص الإظهار',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // A naql told in words of its own (مِنِ ٱجۡلِ، مِلُ), not the bare rule.
        for (final d in {
          for (final v in i.readings)
            if (v.rule == 'naql' &&
                _ashabSilah.contains(v.riwayaId) &&
                v.description.isNotEmpty &&
                v.description != 'بالنقل' &&
                // Told whole under the words (ٱلۡـَٰٔنَ).
                !v.description.contains('ويجوز الابتداء'))
              v.description,
        })
          Text(
            ' ($d)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // The first of two sakins: what it is read with, joined.
        for (final d in {
          for (final v in i.readings)
            if (v.rule == 'first_sakin') firstSakinNote(v.description),
        })
          Text(
            ' ($d)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // Qalun's ٱلتَّوۡرَىٰةَ: its two faces, the fath preferred.
        // In a table its faces in their own column.
        for (final v in i.readings.where((v) => v.fathPreferred && !inTable))
          Text(
            ' (${v.description})',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // Told beside the word, under its chapter (وَزَادَهُۥ (بخلف)).
        for (final d in {
          for (final v in i.readings)
            // A face told beside (facesTold) in a table: its own column.
            if (v.bandNote.isNotEmpty && !(v.usulKind == toldBeside && inTable))
              v.bandNote,
        })
          Text(
            // Hafs's izhar beside the idgham told of the others: «(أبو عمرو)،
            // ولحفص الإظهار» (كٓهيعٓصٓ ذِّكۡرُ, the user, 2026-12-03).
            g.label == 'الإدغام' &&
                    d == 'بالإظهار' &&
                    i.readings
                        .where((v) => v.bandNote == d)
                        .every((v) => v.riwayaId == hafsId)
                ? '، ولحفص الإظهار'
                : ' (${_susiWithDuri(d, i) ?? _khulfOf(d, i)})',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // The ha of the pronoun with the damma: in joining only where the
        // sakin after it brings it (يُرِيهُمُ ٱللَّهُ, «وَقِفْ لِلْكُلِّ بِالْكَسْرِ»),
        // in joining and at the stop where the reader's own (عَلَيۡهُمۡ); by
        // each reader where they differ (the user, 2026-11-22).
        // Those joined to its row too (حمزة، يعقوب وخلف العاشر: «عَلَيۡهُمُ
        // ٱلۡأَوَّلِينَ»، المائدة ١٠٧; the user, 2027-01-01).
        for (final (d, readers) in _haDamirNotes([...i.readings, ...i.joined]))
          Text(
            readers == null ? ' ($d)' : ' ($d: $readers)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // The ha of the pronoun read without its silah (فِيهِ مُهَانًا، يُؤَدِّهِ):
        // «(بترك الصلة)» beside it, for every reader (the user, 2026-11-23).
        if (i.readings.any(
          (v) =>
              const {'ha_silah', 'ha_kinaya'}.contains(v.rule) &&
              RegExp('(دون|بلا) صلة').hasMatch(v.description) &&
              !v.description.contains('بخلف'),
        ))
          Text(
            ' (بترك الصلة)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // Warsh's taqlil read with another face (ذوات الياء: ٱلۡهُدَىٰ (بخلف),
        // the user, 2026-11-30); under the taqlil alone, not the naql or the
        // ibdal of the same word (وَٱلۡأُنثَىٰ، the user, 2026-12-01).
        if (g.label == 'التقليل' &&
            i.readings.any(
              (v) =>
                  v.riwayaId == 'warsh' &&
                  v.isImala &&
                  v.description.contains('بخلف'),
            ))
          Text(
            ' (بخلف)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // Warsh's lam thick or thin (فِصَالًا): «(بخلف)» beside it under
        // تغليظ اللام (the user, 2026-12-01).
        if (g.label == 'تغليظ اللام' &&
            i.readings.any(
              (v) =>
                  v.riwayaId == 'warsh' &&
                  v.rule == 'taghliz' &&
                  v.description.contains('ترقيقها'),
            ))
          Text(
            ' (بخلف)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // Warsh's ra leaned (ٱشۡتَرَىٰهُ): its ra thin with it (the user,
        // 2026-11-29).
        if (g.label == 'التقليل' &&
            i.readings.any(
              (v) =>
                  v.riwayaId == 'warsh' &&
                  v.isImala &&
                  RegExp('ر[ً-ْٰ]*۪').hasMatch(v.text),
            ))
          Text(
            ' (مع ترقيق الراء)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // Its lam thick in joining, and at the stop read with the fath alone
        // (مُصَلّٗى: «وَحُكْمُ ذَوَاتِ الْياَءِ مِنْهاَ كَهذِهِ» (362), the user,
        // 2026-11-29).
        if (i.readings.any(
          (v) => v.rule == 'taghliz' && v.description.contains('ولم يقلل'),
        ))
          Text(
            ' (وصلًا أما وقفًا فيغلظ اللام إذا فتح فقط ولم يقلل حيث لا يجتمع التغليظ مع التقليل)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // A final lam made thick in joining, both faces at the stop (يُوصَلَ،
        // فَصَلَ، ظَلَّ: «وَعِنْدَماَ يُسَكَّنُ وَقْفاً» (361), the user, 2026-11-29).
        if (i.readings.any(
          (v) => v.rule == 'taghliz' && v.description.contains('وله وقفًا'),
        ))
          Text(
            ' (وصلًا وله وقفًا الوجهان التغليظ والترقيق)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // Warsh's raa stilled in his farsh (وَنُكَفِّرْ، فَيَغْفِرْ): thin as all
        // read it (the user, 2026-12-01).
        if (g.label == 'ترقيق الراء' && _stilledRaa(i.text))
          Text(
            ' ($_stilledRaaNote)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        // Its two faces (ذِكۡرًا، سِتۡرًا، إِمۡرًا).
        if (i.readings.any((v) => v.rule == 'tarqiq' && v.usulWays.length > 1))
          Text(
            ' (بالتفخيم والترقيق)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        if (i.stopOnly &&
            !_leanedLettersTold(i) &&
            // Told with al-Susi's note (يَرَى ٱلَّذِينَ).
            !i.readings.any((v) => v.bandNote.startsWith(_susiWaslKhulf)))
          Text(
            ' (وقفًا فقط)',
            style: TextStyle(fontSize: 9 * scale, color: g.color),
          ),
        if (named)
          Text(
            ' (${readersAr(i.riwayat.toList(), const [])})',
            style: TextStyle(fontSize: 8.5 * scale, color: MushafColors.ink),
          ),
        if (i.ways.isNotEmpty)
          Text(
            ' ${fiveQiyas(i.ways) ? '$fiveQiyasLabel: ' : ''}${i.ways.join('؛ ')}',
            style: TextStyle(fontSize: 8.5 * scale, color: g.color),
          ),
      ]),
    ),
  );

  /// The notes beside a word that every word of its row shares («وقفًا فقط»،
  /// «بخلف»، «وصلًا فقط»): told once after the last word, «(وقفًا فقط
  /// للجميع)», not beside each (the user, 2026-12-31).
  static final _sharedNote = RegExp(
    r'^ \(([^()]*(?:وقفًا فقط|وصلًا فقط|بخلف)[^()]*)\)$',
  );

  static List<Widget> _withoutShared(Set<String> shared, List<Widget> all) =>
      shared.isEmpty
      ? all
      : [
          for (final w in all)
            if (!(w is Text &&
                shared.contains(_sharedNote.firstMatch(w.data ?? '')?[1])))
              w,
        ];

  /// The notes of [_sharedNote] beside [i] in its row.
  Set<String> _notesOf(_UsulGroup g, _UsulItem i, int places, bool inTable) {
    final item = _item(g, i, named: false, places: places, inTable: inTable);
    final wrap = (item as InkWell).child! as Wrap;
    return {
      for (final w in wrap.children)
        if (w is Text) ?_sharedNote.firstMatch(w.data ?? '')?[1],
    };
  }

  /// The notes all of [all] share, more than one word.
  Set<String> _sharedNotes(
    _UsulGroup g,
    List<(_UsulItem, int)> all,
    bool inTable,
  ) {
    if (all.length < 2) return const {};
    Set<String>? common;
    for (final (i, places) in all) {
      final notes = _notesOf(g, i, places, inTable);
      common = common == null ? notes : common.intersection(notes);
      if (common.isEmpty) return const {};
    }
    return common ?? const {};
  }

  Widget _sharedText(_UsulGroup g, Set<String> shared) => Text(
    shared.map((n) => ' ($n للجميع)').join(),
    style: TextStyle(fontSize: 9 * scale, color: g.color),
  );

  Widget _usulWord(_UsulItem item, Color color) {
    final style = TextStyle(
      fontFamily: 'Hafs',
      fontSize: 12 * scale,
      // Printed: less space over and under the words (the user,
      // 2026-12-28).
      height: grid ? 1.6 : null,
      color: color,
    );
    Widget text(String shown, [int? hiddenHamza]) =>
        _withHiddenHamza(shown, hiddenHamza, style);
    if (item.readings.any((v) => v.rule == 'hamza_mutatarrif') &&
        YaBelowMark.applies(item.text)) {
      return YaBelowMark(
        text: item.text,
        style: style,
        color: color,
        builder: text,
      );
    }
    final eased =
        item.replacement == null &&
            item.readings.isNotEmpty &&
            // Abu 'Amr's too, as on his page (أَوۡلِيَآءَ إِ۬نِ, the user,
            // 2026-12-01).
            (item.readings.every((v) => _easedOnHafs.contains(v.riwayaId)) ||
                // An eased hamza on the line (أَٰءِ۬نَّ): the dot in its
                // place, not over it (the user, 2026-11-29).
                RegExp('ء[َُِ]?۬').hasMatch(item.text))
        ? _usulEasedDot(item)
        : null;
    if (eased != null) {
      final (shown, offset, hamza) = eased;
      return HamzaReplacementMark(
        text: shown,
        offset: offset,
        originalHamza: hamza,
        letter: '',
        style: style,
        color: color,
        builder: text,
      );
    }
    if (item.replacement == null) {
      return text(
        item.readings.any(_spacedImala)
            ? spacedImalaSigns(item.text)
            : item.text,
      );
    }
    final start = item.text.lastIndexOf(' ') + 1;
    final tasheel = item.replacement!.isEmpty;
    final second =
        tasheel && !item.readings.any((v) => v.rule == 'tasheel_pair');
    var markedText = item.text;
    final hafs = lettersOf(item.ayah.words[item.word]);
    // The hamza replaced is not always the first letter (لِأَهَبَ).
    final h = tasheel
        ? (second ? 1 : 0)
        : _hamzaLetter(item.ayah.words[item.word]);
    final before = lettersOf(item.text.substring(start)).take(h).join().length;
    if (!tasheel &&
        item.readings.any(
          (v) => const {'ruways', 'rawh'}.contains(v.riwayaId),
        )) {
      // Keep the original alif/ya/waw seat; the circled letter replaces its
      // hamza rather than adding a second, full-size replacement letter.
      markedText = markedText.replaceRange(
        start + before,
        start + before + 1,
        hafs[h][0],
      );
    }
    // Hafs reading the word with one hamza (إِنَّ for Ruways's «أَءِ۬نَّ»):
    // the reader's own hamza there (the user, 2026-11-29).
    final own = lettersOf(item.text.substring(start)).elementAtOrNull(h);
    return HamzaReplacementMark(
      text: markedText,
      originalHamza: h < hafs.length && RegExp('^[ءأإآؤئ]').hasMatch(hafs[h])
          ? hafs[h]
          : own ?? hafs.last,
      offset: start + before,
      letter: item.replacement!,
      style: style,
      color: color,
      builder: text,
    );
  }
}

class _HameshBox extends StatelessWidget {
  const _HameshBox({
    required this.title,
    required this.entries,
    required this.onTap,
    this.columns = 1,
  });

  final String title;
  final List<HameshEntry> entries;
  final NoteTap onTap;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      decoration: BoxDecoration(
        color: MushafColors.goldLight.withAlpha(60),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: MushafColors.gold.withAlpha(160)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: MushafColors.green,
            ),
          ),
          Divider(height: 8, color: MushafColors.gold.withAlpha(160)),
          LayoutBuilder(
            builder: (context, c) => Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final e in entries)
                  SizedBox(
                    width: (c.maxWidth - 8 * (columns - 1)) / columns,
                    child: _EntryView(entry: e, onTap: onTap, compact: true),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One note: the Hafs word in its colour, then who reads it how, in the
/// riwaya's own font, with a short description ("بالتاء", "بضم الهاء", ...).
/// Readings that are the same for several riwayat / qiraat share one line.
class _EntryView extends StatelessWidget {
  const _EntryView({
    required this.entry,
    required this.onTap,
    required this.compact,
    this.scale = 1,
    this.surahNames,
    this.below = false,
  });

  /// The bayts under the readers, the whole width, not beside them
  /// (printed, the user, 2026-12-18).
  final bool below;

  final HameshEntry entry;
  final NoteTap onTap;
  final bool compact;
  final double scale;

  /// Given in the lamp: each reading's bayts, its evidence boxed, under its
  /// description (the user, 2026-12-01).
  final List<String>? surahNames;

  /// The bayts of [g]'s readings, those who read as Hafs too (مَٰلِكِ: عاصم
  /// والكسائي ويعقوب وخلف; the user, 2026-12-08), or nothing.
  /// None now: all of them in the cells under the table (the user,
  /// 2026-12-14).
  Widget? _evidence(_Reading g, HameshEntry e, double size) => null;

  /// The bayts of [variants] shown as [rows]: each under the readers it names
  /// alone, by a ramz or a name, none with «من الضد» under the rest; those
  /// naming none once under all the farsh (the user, 2026-12-09).
  Widget? _evidenceOf(
    Iterable<Variant> variants,
    HameshEntry e,
    double size,
    EvidenceRows rows, {
    bool byPoem = false,
  }) {
    final names = surahNames;
    if (names == null) return null;
    final readings = [
      for (final v in variants)
        // Hafs's own where he has two ways: «وَفي الرُّومِ صِفْ عَنْ خُلْفِ فَصْلٍ»
        // (الروم ٥٤; the user, 2026-12-09).
        if (v.riwayaId != hafsId ||
            v.count == 1 && hafsWaysAt(v.surah, v.ayah, v.word) != null)
          v,
    ];
    if (readings.isEmpty) return null;
    final word = e.ayah.words
        .sublist(e.word, e.word + e.readings.first.count)
        .join(' ');
    final ids = {for (final v in readings) v.riwayaId};
    final places = [
      for (final v in e.placeReadings ?? const <Variant>[])
        if (ids.contains(v.riwayaId)) v,
    ];
    return ReadingEvidence(
      readings: places.isEmpty ? readings : places,
      mergeCuts: places.isNotEmpty,
      placeOf: places.isEmpty
          ? null
          : (v) => (
              e.ayah.words.sublist(v.word, v.word + v.count).join(' '),
              e.ayah.words.skip(v.word + v.count).toList(),
            ),
      word: word,
      surahNames: names,
      after: e.ayah.words.skip(e.word + e.readings.first.count).toList(),
      fontSize: size,
      rows: rows,
      byPoem: byPoem,
      // Printed: all its bayts, five at most.
      printed: below,
    );
  }

  @override
  Widget build(BuildContext context) {
    // In the hamesh, the lamp over a note tells its word as over the word
    // in the page: its readings and their evidence (the user, 2026-12-15).
    if (surahNames == null) {
      return MetaData(
        metaData: WordTag(entry.ayah, entry.word),
        behavior: HitTestBehavior.translucent,
        child: _build(context),
      );
    }
    return _build(context);
  }

  /// A note under a farsh, by its place (the user, 2027-01-02).
  static const _farshNotes = {
    '6:90:5': 'ملحوظة: تثبت الهاء في «ٱقۡتَدِهۡ» لجميع القراء وقفًا',
  };

  Widget _build(BuildContext context) {
    final note =
        _farshNotes['${entry.ayah.surah}:${entry.ayah.number}:${entry.word}'];
    final built = _built(context);
    if (note == null) return built;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        built,
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 4 * scale, vertical: 2),
          child: Text(
            note,
            key: ValueKey(
              'farsh-note:${entry.ayah.surah}:${entry.ayah.number}',
            ),
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontSize: (compact ? 7.5 : 10) * scale,
              height: 1.3,
              color: MushafColors.rule,
            ),
          ),
        ),
      ],
    );
  }

  Widget _built(BuildContext context) {
    final shared = _evidenceOf(
      entry.readings,
      entry,
      // Printed: the farsh's bayts smaller, the rest of the page larger
      // (the user, 2026-12-27).
      (compact ? 7.5 : 10) * scale * (below ? 0.8 : 1),
      EvidenceRows.all,
      // A cell of each poem's bayts under the readers, all the readers'
      // (the user, 2026-12-14).
      byPoem: true,
    );
    if (shared == null) return _body(context);
    // The bayts in a column of their own beside the readers and their
    // descriptions, as tall as they (the user, 2026-12-14).
    final side = BorderSide(
      color: MushafColors.gold.withAlpha(220),
      width: 0.8,
    );
    // Its row as tall as the taller of the two, the bayts' column growing
    // with the eye or the explanation opened in it (the user, 2026-12-15).
    if (below) {
      // A column, not a one-column table: the table's border failed its
      // assertion where the bayts' row came out empty (page 49).
      return _noteLine(
        DecoratedBox(
          decoration: BoxDecoration(border: Border.fromBorderSide(side)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _body(context, line: false),
              DecoratedBox(
                decoration: BoxDecoration(border: Border(top: side)),
                child: KeyedSubtree(
                  key: const ValueKey('lamp-evidence-column'),
                  child: shared,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return _noteLine(
      Table(
        columnWidths: const {0: FlexColumnWidth(5), 1: FlexColumnWidth(4)},
        border: TableBorder.all(color: side.color, width: side.width),
        children: [
          TableRow(
            children: [
              _body(context, line: false),
              KeyedSubtree(
                key: const ValueKey('lamp-evidence-column'),
                child: shared,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, {bool line = true}) {
    final e = entry;
    final label = TextStyle(
      fontSize: (compact ? 7.5 : 10) * scale,
      height: 1.3,
      color: MushafColors.ink,
    );
    // The Hafs word of the note, and the riwaya's reading larger, to read
    // at a glance.
    final quran = (compact ? 10.5 : 13.0) * scale;
    final reading = (compact ? 14.0 : 17.0) * scale;
    // Confirmed by the certified source (التسهيل).
    final certified = e.readings.every((v) => v.certified);
    final tick = TextSpan(
      text: ' ✓',
      style: TextStyle(
        fontSize: quran * 0.8,
        color: MushafColors.green,
        fontWeight: FontWeight.bold,
      ),
    );
    return InkWell(
      key: ValueKey(
        'margin-reference:${e.ayah.surah}:${e.ayah.number}:${e.word}',
      ),
      onTap: () => onTap(e.ayah, e.word),
      child: (line ? _noteLine : (Widget w) => w)(
        (below
            ? (Widget w) => _withAyah(e, reading * 1.4, w)
            : (Widget w) => w)(
          LayoutBuilder(
            builder: (context, box) =>
                box.maxWidth >= _tableMinWidth &&
                    e.readings.every(
                      (v) => usulUnifiedRiwayat.contains(v.riwayaId),
                    )
                ? _table(
                    e,
                    certified ? tick : null,
                    label,
                    reading * 0.85,
                    framed: line,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, g) in _readings(
                        e.readings,
                        e.ayah.words
                            .sublist(e.word, e.word + e.readings.first.count)
                            .join(' '),
                      ).indexed) ...[
                        // A faint line between the readers of one word
                        // (ابن وردان … / ابن جماز …).
                        if (i > 0)
                          Divider(
                            height: 4,
                            thickness: .4,
                            color: MushafColors.gold.withAlpha(90),
                          ),
                        // The line tapped: its readers' evidence alone.
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onTap(e.ayah, e.word, {
                            for (final v in g.variants) v.riwayaId,
                          }),
                          child: Text.rich(
                            textAlign: TextAlign.start,
                            TextSpan(
                              children: [
                                for (var i = 0; i < g.names.length; i++)
                                  TextSpan(
                                    text: i == 0
                                        ? g.names[i].$1
                                        : ' و${g.names[i].$1}',
                                    style: label.copyWith(
                                      color: g.names[i].$2,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                TextSpan(text: ': ', style: label),
                                if (g.text.isNotEmpty ||
                                    g.description.isEmpty ||
                                    g.imala) ...[
                                  _wordSpan(g, e, reading),
                                  ?_ayahSpan(
                                    e,
                                    label,
                                    ayah: !below,
                                    size: reading,
                                  ),
                                  // Right after the word (إِبۡرَٰهَٰمَ (جميعًا), the
                                  // user, 2026-11-21).
                                  ?_togetherSpan(e, label),
                                ],
                                if (!(g.text.isNotEmpty ||
                                    g.description.isEmpty ||
                                    g.imala))
                                  ?_ayahSpan(
                                    e,
                                    label,
                                    ayah: !below,
                                    size: reading,
                                    word: true,
                                  ),
                                if (g.description.isNotEmpty)
                                  _descriptionSpan(
                                    g.description,
                                    label.copyWith(color: MushafColors.frame),
                                    quran,
                                  ),
                                if (!(g.text.isNotEmpty ||
                                    g.description.isEmpty ||
                                    g.imala))
                                  ?_togetherSpan(e, label),
                                if (certified) tick,
                              ],
                            ),
                          ),
                        ),
                        ?_evidence(g, e, label.fontSize!),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  /// « - آية ٤٨» of a word on the page again in another ayah, null else.
  /// The word twice in its ayah: the word after it, in ink, not «(الأولى)»
  /// (إِن صَدُّوكُمۡ، المائدة ٢; the user, 2026-12-28); with Hafs's word
  /// before it where the row draws none ([word]).
  static InlineSpan? _ayahSpan(
    HameshEntry e,
    TextStyle label, {
    bool ayah = true,
    double? size,
    bool word = false,
  }) {
    final next = e.placeInAyah == null ? null : e.nextInAyah;
    final place = next == null ? e.placeInAyah : null;
    if (!(ayah && e.ayahTold) && place == null && next == null) return null;
    final ink = TextStyle(
      fontFamily: 'Hafs',
      fontSize: size ?? label.fontSize,
      color: MushafColors.ink,
    );
    return TextSpan(
      children: [
        if (next != null)
          TextSpan(
            text: word ? '${e.ayah.words[e.word]} $next' : ' $next',
            style: ink,
          ),
        TextSpan(
          text: [
            if (place != null) ' ($place)',
            if (ayah && e.ayahTold) ' - آية ${arabicDigits(e.ayah.number)}',
            ' ',
          ].join(),
          style: label.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  /// Printed: the note's readings beside a cell of its own with the
  /// ayah's number in its circle, as on the page (the user, 2026-12-19).
  static Widget _withAyah(HameshEntry e, double size, Widget note) => Table(
    columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth()},
    border: TableBorder(
      verticalInside: _tableBorder.top,
      left: _tableBorder.top,
      right: _tableBorder.top,
    ),
    children: [
      TableRow(
        children: [
          TableCell(
            verticalAlignment: TableCellVerticalAlignment.middle,
            child: Padding(
              key: const ValueKey('print-farsh-ayah'),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                arabicDigits(e.ayah.number),
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Hafs',
                  fontSize: size,
                  height: 1.2,
                  color: MushafColors.ink,
                ),
              ),
            ),
          ),
          note,
        ],
      ),
    ],
  );

  /// «(معًا)» or «(جميعًا)» of a note told for several places, null for one.
  static InlineSpan? _togetherSpan(HameshEntry e, TextStyle label) =>
      e.together > 1
      ? TextSpan(
          text: '${togetherNote(e.together)} ',
          style: label.copyWith(fontWeight: FontWeight.w600),
        )
      : null;

  /// The line under a note, parting it from the next place: plainer than the
  /// faint one between the readers of one word.
  // Drawn down to its column's foot when printed: its rule kept under its
  // words, not at the foot, the room below left blank (the user, 2026-12-27:
  // «لماذا يوجد خط زيادة تحت هذا الفرش»).
  static Widget _noteLine(Widget note) => Align(
    alignment: AlignmentDirectional.topCenter,
    heightFactor: 1,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: 3),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: MushafColors.gold, width: 1.4),
        ),
      ),
      child: note,
    ),
  );

  /// A verified reader's farsh: the word, the reader and the reading.
  Widget _table(
    HameshEntry e,
    InlineSpan? tick,
    TextStyle label,
    double reading, {
    bool framed = true,
  }) {
    // A row tapped: its readers' evidence alone (the user, 2026-12-04).
    Widget cell(_Reading g, Widget child) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () =>
          onTap(e.ayah, e.word, {for (final v in g.variants) v.riwayaId}),
      child: Padding(padding: _cellPadding, child: child),
    );
    return Table(
      // Printed, the readers one after another, near half the width at
      // most, not a reader to a line (the ten: a tall row of names).
      columnWidths: below
          ? const {
              0: MinColumnWidth(
                IntrinsicColumnWidth(),
                FractionColumnWidth(0.45),
              ),
              1: FlexColumnWidth(),
            }
          : const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth()},
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      // Its frame the lamp's where the bayts' column is beside it.
      border: framed
          ? _tableBorder
          : TableBorder(
              horizontalInside: _tableBorder.horizontalInside,
              verticalInside: _tableBorder.verticalInside,
              bottom: _tableBorder.bottom,
            ),
      children: [
        for (final g in _readings(
          e.readings,
          e.ayah.words
              .sublist(e.word, e.word + e.readings.first.count)
              .join(' '),
        ))
          TableRow(
            children: [
              cell(
                g,
                Text.rich(
                  TextSpan(
                    children: [
                      for (var i = 0; i < g.names.length; i++)
                        TextSpan(
                          // A reader to a line: the column as wide as one
                          // name, the word beside it whole (ٱلۡمَيۡتَةَ).
                          // Printed: each name whole on its line (the
                          // user, 2026-12-27).
                          text: i == 0
                              ? (below
                                    ? _wholeNames(g.names[i].$1)
                                    : g.names[i].$1)
                              : '${below ? '، ' : '\n'}${below ? _wholeNames(g.names[i].$1) : g.names[i].$1}',
                          style: label.copyWith(
                            color: g.names[i].$2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              cell(
                g,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          if (g.text.isNotEmpty ||
                              g.description.isEmpty ||
                              g.imala) ...[
                            _wordSpan(g, e, reading),
                            ?_ayahSpan(e, label, ayah: !below, size: reading),
                            ?_togetherSpan(e, label),
                          ],
                          if (!(g.text.isNotEmpty ||
                              g.description.isEmpty ||
                              g.imala))
                            ?_ayahSpan(
                              e,
                              label,
                              ayah: !below,
                              size: reading,
                              word: true,
                            ),
                          if (g.description.isNotEmpty)
                            _descriptionSpan(
                              g.description,
                              label.copyWith(color: MushafColors.frame),
                              reading * 13 / 17,
                            ),
                          if (!(g.text.isNotEmpty ||
                              g.description.isEmpty ||
                              g.imala))
                            ?_togetherSpan(e, label),
                          ?tick,
                        ],
                      ),
                    ),
                    ?_evidence(g, e, label.fontSize!),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  /// A reading's description, the vowelled word it quotes («يَٰحَسۡرَتَٰٓيۡ»)
  /// in the mushaf's font, its marks in their places.
  static InlineSpan _descriptionSpan(
    String text,
    TextStyle style,
    double size,
  ) {
    // Its faces each on a line of their own (\n before them: «ٱلۡأُولَىٰ» بضم
    // الهمزة / و«ٱلُولَىٰ» بضم اللام), as wide as the note.
    final lines = text.split('\n');
    if (lines.length == 1) return _quotedSpan(text, style, size);
    return TextSpan(
      children: [
        _quotedSpan(lines.first, style, size),
        for (final line in lines.skip(1))
          WidgetSpan(
            child: SizedBox(
              width: double.infinity,
              child: Text.rich(
                _quotedSpan(line, style, size),
                textAlign: TextAlign.start,
              ),
            ),
          ),
      ],
    );
  }

  static InlineSpan _quotedSpan(String text, TextStyle style, double size) {
    final quoted = RegExp('«([^»]*[ً-ْٰۖ-ۭ][^»]*)»');
    final parts = <InlineSpan>[];
    var at = 0;
    for (final m in quoted.allMatches(text)) {
      var before = text.substring(at, m.start).replaceAll(RegExp(r' +$'), '');
      // «و» and «بـ» go with the word they lead (و«ٱلُولَىٰ»), never left at
      // a line's end beside the word before.
      final lead = RegExp(r'(?:^|(?<=[\s،:]))(و|بـ)$').firstMatch(before)?[1];
      if (lead != null) {
        before = before
            .substring(0, before.length - lead.length)
            .replaceAll(RegExp(r' +$'), '');
      }
      // A face of its own line (\n before it) starts without a space.
      final space = before.isEmpty || before.endsWith('\n') ? '' : ' ';
      parts.add(TextSpan(text: before));
      // The quotes with the word, never parted from it at a line's end.
      final word = m[1]!;
      final hafs = TextStyle(
        fontFamily: 'Hafs',
        fontSize: size,
        color: style.color,
      );
      parts.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$space${lead ?? ''}«', style: style),
              // The font's line is tall for its marks: the word in a box
              // no taller than its letters, its marks overflowing it.
              Align(
                widthFactor: 1,
                heightFactor: .85,
                alignment: Alignment.bottomCenter,
                child: QuranWordText(word, style: hafs),
              ),
              Text('»', style: style),
            ],
          ),
        ),
      );
      at = m.end;
    }
    if (parts.isEmpty) return TextSpan(text: ' $text', style: style);
    parts.add(TextSpan(text: text.substring(at)));
    return TextSpan(
      style: style,
      children: [
        const TextSpan(text: ' '),
        ...parts,
      ],
    );
  }

  InlineSpan _wordSpan(_Reading g, HameshEntry e, double size) {
    final text = g.text.isNotEmpty
        ? g.text
        : g.imala
        ? withImalaSign(e.hafs)
        : '(بحذفها)';
    final style = TextStyle(
      fontFamily: g.font,
      fontSize: size,
      color: g.imala
          ? MushafColors.green
          : g.names.length == 1
          ? g.names.single.$2
          : MushafColors.multi,
    );
    // Two places told in one row ([_joined]): the dash between them in a
    // plain font, the mushaf's having none (the user, 2026-12-30).
    if (text.contains(' - ')) {
      final parts = text.split(' - ');
      bool drawn(String part) =>
          g.font == 'Hafs' && HafsFontMarks.needsAdjustment(part);
      final dashStyle = TextStyle(fontSize: style.fontSize, color: style.color);
      // Words drawn as widgets side by side are laid left to right in the
      // line: all the places in one right-to-left wrap, kept in their order
      // (المائدة ٤٥; the user, 2026-12-31).
      if (parts.where(drawn).length > 1) {
        return WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Wrap(
            textDirection: TextDirection.rtl,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              for (final (i, part) in parts.indexed)
                Text.rich(
                  TextSpan(
                    children: [
                      drawn(part)
                          ? WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: QuranWordText(part, style: style),
                            )
                          : TextSpan(
                              text: g.font == 'Hafs'
                                  ? hafsDrawable(part)
                                  : part,
                              style: style,
                            ),
                      if (i < parts.length - 1)
                        TextSpan(text: ' - ', style: dashStyle),
                    ],
                  ),
                  textDirection: TextDirection.rtl,
                ),
            ],
          ),
        );
      }
      return TextSpan(
        children: [
          for (final (i, part) in parts.indexed) ...[
            if (i > 0) TextSpan(text: ' - ', style: dashStyle),
            drawn(part)
                ? WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: QuranWordText(part, style: style),
                  )
                : TextSpan(
                    text: g.font == 'Hafs' ? hafsDrawable(part) : part,
                    style: style,
                  ),
          ],
        ],
      );
    }
    // Ashab al-Silah's eased hamza with the tasheel dot, as on the page.
    final ashab = [
      for (final v in e.readings)
        // Abu 'Amr's too (the user, 2026-12-01).
        if (_easedOnHafs.contains(v.riwayaId) &&
            (v.marginText.isNotEmpty ? v.marginText : v.text) == g.text)
          v,
    ];
    // The second hamza of two words changed (ٱلشُّهَدَآءِ أَن for Warsh and
    // Ruways): Hafs's word, its hamza's place a circled letter, as on the
    // page, not the reader's spelling (the user, 2026-12-16).
    final changed =
        g.variants.isNotEmpty &&
            g.variants.first.circledHamza.isNotEmpty &&
            g.variants.every(
              (v) => v.circledHamza == g.variants.first.circledHamza,
            )
        ? g.variants.first.circledHamza
        : null;
    final hafsWord = e.ayah.words[e.word];
    final at = hafsWord.indexOf(RegExp('[ءأإؤئ]'));
    if (changed != null && at >= 0) {
      final hafsStyle = style.copyWith(fontFamily: 'Hafs');
      return WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: HamzaReplacementMark(
          text: hafsWord,
          offset: at,
          originalHamza: hafsWord[at],
          letter: changed,
          style: hafsStyle,
          color: hafsStyle.color!,
          builder: (shown, hidden) =>
              _withHiddenHamza(shown, hidden, hafsStyle),
        ),
      );
    }
    final dot = g.font == 'Hafs' && ashab.isNotEmpty
        ? _easedDotIn(text, e.ayah, ashab.first.word, ashab, from: e.word)
        : null;
    if (dot != null) {
      final (shown, offset, hamza) = dot;
      return WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: HamzaReplacementMark(
          text: shown,
          offset: offset,
          originalHamza: hamza,
          letter: '',
          style: style,
          color: style.color!,
          builder: (shown, hidden) => _withHiddenHamza(shown, hidden, style),
        ),
      );
    }
    if (g.font == 'Hafs' && HafsFontMarks.needsAdjustment(text)) {
      return WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: QuranWordText(text, style: style),
      );
    }
    return TextSpan(
      text: g.font == 'Hafs' ? hafsDrawable(text) : text,
      style: style,
    );
  }

  /// Who reads what: a qiraa by its name ("نافع") when both its riwayat
  /// read alike, otherwise each riwaya ("ورش عن نافع"); qiraat with the same
  /// reading share one line ("نافع وابن كثير: مَلِكِ").
  static List<_Reading> _readings(List<Variant> all, String baseline) {
    // A reader's note of the word (the faces of beginning with ٱلۡأُولَىٰ)
    // told on his own line, not a line of its own.
    final notes = [
      for (final v in all)
        if (v.rule == 'note') v,
    ];
    final vs = notes.isEmpty
        ? all
        : [
            for (final v in all)
              if (v.rule != 'note') v,
          ];
    final byRiwaya = <String, _Reading>{};
    final out = <_Reading>[];
    void add(String name, Color color, String font, Variant v) {
      final key = readingVariantKey(v, baseline: baseline, usulFree: true);
      // The farsh without the sakt drawn on it (فِتۡنَتَهُمۡۜ, the user,
      // 2026-11-30): told under its own usul.
      // Nor the silah of the mim (فَنُوَفِّيهِمُۥ): told in its usul, the
      // readers of the farsh one line (the user, 2026-12-19).
      final text = withoutFarshSakt(
        v.marginText.isNotEmpty ? v.marginText : v.text,
      ).replaceAll(RegExp('مُۥٓ?(?=[ۖ-ۜ]*( |\$))'), 'مۡ');
      // A farsh read alike but for the silah of the ha (نَنكُسۡهُ، ولابن كثير
      // بالصلة): one line, the silah told of its readers.
      final bare = withoutHaSilah(text);
      // Read alike but for a hamza changed into its letter (Warsh's and Abu
      // Ja'far's «يُوَدِّهِۦ»، آل عمران ٧٥): one line, «ولورش بإبدال الهمزة»
      // (the user, 2026-12-25).
      String unIbdal(String t) => withoutHaSilah(t)
          .replaceAll('\u06EC', '')
          // The still hamza's sukun gone with it (نُؤۡتِيهِ، نُوتِيهِ؛ النساء
          // ١١٤, the user, 2026-12-31).
          .replaceAll(RegExp('(?<=[ؤئ])[\u06E1\u0652]'), '')
          .replaceAll('ؤ', 'و')
          .replaceAll('ئ', 'ي')
          // The shadda before its vowel or after it, alike.
          .replaceAllMapped(
            RegExp('([\u064B-\u0650])\u0651'),
            (m) => '\u0651${m[1]}',
          );
      bool hamzaOnly(_Reading g) =>
          withoutHaSilah(g.text) != bare && unIbdal(g.text) == unIbdal(text);
      // Joined by the hamza alone where one side changes it by his ibdal:
      // Hafs's «هُزُوٗا» a reading of its own, not «هُزُؤٗا» without its hamza
      // (المائدة ٥٧; the user, 2027-01-01).
      bool hamzaJoin(_Reading g) =>
          hamzaOnly(g) &&
          (_ibdalReaders.contains(v.riwayaId) ||
              g.variants.every((o) => _ibdalReaders.contains(o.riwayaId)));
      final hamzas = RegExp('[ؤئ]');
      // Two faces by khulf (al-Bazzi's لَأُقۡسِمُ) are not the one of another.
      bool sameFaces(_Reading g) =>
          !(g.description.startsWith('بخلف') || _brief(v).startsWith('بخلف')) ||
          g.description == _brief(v);
      // Read «دون صلة» told so (قالون ويعقوب في «نُؤۡتِهِۦ»، آل عمران ١٤٥): the
      // silah's readers a line of their own (the user, 2026-12-29).
      bool silahApart(_Reading g) =>
          (bare != text && g.description.contains(_withoutSilahWords)) ||
          (_brief(v).contains(_withoutSilahWords) &&
              withoutHaSilah(g.text) != g.text);
      final same =
          out
              .where((g) => g.key == key && sameFaces(g) && !silahApart(g))
              .firstOrNull ??
          out
              .where(
                (g) =>
                    !g.imala &&
                    !v.isImala &&
                    (g.font == font || hamzaJoin(g)) &&
                    g.text != text &&
                    (withoutHaSilah(g.text) == bare || hamzaJoin(g)) &&
                    // Two faces of one riwaya, the silah one of them, apart
                    // from Hafs's (al-Duri's «يَرۡضَهُۥ», الزمر ٧, the user,
                    // 2026-12-07).
                    !g.description.startsWith('بوجهين') &&
                    !_brief(v).startsWith('بوجهين') &&
                    !silahApart(g) &&
                    (hamzaJoin(g) ||
                        g.description.isEmpty ||
                        _brief(v).isEmpty ||
                        g.description == _brief(v)),
              )
              .firstOrNull;
      final group =
          same ??
          _Reading(
            [],
            font,
            v.marginText.isNotEmpty
                ? text
                : _spacedImala(v)
                ? spacedImalaSigns(text)
                : text,
            _brief(v),
            key,
            imala: v.isImala,
          );
      if (same == null) out.add(group);
      // The line first opened by one who changes the hamza (Warsh's
      // «نُوتِهِۦ»، آل عمران ١٤٥): the hamza's word shown, his ibdal told (the
      // user, 2026-12-29).
      if (same != null &&
          same.silah.isNotEmpty &&
          same.ibdal.isEmpty &&
          hamzas.allMatches(text).length >
              hamzas.allMatches(same.text).length &&
          unIbdal(text).replaceAll('\u06E1', '') ==
              unIbdal(same.text).replaceAll('\u06E1', '')) {
        same.ibdal.addAll([for (final n in same.names) n.$1]);
        same.text = text;
      }
      // The first told without one (al-Bazzi's ta, told in the usul): the
      // wording of another read alike (لَآ تَّنَاصَرُونَ «بتشديد التاء»).
      if (group.description.isEmpty) group.description = _brief(v);
      group.names.add((name, color));
      // Only a reader of the ibdal: Hafs's «هُزُوٗا» without the hamza a
      // reading of its own, a line apart (المائدة ٥٧; the user, 2027-01-01).
      if (same != null &&
          _ibdalReaders.contains(v.riwayaId) &&
          hamzaOnly(same) &&
          hamzas.allMatches(text).length <
              hamzas.allMatches(same.text).length) {
        group.ibdal.add(name);
      }
      group.variants.add(v);
      byRiwaya[v.riwayaId] = group;
      if (bare != text) {
        group.silah.add(name);
      } else {
        group.withoutSilah = true;
      }
    }

    for (final q in qiraat) {
      // A riwaya's reading told twice, its own row and the comparison's
      // («دَكًّا» of Qalun, الكهف ٩٨): once (the user, 2026-12-19).
      final told = <String>{};
      final mine = [
        for (final r in q.riwayat)
          for (final v in vs)
            if (v.riwayaId == r.id &&
                told.add(
                  '${r.id}|${readingVariantKey(v, baseline: baseline, usulFree: true)}',
                ))
              (r, v),
      ];
      if (mine.isEmpty) continue;
      final sameReading =
          mine.length == q.riwayat.length &&
          mine.every(
            (m) =>
                readingVariantKey(m.$2, baseline: baseline, usulFree: true) ==
                    readingVariantKey(
                      mine.first.$2,
                      baseline: baseline,
                      usulFree: true,
                    ) &&
                // Al-Bazzi's two faces, Qunbul's one (لَأُقۡسِمُ): apart.
                (_brief(m.$2).startsWith('بخلف') ||
                        _brief(mine.first.$2).startsWith('بخلف')
                    ? _brief(m.$2) == _brief(mine.first.$2)
                    : true) &&
                // Qalun's «دون صلة», Warsh's silah (نُؤۡتِهِۦ، آل عمران ١٤٥):
                // apart (the user, 2026-12-29).
                _brief(m.$2).contains(_withoutSilahWords) ==
                    _brief(mine.first.$2).contains(_withoutSilahWords) &&
                // Warsh's hamza changed, Qalun's kept (نُوتِيهِ، نُؤۡتِيهِ؛ النساء
                // ١١٤): apart, his ibdal told (the user, 2026-12-31).
                RegExp('[ؤئ]').allMatches(m.$2.text).length ==
                    RegExp('[ؤئ]').allMatches(mine.first.$2.text).length,
          );
      // Read alike but one of the two with a dispute (Ibn Amir's
      // «إِبۡرَٰهَٰمَ»: هشام، وابن ذكوان بخلف عنه): one line, the dispute told of
      // its riwaya (the user, 2026-11-21).
      const khulf = '، بخلف عنه';
      final disputed =
          !sameReading &&
              mine.length == 2 &&
              q.riwayat.length == 2 &&
              mine[0].$2.text == mine[1].$2.text &&
              mine[0].$2.text.isNotEmpty
          ? mine
                .where(
                  (m) =>
                      _brief(m.$2).endsWith(khulf) &&
                      mine.any(
                        (o) =>
                            o != m && '${_brief(o.$2)}$khulf' == _brief(m.$2),
                      ),
                )
                .firstOrNull
          : null;
      if (disputed != null) {
        final (r, v) = disputed;
        add(q.shortAr, q.color, r.fontFamily ?? 'Hafs', v);
        final group = byRiwaya[v.riwayaId]!;
        final brief = _brief(v);
        group.description =
            '${brief.substring(0, brief.length - khulf.length)}، بخلف عن ${r.nameAr}';
        for (final (_, o) in mine) {
          byRiwaya[o.riwayaId] = group;
        }
      } else if (sameReading) {
        final (r, v) = mine.first;
        add(q.shortAr, q.color, r.fontFamily ?? 'Hafs', v);
        for (final (_, o) in mine) {
          byRiwaya[o.riwayaId] = byRiwaya[v.riwayaId]!;
        }
      } else {
        for (final (r, v) in mine) {
          add(
            '${r.nameAr} عن ${_genitive(q.shortAr)}',
            q.color,
            r.fontFamily ?? 'Hafs',
            v,
          );
        }
      }
    }
    // Read alike but for the silah of the ha (عَمِلَتۡهُ، ولابن كثير بالصلة):
    // the word as the others read it, the silah told of its readers.
    for (final g in out) {
      if (g.silah.isEmpty || !g.withoutSilah) continue;
      g.text = withoutHaSilah(g.text);
      g.description = [
        if (g.description.isNotEmpty) g.description,
        // «ولابن كثير»، «وللدوري» (the lam with the al of the name).
        'و${[for (final n in g.silah) n.startsWith('ال') ? 'ل${n.substring(1)}' : 'ل$n'].join(' و')} بالصلة',
      ].join('، ');
    }
    // The silah's line beside a line told «دون صلة»: «بكسر الهاء مع الصلة».
    for (final g in out) {
      if (g.silah.isEmpty ||
          g.withoutSilah ||
          (g.description.isNotEmpty && g.description != 'كقراءة حفص')) {
        continue;
      }
      final bare = withoutHaSilah(g.text);
      if (out.any(
        (o) =>
            o != g &&
            o.description.contains(_withoutSilahWords) &&
            withoutHaSilah(o.text).replaceAll('\u06E1', '') ==
                bare.replaceAll('\u06E1', ''),
      )) {
        g.description = 'بكسر الهاء مع الصلة';
      }
    }
    // The hamza changed into its letter, told of its readers.
    for (final g in out) {
      if (g.ibdal.isEmpty) continue;
      // Joined to the ibdal told already: «وبإبدال الهمزة واوًا لورش والسوسي
      // وأبي جعفر» (نُوتِيهِمۡ، النساء ١٥٢; the user, 2026-12-31).
      if (RegExp(r'، وبإبدال الهمزة[^،]* ل[^،]+$').hasMatch(g.description)) {
        g.description =
            '${g.description} و${[for (final n in g.ibdal) _genitive(n.split(' عن ').first)].join(' و')}';
        continue;
      }
      g.description = [
        if (g.description.isNotEmpty) g.description,
        // «بكسر الهاء مع الصلة، والإبدال لورش» (نُؤۡتِهِۦ، the user,
        // 2026-12-29).
        // The lam once, «للسوسي» for «ال»: «ولورش والسوسي وأبي جعفر بإبدال
        // الهمزة واوًا» (the user, 2026-12-31).
        g.description == 'بكسر الهاء مع الصلة'
            ? 'والإبدال ${_toNames(g.ibdal)}'
            : 'و${_toNames(g.ibdal)} بإبدال الهمزة${_ibdalLetter(g.text)}',
      ].join('، ');
    }
    // The notes on their readers' lines, once for a line of two riwayat
    // (أبو عمرو); a reader without a line here keeps his note apart.
    final told = <_Reading>{};
    for (final v in notes) {
      final group = byRiwaya[v.riwayaId];
      if (group == null) {
        final q = qiraaOf(v.riwayaId);
        final apart = _Reading(
          [
            (
              '${riwayaById(v.riwayaId).nameAr} عن ${_genitive(q.shortAr)}',
              q.color,
            ),
          ],
          'Hafs',
          v.text,
          _brief(v),
          'note:${v.riwayaId}',
        );
        out.add(apart);
      } else if (told.add(group) && !group.description.contains(_brief(v))) {
        group.description = [
          if (group.description.isNotEmpty) group.description,
          _brief(v).replaceFirst(RegExp('^و'), ''),
        ].join('، و');
      }
    }
    return out;
  }

  /// "عن أبو عمرو" → "عن أبي عمرو".
  /// «لورش والسوسي وأبي جعفر»: the lam on the first alone.
  static String _toNames(Iterable<String> riwayat) {
    final names = [for (final n in riwayat) _genitive(n.split(' عن ').first)];
    final first = names.first.startsWith('ال')
        ? 'ل${names.first.substring(1)}'
        : 'ل${names.first}';
    return [first, ...names.skip(1)].join(' و');
  }

  /// The letter a still hamza of [text] is changed to: « واوًا».
  static String _ibdalLetter(String text) =>
      switch (RegExp('[ؤئأ](?=[ْۡ])').firstMatch(text)?[0]) {
        'ؤ' => ' واوًا',
        'ئ' => ' ياءً',
        'أ' => ' ألفًا',
        _ => '',
      };

  static String _genitive(String name) =>
      name.startsWith('أبو ') ? 'أبي ${name.substring(4)}' : name;
}

class _Reading {
  _Reading(
    this.names,
    this.font,
    this.text,
    this.description,
    this.key, {
    this.imala = false,
  });

  final List<(String, Color)> names;

  /// Its readers' readings, the bayts of the first told in the lamp.
  final variants = <Variant>[];
  final String font;
  String text;

  /// e.g. "بالتاء", "بضم الهاء"; empty when not generated.
  String description;
  final String key;

  /// Who of [names] reads the ha of the word with its silah (عَمِلَتۡهُۥ),
  /// and whether one reads it without.
  final silah = <String>[];
  var withoutSilah = false;

  /// Who of [names] reads its hamza changed into its letter (يُوَدِّهِۦ).
  final ibdal = <String>[];

  /// Read with imala: shown as the word with the imala sign, in green.
  final bool imala;
}

class _Dots extends StatelessWidget {
  const _Dots({required this.colors});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final c in colors)
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.symmetric(horizontal: 0.5),
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ),
        ],
      ),
    );
  }
}

/// The letter whose hamza a replacement circle stands for: the first hamza
/// of the Hafs word (its first letter when it has none).
int _hamzaLetter(String word) {
  final i = lettersOf(word).indexWhere((l) => RegExp('[ءأإآؤئ]').hasMatch(l));
  return i < 0 ? 0 : i;
}

/// The arrow over the wheel's circle, pointing down at the riwaya shown.
class _ShownArrow extends CustomPainter {
  const _ShownArrow();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawShadow(path, Colors.black, 2, false);
    canvas.drawPath(path, Paint()..color = MushafColors.gold);
    canvas.drawPath(
      path,
      Paint()
        ..color = Color.lerp(MushafColors.gold, Colors.black, .35)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_ShownArrow old) => false;
}

/// The five faces of the stop on a final hamza after an alif, moved (سَوَآءٌ،
/// ٱلسُّفَهَآءُ): the alif with the qasr, tawassut and madd, and the rawm with
/// the madd and the qasr; named so before they are told (the user,
/// 2026-11-18).
const fiveQiyasLabel = 'خمسة القياس';

bool fiveQiyas(Iterable<String> ways) =>
    ways.length == 5 &&
    ways.where((w) => w.startsWith('إبدالها ألفًا مع')).length == 3 &&
    ways.where((w) => w.startsWith('تسهيلها بالروم')).length == 2;

/// Several faces numbered, «خمسة القياس» first when they are those five.
String numberedWays(Iterable<String> ways) {
  // The twelve of a hamza on a waw after an alif: «باثني عشر وجهًا: أولًا
  // الخمس القياس (…)، ثانيًا السبع على الرسم (…)» (the user, 2026-12-02).
  final twelve = waqfWaysText(ways.toList());
  if (twelve.startsWith('باثني عشر')) return twelve;
  final told = [for (final (n, w) in ways.indexed) '${n + 1}- $w'].join('؛ ');
  return fiveQiyas(ways) ? '$fiveQiyasLabel: $told' : told;
}

/// The usul rules that reach into the next word: a sakt before its hamza,
/// the ha's vowel into its quiet letter, an idgham into it (the user,
/// 2026-11-26).
bool _reachesNext(Variant v) =>
    // The sakt on the sakin before the next word's hamza, not on the lam of
    // al or the ya of «شيء» within the word (بِٱلۡأُذُنِ under the lamp over
    // وَٱلسِّنَّ; the user, 2027-01-01).
    (v.rule == 'sakt' &&
        (v.description.contains('المفصول') ||
            v.description.contains('بعدها'))) ||
    v.rule == 'ha_damir' ||
    v.rule.startsWith('idgham');

/// «الكشاف»'s panel for word [word] of [ayah]: the page's own usul and hamesh
/// told of it, its readers grouped as there, with the rule of the word before
/// that reaches into it (a sakt, the ha's vowel, an idgham); null where none
/// is told (the user, 2026-11-26).
Widget? flashlightPanel({
  required Ayah ayah,
  required int word,
  required QuranRepository quran,
  required VariantRepository variants,
  required ReaderSettings settings,
  required WordTap onWordTap,
}) {
  // «العشر»: every riwaya of the Shatibiyya and the Durrah, chosen or not,
  // loaded first (the user, 2026-11-26).
  if (settings.flashMode == FlashMode.ten) {
    final all = {
      for (final q in qiraat)
        for (final r in q.riwayat)
          if (r.id != hafsId && variants.isAvailable(r.id)) r.id,
    };
    if (!all.every(variants.isLoaded)) {
      variants.ensureLoaded(all.toList());
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Text(
          'جارٍ تحميل الروايات العشر… مرّر الكشاف على الكلمة مرة أخرى',
          textAlign: TextAlign.center,
        ),
      );
    }
    settings = settings.withChosen(all);
  }
  final before = word > 0
      ? (ayah, word - 1)
      : ayah.number > 1
      ? (
          quran.ayah(ayah.surah, ayah.number - 1),
          quran.ayah(ayah.surah, ayah.number - 1).words.length - 1,
        )
      : null;
  // The riwayat told by the flashlight's mode (the user, 2026-11-26).
  final shownId = settings.displayed ?? hafsId;
  // The words the shown riwaya writes as one there (سَمَٰوَٰتٖ وَّهُوَ merged
  // for Khalaf), each told: the farsh of وَهُوَ and its ha of the sakt beside
  // the idgham (the user, 2026-12-09).
  final shownIn = [
    if (settings.displayed != null)
      for (final v in variants.at(
        [settings.displayed!],
        ayah.surah,
        ayah.number,
        word,
      ))
        if (v.count > 1 && !v.stopOnly && v.word <= word) v,
    // A farsh of two words told of any reader (Ya'qub's «خَوۡفَ عَلَيۡهُمۡ»):
    // the usul of both beside it, the silah of «عَلَيۡهِمُۥ» and its ha
    // (the user, 2026-12-09).
    if (settings.flashMode != FlashMode.shown)
      for (final v in variants.at(
        settings.selected.toList(),
        ayah.surah,
        ayah.number,
        word,
      ))
        if (v.count > 1 && !v.isUsul && !v.stopOnly && v.word <= word) v,
  ];
  final last = [
    word,
    for (final v in shownIn) v.word + v.count - 1,
  ].reduce((a, b) => a > b ? a : b);
  final first = [
    word,
    for (final v in shownIn) v.word,
  ].reduce((a, b) => a < b ? a : b);
  final lastWord = last.clamp(0, ayah.words.length - 1);
  bool covers(Variant v) =>
      v.surah == ayah.surah &&
      v.ayah == ayah.number &&
      v.word <= lastWord &&
      first < v.word + v.count;
  bool wanted(String id) => switch (settings.flashMode) {
    FlashMode.all => true,
    FlashMode.shown => id == shownId,
    FlashMode.hamesh => id != shownId,
    FlashMode.ten => true,
  };
  _UsulItem? only(_UsulItem i) {
    final rows = i.readings.where((v) => wanted(v.riwayaId)).toList();
    if (rows.isEmpty) return null;
    final c = _UsulItem(i.ayah, i.word, i.text, i.stopOnly, i.replacement)
      ..riwayat.addAll(i.riwayat.where(wanted))
      ..readings.addAll(rows)
      ..ways.addAll(i.ways)
      ..twinOnPage = i.twinOnPage
      ..againOnPage = i.againOnPage;
    c.spots
      ..clear()
      ..addAll(i.spots);
    return c;
  }

  // The word after it where an asl joins the two («قُلۡ ءَأَنتُمۡ»: Warsh's
  // naql, Hamza's stop on the separated sakin), told with it (the user,
  // 2026-12-15).
  final next = lastWord + 1 < ayah.words.length ? (ayah, lastWord + 1) : null;
  bool joinsBack(_UsulItem i) {
    final words = i.text.trim().split(RegExp(r'\s+'));
    return next != null &&
        i.ayah.surah == ayah.surah &&
        i.ayah.number == ayah.number &&
        i.word == next.$2 &&
        words.length == 2 &&
        skeleton(words.first) == skeleton(ayah.words[lastWord]);
  }

  final groups = <_UsulGroup>[];
  for (final g in _usulNotes(
    [?before, for (var w = first; w <= lastWord; w++) (ayah, w), ?next],
    variants,
    settings,
    quran,
  )) {
    final kept = _UsulGroup(g.label, g.color)..ways.addAll(g.ways);
    // Its note of the word under the lamp too (وَمَحۡيَايَ's four faces, the
    // user, 2026-12-10).
    final about = {
      for (var w = first; w <= lastWord; w++) '«${noteWord(ayah.words[w])}»',
    };
    // «كلمة إسرائيل» and «كلمة عمران» named without «», under مد البدل and
    // ترقيق الراء (the user, 2026-12-16).
    final named = {
      for (var w = first; w <= lastWord; w++)
        if (isIsrail(ayah.words[w]))
          'كلمة إسرائيل'
        else if (isImran(ayah.words[w]))
          'كلمة عمران',
      for (var w = first; w <= lastWord; w++)
        if (isIsrail(ayah.words[w]) ||
            isImran(ayah.words[w]) ||
            isIbrahim(ayah.words[w]))
          'الأسماء الأعجمية',
      for (var w = first; w <= lastWord; w++)
        if (isTakrirRa(ayah.words[w])) 'إذا تكررت',
      for (var w = first; w <= lastWord; w++)
        if (isIram(ayah.words[w])) 'تفخم راؤه',
      for (var w = first; w <= lastWord; w++)
        if (isIstilaRa(ayah.words[w])) 'حرف استعلاء',
    };
    final note = [
      for (final line in (g.note ?? '').split('\n'))
        if (about.any(line.contains) || named.any(line.contains)) line,
    ].join('\n');
    if (note.isNotEmpty) kept.note = note;
    for (final MapEntry(:key, :value) in g.items.entries) {
      final here = value.readings.any(covers);
      final into =
          before != null &&
          value.ayah.surah == before.$1.surah &&
          value.ayah.number == before.$1.number &&
          value.word == before.$2 &&
          value.readings.any(_reachesNext);
      final told = here || into || joinsBack(value) ? only(value) : null;
      if (told != null) kept.items[key] = told;
    }
    // A note of the word alone, its group with no row (جملة الإيواء, the
    // user, 2026-12-14).
    if (kept.items.isNotEmpty || kept.note != null) groups.add(kept);
  }
  // «العشر» and «الكل»: the readers who read as the page's text told too,
  // beside those who read otherwise, whatever riwaya is shown (وَهُوَ ، وَهۡوَ)
  // (the user, 2026-11-26; «الكل» 2026-12-01); each place before the places
  // are joined, as in the hamesh.
  final withAll =
      settings.flashMode == FlashMode.ten ||
      settings.flashMode == FlashMode.all;
  // Several places told in one row: the lamp over any of them tells it whole
  // (المائدة ٤٥; the user, 2027-01-01).
  bool placed(HameshEntry e) =>
      e.places?.any((p) => p.$1 <= lastWord && first < p.$2) ?? false;
  final entries = _togetherEntries([
    for (final e in _entriesOf(
      [ayah],
      variants,
      settings,
      alike: withAll
          ? (e) => withAlike(
              e,
              variants,
              settings,
              withHafs:
                  settings.flashMode == FlashMode.ten ||
                  settings.displayed == null ||
                  settings.compareHafs,
            )
          : null,
    ))
      if (e.ayah.number == ayah.number &&
          (e.word >= first && e.word <= lastWord ||
              e.readings.any(covers) ||
              placed(e)) &&
          e.readings.any((v) => wanted(v.riwayaId)))
        HameshEntry(e.ayah, e.word, e.hafs, e.color, [
            for (final v in e.readings)
              if (wanted(v.riwayaId)) v,
          ])
          ..together = e.together
          ..placeReadings = e.placeReadings
          ..places = e.places,
  ]);
  if (groups.isEmpty && entries.isEmpty) return null;
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // Each asl's evidence in its table, under its row; beside a farsh
      // behind «عرض الدليل», the ishmam a farsh row of its own then (the
      // user, 2026-12-08).
      if (groups.isNotEmpty)
        _UsulBox(
          groups: groups,
          onTap: (_) {},
          scale: 1.4,
          evidence: (readings, width) {
            final told = [
              for (final v in readings)
                // The ayahs' count is not of the two poems.
                if (v.riwayaId != hafsId &&
                    v.rule != 'ayah_count' &&
                    !(entries.isNotEmpty && v.rule == 'ishmam_sad'))
                  v,
            ];
            if (told.isEmpty) return null;
            final v = told.first;
            final words = quran.ayah(v.surah, v.ayah).words;
            if (v.word >= words.length) return null;
            return _UsulEvidence(
              key: ValueKey(
                'lamp-usul-evidence:${v.surah}:${v.ayah}:${v.word}:'
                '${v.shownDescription}',
              ),
              readers: told,
              word: words[v.word],
              after: words.skip(v.word + 1).toList(),
              surahNames: [for (final s in quran.surahs) s.nameAr],
              // The farsh's evidence alone shown at once, an asl's behind
              // «عرض الدليل» (the user, 2026-12-09), unless both are chosen
              // (the user, 2026-12-10).
              hidden: settings.evidenceShow == EvidenceShow.farsh,
              width: width,
              placeOf: (r) {
                final at = quran.ayah(r.surah, r.ayah).words;
                return r.word < at.length
                    ? (at[r.word], at.skip(r.word + 1).toList())
                    : (words[v.word], words.skip(v.word + 1).toList());
              },
            );
          },
        ),
      if (groups.isNotEmpty && entries.isNotEmpty) const SizedBox(height: 6),
      for (final e in entries)
        _EntryView(
          entry: e,
          onTap: (a, w, [_]) => onWordTap(a, w),
          compact: false,
          scale: 1.1,
          surahNames: [for (final s in quran.surahs) s.nameAr],
        ),
    ],
  );
}

/// [e] with the chosen readers who read as the shown text told beside those
/// who read otherwise, each by his own reading: the shown one's, or another
/// (Hafs's «وَهُوَ» where al-Susi's «وَهۡوَ» is shown); Hafs among them when
/// [withHafs] («العشر»، «الكل»، and «عرض الفرش للكل»: مَٰلِكِ for عاصم والكسائي
/// ويعقوب وخلف beside مَلِكِ for the rest, the user, 2026-12-01).
@visibleForTesting
HameshEntry withAlike(
  HameshEntry e,
  VariantRepository variants,
  ReaderSettings settings, {
  required bool withHafs,
}) {
  if (e.readings.isEmpty) return e;
  // A reader's idgham into the next word told in the usul, where he has a
  // farsh of the word too (فَيَغۡفِرۡ، وَيُعَذِّبۡ، البقرة ٢٨٤): his farsh alone
  // here, the word alone, not the two (the user, 2026-12-17).
  final farshOf_ = {
    for (final v in e.readings)
      if (!v.isUsul && v.word == e.word) v.riwayaId,
  };
  final kept = [
    for (final v in e.readings)
      if (!(v.isUsul &&
          v.rule.startsWith('idgham') &&
          farshOf_.contains(v.riwayaId)))
        v,
  ];
  if (kept.length != e.readings.length && kept.isNotEmpty) {
    final last = kept
        .map((v) => v.word + v.count)
        .reduce((a, b) => a > b ? a : b);
    e = HameshEntry(
      e.ayah,
      e.word,
      e.ayah.words.sublist(e.word, last).join(' '),
      e.color,
      kept,
    )..together = e.together;
  }
  final shownId = settings.displayed ?? hafsId;
  // A note of the word alone (the faces of beginning with ٱلۡأُولَىٰ) does not
  // tell its reader's reading: still told, «كالرواية المعروضة» (the user,
  // 2026-12-07).
  final told = {
    for (final v in e.readings)
      if (v.rule != 'note') v.riwayaId,
  };
  final end = e.readings
      .map((v) => v.word + v.count)
      .reduce((a, b) => a > b ? a : b);
  // A word read as Hafs but for its imala, taqlil or silah, an asl (Warsh's
  // «أُسَٰر۪ىٰ»): Hafs's, with those reading as him (the user, 2026-12-10).
  final hafsAt = readingText(variants, null, e.ayah, e.word, end);
  // Nor the silah of its mim (Qalun's «تُفَٰدُوهُمُۥ»).
  String bare(String t, {bool imala = false}) {
    final silah = t.replaceAll(RegExp(r'مُۥٓ?(?=[ۖ-ۜ]*( |$))'), 'مۡ');
    return imala ? silah.replaceAll(RegExp('[َ۪ٜ]'), '') : silah;
  }

  // The fatha dropped only beside an imala's sign: a fatha of its own is a
  // farsh (أَصَلَوَٰتُكَ، the plural, for Hafs's أَصَلَوٰتُكَ; the user,
  // 2026-12-29).
  String farshOf(String text) {
    if (bare(text) == bare(hafsAt)) return hafsAt;
    final imala = RegExp('[۪ٜ]');
    if ((imala.hasMatch(text) || imala.hasMatch(hafsAt)) &&
        bare(text, imala: true) == bare(hafsAt, imala: true)) {
      return hafsAt;
    }
    return text;
  }

  // The second hamza of two words changed, the reader's farsh Hafs's
  // (ٱلشُّهَدَآءِ أَن for Warsh and Ruways): Hafs's word, its hamza a circled
  // letter (the user, 2026-12-16).
  String? ibdalOf(String id) => end - e.word != 1 || id == hafsId
      ? null
      : variants
            .at([id], e.ayah.surah, e.ayah.number, e.word)
            .where((v) => const {'ibdal_ya', 'ibdal_waw'}.contains(v.rule))
            .firstOrNull
            ?.rule;
  // A naql of the reader beside another's farsh (Warsh's «وَالَارۡحَامَ»,
  // النساء ١): told in the usul, the reader with those reading as Hafs (the
  // user, 2026-12-29). The naql onto the word's last letter too (Warsh's
  // «وَلۡيَحۡكُمَ اَهۡلُ»، المائدة ٤٧): a farsh, the asl not counted (the user,
  // 2027-01-01).
  bool naqlOf(String? id) =>
      id != null &&
      id != hafsId &&
      [
        for (var k = e.word; k < end; k++)
          ...variants.at([id], e.ayah.surah, e.ayah.number, k),
      ].any(
        (v) => (v.rule == 'naql' || v.rule == 'naql_source') && !v.stopOnly,
      );
  String readingOf(String? id) => naqlOf(id)
      ? hafsAt
      : farshOf(readingText(variants, id, e.ayah, e.word, end));
  final shown = readingOf(settings.displayed);
  // The shown riwaya's own wording of the word, told with «كالرواية
  // المعروضة»; none where it reads as Hafs (the user, 2026-12-01).
  String wordingOf(String id) => {
    for (var k = e.word; k < end; k++)
      for (final v in variants.at([id], e.ayah.surah, e.ayah.number, k))
        if (!v.isUsul && !v.stopOnly && v.description.isNotEmpty) v.description,
  }.join('، ');
  // The book's faces of it, told in its own display too, as beside another
  // shown («لَمَا» of Hisham, الزخرف ٣٥; the user, 2027-01-02).
  String wujuhOf(String id) => {
    for (var k = e.word; k < end; k++)
      for (final v in variants.at([id], e.ayah.surah, e.ayah.number, k))
        if (!v.isUsul && !v.stopOnly && v.bookWujuh.isNotEmpty) v.bookWujuh,
  }.join('، ');
  String? ishmamOf(String id) => [
    for (var k = e.word; k < end; k++)
      for (final v in variants.at([id], e.ayah.surah, e.ayah.number, k))
        if (v.rule == 'ishmam_sad' && v.description.contains('بإشمام'))
          v.description,
  ].firstOrNull;
  final shownWording = settings.displayed == null
      ? ''
      : wordingOf(settings.displayed!);
  final alike = [
    for (final q in qiraat)
      for (final r in q.riwayat)
        if (!told.contains(r.id) &&
            ((r.id == hafsId && withHafs) ||
                r.id == shownId ||
                settings.selected.contains(r.id)))
          if (readingOf(r.id == hafsId ? null : r.id) case final own)
            Variant(
              riwayaId: r.id,
              surah: e.ayah.surah,
              ayah: e.ayah.number,
              word: e.word,
              count: end - e.word,
              text: own != hafsAt && ibdalOf(r.id) != null ? hafsAt : own,
              kind: VariantKind.farsh,
              // Its evidence the ishmam's (109).
              rule: ishmamOf(r.id) != null ? 'ishmam_sad' : 'comparison',
              bookWujuh: r.id == hafsId ? '' : wujuhOf(r.id),
              circledHamza: own != hafsAt && ibdalOf(r.id) != null
                  ? (ibdalOf(r.id) == 'ibdal_waw' ? 'و' : 'ي')
                  : '',
              // Hamza's ishmam of the sad (ٱلصِّرَٰطَ) a row of its own, not
              // «كقراءة حفص» (the user, 2026-12-08).
              description:
                  ishmamOf(r.id) ??
                  // Hafs's two ways a row of his own, apart from those who
                  // read one of them though written alike (ضَعۡفٖ، الروم ٥٤;
                  // the user, 2026-12-09).
                  (r.id == hafsId && end - e.word == 1
                      ? hafsWaysAt(e.ayah.surah, e.ayah.number, e.word)
                      : null) ??
                  (own != shown
                      // Read as Hafs, the shown riwaya otherwise: told so.
                      ? (own == readingText(variants, null, e.ayah, e.word, end)
                            ? 'كقراءة حفص'
                            // Its own farsh where it has one (لِفِتۡيَتِهِ for
                            // al-Duri, al-Susi shown; the user, 2026-12-02).
                            : (r.id == hafsId ? '' : wordingOf(r.id)))
                      : settings.displayed == null
                      ? 'كقراءة حفص'
                      : shownWording.isEmpty
                      ? 'كالرواية المعروضة'
                      : '$shownWording، كالرواية المعروضة'),
            ),
  ];
  // A bare row of one reading as Hafs, the shown riwaya otherwise: told so
  // («الدوري عن الكسائي: مَٰلِكِ كقراءة حفص»).
  final hafsText = readingText(variants, null, e.ayah, e.word, end);
  final described = [
    for (final v in e.readings)
      if (settings.displayed != null &&
          v.rule == 'comparison' &&
          v.description.isEmpty &&
          v.text == hafsText)
        Variant(
          riwayaId: v.riwayaId,
          surah: v.surah,
          ayah: v.ayah,
          word: v.word,
          count: v.count,
          text: v.text,
          kind: v.kind,
          description: 'كقراءة حفص',
          rule: v.rule,
        )
      else
        v,
  ];
  return HameshEntry(
    e.ayah,
    e.word,
    e.hafs,
    e.color,
    _asHafsOnlyWithOthers(_hafsAgainstIkhtilas([...alike, ...described])),
  )..together = e.together;
}

/// «كقراءة حفص» told only where others read with him: Hafs alone the other
/// reading, his row bare (the user, 2026-12-01).
List<Variant> _asHafsOnlyWithOthers(List<Variant> rows) {
  const asHafs = 'كقراءة حفص';
  final with_ = rows.where((v) => v.description == asHafs).toList();
  if (with_.isEmpty || with_.any((v) => v.riwayaId != hafsId)) return rows;
  return [
    for (final v in rows)
      if (v.description == asHafs)
        Variant(
          riwayaId: v.riwayaId,
          surah: v.surah,
          ayah: v.ayah,
          word: v.word,
          count: v.count,
          text: v.text,
          kind: v.kind,
          description: '',
          rule: v.rule,
        )
      else
        v,
  ];
}

/// An asl's readers and their reading in the lamp, its evidence under it;
/// where the word has a farsh too, behind «عرض الدليل» (the user,
/// 2026-12-08).
class _UsulEvidence extends StatefulWidget {
  const _UsulEvidence({
    super.key,
    required this.readers,
    required this.word,
    required this.after,
    required this.surahNames,
    required this.hidden,
    this.width,
    this.claims,
    this.placeOf,
  });

  final double? width;

  /// Each reading's own word and those after it, when the row tells several
  /// words (إِحۡدَىٰهُمَا، ٱلۡأُخۡرَىٰ، وَأَدۡنَىٰٓ: each by its own bayt, the user,
  /// 2026-12-20).
  final (String, List<String>) Function(Variant)? placeOf;

  /// Printed: the page's bayts each once (see [ReadingEvidence.claims]).
  final EvidenceClaims? claims;

  final List<Variant> readers;
  final String word;
  final List<String> after;
  final List<String> surahNames;
  final bool hidden;

  @override
  State<_UsulEvidence> createState() => _UsulEvidenceState();
}

class _UsulEvidenceState extends State<_UsulEvidence> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.hidden)
          Row(
            children: [
              if (widget.hidden)
                TextButton(
                  key: const ValueKey('lamp-usul-evidence-show'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => setState(() => _open = !_open),
                  child: Text(
                    _open ? 'إخفاء الدليل' : 'عرض الدليل',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
            ],
          ),
        if (!widget.hidden || _open)
          ReadingEvidence(
            readings: widget.readers,
            word: widget.word,
            surahNames: widget.surahNames,
            after: widget.after,
            fontSize: 13,
            width: widget.width,
            claims: widget.claims,
            placeOf: widget.placeOf,
            owner: widget.key,
            printed: widget.claims != null,
          ),
      ],
    ),
  );
}

/// «جملة الإيواء»: the seven words whose hamza, the word's fa, Warsh keeps
/// (ٱلۡمَأۡوَىٰ، مَأۡوَىٰهُ، مَأۡوَىٰهُمُ، مَأۡوَىٰكُمُ، فَأۡوُۥٓاْ، تُـٔۡوِيٓ، تُـٔۡوِيهِ).
bool isIwaWord(String word) =>
    RegExp(r'^[وف]?(ل?موي(ه|هم|كم)?|فوو|تويه?)$').hasMatch(skeleton(word));

const _iwaNote =
    'ويُستثنى: جملة الإيواء، وهي سبعة ألفاظ لا يبدلها ورش: '
    '﴿الْمَأْوَىٰ﴾، ﴿مَأْوَاهُ﴾، ﴿مَأْوَاهُمْ﴾، ﴿مَأْوَاكُمُ﴾، ﴿فَأْوُوا﴾، '
    '﴿تُؤْوِي﴾، ﴿تُؤْوِيهِ﴾، على الرغم من أنها فاء الكلمة';

/// Its child laid out [k] times as wide as given and drawn shrunk to it, its
/// height the shrunk one, measured so too (in a table's row).
class _Shrunk extends SingleChildRenderObjectWidget {
  const _Shrunk(this.k, {this.grow = 1, super.child});

  final double k;

  /// Up to this many times larger where its widest line leaves room: drawn
  /// across its cell (the user, 2026-12-27).
  final double grow;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderShrunk(k, grow);

  @override
  void updateRenderObject(BuildContext context, _RenderShrunk renderObject) =>
      renderObject
        ..k = k
        ..grow = grow;
}

class _RenderShrunk extends RenderProxyBox {
  _RenderShrunk(this._base, this._grow) : _k = _base;

  /// The size given, and the size drawn: larger where it grew.
  double _base, _k;
  set k(double value) {
    if (value == _base) return;
    _base = value;
    markNeedsLayout();
  }

  double _grow;
  set grow(double value) {
    if (value == _grow) return;
    _grow = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      (child?.getMinIntrinsicHeight(width / _k) ?? 0) * _k;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      (child?.getMaxIntrinsicHeight(width / _k) ?? 0) * _k;

  @override
  double computeMinIntrinsicWidth(double height) =>
      (child?.getMinIntrinsicWidth(height / _k) ?? 0) * _k;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      (child?.getMaxIntrinsicWidth(height / _k) ?? 0) * _k;

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    final width = constraints.maxWidth;
    _k = _base;
    if (_grow > 1 && width.isFinite) {
      final natural = c.getMaxIntrinsicWidth(double.infinity);
      if (natural > 0) {
        _k = _base * (width / (natural * _base)).clamp(1.0, _grow);
      }
    }
    c.layout(
      BoxConstraints(
        minWidth: width / _k,
        maxWidth: width / _k,
        minHeight: constraints.minHeight / _k,
      ),
      parentUsesSize: true,
    );
    size = constraints.constrain(Size(width, c.size.height * _k));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.diagonal3Values(_k, _k, 1),
      (context, offset) => context.paintChild(c, offset),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(Matrix4.diagonal3Values(_k, _k, 1));

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: Matrix4.diagonal3Values(_k, _k, 1),
        position: position,
        hitTest: (result, position) =>
            child?.hitTest(result, position: position) ?? false,
      );
}

/// The numbers of the bayts shown before that a row points at, each in a
/// gold star, hollow, the number inside, beside its readers (the user,
/// 2026-12-28: no «راجع دليل»).
class _EvidenceStar extends StatefulWidget {
  const _EvidenceStar({
    required this.claims,
    required this.owner,
    required this.size,
  });

  final EvidenceClaims claims;
  final Object owner;
  final double size;

  @override
  State<_EvidenceStar> createState() => _EvidenceStarState();
}

class _EvidenceStarState extends State<_EvidenceStar> {
  @override
  void initState() {
    super.initState();
    widget.claims.starAt(widget.owner);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<int>>(
    valueListenable: widget.claims.starOf(widget.owner),
    builder: (context, refs, _) {
      if (refs.isEmpty) return const SizedBox.shrink();
      final side = widget.size * 2.6;
      return Wrap(
        key: const ValueKey('evidence-star'),
        spacing: 1,
        children: [
          for (final n in refs.toList()..sort())
            SizedBox(
              width: side,
              height: side,
              child: CustomPaint(
                painter: _StarPainter(
                  MushafColors.star,
                  number: arabicDigits(n),
                  // The page's own font, as a Text would have it.
                  style: DefaultTextStyle.of(context).style.merge(
                    TextStyle(
                      fontSize: widget.size * (n > 9 ? 0.8 : 0.95),
                      fontWeight: FontWeight.bold,
                      color: MushafColors.green,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// A five-pointed star filling its box, its outline only.
class _StarPainter extends CustomPainter {
  const _StarPainter(this.color, {this.number = '', this.style});

  final Color color;

  /// Drawn at the star's very middle, its digits' ink centred there (the
  /// user, 2026-12-28).
  final String number;
  final TextStyle? style;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final inner = outer * 0.55;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset(r * math.cos(a), r * math.sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, size.shortestSide * 0.06)
        ..strokeJoin = StrokeJoin.round,
    );
    if (number.isEmpty) return;
    final text = TextPainter(
      text: TextSpan(text: number, style: style),
      textDirection: TextDirection.rtl,
    )..layout();
    final metrics = text.computeLineMetrics().firstOrNull;
    final em = style?.fontSize ?? 10;
    // The digits stand on the baseline about 0.7 em high.
    final baseline = metrics?.ascent ?? em * 0.8;
    text.paint(
      canvas,
      Offset(c.dx - text.width / 2, c.dy + em * 0.35 - baseline),
    );
  }

  @override
  bool shouldRepaint(_StarPainter old) =>
      old.color != color || old.number != number || old.style != style;
}

/// [child] not drawn, and of no height, where it is no taller than [below]:
/// a line of bayts holding nothing (its pointer a star by the readers).
class _GoneIfEmpty extends SingleChildRenderObjectWidget {
  const _GoneIfEmpty({required this.below, required super.child});

  final double below;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGoneIfEmpty(below);

  @override
  void updateRenderObject(BuildContext context, _RenderGoneIfEmpty r) =>
      r.below = below;
}

class _RenderGoneIfEmpty extends RenderProxyBox {
  _RenderGoneIfEmpty(this._below);

  double _below;
  set below(double v) {
    if (v == _below) return;
    _below = v;
    markNeedsLayout();
  }

  bool _gone = false;

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    c.layout(constraints, parentUsesSize: true);
    _gone = c.size.height <= _below;
    size = _gone ? constraints.constrain(Size(c.size.width, 0)) : c.size;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    final h = super.computeMinIntrinsicHeight(width);
    return h <= _below ? 0 : h;
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    final h = super.computeMaxIntrinsicHeight(width);
    return h <= _below ? 0 : h;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_gone) super.paint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      !_gone && super.hitTestChildren(result, position: position);
}

/// A ha read without its silah, in either wording («دون صلة»، «من غير صلة»;
/// نُوَلِّهِۦ وَنُصۡلِهِۦ، النساء ١١٥, the user, 2026-12-31).
final _withoutSilahWords = RegExp('(دون|من غير) صلة');
