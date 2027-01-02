import 'package:flutter/services.dart';

import 'eleven_heads.dart';

import 'mim_before_hamza.dart';
import 'usul_guide.dart';
import 'ya_idafa_hamza.dart';

import '../models/qiraat_catalog.dart';
import '../models/quran.dart';
import 'arabic.dart';
import 'background_json.dart';
import 'kharouf.dart';

/// One verse of a poem: its number, its chapter and its two halves.
/// A bayt's evidence for the words its keys name: the words it colours.
typedef EvidenceSpan = ({List<String> keys, (int, int)? span});

typedef Bayt = ({int n, String chapter, String sadr, String ajz});

/// The poems the riwayat are read by.
enum Poem {
  shatibiyya('الشاطبية', 'حرز الأماني ووجه التهاني، للإمام الشاطبي'),
  durrah('الدرة', 'الدرة المضية في القراءات الثلاث، لابن الجزري');

  const Poem(this.nameAr, this.title);
  final String nameAr;
  final String title;

  /// The Durrah for Abu Ja'far, Ya'qub and Khalaf al-'Ashir; the Shatibiyya
  /// for the seven.
  static Poem of(String riwaya) =>
      const {'abu_jafar', 'yaqub', 'khalaf'}.contains(qiraaOf(riwaya).id)
      ? Poem.durrah
      : Poem.shatibiyya;
}

/// Selected evidence and its chapter(s). Book quotations take precedence
/// over rule statements and exact word matches. Unmatched evidence stays
/// empty; the chapter is available separately for browsing.
typedef Reference = ({
  Poem poem,
  String chapter,
  List<Bayt> verses,
  Set<int> mention,
  bool fromBook,
  Map<int, String> bookExplanation,

  /// Abu Ja'far where the Durrah is silent, his reading his asl's, Nafi''s:
  /// the Durrah's «لِثَانٍ أَبُو عَمْرٍو وَالاَوَّلِ نَافِعٌ» and «فَإِنْ خَالَفُوا
  /// أَذْكُرْ وَإِلاَّ فَأُهْمِلَا» (7، 8), told before the Shatibiyya's bayt.
  List<Bayt> asl,
});

class BaytExplanation {
  const BaytExplanation(
    this.text,
    this.source,
    this.url,
    this.page,
    this.group,
  );
  final String text, source, url, page;

  /// Some adjoining verses are explained together by the author.
  final List<int> group;
}

/// The Shatibiyya and the Durrah (assets/data/manzumat.json, built by
/// tool/build_manzumat.dart from Quranpedia's books), and the place of a
/// reading in them.
class Manzumat {
  Manzumat._(
    this._verses,
    this._explanations,
    this._durrahExplanations, [
    this._evidence = const {},
    this._rumuz = const {},
  ]);

  /// The rumuz and names in each bayt, by word index over its sadr then its
  /// ajz (assets/data/rumuz.json, built by tool/build_rumuz.dart).
  final Map<String, Set<int>> _rumuz;

  /// The words of bayt [n] that name readers, by ramz or name.
  Set<int> rumuz(Poem poem, int n) => _rumuz['${poem.name}:$n'] ?? const {};

  /// The evidence of each cited bayt, reviewed by hand (the user,
  /// 2026-12-01): its words named by key, or by «~» a fragment of the
  /// reading's description, or «*» any other, with the span of words it
  /// colours (null: the whole bayt). assets/data/evidence_spans.json.
  final Map<String, List<EvidenceSpan>> _evidence;

  /// The evidence of bayt [n] for [v]: Warsh's idgham of the dal of «قد»
  /// (قَدۡ ضَلَّ، فَقَدۡ ظَلَمَ) boxed to «وَأَدْغَمَ وَرْشٌ ضَرَّ ظمْآنَ» (263) alone
  /// (the user, 2026-12-06); else the reviewed evidence.
  ///
  /// Warsh's open hamza after a damma made a waw (يُؤَاخِذُكُمُ، مُؤَجَّلٗا):
  /// boxed to «وَالْوَاوُ عَنْهُ إِنْ تَفَتَّحَ إِثْرَ الضَّمِّ نَحْوُ مُؤَجَّلَا» (215),
  /// 214 shown beside it (the user, 2026-12-06).
  List<EvidenceSpan>? evidenceFor(
    Poem poem,
    Variant v,
    int n, [
    String hafs = '',
  ]) => _evidenceFor(poem, _ownWording(v), n, hafs);

  List<EvidenceSpan>? _evidenceFor(
    Poem poem,
    Variant v,
    int n, [
    String hafs = '',
  ]) =>
      // Abu 'Amr's heads of the ayat: «وَآخِرُ آيِ مَا تَقَدَّمَ لِلبَصْرِيْ سِوَى
      // رَاهُمَا اعْتَلَا», not «وَكَيْفَ أَتَتْ فَعْلَى».
      poem == Poem.shatibiyya && n == 316 && elevenSurahHead(v)
      ? const [
          (keys: ['*'], span: (3, 11)),
        ]
      // «وَيَجْمَعُهَا حَقٌّ ضِغَاطُ عَصٍ خَظَا» alone of 340 for those ten.
      : poem == Poem.shatibiyya &&
            n == 340 &&
            v.rule == 'imala_ha' &&
            _kisaiHaGroup(hafs) == _KisaiHa.haqq
      ? const [
          (keys: ['*'], span: (0, 5)),
        ]
      // «وَبَعْضُهُمْ سِوَى أَلِفٍ عِنْدَ الْكِسَائِيِّ مَيَّلَا» alone of 342, its
      // examples «لَعِبْرَهْ مِائَهْ وِجْهَهْ وَلَيْكَهْ» only with «أَكْهَرُ» after a
      // kasra or a quiet ya (the user, 2026-12-20).
      : poem == Poem.shatibiyya &&
            n == 342 &&
            v.rule == 'imala_ha' &&
            (_kisaiHaGroup(hafs) != _KisaiHa.akhar ||
                v.description.contains('بخلف'))
      ? const [
          (keys: ['*'], span: (4, 10)),
        ]
      // «ٱلرِّيَٰحِ» (البقرة ١٦٤): «شَاعَ وَالرِّيحَ وَحَّدَا» alone, al-Kahf's
      // and al-Jathiya's after it theirs (the user, 2026-12-16).
      : poem == Poem.shatibiyya && n == 490 && v.surah == 2 && v.ayah == 164
      ? const [
          (keys: ['*'], span: (3, 6)),
        ]
      // «أَنَّ ٱلۡقُوَّةَ … وَأَنَّ ٱللَّهَ» (البقرة ١٦٥): «وَأَنَّ اكْسِرْ مَعًا حَائِزَ
      // الْعُلَا» alone (the user, 2026-12-16).
      : poem == Poem.durrah && n == 70 && v.surah == 2 && v.ayah == 165
      ? const [
          (keys: ['*'], span: (10, 15)),
        ]
      // Abu Ja'far's «أَن يُمِلَّ هۡوَ» (البقرة ٢٨٢): «وَهِيْ / يُمِلَّ هْوَ ثُمَّ هْوَ
      // اسْكِنًا أُدْ» (the user, 2026-12-16).
      : poem == Poem.durrah && n == 64 && v.surah == 2 && v.ayah == 282
      ? const [
          (keys: ['*'], span: (6, 13)),
        ]
      // «سَنَكۡتُبُ … وَقَتۡلَهُمُ ٱلۡأَنۢبِيَآءَ … وَنَقُولُ» (آل عمران ١٨١):
      // «سَنَكْتُبُ مَعْ مَا بَعْدُ كَالْبَصْرِ فُزْ» alone (the user, 2026-12-29).
      : poem == Poem.durrah && n == 92 && v.surah == 3 && v.ayah == 181
      ? const [
          (keys: ['*'], span: (0, 6)),
        ]
      // «لَا يَغُرَّنَّكَ» (آل عمران ١٩٦): «خَفَّفُوا طُلَا / يَغُرَّنْكَ» alone (the
      // user, 2026-12-29).
      : poem == Poem.durrah && n == 93 && v.surah == 3 && v.ayah == 196
      ? const [
          (keys: ['*'], span: (0, 1)),
        ]
      // «وَقَٰتَلُواْ وَقُتِلُواْ» (آل عمران ١٩٥): «بِمَا قُتِلُوا التَّشْدِيدُ ...
      // دَرَاكِ» (576-577) with 585 (the user, 2026-12-29).
      // «يُوصَىٰ» (النساء ١١): «وَيُوصَى بِفَتْحِ الصَّادِ صَحَّ كَمَا دَنَا» (589;
      // the user, 2026-12-29).
      : poem == Poem.shatibiyya && n == 589 && v.surah == 4 && v.ayah == 11
      ? const [
          (keys: ['*'], span: (0, 6)),
        ]
      : poem == Poem.shatibiyya && n == 577 && v.surah == 3 && v.ayah == 195
      ? const [
          (keys: ['*'], span: (0, 1)),
        ]
      // The Durrah's 13 to its own: Ya'qub's «وَقَبْلَ سَاكِنٍ أَتْبِعًا حُزْ»,
      // Khalaf al-'Ashir's «غَيْرُهُ أَصْلَهُ تَلَا» (the user, 2026-12-16).
      // Under هاء الكناية, Ya'qub's and Khalaf's alike: «وَقَبْلَ سَاكِنٍ أَتْبِعًا
      // حُزْ غَيْرُهُ أَصْلَهُ تَلَا» (عَلَيۡهِمُ ٱلۡبَابَ، المائدة ٢٣; the user,
      // 2026-12-31).
      : poem == Poem.durrah &&
            n == 13 &&
            v.isUsul &&
            const {'ruways', 'rawh', 'idris', 'ishaq'}.contains(v.riwayaId) &&
            (v.rule == 'ha_damir' || v.shownDescription.contains('إتباعًا'))
      ? const [
          (keys: ['*'], span: (5, 13)),
        ]
      : poem == Poem.durrah &&
            n == 13 &&
            const {'idris', 'ishaq'}.contains(v.riwayaId)
      ? const [
          (keys: ['*'], span: (10, 13)),
        ]
      : _susiKhulfKabir(poem, v) && _susiJussive(v) && n == 124
      ? [
          (
            keys: const ['*'],
            span: switch (v.surah) {
              3 => (0, 2),
              40 => (0, 5),
              _ => (0, 7),
            },
          ),
        ]
      : _susiKhulfKabir(poem, v) && n == 146
      ? const [
          (keys: ['*'], span: (5, 10)),
        ]
      : _susiKhulfKabir(poem, v) && n == 147
      ? [
          (
            keys: const ['*'],
            span: switch (v.surah) {
              // From the bayt's start, one box with 146's «وَفِي أَحْرُفٍ ...».
              62 => (0, 4),
              2 => (0, 6),
              4 => (0, 13),
              _ => (0, 10),
            },
          ),
        ]
      // «أَنصَارِيٓ» leaned: «وَإِضْجَاعُ أَنْصَارِي تَمِيمٌ» alone of 327 (the
      // user, 2026-12-20).
      : poem == Poem.shatibiyya && n == 327 && _ansari(v, hafs)
      ? const [
          (keys: ['*'], span: (0, 3)),
        ]
      : _warshQad(poem, v) && n == 263
      ? const [
          (keys: ['*'], span: (5, 9)),
        ]
      : _warshOpenWaw(poem, v, hafs) && n == 215
      ? const [
          (keys: ['*'], span: (3, 11)),
        ]
      // Ya'qub's ha after a ya made still (بِأَيۡدِيهِمۡ، فِيهِمۡ): from «وَالضَّمُّ
      // فِي الْهَاءِ حُلَّلَا» (11) on, not «وَاكْسِرْ عَلَيْهِمْ إِلَيْهِمُ لَدَيْهِمْ
      // فَتَى», told of those three alone (the user, 2026-12-10).
      : poem == Poem.durrah &&
            n == 11 &&
            v.rule == 'ha_damir' &&
            const {'ruways', 'rawh'}.contains(v.riwayaId) &&
            !const {'عليهم', 'ليهم', 'لديهم'}.contains(skeleton(v.text))
      ? const [
          (keys: ['*'], span: (7, 11)),
        ]
      // «يَعۡمَلُونَ» (البقرة ٩٦): «يَعْبُدُوا خَاطِبْ فَشَا يَعْمَلُونَ قُلْ حَوَى»
      // for every row, not «وَبِالْغَيْبِ فُقْ حَلَا» of البقرة ٨٥ (the user,
      // 2026-12-10).
      : poem == Poem.durrah && n == 67 && v.surah == 2 && v.ayah == 96
      ? const [
          (keys: ['*'], span: (1, 7)),
        ]
      // «أَنَّىٰ، مَتَىٰ»: «وَفِي اسْمٍ فِي الاِستِفْهَامِ أَنَّى وَفِي مَتَى مَعاً» alone
      // (the user, 2026-12-14).
      : poem == Poem.shatibiyya &&
            n == 295 &&
            RegExp(r'^[وف]?(ني|متي)$').hasMatch(skeleton(hafs))
      ? const [
          (keys: ['*'], span: (0, 8)),
        ]
      // «بَلَىٰ، عَسَىٰ»: «وَعَسَى أَيْضاً أَمَالاَ وَقُلْ بَلَى» alone (the user,
      // 2026-12-20).
      : poem == Poem.shatibiyya &&
            n == 295 &&
            RegExp(r'^[وف]?(بلي|عسي)$').hasMatch(skeleton(hafs))
      ? const [
          (keys: ['*'], span: (8, 13)),
        ]
      // Abu al-Harith's «يَفۡعَل ذَّٰلِكَ»: «وَمَعْ جَزْمِهِ يَفْعَلْ بِذَلِكَ سَلَّمُوا»
      // alone (the user, 2026-12-13).
      : poem == Poem.shatibiyya && n == 278 && v.riwayaId == 'abul_harith'
      ? const [
          (keys: ['*'], span: (0, 5)),
        ]
      // «تَنَزَّلُ ٱلۡمَلَٰٓئِكَةُ» (الحجر ٨): from «تَنَزَّلُ ضَمُّ التَّا» (the user,
      // 2026-12-13).
      : poem == Poem.shatibiyya && n == 802 && v.surah == 15 && v.ayah == 8
      ? const [
          (keys: ['*'], span: (6, 11)),
        ]
      // And 803 whole after it, boxed too (the user, 2026-12-14).
      : poem == Poem.shatibiyya && n == 803 && v.surah == 15 && v.ayah == 8
      ? const [
          (keys: ['*'], span: (0, 11)),
        ]
      // «فَطَرَنِيٓ» (هود ٥١): «وَقُلْ فَطَرَنْ في هُودَ هَادِيِهِ أَوْصَلَا» alone
      // (the user, 2026-12-13).
      // «وَأَرِنَا» and «أَرِنِيٓ»: «وَأَخْفَاهُمَا طَلْقٌ» of 486 alone (the user,
      // 2026-12-15).
      : poem == Poem.shatibiyya && n == 486 && _isArina(hafs)
      ? const [
          (keys: ['*'], span: (0, 2)),
        ]
      : poem == Poem.shatibiyya && n == 396 && v.surah == 11 && v.ayah == 51
      ? const [
          (keys: ['*'], span: (6, 12)),
        ]
      // «يُوعَدُونَ» of ص ٥٣ alone: «وَفي يُوعَدُونَ دمُ حُلاً», not «وَبِقَافَ دُمْ»
      // of ق ٣٢ (the user, 2026-12-07).
      : poem == Poem.shatibiyya && n == 1002 && v.surah == 38 && v.ayah == 53
      ? const [
          (keys: ['*'], span: (0, 4)),
        ]
      // Ibn Kathir's of ق ٣٢: «وَبِقَافَ دُمْ» alone (the user, 2026-12-07).
      : poem == Poem.shatibiyya && n == 1002 && v.surah == 50 && v.ayah == 32
      ? const [
          (keys: ['*'], span: (4, 6)),
        ]
      : poem == Poem.shatibiyya &&
            n == 1011 &&
            !v.isUsul &&
            v.surah == 40 &&
            v.ayah == 26 &&
            v.word == 12
      ? const [
          (keys: ['*'], span: (8, 11)),
        ]
      // «يُدۡخَلُونَ» of غافر ٤٠: «وَالطَّوْلِ الاَوَّلِ عَنْهُمُ» (the user,
      // 2026-12-07).
      : poem == Poem.shatibiyya &&
            n == 607 &&
            v.surah == 40 &&
            v.ayah == 40 &&
            v.word == 17
      ? const [
          (keys: ['*'], span: (2, 5)),
        ]
      // «يَنفَطِرۡنَ» of الشورى ٥: on to «وَفِي الشُّورى حَلاَ صَفْوُهُ وِلَا» (the
      // user, 2026-12-07).
      : poem == Poem.shatibiyya &&
            n == 869 &&
            !v.isUsul &&
            v.surah == 42 &&
            v.ayah == 5
      ? const [
          (keys: ['*'], span: (0, 13)),
        ]
      : poem == Poem.shatibiyya &&
            n == 768 &&
            !v.isUsul &&
            v.surah == 43 &&
            v.ayah == 35
      ? const [
          (keys: ['*'], span: (0, 6)),
        ]
      // «عَمَّا تَعۡمَلُونَ» of البقرة ٧٤: «وَبِالْغَيْبِ عَمَّا تَعْمَلُونَ هُنَا
      // دَنَا» alone (the user, 2026-12-09).
      : poem == Poem.shatibiyya && n == 462 && v.surah == 2 && v.ayah == 74
      ? const [
          (keys: ['*'], span: (0, 5)),
        ]
      // Abu Ja'far's of 13 its silah alone: «وَصِلْ ضَمَّ مِيْمِ الْجَمْعِ أَصْلٌ»
      // (the user, 2026-12-09).
      : poem == Poem.durrah &&
            n == 13 &&
            const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId)
      ? const [
          (keys: ['*'], span: (0, 5)),
        ]
      : _susiIbad(poem, v) && n == 439
      ? const [
          (keys: ['*'], span: (0, 6)),
        ]
      : _repeatedQuestion(v) && _repeatedQuestionSpans[(poem, n)] != null
      ? [
          (keys: const ['*'], span: _repeatedQuestionSpans[(poem, n)]!),
        ]
      : evidence(poem, n);

  /// The repeated question's boxes: 789 whole, 790's «سِوَى نَافِعٍ فِي النَّمْلِ
  /// وَالشَّامِ مُخْبِرٌ», 791's «وَهْوَ في الثَّانِي أَتَى رَاشِدًا وَلاَ», 793's «وَهُمْ
  /// عَلَى أُصُولِهِمْ وَامْدُدْ لِوَى حَافِظٍ بَلَا»; the Durrah's 25 whole, 26's
  /// «وَفِي الثَّانِ أَخْبِرْ حُطْ» (the user, 2026-12-07).
  static const _repeatedQuestionSpans = <(Poem, int), (int, int)>{
    (Poem.shatibiyya, 789): (0, 99),
    (Poem.shatibiyya, 790): (0, 6),
    (Poem.shatibiyya, 791): (7, 13),
    (Poem.shatibiyya, 793): (4, 11),
    (Poem.durrah, 25): (0, 99),
    (Poem.durrah, 26): (0, 4),
  };

  /// A reading of the repeated question's two words (أَءِذَا ... أَءِنَّا) in its
  /// eleven places: asked, told, eased or with the alif between (the user,
  /// 2026-12-07: الصافات ٥٣ first, then all of them).
  static bool _repeatedQuestion(Variant v) =>
      !v.stopOnly &&
      _repeatedQuestionWords.contains('${v.surah}:${v.ayah}:${v.word}') &&
      RegExp('همز|استفهام|إخبار|إدخال').hasMatch(v.description) &&
      !v.description.contains('نقل');

  static const _repeatedQuestionWords = {
    '13:5:4', '13:5:7', // الرعد
    '17:49:1', '17:49:5', '17:98:6', '17:98:10', // الإسراء
    '23:82:1', '23:82:6', // المؤمنون
    '27:67:3', '27:67:7', // النمل
    '29:28:4', '29:29:0', // العنكبوت
    '32:10:1', '32:10:5', // السجدة
    '37:16:0', '37:16:5', '37:53:0', '37:53:5', // الصافات
    '56:47:2', '56:47:7', // الواقعة
    '79:10:1', '79:11:0', // النازعات
  };

  static bool _susiIbad(Poem poem, Variant v) =>
      poem == Poem.shatibiyya &&
      v.riwayaId == 'susi' &&
      v.surah == 39 &&
      v.ayah == 17 &&
      v.word == 11;

  static bool _warshOpenWaw(Poem poem, Variant v, String hafs) =>
      poem == Poem.shatibiyya &&
      v.riwayaId == 'warsh' &&
      v.description.contains('إبدال الهمزة واوًا') &&
      hafs.contains('ُؤَ');

  static bool _warshQad(Poem poem, Variant v) =>
      poem == Poem.shatibiyya &&
      v.riwayaId == 'warsh' &&
      v.description.startsWith('بإدغام الدال في ال');

  /// A cited bayt shown with no box, its evidence in another beside it:
  /// Warsh's ra after a quiet letter after a kasra, 343 shown, the evidence
  /// 344's «وَلَمْ يَرَ فَصْلاً سَاكِنًا بَعْدَ كَسْرَةٍ» alone; «هُزُؤًا، كُفُؤًا» with
  /// the hamza, 461 shown, the evidence 460's «وَهُزْؤاً وَكُفْؤاً في السَّوَاكِنِ
  /// فُصِّلَا» alone; Warsh's «قَدۡ ضَلَّ»، 262 shown, the evidence in 263 (the
  /// user, 2026-12-06).
  bool shownOnly(
    Poem poem,
    Variant v,
    int n,
    Set<int> mention, [
    String hafs = '',
  ]) =>
      n == 262 && _warshQad(poem, v) ||
      n == 214 && _warshOpenWaw(poem, v, hafs) ||
      n == 792 && poem == Poem.shatibiyya && _repeatedQuestion(v) ||
      // 461's «وَضُمَّ لِبَاقِيهِمْ» evidence of «هُزُؤًا» too, as in the lamp
      // (the user, 2026-12-14).
      poem == Poem.shatibiyya && n == 343 && mention.contains(344);

  /// The reviewed evidence of a bayt; null where it was not reviewed.
  List<EvidenceSpan>? evidence(Poem poem, int n) =>
      _evidence['${poem.name}:$n'];

  final Map<Poem, List<Bayt>> _verses;
  final Map<int, BaytExplanation> _explanations;
  final Map<Poem, Map<String, Set<int>>> _quotationCache = {};

  static const source = 'الموسوعة القرآنية quranpedia.net';

  static Future<Manzumat>? _loading;

  static Future<Manzumat> load([AssetBundle? bundle]) =>
      _loading ??= _load(bundle ?? rootBundle);

  static Future<Manzumat> _load(AssetBundle bundle) async {
    // Off the thread that draws the pages.
    final json = await decodeJsonApart(
      await bundle.loadString('assets/data/manzumat.json'),
    ) as Map<String, dynamic>;
    List<Bayt> verses(String key) => [
      for (final v in json[key] as List)
        (
          n: v[0] as int,
          chapter: v[1] as String,
          sadr: v[2] as String,
          ajz: v[3] as String,
        ),
    ];
    final explanations = await decodeJsonApart(
      await bundle.loadString('assets/data/poem_explanations.json'),
    ) as Map<String, dynamic>;
    Map<int, BaytExplanation> explained(String poem, Object? source) => {
      for (final e in explanations[poem] as List? ?? const [])
        // Told once, under each bayt of the group it explains.
        for (final n in (e[4] as List).cast<int>())
          n: BaytExplanation(
            e[1] as String,
            (e.length > 5 ? e[5] : source) as String,
            e[2] as String,
            e[3] as String,
            (e[4] as List).cast<int>(),
          ),
    };
    // The Shatibiyya's sharh: al-Qadi's «الوافي», short and plain, over Abu
    // Shama's «إبراز المعاني» (the user, 2026-12-08); Abu Shama's where it
    // is not bundled.
    Map<String, dynamic>? wafi;
    try {
      wafi = await decodeJsonApart(
        await bundle.loadString('assets/data/poem_explanations_wafi.json'),
      ) as Map<String, dynamic>;
    } catch (_) {}
    final sharh = wafi ?? explanations;
    final shatibiyya = {
      for (final e in sharh['shatibiyya'] as List)
        e[0] as int: BaytExplanation(
          e[1] as String,
          (e.length > 5 ? e[5] : sharh['source']) as String,
          e[2] as String,
          e[3] as String,
          (e[4] as List).cast<int>(),
        ),
    };
    var evidence = <String, List<EvidenceSpan>>{};
    try {
      final spans = await decodeJsonApart(
        await bundle.loadString('assets/data/evidence_spans.json'),
      ) as Map<String, dynamic>;
      evidence = {
        for (final MapEntry(:key, :value) in spans.entries)
          key: [
            for (final e in value as List)
              (
                keys: ((e as Map)['k'] as List).cast<String>(),
                span: e['s'] == null
                    ? null
                    : ((e['s'] as List)[0] as int, (e['s'] as List)[1] as int),
              ),
          ],
      };
    } catch (_) {
      // Not bundled: the rule finds the evidence.
    }
    var rumuz = <String, Set<int>>{};
    try {
      final found = await decodeJsonApart(
        await bundle.loadString('assets/data/rumuz.json'),
      ) as Map<String, dynamic>;
      rumuz = {
        for (final MapEntry(:key, :value) in found.entries)
          key: (value as List).cast<int>().toSet(),
      };
    } catch (_) {
      // Not bundled: the evidence drawn without its rumuz.
    }
    return Manzumat._(
      {Poem.shatibiyya: verses('shatibiyya'), Poem.durrah: verses('durrah')},
      shatibiyya,
      explained('durrah', explanations['durrahSource']),
      evidence,
      rumuz,
    );
  }

  /// The Durrah's sharh: al-Zubaydi's, under each bayt it explains.
  final Map<int, BaytExplanation> _durrahExplanations;

  BaytExplanation? explanation(Poem poem, int n) =>
      poem == Poem.shatibiyya ? _explanations[n] : _durrahExplanations[n];

  List<Bayt> verses(Poem poem) => _verses[poem]!;

  /// The chapters of [poem], in order.
  List<String> chapters(Poem poem) => [
    ...{for (final v in verses(poem)) v.chapter},
  ];

  /// Where [reading] (of [hafs], the Hafs word(s), in surah [surah]) is
  /// stated, with the surah names of the mushaf ([surahNames], 1-based by
  /// number - 1) to find the chapter of the farsh.
  Reference referenceOf(
    Variant reading,
    String hafs,
    int surah,
    List<String> surahNames, {
    Iterable<KharoufEntry> entries = const [],
  }) {
    reading = _ownWording(reading);
    // Each word's witnesses found once: a word opened again shows at once.
    final key = [
      identityHashCode(reading),
      reading.riwayaId,
      reading.surah,
      reading.ayah,
      reading.word,
      reading.count,
      reading.kind.name,
      reading.rule,
      reading.text,
      reading.description,
      hafs,
      surah,
      for (final e in entries) identityHashCode(e),
    ].join('|');
    final kept = _references.remove(key);
    if (kept != null) return _references[key] = kept;
    var found = _referenceOf(
      reading,
      hafs,
      surah,
      surahNames,
      entries: entries,
    );
    // Not where the word's own farsh is cited for its silah (Abu Ja'far's
    // «يَضُرُّكُمُۥ» with the Durrah's 88).
    final fixed = _yaqubHa(reading, hafs);
    if (fixed != null &&
        !(reading.shownDescription.contains('صلة') &&
            found.verses.any(
              (b) =>
                  found.mention.contains(b.n) &&
                  b.chapter.contains('سُوْرَ') &&
                  !b.chapter.startsWith('بَابُ') &&
                  // Not Umm al-Qur'an's usul: Hamza's «عَلَيْهِمْ إِلَيْهِمْ
                  // حَمْزَةٌ» (110) is no silah's, «يَتۡلُواْ عَلَيۡهِمۡ» (البقرة
                  // ١٢٩) its 111 (the user, 2026-12-15).
                  !_letters(b.chapter).contains('امالقران'),
            ))) {
      found = fixed;
    }
    // Nafi''s «ٱلنَّبِيٓـِٔينَ، ٱلنُّبُوٓءَةَ»: Abu Ja'far apart from him, the Durrah's
    // «أَجِدْ بَابَ النُّبُوَّةِ وَالنَّبِيْ يِّ أَبْدِلْ لَهُ» (35) beside 458 (the
    // user, 2026-12-09).
    if (const {'qalun', 'warsh'}.contains(reading.riwayaId) &&
        found.poem == Poem.shatibiyya &&
        found.mention.contains(458) &&
        !found.asl.any((b) => b.n == 35)) {
      found = (
        poem: found.poem,
        chapter: found.chapter,
        verses: found.verses,
        mention: found.mention,
        fromBook: found.fromBook,
        bookExplanation: found.bookExplanation,
        asl: [
          ...found.asl,
          for (final b in verses(Poem.durrah))
            if (b.n == 35) b,
        ],
      );
    }
    // A Durrah reader's word of the seven's farsh: the Durrah's bayt of it
    // too, where not already cited (the user, 2026-11-18).
    if (Poem.of(reading.riwayaId) == Poem.durrah &&
        reading.kind != VariantKind.usul) {
      final told = {
        if (found.poem == Poem.durrah) ...found.mention,
        for (final b in found.asl) b.n,
      };
      final more = durrahBesideSeven(
        reading.surah,
        reading.ayah,
        reading.word,
        hafs,
      ).difference(told);
      if (more.isNotEmpty) {
        found = (
          poem: found.poem,
          chapter: found.chapter,
          verses: found.verses,
          mention: found.mention,
          fromBook: found.fromBook,
          bookExplanation: found.bookExplanation,
          asl: [
            for (final b in verses(Poem.durrah))
              if (more.contains(b.n)) b,
            ...found.asl,
          ],
        );
      }
    }
    // A word whose Durrah bayts the user named alone: no other Durrah bayt
    // found by its letters (قَالَ ٱعۡلَمۡ, «وَأَعْلَمُ فُزْ» (82) only, not 62 or
    // 78 where «اعْلَمْ» is a word of the poem; the user, 2026-12-16).
    final only =
        _durrahOnlyAt['${reading.surah}:${reading.ayah}:${reading.word}'];
    if (only != null && Poem.of(reading.riwayaId) == Poem.durrah) {
      found = (
        poem: found.poem,
        chapter: found.chapter,
        verses: found.verses,
        mention: found.poem == Poem.durrah
            ? found.mention.intersection(only)
            : found.mention,
        fromBook: found.fromBook,
        bookExplanation: found.bookExplanation,
        asl: [
          for (final b in found.asl)
            if (found.poem != Poem.durrah && !verses(Poem.durrah).contains(b) ||
                only.contains(b.n))
              b,
        ],
      );
    }
    // A word whose Shatibiyya bayts the user named alone, the bayt next to
    // it left out: «وَكَفَّلَهَا» (آل عمران ٣٧) «وَكَفَّلَهاَ الْكُوفِيْ ثَقِيلاً»
    // (552), «زَكَرِيَّا» «وَقُلْ زَكَرِيَّا دُونَ هَمْزِ ...» (553) (the user,
    // 2026-12-23).
    final alone =
        _shatibiyyaOnlyAt['${reading.surah}:${reading.ayah}:${reading.word}'];
    if (alone != null &&
        found.poem == Poem.shatibiyya &&
        found.mention.intersection(alone).isNotEmpty) {
      found = (
        poem: found.poem,
        chapter: found.chapter,
        // A bayt named but not found added («وَحَفْصٌ هُناَ اجْتَلَا» before
        // «وَبِالْغَيْبِ عَنْهُ تَجْمَعُونَ», 574-575; the user, 2026-12-29).
        verses: [
          for (final b in {
            for (final b in found.verses)
              if (!found.mention.contains(b.n) || alone.contains(b.n)) b,
            for (final b in verses(Poem.shatibiyya))
              if (alone.contains(b.n)) b,
          }.toList()..sort((x, y) => x.n.compareTo(y.n)))
            b,
        ],
        mention: alone,
        fromBook: found.fromBook,
        bookExplanation: found.bookExplanation,
        asl: found.asl,
      );
    }
    _references[key] = found;
    if (_references.length > referencesKept) {
      _references.remove(_references.keys.first);
    }
    return found;
  }

  /// Ya'qub's «عَلَيۡهُمۡ» and «لَا خَوۡفَ», whatever the book's entry there:
  /// the ha before a sakin, its mim joined to it, «وَقَبْلَ سَاكِنٍ أَتْبِعًا حُزْ
  /// غَيْرُهُ أَصْلَهُ تَلَا» (13) (عَلَيۡهُمُ ٱلذِّلَّةُ); else «وَاكْسِرْ عَلَيْهِمْ ...
  /// سِوَى الْفَرْدِ» (11-12); «لَا خَوۡفَ» «لاَ خَوْفَ بِالْفَتْحِ حُوِّلَا» (65) (the
  /// user, 2026-12-09).
  Reference? _yaqubHa(Variant v, String hafs) {
    // The silah of the mim wherever the book's entry stands (فَلَا خَوۡفٌ
    // عَلَيۡهِمُۥ، البقرة ٦٢): 111, with 112 before a hamza al-qat'; Abu
    // Ja'far's «وَصِلْ ضَمَّ مِيْمِ الْجَمْعِ أَصْلٌ» (الدرة ١٣) (the user,
    // 2026-12-09).
    final sakinHamza = RegExp('[أؤئ]ۡ').hasMatch(hafs);
    // Abu Ja'far's quiet hamza made a madd: «وَسَاكِنَهُ حَقِّقْ حِمَاهُ
    // وَأَبْدِلَنْ» (الدرة ٢٨) (يَأۡمُرُكُمۡ، the user, 2026-12-09).
    if (v.isUsul &&
        const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId) &&
        hafs.contains('أۡ') &&
        const {
          'بإبدال الهمزة ألفًا',
          'بإبدال الهمزة الساكنة ألفًا',
        }.contains(v.shownDescription)) {
      return _reference(Poem.durrah, {28});
    }
    final d = v.shownDescription;
    if (v.isUsul &&
        (d == 'بصلة ميم الجمع' ||
            d == 'بإبدال الهمزة الساكنة ألفًا، بصلة ميم الجمع')) {
      if (const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId)) {
        return _reference(Poem.durrah, {13});
      }
      // Warsh's quiet hamza made a madd with the silah (يَامُرُكُمُۥٓ): «إِذَا
      // سَكَنَتْ فَاءً مِنَ الْفِعْلِ هَمْزَةٌ فَوَرْشٌ يُرِيهَا حَرْفَ مَدٍّ مُبَدِّلَا»
      // (214); its silah told with Qalun in the silah's row.
      if (v.riwayaId == 'warsh' &&
          sakinHamza &&
          v.shownDescription.contains('إبدال الهمزة')) {
        return _reference(Poem.shatibiyya, {214});
      }
      if (Poem.of(v.riwayaId) == Poem.shatibiyya) {
        return _reference(
          Poem.shatibiyya,
          mimBeforeHamza.contains(
                '${v.surah}:${v.ayah}:${v.word + v.count - 1}',
              )
              ? {111, 112}
              : {111},
        );
      }
    }
    // Khalaf al-'Ashir's ha with the damma before a sakin (بِهُمُ ٱلۡأَسۡبَابُ):
    // Hamza's bayts, and the Durrah's «غَيْرُهُ أَصْلَهُ تَلَا» (13) (the user,
    // 2026-12-16).
    if (v.isUsul &&
        const {'idris', 'ishaq'}.contains(v.riwayaId) &&
        v.shownDescription == 'بضم الهاء إتباعًا للميم قبل الساكن') {
      return _reference(Poem.shatibiyya, {113, 114}, {13});
    }
    if (!const {'ruways', 'rawh'}.contains(v.riwayaId)) return null;
    final Set<int> mention;
    var asl = const <int>{};
    // Each of the Durrah's bayts to its own (the user, 2026-12-16): Ya'qub's
    // ha «وَالضَّمُّ فِي الْهَاءِ حُلَّلَا / عَنِ الْيَاءِ إِنْ تَسْكُنْ سِوَى الْفَرْدِ»
    // (11-12), its mim before a sakin, with the damma or the kasr (يُرِيهُمُ
    // ٱللَّهُ، بِهِمِ ٱلۡأَسۡبَابُ), «وَقَبْلَ سَاكِنٍ أَتْبِعًا حُزْ» (13); no more
    // the Shatibiyya's 113-114 for the kasr (2026-12-15).
    if (v.rule == 'ha_damir') {
      // Before a sakin (يُرِيهُمُ ٱللَّهُ، عَلَيۡهُمُ ٱلذِّلَّةُ), its mim told with the
      // ha, no row of its own: 13 too (the user, 2026-12-16).
      mention = RegExp(r'هُمُ$').hasMatch(v.text) ? {11, 12, 13} : {11, 12};
    } else if (v.rule == 'mim_jam' ||
        v.isUsul && v.shownDescription.contains('ميم الجمع إتباعًا')) {
      mention = {13};
    } else if (!v.isUsul && _letters(v.text).contains('خوف')) {
      // «لَا خَوۡفَ عَلَيۡهُمۡ»: «وَاكْسِرْ عَلَيْهِمْ ... سِوَى الْفَرْدِ» (11-12)
      // first.
      mention = {65};
      if (v.text.contains('يۡهُمۡ')) asl = {11, 12};
    } else {
      return null;
    }
    return _reference(Poem.durrah, mention, asl);
  }

  Reference _reference(Poem poem, Set<int> mention, [Set<int> asl = const {}]) {
    final all = verses(poem);
    final first = all.firstWhere((b) => b.n == mention.first);
    return (
      poem: poem,
      chapter: first.chapter,
      verses: [
        for (final b in all)
          if (b.chapter == first.chapter || mention.contains(b.n)) b,
      ],
      mention: mention,
      fromBook: false,
      bookExplanation: const {},
      asl: [
        for (final b in verses(Poem.durrah))
          if (asl.contains(b.n)) b,
      ],
    );
  }

  /// The words whose witnesses are kept, the last opened.
  static const referencesKept = 500;
  final _references = <String, Reference>{};

  Reference _referenceOf(
    Variant reading,
    String hafs,
    int surah,
    List<String> surahNames, {
    Iterable<KharoufEntry> entries = const [],
  }) {
    // Rawh's «صراط، الصراط» with the sad, as his asl Abu 'Amr: Qunbul's bayt
    // in the Shatibiyya, «وَمَالِكِ يَوْمِ الدِّينِ رَاوِيهِ نَاصِرٌ وَعِنْدَ سِرَاطٍ
    // وَالسِّرَاطَ لِ قُنْبُلَا» (108), with the Durrah's two, Ruways alone with
    // the sin (the user, 2026-12-08). Khalaf al-'Ashir's with the sad, no
    // ishmam: the same 108 with the Durrah's 10, not Hamza's «وَالصَّادُ زَاياً اشِمَّهَا» (109).
    final khalafAshir = const {'ishaq', 'idris'}.contains(reading.riwayaId);
    if ((reading.riwayaId == 'rawh' || khalafAshir) &&
        !reading.isUsul &&
        RegExp(
          r'^[وف]?(ال)?صرط',
        ).hasMatch(_letters('${reading.text} $hafs'.trim().split(' ').first))) {
      final b108 = verses(Poem.shatibiyya).firstWhere((b) => b.n == 108);
      return (
        poem: Poem.shatibiyya,
        chapter: b108.chapter,
        verses: [
          for (final b in verses(Poem.shatibiyya))
            if (b.chapter == b108.chapter) b,
        ],
        mention: const {108},
        fromBook: false,
        bookExplanation: const {},
        asl: [
          // Khalaf al-'Ashir named by «فَأَسْجِلَا»'s fa (the user,
          // 2026-12-08).
          for (final b in verses(Poem.durrah))
            if (b.n == 10 || b.n == 11 && !khalafAshir) b,
        ],
      );
    }
    final poem =
        _istuhiqqa(reading) ||
            _kharraqu(reading) ||
            _sihr(reading) ||
            _nunajji(reading) ||
            _tadhakkarun(reading) ||
            _hisad(reading) ||
            _aamantum(reading) ||
            _abuJafarBiis(reading) ||
            _durrahBesideShatibiyya.containsKey(_at(reading)) &&
                qiraaOf(reading.riwayaId).id == 'abu_jafar' ||
            _yaqubShatibiyya(reading) != null ||
            reading.riwayaId == 'ruways' && _kafirin(reading, hafs) ||
            _khalafFatathabbatu(reading) ||
            // «وَلَٰكِنِ ٱلشَّيَٰطِينُ» (البقرة ١٠٢), the Durrah silent: 474 for its
            // readers too, not «وَلَكِنْ وَبَعْدُ انْصِبْ» (74) of «وَلَٰكِنَّ ٱلۡبِرَّ»
            // (the user, 2026-12-10).
            _at(reading) == '2:102:10' ||
            _hafsSaktLeft(reading) ||
            _kafHaSad(reading) ||
            _nabadhtuha(reading) ||
            _fihiMuhana(reading) ||
            _tasin(reading).isNotEmpty ||
            _ayatAnkabut(reading) ||
            _tanawush(reading) ||
            _luluFatir(reading) ||
            _waliNaja(reading) ||
            _yulhidun(reading).isNotEmpty ||
            // Khalaf al-'Ashir's ishmam of a sad before a dal: the Durrah's 95
            // is Ruways's («طِبْ»), his asl's 603 (the user, 2026-11-25).
            reading.rule == 'ishmam_sad' &&
                hafs.contains('صۡد') &&
                const {'ishaq', 'idris'}.contains(reading.riwayaId) ||
            // A Durrah reader's «قَد» merged, the Durrah silent: his asl's
            // bayt, after the Durrah's two.
            (_idghamQad(reading, hafs) ||
                    _idghamTa(reading, hafs) ||
                    _idghamIdh(reading, hafs) ||
                    _idghamHalBal(reading, hafs) ||
                    _raaaAnam(reading, hafs).isNotEmpty) &&
                Poem.of(reading.riwayaId) == Poem.durrah ||
            (_idghamDhal(reading, hafs) ||
                    // Not «كُفُؤًا» (الإخلاص ٤), told in the Durrah:
                    // «وَكُفْؤًا سُكُونُ الْفَاءِ حِصْنٌ».
                    reading.rule == 'hamza_zaida' &&
                        _at(reading) != '112:4:3' ||
                    reading.rule == 'ana_madd' ||
                    // «ٱلصَّٰبِـِٔينَ» with Nafi'; his bab of «مُسۡتَهۡزُونَ» has
                    // its verse in the Durrah.
                    reading.rule == 'hamza_hadhf' &&
                        RegExp('صب[يو]ن').hasMatch(_letters(reading.text))) &&
                qiraaOf(reading.riwayaId).id == 'abu_jafar'
        ? Poem.shatibiyya
        : Poem.of(reading.riwayaId);
    var chapter =
        _usulChapter(poem, reading, hafs) ??
        _surahChapter(poem, surah, surahNames) ??
        chapters(poem).first;
    var inChapter = [
      for (final v in verses(poem))
        if (v.chapter == chapter) v,
    ];
    // A book entry may quote evidence for several readers and several rules.
    // For usul, keep the selected rule's chapter; farsh quotations may cite
    // another chapter. Only use entries naming this narrator.
    final quoted = <int>{};
    final bookExplanation = <int, String>{};
    for (final e in entries) {
      final mine = e.readings.where(
        (r) =>
            (r.riwayat.contains(reading.riwayaId) ||
                r.disputed.contains(reading.riwayaId)) &&
            // A stop's reading not a farsh's: Hisham's stop on «فَجَزَآءٞ»
            // (٢٥٠) not cited by «وَمَا قَبْلَهُ التَّحْرِيكُ» (١٥٨) for his
            // «فَجَزَآءُ مِثۡلِ» (المائدة ٩٥; the user, 2027-01-01).
            (reading.isUsul || reading.stopOnly || !r.stopOnly),
      );
      if (mine.isEmpty) continue;
      // A quote found in several bayts («الْغَيْبُ شَايَعَ دُخْلُلَا»): those of
      // the surah's own chapter when it has one (يَعۡبُدُونَ، البقرة ٨٣: 463
      // alone, the user, 2026-11-22).
      final own = reading.isUsul
          ? null
          : _surahChapter(poem, surah, surahNames);
      Set<int> narrowed(Set<int> found) {
        if (found.length < 2 || own == null) return found;
        final mine = {
          for (final b in verses(poem))
            if (found.contains(b.n) && b.chapter == own) b.n,
        };
        return mine.isEmpty ? found : mine;
      }

      final ids = {
        for (final quote in e.verses) ...narrowed(quotedVerses(poem, quote)),
      };
      for (final b in verses(poem).where(
        (b) =>
            ids.contains(b.n) &&
            (!reading.isUsul || b.chapter == chapter) &&
            _citationFits(poem, reading, b.n, hafs),
      )) {
        quoted.add(b.n);
        bookExplanation[b.n] = [
          for (final r in mine)
            [
              if (r.text.isNotEmpty) 'القراءة: «${r.text}».',
              r.how,
              if (r.taqlil) 'بالتقليل.',
              if (r.stopOnly) 'وقفًا فقط.',
              for (final (note, readers) in r.notes)
                if (readers.contains(reading.riwayaId)) note,
            ].where((s) => s.isNotEmpty).join(' '),
        ].where((s) => s.isNotEmpty).join('\n');
      }
    }
    if (quoted.isNotEmpty) {
      final citedChapters = {
        for (final b in verses(poem))
          if (quoted.contains(b.n)) b.chapter,
      };
      inChapter = [
        for (final b in verses(poem))
          if (citedChapters.contains(b.chapter)) b,
      ];
      chapter = citedChapters.join(' • ');
    }
    // Exact word forms, not substring matches against common Arabic letters.
    // Each key with whether its word begins with an alif or a hamza: not
    // «أَمَانِيَّ» named by «مِنِّيْ» (545), the skeleton alike without them
    // (the user, 2026-12-10).
    final keys = <(String, bool)>{
      for (final w in [...hafs.split(' '), ...reading.text.split(' ')])
        if (skeleton(w).length >= 3 &&
            !_common.map(skeleton).contains(skeleton(w)))
          (skeleton(w), _alifFirst(w)),
    };
    bool names(Bayt v) => '${v.sadr} ${v.ajz}'.split(' ').any((word) {
      final w = skeleton(word);
      return keys.any(
        (k) =>
            w == k.$1 && _alifFirst(word) == k.$2 ||
            (w == 'و${k.$1}' || w == 'ف${k.$1}') &&
                _alifFirst(word, prefixed: true) == k.$2,
      );
    });
    final ruleVerses = _ruleVerses(poem, reading, hafs);
    // The verses reviewed for the word stand whole, though the book quotes one.
    final reviewed = _reviewedVerses(poem, reading, hafs);
    // A reviewed bayt in another chapter than the book's quote (the sin of
    // «يَحۡسَبَنَّ» in al-Baqara beside its ya in Al 'Imran): its chapter too.
    final told = {for (final b in inChapter) b.chapter};
    final more = {
      for (final b in verses(poem))
        if (reviewed.contains(b.n) && !told.contains(b.chapter)) b.chapter,
    };
    if (more.isNotEmpty) {
      inChapter = [
        for (final b in verses(poem))
          if (told.contains(b.chapter) || more.contains(b.chapter)) b,
      ];
      chapter = [
        for (final c in chapters(poem))
          if (told.contains(c) || more.contains(c)) c,
      ].join(' • ');
    }
    // Al-Bazzi's ta's each with «وَفي الْوَصْلِ لِلْبَزِّيِّ شَدِّدْ تَيَمَّمُوا»,
    // though the book quotes its own bayt alone (the user, 2026-12-31).
    final bazziTa = _bazziTa(poem, reading);
    final selected = reviewed.isNotEmpty
        ? reviewed
        : bazziTa.isNotEmpty
        ? bazziTa
        : quoted.isNotEmpty
        ? quoted
        : ruleVerses.isNotEmpty
        ? ruleVerses
        : {
            for (final v in inChapter)
              if (names(v)) v.n,
          };
    // The Durrah's «وَالاذْنُ وَسُحْقًا الاُكْلُ ...» (75) names the words that
    // the bayt before it rules «أُثْقِلَا»: cited with it.
    final cited = poem == Poem.durrah && selected.contains(75)
        ? {...selected, 74}
        : selected;
    final mention = {
      for (final b in inChapter)
        if (cited.contains(b.n)) b.n,
    };
    final abuJafar = qiraaOf(reading.riwayaId).id == 'abu_jafar';
    // Khalaf al-'Ashir's as Abu Ja'far's: the Durrah silent, his asl's bayt in
    // the Shatibiyya, Hamza's, with the Durrah's two (the user, 2026-11-14).
    final khalaf = qiraaOf(reading.riwayaId).id == 'khalaf';
    final beside = _durrahBesideShatibiyya[_at(reading)];
    // A Shatibiyya reader's word is cited from the Shatibiyya alone, the
    // Durrah's bayt left to the Durrah's readers (the user, 2026-11-18).
    final asl = !abuJafar && !khalaf
        ? const <Bayt>[]
        : khalaf
        ? durrahAsl
        : beside != null
        ? [
            for (final b in verses(Poem.durrah))
              if (beside.contains(b.n)) b,
          ]
        : durrahAsl;
    // Ya'qub's «كَٰشِفَٰتٌ ضُرَّهُۥ، مُمۡسِكَٰتٌ رَحۡمَتَهُۥ» (الزمر ٣٨), the Durrah
    // silent: Abu 'Amr's bayt in the Shatibiyya, «وَقُلْ كَاشِفاَتٌ مُمْسِكَاتٌ
    // مُنَوِّناً» (1006) (the user, 2026-12-07).
    if (poem == Poem.durrah &&
        const {'ruways', 'rawh'}.contains(reading.riwayaId) &&
        (reading.surah == 39 &&
                reading.ayah == 38 &&
                (reading.word == 21 || reading.word == 28) ||
            // «يَقۡضِ» (الأنعام ٥٧), not the Durrah's 56 (the user, 2027-01-01).
            reading.surah == 6 && reading.ayah == 57 && reading.word == 17)) {
      final abuAmr = _referenceOf(
        _as(reading, 'susi'),
        hafs,
        surah,
        surahNames,
        entries: entries,
      );
      if (abuAmr.poem == Poem.shatibiyya && abuAmr.mention.isNotEmpty) {
        return abuAmr;
      }
    }
    // Abu Ja'far's, the Durrah silent: Nafi''s bayt in the Shatibiyya, as
    // Qalun's reading of it, after the Durrah's two.
    final silent =
        mention.isEmpty ||
        abuJafar &&
            _durrahSilentOnAbuJafar.contains(
              '${reading.surah}:${reading.ayah}:${reading.word}',
            ) ||
        khalaf &&
            _durrahSilentOnKhalaf.contains(
              '${reading.surah}:${reading.ayah}:${reading.word}',
            );
    if ((abuJafar || khalaf) &&
        poem == Poem.durrah &&
        silent &&
        asl.isNotEmpty) {
      final nafi = _referenceOf(
        khalaf ? _as(reading, 'khalaf_hamzah') : _asQalun(reading),
        hafs,
        surah,
        surahNames,
        entries: entries,
      );
      if (nafi.poem == Poem.shatibiyya && nafi.mention.isNotEmpty) {
        return (
          poem: nafi.poem,
          chapter: nafi.chapter,
          verses: nafi.verses,
          mention: nafi.mention,
          fromBook: nafi.fromBook,
          bookExplanation: nafi.bookExplanation,
          asl: asl,
        );
      }
    }
    // Abu Ja'far's, no bayt of the Durrah nor of the Shatibiyya found for it:
    // the Durrah's two alone.
    if ((abuJafar || khalaf) && mention.isEmpty && asl.isNotEmpty) {
      return (
        poem: Poem.durrah,
        chapter: asl.first.chapter,
        verses: asl,
        mention: {for (final b in asl) b.n},
        fromBook: false,
        bookExplanation: const {},
        asl: const [],
      );
    }
    return (
      poem: poem,
      chapter: chapter,
      verses: [
        for (final b in inChapter)
          citedPart(
            poem,
            reading.riwayaId,
            b,
            majraha: reading.surah == 11 && reading.ayah == 41,
            surah: reading.surah,
            ayah: reading.ayah,
          ),
      ],
      mention: mention,
      fromBook: quoted.isNotEmpty,
      bookExplanation: bookExplanation,
      asl: poem == Poem.shatibiyya ? asl : const [],
    );
  }

  /// Words a bayt of the Durrah names for another of its three, Abu Ja'far
  /// left to his asl: «فَنُـۨجِي» (يوسف ١١٠), «نُجِّيَ حَامِدٌ» Ya'qub's;
  /// «إِنَّا دَمَّرۡنَٰهُمۡ» (النمل ٥١), «وَإِنَّا وَإِنَّ افْتَحْ حَلاَ»; «فَذَٰنِكَ»
  /// (القصص ٣٢), «فَذَانِكَ يُعْتَلَا».
  /// «أُذُن» and «أُذُنَيۡهِ», where Nafi' quiets the dhal.
  static const _udhun = {
    '5:45:10',
    '5:45:11',
    '9:61:6',
    '9:61:8',
    '31:7:11',
    '69:12:4',
  };

  // Khalaf al-'Ashir's, the book's quote from another chapter (Durrah 56, the
  // zawaid, for «يَقۡضِ» الأنعام ٥٧): his asl's bayt and the Durrah's two (the
  // user, 2026-11-14).
  static const _durrahSilentOnKhalaf = {'6:57:17', '7:40:7', '2:184:20'};
  static const _durrahSilentOnAbuJafar = {
    // «يَقُصُّ» (الأنعام ٥٧) as Hafs, not the Durrah's 56 the book quotes (the
    // user, 2027-01-01).
    '6:57:17',
    '12:110:10',
    '27:51:5',
    '28:32:14',
    '30:54:4',
    '30:54:9',
    '30:54:16',
  };

  /// Abu Ja'far's words cited in both: the Shatibiyya's bayt of the word,
  /// the Durrah's of Abu Ja'far over it. «وَنَآءَ» (الإسراء ٨٣، فصلت ٥١):
  /// «نَآى أَخِّرْ مَعاً هَمْزَهُ مَلَا» and «نَاءَ أُدْ مَعًا».
  static const _durrahBesideShatibiyya = {
    '17:83:5': {147},
    '41:51:5': {147},
  };

  static String _at(Variant v) => '${v.surah}:${v.ayah}:${v.word}';

  /// The Durrah's bayts of a word where a reader of the seven has a farsh,
  /// cited for the Durrah's readers there, whether they read with him or not
  /// (Khalaf al-'Ashir's «يُبَشِّرُ» as Hafs's), never under the seven's (the
  /// user, 2026-11-18; earlier under the Shatibiyya's, 2026-11-15 to 17).
  /// [hafs] is Hafs's word at [word].
  static Set<int> durrahBesideSeven(
    int surah,
    int ayah,
    int word,
    String hafs,
  ) {
    final at = '$surah:$ayah:$word';
    final bare = _letters(hafs);
    final fixed = _durrahBesideSevenAt[at];
    if (fixed != null) return fixed;
    if (_buyut.contains(at)) return const {77};
    // «ٱلۡعِيُونِ»، «شِيُوخٗا»: «... جُيُوبِ شُيُوخًا فِدْ».
    if (bare.contains('عيون')) return const {102};
    // «ٱلۡمَيِّتِ»، «مَّيِّتٖ»: «الْمَيْتَةَ اشْدُدَن / وَمَيْتَهْ وَمَيْتًا أُدْ ... وَفِي
    // الْمَيْتِ حُزْ» (71-72; the user, 2026-12-23).
    if (RegExp(r'^[وف]?(ال)?ميت$').hasMatch(bare) && !hafs.contains('يۡ')) {
      return const {71, 72};
    }
    // «تُقَىٰةٗ» (آل عمران ٢٨): «تَقِيَّةً مَعْ وَضَعْتُ حُمْ» (86; the user,
    // 2026-12-23).
    if (surah == 3 && ayah == 28 && bare.startsWith('تق')) return const {86};
    // «أُمَّهَٰتِكُمۡ»، «أُمِّ كُلاًّ كَحَفْصِ فُقْ».
    if (bare.startsWith('امهت')) return const {94};
    // «يُبَشِّرُ كُلاًّ فِدْ».
    if (RegExp(r'^[وفل]?[ينت]بشر(?!ي$|وهن)').hasMatch(bare)) return const {87};
    // «أَرَءَيۡتَ» of the question: «وَسَهِّلَا / أَرَيْتَ ...».
    if (RegExp(r'^[وف]?اف?رءيت').hasMatch(bare)) return const {33, 34};
    // «وَكَأَيِّن»: «وَسَهِّلَا / أَرَيْتَ وَإِسْرَائِيْلَ كَائِنْ وَمَدَّ أُدْ» (the
    // user, 2026-12-29).
    if (RegExp(r'^[وف]?كاين$').hasMatch(bare)) return const {33, 34};
    // «قِيَٰمٗا» (النساء ٥): «قِيَامًا وَجُهِّلَا / أَحَلَّ وَنَصْبَ اللهُ وَاللاَّتِ أُدْ»
    // (the user, 2026-12-29).
    if (surah == 4 && ayah == 5 && bare.startsWith('قيم')) {
      return const {94, 95};
    }
    // «وَأُحِلَّ» (النساء ٢٤): «وَجُهِّلَا / أَحَلَّ وَنَصْبَ اللهُ وَاللاَّتِ أُدْ»، not
    // «يَكُنْ فَأَنِّثْ» (the user, 2026-12-30).
    if (surah == 4 && ayah == 24 && RegExp(r'^و?[اأ]حل$').hasMatch(bare)) {
      return const {94, 95};
    }
    // «يَرِثُنِي وَيَرِثُ» (مريم ٦): «يَرِثْ رَفْعُ حُزْ».
    if (surah == 19 && ayah == 6 && RegExp(r'^و?يرث').hasMatch(bare)) {
      return const {153};
    }
    return const {};
  }

  /// Words whose Shatibiyya evidence is the bayts named alone.
  static const _shatibiyyaOnlyAt = {
    '3:37:7': {552},
    '3:37:8': {553},
    '3:37:12': {553},
    // «بِمَا تَعۡمَلُونَ بَصِيرٞ» (آل عمران ١٥٦): «بِمَا يَعْمَلُونَ الْغَيْبُ شَايَعَ
    // دُخْلُلَا» (573) alone, not 579 of آل عمران ١٨٠ (the user, 2026-12-29).
    '3:156:34': {573},
    // «مِّمَّا يَجۡمَعُونَ» (آل عمران ١٥٧): «وَحَفْصٌ هُناَ اجْتَلَا / وَبِالْغَيْبِ عَنْهُ
    // تَجْمَعُونَ» (574-575; the user, 2026-12-29).
    '3:157:13': {574, 575},
    // «وَٱللَّهُ بِمَا تَعۡمَلُونَ خَبِيرٞ» (آل عمران ١٨٠): «وَقُلْ بِمَا يَعْمَلُونَ
    // الْغَيْبُ حَقٌّ وَذُو مَلَا» (579) alone (the user, 2026-12-29).
    '3:180:28': {579},
    // «وَقَٰتَلُواْ وَقُتِلُواْ» (آل عمران ١٩٥): «بِمَا قُتِلُوا التَّشْدِيدُ ...
    // دَرَاكِ» (576-577) and «هُناَ قَاتَلُوا أَخِّرْ شِفَاءً» (585) (the user,
    // 2026-12-29).
    '3:195:24': {576, 577, 585},
    '3:195:25': {576, 577, 585},
    // «يُضَٰعِفۡهَا» (النساء ٤٠): «وَالْعَيْنُ في الْكُلِّ ثُقِّلَا / كَماَ دَارَ وَاقْصُرْ
    // مَعْ مُضَعَّفَةٍ» alone, not 600 (the user, 2026-12-30).
    '4:40:9': {516, 517},
  };

  /// Words whose Durrah evidence is the bayts named alone.
  static const _durrahOnlyAt = {
    // «وَٰحِدَةٗ» (النساء ١١): Abu Ja'far reads as Nafi', no Durrah bayt (94
    // is «فَوَاحِدَةٌ» of النساء ٣; the user, 2026-12-29).
    '4:11:19': <int>{},
    '2:259:60': {82},
    '2:279:3': {83},
    // «وَلَا يَأۡمُرَكُمۡ»: «بَارِئْ بَابَ يَأْمُرْ أَتِمَّ حُمْ» alone (the user, 2026-12-25).
    '3:80:1': {66},
    '3:83:13': {63, 88},
    // «ٱلۡأَنۢبِيَآءَ» (آل عمران ١١٢): 35 alone, not 91 (the user, 2026-12-28).
    '3:112:27': {35},
    // «لَا تَحۡسَبَنَّ … فَلَا تَحۡسَبَنَّهُم» (آل عمران ١٨٨): 83 alone, not 90 of
    // «بِكُفْرٍ وَبُخْلٍ … كَذِيْ فَرَحٍ» (the user, 2026-12-29).
    '3:188:1': {83},
    '3:188:13': {83},
  };

  static const _durrahBesideSevenAt = {
    // «ٱلۡأَنۢبِيَآءَ» (آل عمران ١١٢): «أَجِدْ بَابَ النُّبُوَّةِ وَالنَّبِيْ يِّ أَبْدِلْ لَهُ» (35),
    // not 91 of «يَحْزُنُ ... لَدَى الأَنْبِيَا» (the user, 2026-12-28).
    '3:112:27': {35},
    // «بَارِئِكُمۡ»: «بَارِئْ بَابَ يَأْمُرْ أَتِمَّ حُمْ» (the user, 2026-12-09).
    '2:54:12': {66},
    '2:54:19': {66},
    // «لَا تُضَآرَّ» (البقرة ٢٣٣): «وَاقْرَأْ تُضَارَ كَذَا وَلَا / يُضَارَ ... فَحَرِّكْ
    // إِذًا» (the user, 2026-12-16).
    '2:233:22': {79, 80},
    // «قَالَ ٱعۡلَمۡ» (البقرة ٢٥٩): «وَأَعْلَمُ فُزْ» (82) alone (the user, 2026-12-16).
    '2:259:60': {82},
    // «أَرِنِي» (البقرة ٢٦٠): «سَكِّنَ اَرْنَا وَأَرْنِ حُزْ» (69) (the user, 2026-12-16).
    '2:260:4': {69},
    // «فَأۡذَنُواْ» (البقرة ٢٧٩): «فُقْ فَأَذْنُوا وِلَا» (83) (the user, 2026-12-16).
    '2:279:3': {83},
    // «وَيَقۡتُلُونَ» the second (آل عمران ٢١): «وَفُزْ يَقْتُلُوا» (86) (the
    // user, 2026-12-20).
    '3:21:9': {86},
    // «تُرۡجَعُونَ» (البقرة ٢٨١): «وَيُرْجَعُ كَيْفَ جَا / إِذَا كَانَ لِلأُخْرَى فَسَمِّ حُلًى
    // حَلَا» (63) (the user, 2026-12-16).
    '2:281:2': {63},
    // «فَرِهَٰنٞ» (البقرة ٢٨٣): «رِهَانٌ حِمًى» (84) (the user, 2026-12-16).
    '2:283:7': {84},
    // «أُكُلَهَا» (البقرة ٢٦٥): «أُثْقِلَا / ... أُكْلُهَا الرُّعُبْ ... حَوَى الْعُلَا» (74،
    // 75) (the user, 2026-12-16).
    '2:265:16': {74, 75},
    // «إِثۡمٞ كَبِيرٞ» (البقرة ٢١٩): «كَثِيرُ الْبَا فِدًا»; «قُلِ ٱلۡعَفۡوَ»: «وَانْصِبُوا
    // حُلَا / قُلِ الْعَفْوُ» (the user, 2026-12-16).
    '2:219:7': {78},
    '2:219:18': {78, 79},
    // «وَلَٰكِنَّ ٱلۡبِرَّ» (البقرة ١٧٧): «وَثَقِّلَا / وَلَكِنْ وَبَعْدُ انْصِبْ أَلَا»
    // (the user, 2026-12-16).
    '2:177:8': {73, 74},
    // «يَأۡمُرُكُمۡ» and its like: «بَارِئْ بَابَ يَأْمُرْ أَتِمَّ حُمْ» (the user,
    // 2026-12-16).
    '2:67:6': {66},
    '2:93:21': {66},
    '2:169:1': {66},
    '2:268:3': {66},
    '3:80:1': {66},
    '3:80:7': {66},
    '4:58:2': {66},
    '7:157:12': {66},
    '52:32:1': {66},
    // «تَعۡبُدُونَ»: «يَعْبُدُوا خَاطِبْ فَشَا» (the user, 2026-12-10).
    '2:83:6': {67},
    // «عَمَّا تَعۡمَلُونَ» (البقرة ١٤٩): «خِطَابَ يَقُولُو طِبْ وَقَبْلَ وَمِنْ حَلاَ»
    // (the user, 2026-12-16).
    '2:149:16': {69},
    // «فَأَزَلَّهُمَا»: «أَزَلَّ فَشَا» (the user, 2026-12-08).
    '2:36:0': {65},
    '3:39:7': {86},
    // «لَمَآ» (آل عمران ٨١): «افْتَحْ لِمَا فُلَا» (the user, 2026-12-25).
    '3:81:5': {87},
    // «يَرۡجِعُونَ» (آل عمران ٨٣): «وَقُلْ يُرْجَعُونَ حُمْ» and «وَيُرْجَعُ كَيْفَ جَا
    // ... حُلًى حَلَا» (the user, 2026-12-25).
    '3:83:13': {63, 88},
    '4:11:40': {94},
    '4:11:46': {94},
    '28:59:8': {94},
    '43:4:2': {94},
    '7:123:2': {24},
    '20:71:1': {24},
    '26:49:1': {24},
    '25:17:1': {172},
    '25:74:7': {172},
    '7:111:1': {20},
    '26:36:1': {20},
    '27:25:0': {174},
    '28:34:9': {176},
    '28:82:20': {177},
    '29:28:4': {25, 26},
    '29:32:9': {106, 107},
    '29:33:16': {106, 107},
    '29:38:1': {132},
    '29:58:4': {30},
    '32:24:5': {181},
    '34:23:6': {186},
    '36:68:2': {192},
    '39:36:3': {197},
    '40:26:14': {199},
    '40:26:17': {199},
    '40:67:19': {102},
    '42:5:0': {156},
    '42:23:2': {87, 201},
    '43:57:8': {203},
    '43:81:4': {156},
    '45:6:11': {205},
    '53:12:0': {212},
    '28:39:11': {63, 64},
    '21:95:0': {163},
    '23:111:5': {168},
    '24:52:6': {19},
    '17:23:18': {145},
    '21:67:0': {145},
    '46:17:3': {145},
    '19:90:0': {156},
  };

  /// [v] as Qalun's: Abu Ja'far's reading where the Durrah leaves him to Nafi'.
  static Variant _asQalun(Variant v) => _as(v, 'qalun');

  /// The shown riwaya's reading in the hamesh, «بتشديد الذال، كالرواية
  /// المعروضة»: its bayts sought by its own wording, «بتشديد الذال» (تَذَّكَّرُونَ،
  /// النور ١; the user, 2026-12-19).
  static Variant _ownWording(Variant v) {
    const shown = 'كالرواية المعروضة';
    if (!v.description.endsWith(shown)) return v;
    final own = v.description
        .substring(0, v.description.length - shown.length)
        .replaceAll(RegExp(r'[،,]\s*$'), '')
        .trim();
    final as = _as(v, v.riwayaId);
    return Variant(
      riwayaId: as.riwayaId,
      surah: as.surah,
      ayah: as.ayah,
      word: as.word,
      count: as.count,
      text: as.text,
      kind: as.kind,
      description: own,
      rule: as.rule,
      certified: as.certified,
      bookHow: as.bookHow,
      bookFarsh: as.bookFarsh,
      bookWujuh: as.bookWujuh,
      stopOnly: as.stopOnly,
      stopText: as.stopText,
      marginText: as.marginText,
      ownWays: as.ownWays,
      bandOnly: as.bandOnly,
      noBand: as.noBand,
      bandNote: as.bandNote,
      omission: as.omission,
      usulText: as.usulText,
      usulWays: as.usulWays,
      usulKind: as.usulKind,
      hamesh: as.hamesh,
    );
  }

  /// [v] as [id]'s: read as the riwaya of the Shatibiyya it follows.
  static Variant _as(Variant v, String id) => Variant(
    riwayaId: id,
    surah: v.surah,
    ayah: v.ayah,
    word: v.word,
    count: v.count,
    text: v.text,
    kind: v.kind,
    description: v.description,
    rule: v.rule,
    certified: v.certified,
    bookHow: v.bookHow,
    bookFarsh: v.bookFarsh,
    bookWujuh: v.bookWujuh,
    stopOnly: v.stopOnly,
    stopText: v.stopText,
    marginText: v.marginText,
    ownWays: v.ownWays,
    bandOnly: v.bandOnly,
    noBand: v.noBand,
    bandNote: v.bandNote,
    omission: v.omission,
    usulText: v.usulText,
    usulWays: v.usulWays,
    usulKind: v.usulKind,
    hamesh: v.hamesh,
  );

  /// The part of a bayt cited for a riwaya: «وَمَا بَعْدَ رَاءٍ شَاعَ حُكْمًا» (311)
  /// alone for Hamza and al-Kisa'i, not the rest of the bayt (the user,
  /// 2026-11-26); «مَجۡر۪ىٰهَا» (هود ٤١) with the whole bayt, its «يُوَالِي
  /// بِمَجْرَاهَا وَفِي هُودَ أُنْزِلَا» (the user, 2026-11-26).
  ///
  /// «وَيُنْزِلُ خَفِّفْهُ ...» (468) whole, its evidence boxed to «وَنُنْزِلُ حَقٌّ»
  /// in assets/data/evidence_spans.json; the bayt itself never cut (the user,
  /// 2026-11-28, made plain 2026-12-03).
  Bayt citedPart(
    Poem poem,
    String riwayaId,
    Bayt b, {
    bool majraha = false,
    int? surah,
    int? ayah,
  }) =>
      // Ibn 'Amir's «كُن فَيَكُونَ»: of «وَفي آلِ عِمْرَانٍ في الاُولَى وَمَرْيَمٍ
      // / وَفِي الطَّوْلِ عَنْهُ ...» (477) its place's words alone (the user,
      // 2026-12-24).
      poem == Poem.shatibiyya && b.n == 477 && const {3, 19, 40}.contains(surah)
      ? (
          n: b.n,
          chapter: b.chapter,
          sadr: switch (surah) {
            3 => 'وَفي آلِ عِمْرَانٍ في الاُولَى',
            19 => 'وَمَرْيَمٍ',
            _ => 'وَفِي الطَّوْلِ عَنْهُ',
          },
          ajz: '',
        )
      // «مُضَٰعَفَةٗ» (آل عمران ١٣٠): «وَالْعَيْنُ في الْكُلِّ ثُقِّلَا كَماَ دَارَ
      // وَاقْصُرْ مَعْ مُضَعَّفَةٍ» (516-517), nothing before it (the user,
      // 2026-12-29).
      : poem == Poem.shatibiyya &&
            (surah == 3 && ayah == 130 || surah == 4 && ayah == 40) &&
            (b.n == 516 || b.n == 517)
      ? (
          n: b.n,
          chapter: b.chapter,
          sadr: b.n == 516
              ? 'وَالْعَيْنُ في الْكُلِّ ثُقِّلَا'
              : 'كَماَ دَارَ وَاقْصُرْ مَعْ مُضَعَّفَةٍ',
          ajz: '',
        )
      // Abu 'Amr's «مُرۡجَـُٔونَ» (التوبة ١٠٦): from «تُرْجِئُ هَمْزُهُ», not
      // Hud's «وَوَحِّدْ لَهُمْ» (the user, 2026-12-01).
      : poem == Poem.shatibiyya &&
            surah == 9 &&
            ayah == 106 &&
            b.n == 734 &&
            const {'duri_abuamr', 'susi'}.contains(riwayaId)
      ? (n: b.n, chapter: b.chapter, sadr: 'تُرْجِئُ هَمْزُهُ', ajz: b.ajz)
      // «وَيُنْزِلُ خَفِّفْهُ وَتُنْزِلُ مِثْلُهُ وَنُنْزِلُ حَقٌّ» (468), not «وَهْوَ فِي
      // الْحِجْرِ ثُقِّلَا», but in الحجر and الإسراء (the user, 2026-12-28) and
      // «تُنَزِّلَ» (النساء ١٥٣; the user, 2026-12-31) and «يُنَزَّلُ»
      // (المائدة ١٠١; the user, 2027-01-01).
      : poem == Poem.shatibiyya &&
            b.n == 468 &&
            surah != null &&
            surah != 15 &&
            surah != 17 &&
            !(surah == 4 && ayah == 153) &&
            !(surah == 5 && ayah == 101) &&
            // Whole in الأنعام ٣٧ with 469 «عَلَى أَنْ يُنَزِّلَا» (the user,
            // 2027-01-01).
            !(surah == 6 && ayah == 37)
      ? (n: b.n, chapter: b.chapter, sadr: b.sadr, ajz: 'وَنُنْزِلُ حَقٌّ')
      // «حِجُّ ٱلۡبَيۡتِ» (آل عمران ٩٧): «وَبِالْكَسْرِ حَجُّ الْبَيْتِ عَنْ شَاهِدٍ»
      // without «وَغَيْـ» (the user, 2026-12-28); the Durrah's boxed to
      // «وَحَجُّ اكْسِرَنْ» in assets/data/evidence_spans.json.
      // «وَلَا تَفَرَّقُواْ» (آل عمران ١٠٣): «وَفي آلِ عِمْرَانٍ لَهُ لَا تَفَرَّقُوا»
      // alone (the user, 2026-12-28).
      // Al-Bazzi's ta: «وَفي الْوَصْلِ لِلْبَزِّيِّ شَدِّدْ تَيَمَّمُوا» alone but in
      // النساء ٩٧ (the user, 2026-12-31).
      : poem == Poem.shatibiyya &&
            b.n == 526 &&
            riwayaId == 'bazzi' &&
            !(surah == 4 && ayah == 97)
      ? (n: b.n, chapter: b.chapter, sadr: b.sadr, ajz: '')
      : poem == Poem.shatibiyya && surah == 3 && ayah == 103 && b.n == 527
      ? (n: b.n, chapter: b.chapter, sadr: b.sadr, ajz: '')
      : poem == Poem.shatibiyya && surah == 3 && ayah == 97 && b.n == 566
      ? (
          n: b.n,
          chapter: b.chapter,
          sadr: 'وَبِالْكَسْرِ حَجُّ الْبَيْتِ عَنْ شَاهِدٍ',
          ajz: '',
        )
      : poem == Poem.shatibiyya &&
            b.n == 311 &&
            !majraha &&
            const {
              'khalaf_hamzah',
              'khallad',
              'abul_harith',
              'duri_kisai',
            }.contains(riwayaId)
      ? (
          n: b.n,
          chapter: b.chapter,
          sadr: 'وَمَا بَعْدَ رَاءٍ شَاعَ حُكْمًا',
          ajz: '',
        )
      : b;

  /// The Durrah's «لِثَانٍ أَبُو عَمْرٍو وَالاَوَّلِ نَافِعٌ ...» and «وَرَمْزُهُمُ ثُمَّ
  /// الرُّوَاةُ كَأَصْلِهِمْ ...» (7، 8): each of the three reads as his asl
  /// where it tells him not.
  late final List<Bayt> durrahAsl = [
    for (final b in verses(Poem.durrah))
      if (b.n == 7 || b.n == 8) b,
  ];

  bool _citationFits(Poem poem, Variant v, int n, [String hafs = '']) {
    // The verses reviewed for the word, before what the book quotes with it.
    final reviewed = _reviewedVerses(poem, v, hafs);
    if (reviewed.isNotEmpty) return reviewed.contains(n);
    // «سراط» with the sin is told in its verse alone, wherever it comes.
    final sirat = _sirat(poem, v);
    if (sirat.isNotEmpty) return sirat.contains(n);
    if (_nansaha(poem, v)) return n == 475;
    if (_innaQuwwa(poem, v)) return n == 70;
    if (_abuJafarYahsab(poem, v)) return n == 83;
    final yaghfir = _yaghfirYuadhib(poem, v);
    if (yaghfir.isNotEmpty) return yaghfir.contains(n);
    final bazziTa = _bazziTa(poem, v);
    if (bazziTa.isNotEmpty) return bazziTa.contains(n);
    final huwa = _abuJafarHuwa(poem, v);
    if (huwa.isNotEmpty) return huwa.contains(n);
    // «وَالصَّادُ زَاياً اشِمَّهَا لَدَى خَلَفٍ وَاشْمِمْ لِخَلاَّدِ الاَوَّلَا» is
    // Hamzah's ishmam, not evidence of another reader.
    if (poem == Poem.shatibiyya && n == 109) {
      return const {'khalaf_hamzah', 'khallad'}.contains(v.riwayaId);
    }
    // Hamza's stop on the hamza, an asl told under its chapter, not the
    // evidence of those reading a farsh as Hafs: «خَطِيٓـَٔتُهُۥ» (البقرة ٨١)
    // without «وَيُدْغِمُ فِيهِ الْوَاوَ» (240) (the user, 2026-12-10). So the
    // Durrah's stop on the rasm, Ya'qub's ha: «وَهُوَ» (البقرة ٨٥) without
    // 46-47 (the user, 2026-12-10).
    if (!v.isUsul &&
        !v.stopOnly &&
        verses(poem).any(
          (b) =>
              b.n == n &&
              (poem == Poem.shatibiyya &&
                      // Nor its stop on the rasm: «غَيَٰبَٰتِ» (يوسف ١٠)
                      // without 378, Abu 'Amr's and al-Kisa'i's (the user,
                      // 2026-12-13).
                      (b.chapter.contains('وَقْفِ حَمْزَةَ') ||
                          b.chapter.contains('الْوَقْفِ عَلَى مَرْسُومِ')) ||
                  poem == Poem.durrah &&
                      b.chapter.contains('الْوَقْفُ عَلَى الْمَرْسُومِ')),
        )) {
      return false;
    }
    if (poem == Poem.shatibiyya && v.riwayaId == 'warsh' && v.isLinHamz) {
      return v.rule == 'lin_hamz' ? {179, 180}.contains(n) : n == 182;
    }
    // Naql and Hamzah's sakt share a chapter and often share a book note.
    // The sakt couplets are not evidence of Warsh's naql.
    if (poem == Poem.shatibiyya && v.riwayaId == 'warsh' && v.rule == 'naql') {
      return !{227, 228}.contains(n);
    }
    return true;
  }

  static const _common = {
    'الذين',
    'الذي',
    'الله',
    'امنوا',
    'انهم',
    'عليهم',
    'اليهم',
    // «وَهُوَ ٱلۡحَقُّ» (البقرة ٩١) named by no «وَهْوَ» of a bayt (468، 477،
    // 479) (the user, 2026-12-10).
    'وهو',
    'فهو',
    'لهو',
    'وهي',
    'فهي',
    'لهي',
  };

  /// Preserve alefs/hamzas: the general Quran skeleton deliberately removes
  /// them, making it too permissive for assigning a poem as evidence.
  /// Abu 'Amr's big idgham, by its chapter (116-157) (the user,
  /// 2026-11-26):
  /// - within a word: «مَنَاسِكَكُمۡ، سَلَكَكُمۡ» (117); the qaf in the kaf
  ///   (يَرۡزُقُكُمۡ، خَلَقَكُمۡ) (132-134); «طَلَّقَكُنَّ» (135);
  /// - two like letters in two words (يَعۡلَمُ مَا، فِيهِ هُدٗى، طَبَعَ عَلَىٰ):
  ///   «وَمَا كَانَ مِنْ مِثْلَيْنِ فِي كِلْمَتَيْهِمَا ... كَيَعْلَمُ مَا فِيهِ هُدًى
  ///   وَطُبِعْ عَلَى قُلُوبِهِمُ وَالْعَفْوَ وَأْمُرْ تَمَثَّلَا» (118-119);
  /// - two close letters in two words: «وَمَهْماَ يَكُونَا كِلْمَتَيْنِ فَمُدْغِمٌ
  ///   ... شِفَا لَمْ تَضِقْ نَفْسًا ...» (136-137) with the bayt of the letter.
  static Set<int> _abuAmrKabir(Poem poem, Variant v, String hafs) {
    if (poem != Poem.shatibiyya ||
        !const {'susi', 'duri_abuamr'}.contains(v.riwayaId) ||
        v.rule != 'idgham_kabir') {
      return const {};
    }
    final words = v.usulText.trim().split(RegExp(r'\s+'));
    if (words.length != 2) {
      final w = _letters(hafs);
      if (RegExp('(منا?سككم|سلككم)').hasMatch(w)) return {117};
      if (w.contains('طلقكن')) return {135};
      return {132, 133, 134};
    }
    String last(String w) {
      final l = _letters(w).replaceAll('ة', 'ت');
      return l.isEmpty ? '' : l[l.length - 1];
    }

    String first(String w) {
      final sun = RegExp(r'^ٱل([ء-ي])ّ').firstMatch(w);
      if (sun != null) return sun[1]!;
      if (w.startsWith('ٱلۡ')) return 'ل';
      final l = _letters(w.replaceFirst(RegExp('^ٱ'), ''));
      return l.isEmpty ? '' : l[0];
    }

    final from = last(words[0]), into = first(words[1]);
    if (from.isEmpty || into.isEmpty) return const {};
    final own = switch (from) {
      'ح' => {139},
      'ق' || 'ك' => {139, 140},
      'ج' => {141},
      'ش' || 'ض' => {142},
      'س' => {143},
      'د' => {144},
      'ت' => {146},
      'ث' || 'ذ' => {149},
      'ر' || 'ل' => {150},
      'ن' => {151},
      'م' => {152},
      'ب' => {153},
      _ => <int>{},
    };
    // After a sound sakin (بَعۡدِ ذَٰلِكَ): the idgham or the ikhtilas, «وَإِدْغَامُ
    // حَرْفٍ قَبْلَهُ صَحَّ سَاكِنٌ ... فَاشْمُلَا» (156-157) (the user, 2026-12-15).
    if (v.description.contains('الاختلاس')) return {156, 157};
    // «وَفِي أَحْرُفٍ وَجْهَانِ عَنْهُ تَهَلَّلَا فَمَعْ حُمِّلُوا التَّوْرَاةَ ...»
    // (146-147) (ٱلزَّكَوٰةَ ثُمَّ; the user, 2026-12-15).
    if (v.description.contains('بخلف عنه')) {
      // The jussive's (يَبۡتَغِ غَيۡرَ، يَكُ كَٰذِبٗا، يَخۡلُ لَكُمۡ): 123-124.
      return _susiJussive(v) ? {123, 124} : {136, 137, 146, 147};
    }
    if (from == into) return {118, 119};
    return {136, 137, ...own};
  }

  /// Whether [word] begins with an alif or a hamza, its «ال» aside, and
  /// its «و» or «ف» when [prefixed].
  static bool _alifFirst(String word, {bool prefixed = false}) {
    var w = _letters(word);
    if (prefixed) w = w.substring(1);
    if (w.length > 3 && w.startsWith('ال')) w = w.substring(2);
    return w.startsWith(RegExp('[اءئؤ]'));
  }

  /// al-Susi's two faces of the idgham of the ta (146-147).
  static bool _susiKhulfKabir(Poem poem, Variant v) =>
      poem == Poem.shatibiyya &&
      v.rule == 'idgham_kabir' &&
      v.description.contains('بخلف عنه');

  /// «يَبۡتَغِ غَيۡرَ»، «يَخۡلُ لَكُمۡ»، «يَكُ كَٰذِبٗا».
  static bool _susiJussive(Variant v) => const {
    '3:85:1',
    '12:9:5',
    '40:28:20',
  }.contains('${v.surah}:${v.ayah}:${v.word}');

  /// Whether [v] is on the last word of an ayah of the eleven surahs.
  static bool elevenSurahHead(Variant v) {
    final heads = elevenSurahHeads[v.surah];
    return heads != null &&
        v.ayah <= heads.length &&
        v.word + v.count - 1 == heads[v.ayah - 1];
  }

  /// Which of al-Kisa'i's letters is before the feminine ha of [hafs].
  static _KisaiHa _kisaiHaGroup(String hafs) {
    final letters = hafs
        .replaceAll(RegExp('ـ?ٔ'), 'ء')
        .replaceAll(RegExp('[أإؤئ]'), 'ء')
        .replaceAll(RegExp('[^ء-ي]'), '')
        .replaceAll('ـ', '');
    if (letters.length < 2) return _KisaiHa.leaned;
    final before = letters[letters.length - 2];
    if ('حقضغطعصخظ'.contains(before)) return _KisaiHa.haqq;
    if ('ءكهر'.contains(before)) return _KisaiHa.akhar;
    return _KisaiHa.leaned;
  }

  /// «وَأَرِنَا»، «أَرِنَا»، «أَرِنِيٓ».
  static bool _isArina(String hafs) =>
      RegExp(r'^[وف]?ارن[اي]$').hasMatch(_letters(hafs));

  /// «أَنصَارِيٓ» leaned (al-Duri 'an al-Kisa'i).
  static bool _ansari(Variant v, String hafs) =>
      v.isImala && _letters(hafs) == 'انصاري';

  static String _letters(String s) => s
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ـ', '')
      .replaceAll(RegExp('[^ء-ي]'), '');

  /// Match substantial consecutive words of a book quotation against the
  /// appropriate poem. A quotation can span multiple bayts; a short common
  /// word alone is never sufficient. Cached because entries repeat citations.
  Set<int> quotedVerses(Poem poem, String quotation) =>
      (_quotationCache[poem] ??= {}).putIfAbsent(quotation, () {
        final quote = _letters(quotation);
        return {
          for (final b in verses(poem))
            if (_quotesBayt(quote, b)) b.n,
        };
      });

  bool _quotesBayt(String quote, Bayt b) {
    final words = '${b.sadr} ${b.ajz}'
        .split(RegExp(r'\s+'))
        .map(_letters)
        .where((w) => w.isNotEmpty)
        .toList();
    for (var i = 0; i < words.length - 1; i++) {
      final pair = words[i] + words[i + 1];
      if (pair.length >= 18 && quote.contains(pair)) return true;
      if (i + 2 < words.length) {
        final triple = pair + words[i + 2];
        if (triple.length >= 11 && quote.contains(triple)) return true;
      }
    }
    return false;
  }

  /// Verified rule statements for cases where the book has no quotation.
  /// No chapter-wide fallback: the rest remains available under “more”.
  bool _anaWasl(Variant v) {
    // «وَمَدُّ أَنَا فِي الْوَصْلِ مَعْ ضَمِّ هَمْزَةٍ وَفَتْحٍ أَتَى», wherever it is told.
    if (v.rule == 'ana_madd' &&
        const {
          'qalun',
          'warsh',
          'ibn_wardan',
          'ibn_jammaz',
        }.contains(v.riwayaId)) {
      return true;
    }
    final word = v.text.trim().split(RegExp(r'\s+')).first;
    final d = v.shownDescription.replaceAll(RegExp('[ً-ٰٟ]'), '');
    return const {'warsh', 'qalun'}.contains(v.riwayaId) &&
        (_letters(word) == 'انا' ||
            // وَأَنَآ، فَأَنَآ with the same madd.
            v.riwayaId == 'warsh' &&
                const {'وانا', 'فانا'}.contains(_letters(word))) &&
        (d.contains('مد') ||
            RegExp('إثبات.*ألف.*أنا').hasMatch(d) ||
            d.startsWith('بإثبات الألف وصل'));
  }

  /// Warsh's two faces of أَرَءَيۡتَ of the question, wherever it comes:
  /// «أَرَيْتَ فِي الاِسْتِفْهَامِ لاَ عَيْنَ رَاجِعٌ».
  bool _araayta(Variant v) =>
      v.riwayaId == 'warsh' &&
      v.description.contains('تسهيل الهمزة الثانية، أو إبدالها ألفًا');

  /// al-Kisa'i's «أَرَيۡتَ» of the question, wherever it comes, its hamza
  /// dropped: «أَرَيْتَ فِي الاِسْتِفْهَامِ لاَ عَيْنَ رَاجِعٌ وَعَنْ نَافِعٍ سَهِّلْ وَكَمْ
  /// مُبْدِلٍ جَلَا» (638), the Durrah's 33-34 beside it (the user, 2026-11-15).
  static bool _kisaiAraita(Variant v) =>
      const {'duri_kisai', 'abul_harith'}.contains(v.riwayaId) &&
      !v.isUsul &&
      RegExp(r'^[وف]?اف?ريت').hasMatch(_letters(v.text)) &&
      v.description.contains('حذف الهمزة');

  /// Ibn Dhakwan's imala of «ٱلتَّوۡر۪ىٰةَ», in the farsh of Al 'Imran:
  /// «وَإِضْجَاعُكَ التَّوْرَاةَ مَا رُدَّ حُسْنُهُ».
  bool _ibnDhakwanTawrat(Variant v) =>
      v.riwayaId == 'ibn_dhakwan' &&
      v.isImala &&
      v.text.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '').contains('تور');

  /// Qalun's two faces of it, in the same place: «وَبِالْخُلْفِ بَلَّلَا».
  bool _qalunTawrat(Variant v) => v.riwayaId == 'qalun' && v.fathPreferred;

  /// Ibn 'Amir's «قُتِّلُواْ» with the shadda, in Al 'Imran and al-Hajj:
  /// «بِمَا قُتِلُوا التَّشْدِيدُ لَبَّى وَبَعْدَهُ وَفي الْحَجِّ لِلشَّامِيْ».
  /// And Ibn Kathir's, the last of Al 'Imran: «دَرَاكِ».
  bool _ibnAmirQuttilu(Variant v) =>
      (const {'hisham', 'ibn_dhakwan'}.contains(v.riwayaId) ||
          const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
              v.surah == 3 &&
              v.ayah == 195) &&
      v.text.contains('تِّلُو');

  /// Ibn 'Amir's damma for the first of two sakins before a third letter
  /// with damma (وَلَقَدُ ٱسۡتُهۡزِئَ، فَتِيلًا ٱنظُرۡ): «وَضَمُّكَ أُولَى
  /// السَّاكِنَيْنِ» with «وَمَحْظُوراً انْظُرْ مَعْ قَدِ اسْتُهْزِئَ»; for the
  /// tanween, Ibn Dhakwan's kasra, in dispute in «رحمة» and «خبيثة».
  Set<int> _ibnAmirSakinayn(Variant v) {
    final d = v.description;
    if (!d.contains('لالتقاء الساكنين') || !d.contains('بضم')) return {};
    return v.riwayaId == 'ibn_dhakwan' && d.contains('التنوين')
        ? {495, 497, 498}
        : {495, 496};
  }

  /// Ibn 'Amir's farsh whose verse the words of the page do not find: the
  /// verse's word is without the mushaf's prefix, or in another surah.
  Set<int> _ibnAmirFarsh(Variant v) {
    if (!const {'hisham', 'ibn_dhakwan'}.contains(v.riwayaId)) return {};
    // «وَسَيُصۡلَوۡنَ» (4:10): «يَصْلَوْنَ ضُمَّ كَمْ صَفَا».
    if (v.text.contains('يُصۡلَوۡنَ')) return {588};
    // «وَأَحَلَّ» (4:24): «وَضَمٌّ وَكَسْرٌ فِي أَحَلَّ صِحَابُهُ».
    if (v.surah == 4 && v.text == 'وَأَحَلَّ') return {597};
    // «هُزُؤًا» everywhere: «وَهُزْؤاً وَكُفْؤاً في السَّوَاكِنِ فُصِّلَا
    // وَضُمَّ لِبَاقِيهِمْ».
    if (v.text.contains('هُزُؤ')) return {460, 461};
    // The ya made sakin that Hafs opens in «وَلِيَ نَعۡجَةٌ»، «مَا كَانَ لِيَ»
    // (twice) and «مَعِيَ» (eight places): «وَلِيْ نَعْجَةٌ مَا كَانَ لِيْ اثْنَيْنِ
    // مَعْ مَعِيْ ثَمَانٍ عُلاً».
    if (v.description.contains('إسكان') &&
        (v.text == 'مَعِى' ||
            v.text == 'لِى' &&
                const {'14:22', '38:69'}.contains('${v.surah}:${v.ayah}') ||
            v.text == 'وَلِى' && v.surah == 38 && v.ayah == 23)) {
      return {417};
    }
    // The nun of «يسٓ» and «نٓ» merged into the waw: «وَيَاسِيْنَ أَظْهِرْ عنْ
    // فَتًى حَقُهُ بَدَا وَنُونَ», Ibn 'Amir not among those who show it.
    if (v.description.startsWith('بإدغام النون من «')) return {281};
    // Ibn Dhakwan's «أَدۡر۪ىٰكَ», imala or fath: «وَبَصْرٍ وَهُمْ أَدْرَى
    // وَبِالْخُلْفِ مُثِّلَا».
    if (v.riwayaId == 'ibn_dhakwan' && v.text.contains('أَدۡر۪')) return {740};
    // Ibn Dhakwan's kasra of «عِيُون، شِيُوخ، جِيُوب», in the farsh of
    // al-Ma'ida: «يَكْسِرَانِ عُيُوناً الْعُيُونِ شُيُوخاً دَانَهُ صُحْبَهٌ مِلَا
    // جُيُوبِ مُنِيرٌ».
    if (v.riwayaId == 'ibn_dhakwan') {
      // «وَنَآءَ» (17:83، 41:51), in the farsh of al-Isra: «نَآى أَخِّرْ مَعاً
      // هَمْزَهُ مَلَا».
      if (v.text.contains('نَآءَ')) return {826};
      final bare = v.text.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '');
      if (bare.contains('جيوب')) return {628, 629};
      if (RegExp('عيون|شيوخ').hasMatch(bare)) return {628};
      // «رَأَى» in the farsh of al-An'am: «وَحَرْفَيْ رَأَى كُلاًّ أَمِلْ مُزْنَ»;
      // with a pronoun in two ways, «وَخُلْفٌ فِيهِماَ مَعَ مُضْمِرٍ»; before a
      // sakin on stopping, «وَقِفْ فِيهِ كَالأُولَى».
      if (v.isImala && RegExp(r'^[وف]?رء?ا(ه|ها|ك)?$').hasMatch(bare)) {
        if (v.stopOnly) return {648, 649};
        return const {646, 647};
      }
    }
    // «مَيۡت» light (بلد ميت، الميت), in the farsh of Al 'Imran: «وَفي بَلَدٍ
    // مَيْتٍ مَعَ المَيْتِ خَفَّفُوا صَفَا نَفَرًا».
    if (RegExp('مَّ?يۡتِ?[ٍَٖ]?\$').hasMatch(v.text) &&
        v.description.contains('بإسكان الياء')) {
      return {550};
    }
    // 40:26 «وَأَن» for «أَوۡ أَن»: «أَوْ أَنْ زِدِ الْهَمْزَ ثُمَّلَا»; «يَظۡهَرَ …
    // ٱلۡفَسَادُ»: «وَاضْمُمْ بِيَظْهَرَ وَاكْسِرَنْ وَرَفْعَ الْفَسَادَ انْصِبْ».
    if (v.surah == 40 && v.ayah == 26) {
      if (v.text == 'وَأَن') return {1010};
      if (v.text.contains('يَظۡهَرَ') || v.text.contains('ٱلۡفَسَادُ')) {
        return {1011};
      }
    }
    // «مِّن رِّجۡزٍ أَلِيمٍ» (34:5، 45:11), in the farsh of Saba': «وَرَفْعُ خَفْضِهِ
    // عَمَّ مِنْ رِجْزٍ أَلِيْمٍ مَعاً وِلَا / عَلَى رَفْعِ خَفْضِ الْمِيمِ دَلَّ
    // عَلِيمُهُ», the raf' (Ibn Kathir's, as Hafs) told in the next bayt.
    if ((v.surah == 34 || v.surah == 45) &&
        RegExp('أَلِيمٞ|أَلِيمٌ|أَلِيمٍ').hasMatch(v.text)) {
      return {975, 976};
    }
    // 44:47 «فَٱعۡتُلُوهُ»: «وَضَمَّ اعْتِلُوهُ اكْسِرْ غِنىً».
    if (v.surah == 44 && v.text.contains('ٱعۡتُلُوهُ')) return {1030};
    // «نُدۡخِلۡهُ» (4:13-14، 48:17، 64:9، 65:11)، «نُكَفِّرۡ» (64:9)،
    // «نُعَذِّبۡهُ» (48:17): «وَنُدْخِلْهُ نُونٌ مَعْ طَلاَقٍ وَفَوْقُ مَعْ
    // نُكَفِّرْ نُعَذِّبْ مَعْهُ في الْفَتْحِ إِذْ كَلَا».
    if (const {4, 48, 64, 65}.contains(v.surah) &&
        const {'ندخله', 'وندخله', 'نكفر', 'نعذبه'}.contains(_letters(v.text))) {
      return {592};
    }
    // 48:29 Ibn Dhakwan's «شَطَـَٔهُۥ فَأَزَرَهُۥ»: «حَرَّكَ شَطْأَهُ دُعَا مَاجِدٍ
    // وَاقْصُرْ فَآزَرَهُ مُلاَ».
    if (v.surah == 48 &&
        v.ayah == 29 &&
        const {'شطه', 'فازره'}.contains(_letters(v.text))) {
      return {1043};
    }
    // «ذُرِّيَّٰتِهِمۡ» (7:172، 36:41، 52:21): «وَيَقْصُرُ ذُرِّيَّاتِ مَعْ فَتْحِ
    // تَائِهِ وَفِي الطُّورِ فِي الثَّانِي ظَهِيرٌ تَحَمَّلَا وَيَاسِينَ دُمْ غُصْناً
    // وَيُكْسَرُ رَفْعُ أَوَّلِ الطُّورِ لِلْبَصْرِيْ وَبِالْمَدِّ كَمْ حَلَا».
    if (const {7, 36, 52}.contains(v.surah) &&
        RegExp('^ذُرِّيَّ[ٰا]ت').hasMatch(v.text)) {
      return {706, 707};
    }
    // 52:37 Hisham's «ٱلۡمُسَيۡطِرُونَ»: «وَالْمُسَيْـطِرُونَ لِسَانٌ عَابَ
    // بِالْخُلْفِ زُمَّلَا».
    if (v.surah == 52 && v.ayah == 37 && v.text.contains('طِرُونَ')) {
      return {1048};
    }
    // «يُضَعِّفۡهُ» and the like (2:245، 4:40، 11:20، 25:69، 57:11، 64:17):
    // «وَالْعَيْنُ في الْكُلِّ ثُقِّلَا كَماَ دَارَ وَاقْصُرْ».
    if (RegExp('يُضَعَّ|يُضَعِّ').hasMatch(v.text)) return {516, 517};
    // 73:6 «وِطَآءً»، 73:9 «رَبِّ»: «وَوَطْئاً وِطَاءً فَاكْسِرُوهُ كَمَا حَكَوْا
    // وَرَبُّ بِخَفْضِ الرَّفْعِ صُحْبَتُهُ كَلَا».
    if (v.surah == 73 &&
        (v.text.contains('وِطَآء') ||
            v.ayah == 9 && _letters(v.text) == 'رب')) {
      return {1088};
    }
    // 75:20-21 «يُحِبُّونَ … وَيَذَرُونَ»: «يَذَرُونَ مَعْ يُحِبُّونَ حَقٌّ كَفَّ».
    if (v.surah == 75 && const {'يحبون', 'ويذرون'}.contains(_letters(v.text))) {
      return {1092};
    }
    // Hafs's sakt left out: «عِوَجٗا» (18:1) «وَسَكْتَةُ حَفْصٍ … فِي عِوَجاً»;
    // «مَّرۡقَدِنَا» (36:52)، «مَن رَّاقٖ» (75:27)، «بَل رَّانَ» (83:14): «وَفِي نُونِ
    // مَنْ رَاق وَمَرْقَدِناَ وَلاَمِ بَلْ رَانَ وَالْبَاقُونَ لاَ سَكْتَ مُوصَلَا».
    if (v.surah == 18 && v.ayah == 1 && _letters(v.text) == 'عوجا') {
      return {830};
    }
    if (v.surah == 36 && v.ayah == 52 && _letters(v.text) == 'مرقدنا' ||
        v.surah == 75 && v.ayah == 27 && _letters(v.text) == 'منراق' ||
        v.surah == 83 && v.ayah == 14 && _letters(v.text) == 'بلران') {
      return {831};
    }
    // 76:4 Hisham's «سَلَٰسِلًا»: «سَلاَسِلَ نَوِّنْ إِذْ رَوَوَا صَرْفَهُ لَنَا»;
    // 76:16 his stop on «قَوَارِيرَا» with the alef: «وَفِي الثَّانِ نَوِّنْ إِذْ رَوَوْا
    // صَرْفَهُ وَقُلْ يَمُدُّ هِشَامٌ وَاقِفاً مَعْهُمُ وِلَا».
    if (v.surah == 76 && v.ayah == 4 && _letters(v.text) == 'سلاسلا') {
      return {1093};
    }
    if (v.surah == 76 && v.ayah == 16 && _letters(v.text) == 'قواريرا') {
      return {1094, 1095};
    }
    // 77:6 «نُذُرًا»: «وَنُذْرًا صِحَابُهُمْ حَمَوْهُ».
    if (v.surah == 77 && v.ayah == 6 && _letters(v.text) == 'نذرا') {
      return {618};
    }
    // 98:6-7 Ibn Dhakwan's «ٱلۡبَرِيٓـَٔةِ»: «وَحَرْفَيِ الْـبَرِيَّةِ فَاهْمِزْ آهِلاً
    // مُتَأَهِّلَا».
    if (v.surah == 98 && v.text.contains('بَرِي')) return {1116};
    // «مُوصَدَةٌ» (90:20، 104:8) without the hamza: «وَمُؤْصَدَةٌ فَاهْمِزْ مَعاً عَنْ
    // فَتىً حِمىً».
    if ((v.surah == 90 || v.surah == 104) && _letters(v.text) == 'موصدة') {
      return {1114};
    }
    // 58:21 «وَرُسُلِيَ»: «وَفِي رُسُلِي أَصْلٌ كَسَا وَافِيَ الْمُلَا».
    if (v.surah == 58 && _letters(v.text) == 'ورسلي') return {402};
    // 48:10 «فَسَنُؤۡتِيهِ»: «وَفي ياَءِ يُؤْتيِهِ غَدِيرٌ تَسَلْسَلَا».
    if (v.surah == 48 && v.text.contains('سَنُؤ')) return {1041};
    // 46:17 «أَتَعِدَآنِّيٓ», 46:19 «وَلِنُوَفِّيَهُمۡ»: «وَقُلْ عَنْ هِشاَمٍ
    // أَدْغَمُوا تَعِدَانِنِيْ نُوَفيَهُمْ بِالْيَا لَهُ حَقُّ نَهْشَلَا».
    if (v.surah == 46 &&
        (v.text.contains('تَعِدَآنِّي') || v.text.contains('نُوَفِّيَهُم'))) {
      return {1035};
    }
    // 43:38 «جَآءَٰنَا»: «وَحُكْمُ صِحَابٍ قَصْرُ هَمْزَةِ جَاءَنَا».
    if (v.surah == 43 && v.ayah == 38 && v.word == 2 && !v.isImala) {
      return {1024};
    }
    // 43:53 «أَسَٰوِرَةٞ»: «وَأَسْوِرَةٌ سَكِّنْ وَبِالْقَصْرِ عُدِّلَا».
    if (v.surah == 43 && v.ayah == 53 && v.word == 3) return {1024};
    // «يَرۡضَهُ» (39:7), in the chapter of the pronoun ha: «وَإِسْكَانُ يَرْضَهُ
    // يُمْنُهُ لُبْسُ طَيِّبٍ بِخُلْفِهِمَا وَالْقَصْرُ فَاذْكُرْهُ نَوْفَلَا».
    if (v.surah == 39 && v.text.contains('يَرۡضَه')) return {164};
    // «يَٰبُنَيِّ» with kasra (six places), in the farsh of Hud: «وَفَتْحُ يَا
    // بُنَيِّ هُنَا نَصٌّ وَفِي الْكُلِّ عُوِّلَا».
    if (v.text.contains('يَٰبُنَيِّ')) return {757};
    // «أَوۡ ءَابَآؤُنَا» (37:17، 56:48), in the farsh of al-Saffat: «وَسَاكِنٌ
    // مَعاً اَوْ آبَاؤُنَا كَيْفَ بَلَّلَا».
    if (v.text.startsWith('أَوۡ ءَابَآؤُنَا')) return {996};
    // «نَنۡكُسۡهُ» (36:68): «وَنَنْكُسْهُ فَاضْمُمْهُ وَحَرِّكْ لِعَاصِمٍ وَحَمْزَةَ»
    // (the verse is written «وَتَنْكُسْهُ» in the text of the poem).
    if (v.surah == 36 && v.text.contains('نَنۡكُسۡهُ')) return {991};
    // «ضُعۡف» of al-Rum (30:54, three times), in the farsh of al-Anfal:
    // «وَضُعْفاً بِفَتْحِ الضَّمِّ فَاشِيهِ نُفِّلا وِفي الرُّومِ صِفْ عَنْ خُلْفِ فَصْلٍ».
    if (v.surah == 30 && v.text.contains('ضُعۡف')) return {722, 723};
    // «يَٰٓأَبَتَ» wherever it comes, in the farsh of Yusuf: «وَيَا أَبَتِ افْتَحْ
    // حَيْثُ جَا لاِبْنِ عَامِرٍ».
    if (v.text.contains('أَبَتَ')) return {772};
    // «فَزَعِ يَوۡمِئِذٍ» (27:89), in the farsh of Hud: «وَيَوْمَئِذٍ مَعْ سَالَ
    // فَافْتَحْ أَتَى رِضاً وَفِي النَّمْلِ حِصْنٌ قَبْلَهُ النُّونُ ثُمِّلاَ».
    if (v.surah == 27 && v.text.contains('يَوۡمِئِذٍ')) return {761};
    // «قُل رَّبِّ» for Hafs's «قال» (21:4، 21:112): «وَقُلْ قَالَ عَنْ شُهْدٍ
    // وَآخِرُهَا عَلاَ».
    if (v.surah == 21 && v.text.startsWith('قُل ر')) return {887};
    // «وَلُؤۡلُؤٖ» (al-Hajj and Fatir) and «سَوَآءٌ» (22:25): «وَمَعْ فَاطِرِ
    // انْصِبْ لُؤْلُؤاً نَظْمُ أُلْفَةٍ وَرَفْعَ سَوَاءً غَيْرُ حَفْصٍ».
    if (v.text.contains('لُؤۡلُؤٖ') ||
        v.surah == 22 && v.ayah == 25 && v.text.startsWith('سَوَآءٌ')) {
      return {895};
    }
    return _ibnAmirSakinayn(v);
  }

  /// The ishmam of «قِيلَ، غِيضَ، جِيٓءَ» (447) or of «حِيلَ، سِيقَ، سِيٓءَ،
  /// سِيٓـَٔتۡ» (448), both in the farsh of al-Baqara whatever the surah.
  Set<int> _ishmamVerses(Variant v, [String hafs = '']) {
    final word = '$hafs ${v.usulText} ${v.description}'.replaceAll(
      RegExp('[ً-ٰٟۖ-ۭـ]'),
      '',
    );
    return RegExp('حيل|سيق|سي[ءئ]|السين|الحاء').hasMatch(word) ? {448} : {447};
  }

  /// Where the Durrah is silent, Ya'qub reads with his base, Abu Amr, as the
  /// Shatibiyya states it: 28:32 «وَصُحْبَةٌ كَهْفُ ضَمِّ الرَّهْبِ وَاسْكِنْهُ
  /// ذُبَّلَا» (the others, Abu Amr among them, open both).
  /// 33:10، 66، 67 «...وَهْوَ فِي الْوَقْفِ فِي حُلَا» (the Durrah's «وَالظُّنُونَ
  /// قِفْ مَعَ اخْتَيْهِ مَدًّا فُقْ» is Khalaf's).
  /// 8:59 «وَبِالْغَيْبِ فِيهَا تَحْسَبَنَّ كَمَا فَشَا» (Abu Amr not among them).
  static const _yaqubInShatibiyya = {
    '8:59:1': {720},
    '28:32:13': {947},
    '33:10:15': {969},
    '33:66:10': {969},
    '33:67:7': {969},
  };

  Set<int>? _yaqubShatibiyya(Variant v) =>
      const {'ruways', 'rawh'}.contains(v.riwayaId)
      ? _yaqubInShatibiyya['${v.surah}:${v.ayah}:${v.word}']
      : null;

  /// «سراط، الصراط» with the sin (written صِۜ), wherever it comes: Qunbul's
  /// «وَعَنْدَ سِرَاطٍ وَالسِّرَاطَ لِ قُنْبُلَا» in the Shatibiyya, Ruways's
  /// «وَالصِرَاطَ فَأَسْجِلَا وَبِالسِّيْنِ طِبْ» in the Durrah.
  Set<int> _sirat(Poem poem, Variant v) {
    if (v.isUsul || !v.text.replaceAll(RegExp('[ً-ٰ]'), '').contains('صۜرط')) {
      return {};
    }
    if (poem == Poem.shatibiyya && v.riwayaId == 'qunbul') return {108};
    if (poem == Poem.durrah && v.riwayaId == 'ruways') return {10, 11};
    return {};
  }

  /// Abu Ja'far drops the hamza of «مستهزءون» and its bab: «وَيَحْذِفُ
  /// مُسْتَهْزُونَ وَالْبَابَ مَعْ تَطَوْا يَطَوْا مُتَّكًا خَاطِيْنَ مُتَّكِئِي أُولا
  /// كَمُسْتَهْزِئِيْ مُنْشُونَ خُلْفٌ بَدَا».
  Set<int> _abuJafarHamzaBab(Poem poem, Variant v) {
    if (poem != Poem.durrah ||
        qiraaOf(v.riwayaId).id != 'abu_jafar' ||
        v.kind != VariantKind.hamza ||
        !v.description.contains('حذف الهمزة')) {
      return {};
    }
    final read = _letters(v.text);
    if (RegExp('تهزين|منشو').hasMatch(read)) return {32, 33};
    return RegExp('تهزو|طفوا|واطوا|تطو|متك|يتكو|خاطي|خطين|خاطو|مالو|نبو')
            .hasMatch(read)
        ? {32}
        : {};
  }

  /// The dhal of «أَخَذتُّمۡ / ٱتَّخَذتُّمُ» merged into the ta, for all who merge
  /// it: «فَازَ اتَخَذْتُمْ أَخَذْتُمْ وَفِي الإِفْرَادِ عاشَرَ دَغْفَلَا»; Abu
  /// Ja'far with Nafi', the Durrah silent. Rawh has the Durrah's «أَخَذْتُ طُلُ».
  /// Its own text or, written by another row (Warsh's naql: قُلَ اَتَّخَذتُّمْ),
  /// [hafs]'s word.
  static bool _idghamDhal(Variant v, [String hafs = '']) =>
      v.rule == 'idgham_saghir' &&
      v.description.contains('الذال في التاء') &&
      RegExp('خَذۡ?ت').hasMatch('${v.text} $hafs') &&
      !const {'ruways', 'rawh'}.contains(v.riwayaId);

  /// The dal of «قَدۡ» merged (قَد ضَّلَلۡتُ، لَقَد جَّآءَكُمۡ): «ذِكْرُ دَالِ قَدْ»,
  /// «وَقَدْ سَحَبَتْ ذَيْلاً ضَفَا ظَلَّ زَرْنَبٌ ... فَاظْهَرَهَا نَجْمٌ بَدَا دَلَّ
  /// وَاضِحاً» (the user, 2026-11-19). Its own text or [hafs]'s words.
  static bool _idghamQad(Variant v, [String hafs = '']) =>
      v.rule == 'idgham_saghir' &&
      RegExp(r'^[وف]?ل?قد$').hasMatch(
        _letters((v.text.isNotEmpty ? v.text : hafs).split(' ').first),
      ) &&
      ((v.text.isNotEmpty ? v.text : hafs).contains(' ') ||
          v.description.contains('الدال'));

  /// The dhal of «إِذۡ» merged (إِذ تَّبَرَّأَ، وَإِذ جَّعَلۡنَا): «ذِكْرُ ذَالِ إِذْ»,
  /// «نَعَمْ إِذْ تَمَشَّتْ زَيْنَبٌ ...» to «وَأَدْغَمَ ضَنْكاً ...» (the user,
  /// 2026-11-20).
  static bool _idghamIdh(Variant v, [String hafs = '']) {
    if (v.rule != 'idgham_saghir') return false;
    final text = v.text.isNotEmpty ? v.text : hafs;
    return RegExp(r'^[وف]?اذ$').hasMatch(_letters(text.split(' ').first)) &&
        (text.contains(' ') || v.description.contains('الذال'));
  }

  /// The lam of «هَلۡ» and «بَلۡ» merged (هَل تَّنقِمُونَ، بَل طَّبَعَ): «ذِكْرُ لامِ
  /// هَلْ وَبَلْ», «أَلاَ بَلْ وَهَلْ تَرْوِي ...» to «وَأَظْهِرْ لَدَى وَاعٍ ...» (the
  /// user, 2026-11-20).
  static bool _idghamHalBal(Variant v, [String hafs = '']) {
    // Not «بَلۡۜ رَانَ», Hafs's sakt, told with «وَالْبَاقُونَ لاَ سَكْتَ».
    if (v.rule != 'idgham_saghir' || v.surah == 83 && v.ayah == 14) {
      return false;
    }
    final text = v.text.isNotEmpty ? v.text : hafs;
    return RegExp(r'^[وف]?(هل|بل)$')
            .hasMatch(_letters(text.split(' ').first)) &&
        (text.contains(' ') || v.description.contains('اللام'));
  }

  /// «لَبِثۡتَ، لَبِثۡتُمۡ» merged: «ثَوَابَ لَبِثْتَ الْفَرْدَ وَالجَمْعُ وَصَّلَا»
  /// (the user, 2026-11-20).
  static bool _idghamLabith(Variant v, [String hafs = '']) =>
      v.rule == 'idgham_saghir' &&
      _letters(v.text.isNotEmpty ? v.text : hafs).contains('لبث');

  /// The ta of the feminine merged (حَمَلَت ظُّهُورُهُمَآ، أَنۢبَتَت سَّبۡعَ):
  /// «ذِكْرُ تَاءِ التَّأْنِيثِ», «وَأَبْدَتْ سَنَا ثَغْرٍ صَفَتْ زُرْقُ ظَلْمِهِ ...
  /// فَإِظْهَارُهُ دُرٌّ نَمَتْهُ بُدُورُهُ» (the user, 2026-11-19). The verb's quiet
  /// ta, not the plural's with its kasra (وَٱلصَّٰٓفَّٰتِ صَفّٗا), before its six
  /// letters; Warsh's row of the ta's word alone by its wording.
  static bool _idghamTa(Variant v, [String hafs = '']) {
    if (v.rule != 'idgham_saghir') return false;
    final words = (v.text.isNotEmpty ? v.text : hafs).split(' ');
    if (words.length >= 2) {
      return RegExp(r'ت[ْۡ]?[ۖ-ۭ]*$').hasMatch(words[0]) &&
          RegExp('^[ثجزسصظ]').hasMatch(_letters(words[1]));
    }
    return RegExp('إدغام التاء في (الثاء|الجيم|الزاي|السين|الصاد|الظاء)')
        .hasMatch(v.description);
  }

  /// Hamza's ishmam of the sad of «صِرَٰط» in all its places, Khallad's in
  /// the first: «وَالصَّادُ زَاياً اشِمَّهَا لَدَى خَلَفٍ وَاشْمِمْ لِخَلاَّدِ الاَوَّلَا»
  /// (the user, 2026-11-19); «وَأَنَّ اكْسِرُوا شَرْعًا وَبِالْخِفِّ كُمِّلَا» alone for
  /// «وَأَنَّ هَٰذَا صِرَٰطِي» (الأنعام ١٥٣).
  static Set<int> _hamzaSirat(Variant v, [String hafs = '']) =>
      v.rule == 'ishmam_sad' &&
          const {'khalaf_hamzah', 'khallad'}.contains(v.riwayaId) &&
          _letters(v.text.isNotEmpty ? v.text : hafs).contains('صرط')
      ? const {109}
      : v.surah == 6 && v.ayah == 153 && v.word == 0 && !v.isUsul
      ? const {677}
      : const {};

  /// «رَءَا كَوۡكَبٗا» (الأنعام ٧٦): «وَحَرْفَيْ رَأَى كُلاًّ أَمِلْ مُزْنَ صُحْبَةٍ»;
  /// «رَءَا ٱلۡقَمَرَ، رَءَا ٱلشَّمۡسَ» (٧٧، ٧٨): «وَقَبلَ السُّكُونِ الرَّا أَمِلْ فِي صَفاَ
  /// يَدٍ ...» and «وَقِفْ فِيهِ كَالأُولَى ...» (the user, 2026-11-19). Warsh's
  /// taqlil is told in its chapter.
  ///
  /// Every «رَءَا» before a mover and with a pronoun (رَءَاكَ، رَءَاهُ، رَءَاهَا):
  /// «وَحَرْفَيْ رَأَى كُلاًّ ... / بِخُلْفٍ وَخُلْفٌ فِيهِماَ مَعَ مُضْمِرٍ مُصِيبٌ
  /// وَعَنْ عُثْمَانَ في الْكُلِّ قَلِّلَا» (646، 647); before a sakin, wherever
  /// it is, as in al-An'am (the user, 2026-11-24).
  static Set<int> _raaaAnam(Variant v, [String hafs = '']) {
    if (v.riwayaId == 'warsh' ||
        v.rule == 'hisham_waqf' ||
        !RegExp('إمالة|بالإمالة').hasMatch(v.description)) {
      return const {};
    }
    final bare = hafs.split(' ').first.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '');
    if (!RegExp(r'^[وف]?ر[ءأ]ا(ك|ه|ها)?$').hasMatch(bare)) {
      // Without Hafs's word, al-An'am's places by their number.
      if (v.surah != 6) return const {};
      return v.ayah == 76 && v.word == 4
          ? const {646, 647}
          : (v.ayah == 77 || v.ayah == 78) && v.word == 1
          ? const {648, 649}
          : const {};
    }
    // Before a sakin: the ra alone in joining, both at the stop.
    final d = v.description;
    // Or the sign on its ra alone, its hamza opened (Shu'ba's «رٜءَا»).
    final raAlone =
        RegExp('ر[ً-ْ]*[ٜ۪]').hasMatch(v.text) &&
        RegExp('ءَ(?![ٜ۪])').hasMatch(v.text);
    final beforeSakin =
        !RegExp('(ك|ه|ها)\$').hasMatch(bare) &&
        (d.contains('فقط وصل') || d.endsWith('وقفًا') || raAlone);
    // A stop's own row before a sakin: «وَقِفْ فِيهِ كَالأُولَى».
    return beforeSakin || v.stopOnly ? const {648, 649} : const {646, 647};
  }

  /// Nafi''s hamza of «ٱلنَّبِيٓءُ» and its bab: «وَجَمْعاً وَفَرْداً فِي النَّبِيءِ
  /// وَفي النُّبُوءَةِ الْهَمْزَ كُلٌّ غَيْرَ نَافِعٍ ابْدَلاَ»; without it in
  /// «ٱلصَّٰبِـِٔينَ»: «وَفي الصَّابِئِينَ الْهَمْزُ وَالصَّابِئُونَ خُذْ», and Abu
  /// Ja'far with him.
  ///
  /// «هُزُؤًا، كُفُؤًا» with the hamza and the damma: «وَهُزْؤاً وَكُفْؤاً في
  /// السَّوَاكِنِ فُصِّلَا وَضُمَّ لِبَاقِيهِمْ ... وَحَفْصٌ وَاقِفاً ثُمَّ مُوصِلَا».
  Set<int> _nafiHamza(Poem poem, Variant v) => poem != Poem.shatibiyya
      ? {}
      : v.rule == 'hamza_zaida' && RegExp('^(هُزُؤ|كُفُؤ)').hasMatch(v.text)
      ? {460, 461}
      // «زَكَرِيَّآءُ» with its hamza, every reader of it, not Nafi''s bayt:
      // «وَقُلْ زَكَرِيَّا دُونَ هَمْزِ جَمِيعِهِ صِحَابٌ وَرَفْعٌ غَيْرُ شُعْبَةَ
      // الاُوَّلَا» (the user, 2026-11-27).
      : v.rule == 'hamza_zaida' && _letters(v.text).contains('زكرياء')
      ? {553}
      : v.rule == 'hamza_zaida'
      ? {458}
      : v.rule == 'hamza_hadhf'
      ? {460}
      : {};

  /// Abu Ja'far's ha of «هُوَ، هِيَ» made sakin after waw, fa and lam, and after
  /// «ثُمَّ، يُمِلَّ»: «هُوْ وَهِيْ يُمِلَّ هْوَ ثُمَّ هْوَ اسْكِنًا أُدْ», not the stop
  /// of «مَعْ هُوْ وَهِيْ».
  Set<int> _abuJafarHuwa(Poem poem, Variant v) {
    if (poem != Poem.durrah ||
        qiraaOf(v.riwayaId).id != 'abu_jafar' ||
        !v.description.contains('إسكان الهاء')) {
      return {};
    }
    final words = [
      for (final w in v.text.trim().split(RegExp(r'\s+'))) _letters(w),
    ];
    final huwa = RegExp(r'^[وفل]?ه[وي]$');
    final ok = words.length == 1
        ? huwa.hasMatch(words.single)
        : words.length == 2 &&
              (huwa.hasMatch(words.first) ||
                  const {'ثم', 'يمل'}.contains(words.first) &&
                      huwa.hasMatch(words.last));
    return ok ? {64} : {};
  }

  /// Ibn Kathir's «نَنسَـٔۡهَا» (البقرة ١٠٦): «وَنَنْسَخْ بِهِ ضَمٌّ وَكَسْرٌ كَفَى
  /// وَنُنْسِهَا مِثْلُهُ مِنْ غَيْرِ هَمْزٍ ذَكَتْ إِلَى».
  bool _nansaha(Poem poem, Variant v) =>
      poem == Poem.shatibiyya &&
      const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
      v.surah == 2 &&
      v.ayah == 106 &&
      v.word == 5;

  /// «فَيَغۡفِرُ … وَيُعَذِّبُ» (البقرة ٢٨٤): Abu Ja'far's raf', «يَغْفِرْ يُعَذِّبْ
  /// حَمَى الْعُلَا بِرَفْعٍ»; Qalun's idgham of the ba, «وَفِي
  /// الْبَقَرَهْ فَقُلْ يُعَذِّبْ دَنَا بِالْخُلْفِ».
  Set<int> _yaghfirYuadhib(Poem poem, Variant v) {
    if (v.surah != 2 || v.ayah != 284) return const {};
    // Their farsh, the jussive or the raf', whoever reads it: «وَيَغْفِرْ مَعْ
    // يُعَذِّبْ سَمَا الْعُلَا / شَذَا الْجَزْمِ» (543، 544); the Durrah's «يَغْفِرْ
    // يُعَذِّبْ حَمَى الْعُلَا / بِرَفْعٍ» (84، 85) (the user, 2026-12-17).
    if (!v.isUsul && (v.word == 17 || v.word == 20)) {
      return poem == Poem.durrah ? {84, 85} : {543, 544};
    }
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        (v.word == 17 || v.word == 20)) {
      return {84, 85};
    }
    if (poem == Poem.shatibiyya && v.riwayaId == 'qalun' && v.word == 20) {
      return {285};
    }
    return const {};
  }

  /// Abu Ja'far's «يَحۡسَبُ» with the fatha, as Hafs, against Qalun's kasra:
  /// «وَمَيْسَرَةِ افْتَحَاً كَيَحْسَبُ أُدْ».
  bool _abuJafarYahsab(Poem poem, Variant v) =>
      poem == Poem.durrah &&
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      RegExp('^[وفأ]?[يت]حسب(?!ن)')
          .hasMatch(v.text.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), ''));

  /// Al-Bazzi's ta shaddaed in wasl, each in the verse that names it, from
  /// «وَفي الْوَصْلِ لِلْبَزِّيِّ شَدِّدْ تَيَمَّمُوا» on.
  Set<int> _bazziTa(Poem poem, Variant v) {
    if (poem != Poem.shatibiyya ||
        v.riwayaId != 'bazzi' ||
        v.rule != 'bazzi_ta') {
      return const {};
    }
    return switch ('${v.surah}:${v.ayah}') {
      '2:267' || '4:97' => {526},
      // With the head of the rule: «وَفي الْوَصْلِ لِلْبَزِّيِّ شَدِّدْ».
      '6:153' => {526, 527},
      // «وَفي آلِ عِمْرَانٍ لَهُ لَا تَفَرَّقُوا» alone (the user, 2026-12-28).
      // Each with the head of the rule, «وَفي الْوَصْلِ لِلْبَزِّيِّ شَدِّدْ
      // تَيَمَّمُوا» (the user, 2026-12-31).
      '3:103' => {526, 527},
      '5:2' || '7:117' || '20:69' || '26:45' => {526, 528},
      '26:221' ||
      '26:222' ||
      '97:4' ||
      '37:25' ||
      '92:14' ||
      '24:15' => {526, 529},
      '11:105' || '11:3' || '11:57' || '24:54' || '60:9' => {526, 530},
      '8:20' => {526, 530, 531},
      '8:46' || '33:33' || '33:52' => {526, 531},
      '9:52' => {526, 532},
      '67:8' || '68:38' || '80:10' => {526, 533},
      '49:11' || '49:12' || '49:13' => {526, 534},
      // «وَكُنْتُمْ تَمَنَّوْنَ الَّذِي مَعْ تَفَكَّهُونَ عَنْهُ عَلَى وَجْهَيْنِ».
      '3:143' || '56:65' => {526, 535},
      _ => const {},
    };
  }

  /// Abu Ja'far's and Yaqub's «إِنَّ ٱلۡقُوَّةَ لِلَّهِ» and «وَإِنَّ ٱللَّهَ»
  /// (البقرة ١٦٥): «وَأَنَّ اكْسِرْ مَعًا حَائِزَ الْعُلَا».
  bool _innaQuwwa(Poem poem, Variant v) =>
      poem == Poem.durrah &&
      v.surah == 2 &&
      v.ayah == 165 &&
      (v.word == 23 || v.word == 27);

  /// Abu Ja'far's eased hamza of «إِسۡرَٰٓءِيلَ», its second, in the single
  /// hamza: «أَرَيْتَ وَإِسْرَائِيْلَ كَائِنْ وَمَدَّ أُدْ».
  Set<int> _abuJafarIsrail(Poem poem, Variant v) =>
      poem == Poem.durrah &&
          qiraaOf(v.riwayaId).id == 'abu_jafar' &&
          v.kind == VariantKind.hamza &&
          // And his «هَٰٓأَنتُمۡ»: «وَمَدَّ أُدْ مَعَ اللاَّءِ هَا أَنْتُمْ».
          (v.text.contains('سۡرَٰٓءِ') || v.rule == 'ha_antum')
      // «هَٰٓأَنتُمۡ» from «وَسَهِّلَا» of the bayt before (the user, 2026-12-31).
      ? (v.rule == 'ha_antum' ? {33, 34} : {34})
      : {};

  /// Abu Ja'far's «يَضُرُّكُمۡ» (آل عمران ١٢٠), read as Hafs, against Nafi's and
  /// Ibn Kathir's: «وَاقْرَأْ يَضُرُّكُمُ أَلَا». Its row tells its silah alone.
  bool _abuJafarYadurrukum(Poem poem, Variant v) =>
      poem == Poem.durrah &&
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      v.surah == 3 &&
      v.ayah == 120 &&
      v.word == 13;

  /// His «يَحۡزُنكَ» wherever it comes, «يُحۡزِنُهُمُ» of الأنبياء the one with the
  /// damma: «وَيَحْزُنُ فَافْتَحْ ضُمَّ كُلًّا سِوَى الَّذِي لَدَى الْأَنْبِيَا». Not
  /// «يَحۡزَنُونَ», another verb.
  bool _abuJafarYahzun(Poem poem, Variant v, String hafs) =>
      poem == Poem.durrah &&
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      RegExp('ي[ً-ْۡ]*ح[ً-ْۡ]*ز[ُِ]ن').hasMatch('$hafs ${v.text}');

  /// Ibn Kathir's «ٱلۡقُرَانَ» wherever it comes: «وَنَقْلُ قُرَانٍ وَالْقُرَانِ
  /// دَوَاؤُنَا».
  bool _ibnKathirQuran(Poem poem, Variant v, String hafs) =>
      poem == Poem.shatibiyya &&
      const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
      v.description == 'بنقل حركة الهمزة إلى الراء الساكنة قبلها وحذف الهمزة' &&
      RegExp('قر[ءا]*ن').hasMatch(_letters('$hafs ${v.text}'));

  /// «مُؤۡمِنٗا» (النساء ٩٤): «وَأُخْرَى مُؤْمِنًا فَتْحُهُ بَلَا», Ibn Wardan's the
  /// fatha, Ibn Jammaz as he is.
  bool _abuJafarMuminan(Poem poem, Variant v) =>
      poem == Poem.durrah &&
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      v.surah == 4 &&
      v.ayah == 94 &&
      v.word == 16;

  /// «خِفُّ الْأَمَانِيَ مُسْجَلَا»: «بِأَمَانِيكُمۡ» and its like.
  bool _abuJafarAmani(Poem poem, Variant v, String hafs) =>
      poem == Poem.durrah &&
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      _letters('$hafs ${v.text}').contains('ماني');

  /// His ha sakin, told beside an ibdal: its own couplet, not the hamza's.
  /// «وَسَكِّنْ يُؤَدِّهْ مَعْ نُوَلِّهْ وَنُصْلِهِ وَنُؤْتِهْ وَأَلْقِهْ».
  bool _abuJafarSakinHa(Poem poem, Variant v) =>
      poem == Poem.durrah &&
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      v.description.contains('إسكان الهاء') &&
      RegExp(r'(يوده|نوله|نصله|نوته|لقه)$').hasMatch(_letters(v.text));

  /// «هَٰٓأَنتُمۡ» of Qalun and Ibn Kathir: «وَلَا أَلِفٌ فِي هَا هَأَنْتُمْ زَكَا
  /// جَنًا وَسَهِّلْ أَخَا حَمْدٍ وَكَمْ مُبْدِلٍ جَلَا». Not Ibn Kathir's «ءَا۬ن».
  bool _haAntum(Poem poem, Variant v) =>
      poem == Poem.shatibiyya &&
      const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
      v.rule == 'ha_antum' &&
      !(v.surah == 3 && v.ayah == 73);

  /// The first of two sakins of Qalun and Ibn Kathir: «وَضَمُّكَ أَولَى
  /// السَّاكِنَيْنِ لِثَالِثٍ يُضَمُّ لُزُومًا».
  bool _firstSakinOfSilah(Poem poem, Variant v) =>
      poem == Poem.shatibiyya &&
      const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
      v.rule == 'first_sakin';

  /// Abu Ja'far's, and his «ٱضۡطِرَّ» after it: «وَأَوَّلَ السَّاكِنَيْنِ اضْمُمْ فَتًى
  /// وَبِقُلْ حَلَا بِكَسْرٍ وَطَاءَ اضْطُرَّ فَاكْسِرْهُ آمِنًا».
  bool _abuJafarFirstSakin(Poem poem, Variant v) =>
      poem == Poem.durrah &&
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      (v.rule == 'first_sakin' ||
          // Its ta with the kasra; not «نَضۡطَرُّهُمۡ» or «ٱضۡطُرِرۡتُمۡ».
          RegExp('ض.?طِر').hasMatch(v.text));

  /// «مِنِ ٱجۡلِ» (المائدة ٣٢): «مِنِ اجْلِ اكْسِرْ انْقُلْ أُدْ».
  bool _abuJafarMinAjli(Poem poem, Variant v) =>
      poem == Poem.durrah &&
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      v.surah == 5 &&
      v.ayah == 32 &&
      v.word == 0;

  bool _abuJafarYuzlamun(Poem poem, Variant v, String hafs) =>
      poem == Poem.durrah &&
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      v.surah == 4 &&
      v.ayah == 77 &&
      _letters('$hafs ${v.text}').contains('ظلمون');

  /// His «وَكَآئِن» with the hamza eased: «أَرَيْتَ وَإِسْرَائِيْلَ كَائِنْ».
  bool _abuJafarKaayin(Poem poem, Variant v) =>
      poem == Poem.durrah &&
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      v.text.contains('۬') &&
      RegExp('^[وف]?كا?[ئي]ن').hasMatch(_letters(v.text));

  /// «ٱسۡتُحِقَّ» (المائدة ١٠٧), for every reader, the Durrah's too: «وَضَمَّ
  /// اسْتُحِقَّ افْتَحْ لَحِفْصٍ وَكَسْرَهُ».
  bool _istuhiqqa(Variant v) => v.surah == 5 && v.ayah == 107 && v.word == 11;

  /// «حِصَادِهِۦ» (الأنعام ١٤١) with the kasra: «وَافْتَحْ حِصَادِ كَذِي حُلَا».
  bool _hisad(Variant v) =>
      v.surah == 6 &&
      v.ayah == 141 &&
      v.word == 24 &&
      const {
        'qalun',
        'warsh',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      }.contains(v.riwayaId);

  /// «ءَآمَنتُم» (الأعراف ١٢٣، طه ٧١، الشعراء ٤٩) of Ashab al-Silah, Abu
  /// Ja'far's too: «وَطه وفِي الأَعْرَافِ وَالشُّعَرَا بِهَا ءَآمَنْتُمُ ...».
  /// Every riwaya's, the Durrah's «ءَآمَنْتُم اَخْبِرْ طِبْ» (24) beside it (the
  /// user, 2026-11-15).
  bool _aamantum(Variant v) =>
      const {
        '7:123:2',
        '20:71:1',
        '26:49:1',
      }.contains('${v.surah}:${v.ayah}:${v.word}') &&
      v.riwayaId != 'hafs' &&
      // Its hamzas, not a silah or madd of the word's.
      v.kind != VariantKind.usul;

  /// Abu Ja'far's «بِيسٍ» (الأعراف ١٦٥), as Nafi''s: the Durrah tells it not;
  /// «وَبِيسٍ بِيَاءٍ أَمَّ».
  bool _abuJafarBiis(Variant v) =>
      qiraaOf(v.riwayaId).id == 'abu_jafar' &&
      v.surah == 7 &&
      v.ayah == 165 &&
      v.word == 14;

  /// «لَسِحۡرٞ» (يونس ٢) of Nafi' and Abu Ja'far, Abu Ja'far with Nafi', the
  /// Durrah silent: «نُفَصِّلُ يَا حَقٍّ عُلاً سَاحِرٌ ظُبَى».
  bool _sihr(Variant v) =>
      v.surah == 10 &&
      v.ayah == 2 &&
      v.word == 24 &&
      const {'qalun', 'warsh', 'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId);

  /// «تَذَّكَّرُونَ» with the dhal doubled, wherever it comes: «وَتَذَّكَّرُونَ
  /// الْكُلُّ خَفَّ عَلَى شَذَا»; Abu Ja'far with Nafi', the Durrah silent. Not
  /// where a bayt of its own tells it (الأعراف ٣، النمل ٦٢، الحاقة ٤٢).
  static bool _tadhakkarun(Variant v) =>
      v.description == 'بتشديد الذال' &&
      _letters(v.text).contains('تذكرون') &&
      !const {'7:3', '27:62', '69:42'}.contains('${v.surah}:${v.ayah}');

  /// The second «نُنَجِّ» (يونس ١٠٣) doubled, Abu Ja'far with Nafi', the Durrah
  /// silent: «وَنَجْعَلُ صِفْوَ الْخِفُّ نُنْجِ رِضىً عَلَا» and «وَذَاكَ هُوَ
  /// الثَّانِي».
  static bool _nunajji(Variant v) =>
      v.surah == 10 &&
      v.ayah == 103 &&
      v.word == 8 &&
      v.description == 'بفتح النون وتشديد الجيم' &&
      !const {'ruways', 'rawh', 'ishaq', 'idris'}.contains(v.riwayaId);

  /// Qunbul's «ضِئَآءٗ» wherever it comes (يونس ٥، الأنبياء ٤٨، القصص ٧١):
  /// «وَحَيْثُ ضِيَاءً وَافَقَ الْهَمْزُ قُنْبُلَا».
  static bool _diya(Variant v) =>
      v.riwayaId == 'qunbul' && _letters(v.text).contains('ضئا');

  /// «وَخَرَّقُواْ» (الأنعام ١٠٠) of Nafi' and Abu Ja'far: «خَرَّقُوا ثِقْلُهُ انْجَلَا».
  bool _kharraqu(Variant v) =>
      v.surah == 6 &&
      v.ayah == 100 &&
      v.word == 5 &&
      const {'qalun', 'warsh', 'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId);

  /// «أُذُن» of Nafi', wherever it comes: «وَكَيْفَ أَتى أُذْنٌ بِهِ نَافِعٌ تَلَا».
  bool _nafiUdhn(Poem poem, Variant v) =>
      poem == Poem.shatibiyya &&
      const {'qalun', 'warsh'}.contains(v.riwayaId) &&
      v.description == 'بإسكان الذال';

  /// The verses reviewed word by word, each as the reviewer named it: they
  /// stand before a chapter's rule and before what the book quotes.
  /// Hamza's and al-Kisa'i's imala of the alif from a ya (هُدٗى، ٱلۡهُدَىٰ،
  /// مُوسَىٰ، ٱلدُّنۡيَا), told by «وَحَمۡزَةُ مِنْهُمْ وَالْكِسَائِيُّ بَعْدَهُ ...» to
  /// «... وَفِي أَلِفِ التَّأْنِيثِ فِي الْكُلِّ مَيَّلَا» (291-293) alone (the user,
  /// 2026-11-22). Not the words with a bayt of their own (أَنَّىٰ، مَتَىٰ، عَسَى،
  /// بَلَىٰ، al-Kisa'i's alone, those of the waw).
  static bool _dhawatYa(Poem poem, Variant v, String hafs) {
    if (poem != Poem.shatibiyya ||
        !const {
          'khalaf_hamzah',
          'khallad',
          'abul_harith',
          'duri_kisai',
        }.contains(v.riwayaId) ||
        !v.isImala ||
        !v.description.startsWith('بإمالة الألف')) {
      return false;
    }
    final word = (v.text.isNotEmpty ? v.text : hafs)
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll(RegExp('[^ء-ي]'), '');
    final final_ =
        RegExp(r'ى(ه|ها|هم|هما|هن|ك|كم|كما|كن|نا|ني)?$').hasMatch(word) ||
        RegExp(r'^[وفبل]*(ال)?(دنيا|عليا)$').hasMatch(word) ||
        // «فَأَحۡيَٰكُمۡ» and its like, al-Kisa'i's (the user, 2026-11-22).
        RegExp(r'^[وف]*[اني]حيا?(كم|ها|هم|ه|نا)?$').hasMatch(word);
    if (!final_) return false;
    final letters = _letters(word);
    return !RegExp(
      r'^[وفا]*(اني|متي|عسي|بلي|رءي|ريي|مرضات|خطاي|محي|تقات|'
      r'هداني|انساني|عصاني|اوصاني|اتاني|تلاها|طحاها|سجي|دحاها|ضحاها|'
      r'الضحي|الربو|القوي)',
    ).hasMatch(letters);
  }

  /// An alif, then the word's last ra with its kasra, a pronoun maybe after
  /// it (أَبۡصَٰرِهِمۡ، ٱلنَّارِ، حِمَارِكَ، بِقِنطَارٖ); not two ras (ٱلۡأَبۡرَارِ).
  static bool _finalKasraRa(String hafs) {
    // Its marks but the kasra and the dagger alif: «أَدۡبَٰرِهَآ»'s ha with
    // its fatha and madd is «ها» (the user, 2026-12-06).
    final w = hafs
        .replaceAll(RegExp('[ۡۖ-ۭۜ۟ـًٌَُّْٓ]'), '')
        .replaceAll('ٖ', 'ٍ')
        .replaceAll(RegExp('[ٱأإآ]'), 'ا');
    if (RegExp('ر.*[اٰ]ر').hasMatch(w)) return false;
    return RegExp(
      r'[اٰ]ر[ٍِ](ه[ِ]?|ه[ِ]?ا|ه[ِ]?م[ِ]?|ه[ِ]?م[ِ]?ا|ه[ِ]?ن|ك[ِ]?|كم|نا|ي)?$',
    ).hasMatch(w);
  }

  /// The imala (Warsh's taqlil) of «كَٰفِرِينَ، ٱلۡكَٰفِرِينَ» with the ya, told in
  /// the Shatibiyya, Ruways's too.
  static bool _kafirin(Variant v, String hafs) =>
      const {
        'duri_abuamr',
        'susi',
        'duri_kisai',
        'ruways',
        'warsh',
      }.contains(v.riwayaId) &&
      v.isImala &&
      RegExp(r'^[وفبل]*(ال)?كا?فرين$').hasMatch(_letters(hafs));

  /// «لِمَ» and its four, «هُوَ» and «هِيَ», with what is joined before them.
  static bool _yaqubHaWord(String hafs) {
    final letters = hafs.replaceAll(RegExp('[^ء-ي]'), '').replaceAll('ى', 'ي');
    return RegExp(r'^[وفل]?(هو|هي)$').hasMatch(letters) ||
        RegExp(r'^[وف]?(بم|فيم|عم|مم)$').hasMatch(letters) ||
        RegExp(r'^[وف]?لم$').hasMatch(letters) && hafs.contains('لِم');
  }

  Set<int> _reviewedVerses(Poem poem, Variant v, String hafs) {
    final kabir = _abuAmrKabir(poem, v, hafs);
    if (kabir.isNotEmpty) return kabir;
    // «أَرَءَيۡتَ» of the question a farsh, wherever it is, the book's quote or
    // not: «أَرَيْتَ فِي الاِسْتِفْهَامِ ...» (638); the Durrah's «وَسَهِّلَا /
    // أَرَيْتَ» (33-34) (the user, 2027-01-01).
    if (v.rule == 'reviewed_farsh' &&
        RegExp(r'^[وف]?اف?رءيت').hasMatch(_letters(hafs))) {
      return poem == Poem.shatibiyya ? {638} : {33, 34};
    }
    // «وَٱلۡيَسَعَ» (الأنعام ٨٦، ص ٤٨): «وَوَالَّليْسَعَ الْحَرْفاَنِ حَرِّكْ مُثَقِّلَا
    // / وَسَكِّنْ شِفَاءً» (651-652) (the user, 2027-01-02).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        _letters(hafs).contains('ليسع')) {
      return {651, 652};
    }
    // «ٱقۡتَدِهۡ» (الأنعام ٩٠): «وَاقْتَدِهْ حَذْفُ هَائِهِ / شِفَاءً وَبِالتَّحْرِيكِ
    // بِالْكَسْرِ كُفِّلَا» to «عَبِيرًا وَمَنْدَلَا» (652-653) (the user, 2027-01-02).
    if (poem == Poem.shatibiyya && _at(v) == '6:90:5') return {652, 653};
    if (poem == Poem.shatibiyya && !v.isUsul && _at(v) == '6:92:8') {
      return {654};
    }
    // The Durrah's «اقْتَدْ لَدَى الْوَصْلِ حُفِّلَا» (49).
    if (poem == Poem.durrah && _at(v) == '6:90:5') return {49};
    if (poem == Poem.durrah && _at(v) == '6:109:20') return {109};
    if (poem == Poem.shatibiyya && !v.isUsul && _at(v) == '6:122:2') {
      return {550, 551};
    }
    if (poem == Poem.durrah && !v.isUsul && _at(v) == '6:122:2') return {71};
    // «فَصَّلَ - حَرَّمَ» (الأنعام ١١٩) joined: their bayts, not Warsh's
    // taghliz (361).
    if (poem == Poem.shatibiyya && !v.isUsul && _at(v) == '6:119:10') {
      return {662, 663};
    }
    // «وَٱلۡعَيۡنَ … وَٱلۡجُرُوحَ» (المائدة ٤٥), every word one evidence: «فِي
    // الضَّمِّ الاِسْكَانُ حُصِّلَا» to «رِضى نَفَرٍ مَلَا» (616-619); the Durrah's
    // «وَرَفْعَ الْجُرُوحِ اعْلَمْ …» (101) (the user, 2026-12-31).
    if (v.surah == 5 &&
        v.ayah == 45 &&
        v.word >= 6 &&
        v.word <= 14 &&
        !v.isUsul) {
      return poem == Poem.shatibiyya ? {616, 617, 619} : {101};
    }
    // «عَمَّا يَعۡمَلُونَ» (البقرة ١٤٤): «خِطَابَ يَقُولُو طِبْ وَقَبْلَ وَمِنْ حَلاَ /
    // وَقَبْلُ يَعِي إِذْ غِبْ فَتىً» (69-70), not 67 (the user, 2026-12-16).
    if (poem == Poem.durrah && _at(v) == '2:144:33') return {69, 70};
    // «عَمَّا تَعۡمَلُونَ» (البقرة ١٤٩): «وَفي يَعْمَلُونَ الْغَيْبُ حَلَّ» (489)
    // alone (the user, 2026-12-16).
    if (poem == Poem.shatibiyya && _at(v) == '2:149:16') return {489};
    // «أَنصَارِيٓ» (آل عمران ٥٢، الصف ١٤) leaned: «وَإِضْجَاعُ أَنْصَارِي تَمِيمٌ»
    // (327) alone (the user, 2026-12-20).
    if (poem == Poem.shatibiyya && _ansari(v, hafs)) return {327};
    // «تُقَىٰةٗ» (آل عمران ٢٨) leaned: «وَحَمْزَةُ مِنْهُمْ وَالْكِسَائِيُّ بَعْدَهُ
    // أَمَالاَ ذَوَاتِ الْيَاءِ حَيْثُ تَأَصَّلَا» (291) alone, not «وَحَقَّ تُقَاتِهِ»
    // (300) (the user, 2026-12-20).
    if (poem == Poem.shatibiyya && _at(v) == '3:28:20' && v.isImala) {
      return {291};
    }
    // «لۡيَقۡضُواْ» (الحج ٢٩), its lam broken: «لِيَقْضُوا سِوَى بَزِّيِّهِمْ نَفَرٌ
    // جَلَا» (894) alone, not «وَمُحَرَّكٌ لِيَقْطَعْ» (893) (the user,
    // 2026-12-20).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        _letters(hafs).contains('ليقضوا')) {
      return {894};
    }
    // The open second hamza of two words made a ya or a waw after a kasra or
    // a damma (هَٰٓؤُلَآءِ ءَالِهَةٗ، نَشَآءُ أَصَبۡنَٰهُم), every reader's:
    // «وَتَسْهِيلُ الاُخْرَى في اخْتِلاَفِهِماَ سَمَا» and «نَشَاءُ أَصَبْنَا ...»
    // (209، 210) alone, not 204 nor 211 (the user, 2026-12-20).
    if (poem == Poem.shatibiyya &&
        const {'ibdal_waw', 'ibdal_ya'}.contains(v.rule) &&
        const {'مكسورة فمفتوحة', 'مضمومة فمفتوحة'}.contains(twoWordsKind(v))) {
      return {209, 210};
    }
    // «تَلۡقَفُ» (الأعراف، طه، الشعراء), its lam opened and its qaf doubled:
    // «وَتَلَقَّفُ ارْ / فَعِ الْجَزْمَ» (878) alone, not 528 nor 694 (the user,
    // 2026-12-16); al-Bazzi's ta in wasl keeps its own (528).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        v.rule != 'bazzi_ta' &&
        _letters(hafs).contains('تلقف')) {
      return {878};
    }
    // The heads of the ayat of the eleven surahs leaned between (لِتَشۡقَىٰٓ،
    // طه ٢): Warsh's «وَلكِنْ رُءُوسُ الآيِ قَدْ قَلَّ فَتْحُهَا لَهُ غَيْرَ مَاهَا فِيهِ
    // فَاحْضُرْ مُكَمَّلَا» (315), 314 before it for a ra's or a «ها»'s; Abu
    // 'Amr's «وَآخِرُ آيِ مَا تَقَدَّمَ لِلبَصْرِيْ» (316) (the user, 2026-12-16).
    if (poem == Poem.shatibiyya &&
        v.isImala &&
        v.shownDescription.contains('تقليل') &&
        elevenSurahHead(v)) {
      if (v.riwayaId == 'warsh') {
        final letters = _letters(hafs);
        if (RegExp(r'ر[اي]$').hasMatch(letters)) return {314};
        if (letters.endsWith('ها')) return {314, 315};
        return {315};
      }
      if (const {'duri_abuamr', 'susi'}.contains(v.riwayaId)) return {316};
    }
    // «فَيُضَٰعِفُهُۥ» with its fa raised alone: «يُضَاعِفَهُ ارْفَعْ فِي الْحَدِيدِ
    // وَهَهُنَا سَماَ» (516), not 517 of those who double the ayn (the user,
    // 2026-12-01).
    if (poem == Poem.shatibiyya &&
        v.description == 'بضم الفاء' &&
        RegExp('يُضَ[ٰا]عِف').hasMatch(v.text)) {
      return {516};
    }
    // «أَنَّىٰ، مَتَىٰ» leaned by Hamza and al-Kisa'i: the ya's bayt (291) with
    // «وَفِي اسْمٍ فِي الاِستِفْهَامِ أَنَّى وَفِي مَتَى مَعاً» (295) (the user,
    // 2026-12-14).
    if (poem == Poem.shatibiyya &&
        const {
          'khalaf_hamzah',
          'khallad',
          'abul_harith',
          'duri_kisai',
        }.contains(v.riwayaId) &&
        v.isImala &&
        RegExp(r'^[وف]?(ني|متي)$').hasMatch(skeleton(hafs))) {
      return {291, 295};
    }
    // «بَلَىٰ» leaned by Hamza and al-Kisa'i: «... وَقُلْ بَلَى» (295) alone,
    // not 296 after it (the user, 2026-12-17).
    if (poem == Poem.shatibiyya &&
        const {
          'khalaf_hamzah',
          'khallad',
          'abul_harith',
          'duri_kisai',
        }.contains(v.riwayaId) &&
        v.isImala &&
        RegExp(r'^[وف]?(بلي|عسي)$').hasMatch(skeleton(hafs))) {
      return {295};
    }
    // «ٱلرِّبَوٰاْ، رِّبٗا» leaned by Hamza and al-Kisa'i: «وَالرِّبَا مَعَ الْقُوَى
    // فَأَمَالاَهَا وَبِالْوَاوِ تُخْتَلَا» (304), wherever it is (the user,
    // 2026-12-17).
    if (poem == Poem.shatibiyya &&
        const {
          'khalaf_hamzah',
          'khallad',
          'abul_harith',
          'duri_kisai',
        }.contains(v.riwayaId) &&
        v.isImala &&
        (RegExp(r'^[وفب]?(ل)?ربو$').hasMatch(skeleton(hafs)) ||
            skeleton(hafs) == 'رب' && hafs.contains('بٗا'))) {
      return {304};
    }
    // Abu al-Harith's «يَفۡعَل ذَّٰلِكَ»: «وَمَعْ جَزْمِهِ يَفْعَلْ بِذَلِكَ سَلَّمُوا» (278)
    // (the user, 2026-12-13).
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'abul_harith' &&
        v.rule == 'idgham_saghir' &&
        (skeleton(hafs) + skeleton(v.text)).contains('يفعلذلك')) {
      return {278};
    }
    // «وَهۡوَ، فَهۡيَ، لَهۡوَ» with the ha still: «وَهَا هُوَ بَعْدَ الْوَاوِ وَالْفَا
    // وَلاَمِهَا وَهَا هِيَ أَسْكِنْ رَاضِياً بَارِداً حَلَا» (449), wherever the word
    // is told, though tapped with the word before it (شَيۡـٔٗا وَهُوَ، البقرة ٢١٦; the
    // user, 2026-12-13).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        !v.stopOnly &&
        v.description == 'بإسكان الهاء' &&
        RegExp(r'^[وفل]ه[وي]$').hasMatch(skeleton(v.text))) {
      return {449};
    }
    // «مَعِيَ» not before a hamza (مَعِيَ صَبۡرٗا، الكهف ٦٧): «مَعْ مَعِيْ ثَمَانٍ عُلاً»
    // (417) alone, not «مَعِي نَفْرُ الْعُلَا» (398) of «مَعِيَ أَبَدٗا» (the
    // user, 2026-12-13).
    if (poem == Poem.shatibiyya &&
        v.rule == 'ya_idafa' &&
        skeleton(hafs) == 'معي' &&
        !const {'9:83', '67:28'}.contains('${v.surah}:${v.ayah}')) {
      return {417};
    }
    // «تَنَزَّلُ ٱلۡمَلَٰٓئِكَةُ» (الحجر ٨): «تَنَزَّلُ ضَمُّ التَّا ...» to «... عَنْ شَائِدٍ
    // عُلَا» (802-803), not «تَنَزَّلُ عَنْهُ أَرْبَعٌ» (529) (the user, 2026-12-13).
    if (poem == Poem.shatibiyya &&
        v.surah == 15 &&
        v.ayah == 8 &&
        (v.word == 1 || v.word == 2) &&
        !v.isUsul &&
        !v.stopOnly) {
      return {802, 803};
    }
    // «وَإِنَّ كُلّٗا لَّمَّا» (هود ١١١), both words: «وَخِفُّ وَإِنْ كُلاًّ إِلَى صَفْوِهِ
    // دَلَا» (766) with «وَفِيها وَفِي يس ... يُشَدِّدُ لَمَّا» (767) (the user,
    // 2026-12-13).
    if (poem == Poem.shatibiyya &&
        v.surah == 11 &&
        v.ayah == 111 &&
        (v.word == 0 || v.word == 2) &&
        !v.isUsul &&
        !v.stopOnly) {
      return {766, 767};
    }
    // «فَطَرَنِيٓ» (هود ٥١): «وَقُلْ فَطَرَنْ في هُودَ هَادِيِهِ أَوْصَلَا» (396),
    // after the ya's count (390) (the user, 2026-12-13).
    if (poem == Poem.shatibiyya &&
        v.surah == 11 &&
        v.ayah == 51 &&
        v.word == 10 &&
        (v.rule == 'ya_idafa' || v.rule == 'comparison')) {
      return {390, 396};
    }
    // «لَعَلِّيٓ»: the ya's count (390) with «لَعَلِّي سَمَا» (398), as Ibn 'Amir's
    // (the user, 2026-12-13).
    if (poem == Poem.shatibiyya &&
        v.rule == 'ya_idafa' &&
        !const {'hisham', 'ibn_dhakwan'}.contains(v.riwayaId) &&
        RegExp(r'^[وف]?لعلي$').hasMatch(skeleton(hafs))) {
      return {390, 398};
    }
    // Nafi''s «ٱلنَّبِيٓءُ، ٱلنَّبِيٓـِٔينَ، ٱلنُّبُوٓءَةَ» a farsh, its evidence the
    // usul's: «وَجَمْعاً وَفَرْداً فِي النَّبِيءِ» (458), the Durrah's 35 beside it
    // (the user, 2026-12-24).
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'warsh'}.contains(v.riwayaId) &&
        v.rule.isEmpty &&
        (isNabiyyHamz(v.text) ||
            v.description.startsWith('وقفًا فقط') &&
                v.text.contains('نَّبِيِّ'))) {
      return {458};
    }
    // Nafi''s «أَنۢبِئَآءَ» a farsh: «وَجَمْعاً وَفَرْداً فِي النَّبِيءِ» (458)
    // (the user, 2026-12-10).
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'warsh'}.contains(v.riwayaId) &&
        v.description == 'بإبدال الياء همزة' &&
        RegExp(r'^(ل)?نبي?$').hasMatch(skeleton(v.text))) {
      return {458};
    }
    // Abu 'Amr's «نَّرۡتَعۡ وَنَلۡعَبۡ» (يوسف ١٢): 774 and 775, not the ya of
    // «نَرْتَعِيْ» (441) (the user, 2026-12-02).
    if (poem == Poem.shatibiyya &&
        const {'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
        !v.isUsul &&
        v.surah == 12 &&
        v.ayah == 12 &&
        (v.word == 3 || v.word == 4)) {
      return {774, 775};
    }
    // Abu 'Amr's «ٱلۡمُنَادِ» (ق ٤١): «وَبِالْيَا يُنَادِيْ قِفْ دَلِيلاَ
    // بِخُلْفِهِ» (1045) (the user, 2026-12-07).
    if (poem == Poem.shatibiyya &&
        const {'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
        v.surah == 50 &&
        v.ayah == 41 &&
        v.word == 3) {
      return {1045};
    }
    // Abu 'Amr's «هَل تَّرَىٰ» (الملك ٣، الحاقة ٨): «وَفِي هَلْ تَرَى الإدْغَامُ حُبَّ
    // وَحُمِّلَا» (272) (the user, 2026-12-07).
    if (poem == Poem.shatibiyya &&
        const {'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
        v.rule == 'idgham_saghir' &&
        (v.surah == 67 && v.ayah == 3 && v.word == 14 ||
            v.surah == 69 && v.ayah == 8 && v.word == 0)) {
      return {272};
    }
    // «وَأَرِنَا» and «أَرِنِيٓ»: 485 with «وَأَخْفَاهُمَا طَلْقٌ» of 486, al-Duri's
    // ikhtilas (the user, 2026-12-15).
    if (poem == Poem.shatibiyya && !v.isUsul && _isArina(hafs)) {
      return {485, 486};
    }
    // «إِبۡرَٰهِـۧمَ» in al-Baqara: «وَفيهاَ … أَوَاخِرُ إَبْرَاهَامَ» (480) with
    // Ibn Dhakwan's khulf, «وَوَجْهَانِ فِيهِ لاِبْنِ ذَكْوَانَ هَهُنَا» (484),
    // in every one of its places (the user, 2026-12-15).
    if (poem == Poem.shatibiyya &&
        v.surah == 2 &&
        !v.isUsul &&
        RegExp('^[وفلب]?ابره?ي?م').hasMatch(_letters(hafs)) &&
        _letters(hafs).contains('ابره')) {
      return {480, 484};
    }
    // «أَمۡ تَقُولُونَ» (البقرة ١٤٠): Ruways's «خِطَابَ يَقُولُو طِبْ» (69) (the
    // user, 2026-12-15).
    if (poem == Poem.durrah &&
        v.surah == 2 &&
        v.ayah == 140 &&
        v.word == 1 &&
        !v.isUsul) {
      return {69};
    }
    // «وَٱتَّخِذُواْ» (البقرة ١٢٥): Abu Ja'far's kasra, «وَكَسْرَ اتَّخِذْ أُدْ»
    // (69) (the user, 2026-12-15).
    if (poem == Poem.durrah &&
        v.surah == 2 &&
        v.ayah == 125 &&
        v.word == 6 &&
        !v.isUsul) {
      return {69};
    }
    // «أَمَانِيَّ» and «أَمَانِيُّهُمۡ»: «خِفُّ الأَمَانِيَ مُسْجَلَا» (66) on to
    // «أَلَا» of 67 (the user, 2026-12-14).
    if (poem == Poem.durrah &&
        !v.isUsul &&
        RegExp('^[وفب]?اماني').hasMatch(_letters(hafs))) {
      return {66, 67};
    }
    // «بَارِئِكُمۡ» (البقرة ٥٤): «حَلَا» of 453 on into «وَإِسْكَانُ بَارِئْكُمْ
    // وَيَأْمُرُكُمْ لَهُ وَيَأْمُرُهُمْ أَيْضاً وَتَأْمُرُهُمْ تَلَا» (454), for every
    // reader (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        RegExp('^بار[ئي]كم').hasMatch(_letters(hafs))) {
      return {453, 454};
    }
    // «لَّئِنۡ أَنجَىٰنَا» (الأنعام ٦٣): «وَأَنْجَيْتَ لِلْكُوفِيِّ أَنْجَى تَحَوَّلَا»
    // (644) on into «قُلِ اللهُ يُنْجِيكُمْ يُثَقِّلُ مَعْهُمُ هِشَامٌ» (645), not
    // Shu'ba's «خُفْيَةً» (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        v.surah == 6 &&
        (v.ayah == 63 && _letters(hafs.split(' ').first) == 'انجينا' ||
            // «قُلِ ٱللَّهُ يُنَجِّيكُم» (٦٤) the same (the user, 2026-12-09).
            v.ayah == 64 && _letters(hafs.split(' ').first) == 'ينجيكم')) {
      return {644, 645};
    }
    // Shu'ba's «وَخِفۡيَةً» (الأنعام ٦٣، الأعراف ٥٥): «مَعًا خُفْيَةً فِي ضَمِّهِ
    // كَسْرُ شُعْبَةٍ» (644).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        RegExp(r'^[وف]?خفيه?ة?$').hasMatch(_letters(hafs.split(' ').first))) {
      return {644};
    }
    // «سَبِيلُ ٱلۡمُجۡرِمِينَ» (الأنعام ٥٥): «سَبِيلَ بِرَفْعٍ خُذْ» (642), not 641's
    // «يَسْتَبِينَ صُحْبَةٌ ذَكَّرُوا» of «وَلِتَسۡتَبِينَ» (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        v.surah == 6 &&
        v.ayah == 55 &&
        _letters(hafs.split(' ').first) == 'سبيل') {
      return {642};
    }
    // The stop with the ha on a ta of the feminine written open: «إِذَا كُتِبَتْ
    // بِالتَّاءِ هَاءُ مُؤَنَّثٍ فَبِالْهَاءِ قِفْ حَقَّا رِضًى» (378) (the user,
    // 2026-12-09).
    if (poem == Poem.shatibiyya &&
        const {
          'bazzi',
          'qunbul',
          'duri_abuamr',
          'susi',
          'duri_kisai',
          'abul_harith',
        }.contains(v.riwayaId) &&
        v.description == 'بالوقف بالهاء على تاء التأنيث المرسومة تاء مفتوحة') {
      return {378};
    }
    // «كَلِمَتُ» (الأنعام ١١٥، يونس ٣٣ و٩٦، غافر ٦) as plural: «وَقُلْ كَلِماَتٌ دُونَ
    // مَا أَلِفٍ ثَوَى وَفي يُونُسٍ وَالطَّوْلِ حَامِيهِ ظَلَّلَا» (661) alone, not the
    // stop's 378 (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        !v.stopOnly &&
        _letters(hafs.split(' ').first) == 'كلمت') {
      return {661};
    }
    // Warsh's ra of the openings (الٓر، الٓمٓر) leaned between: «وَذو الرَّا
    // لِوَرْشٍ بَيْنَ بَيْنَ» (741), every one of them (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'warsh' &&
        v.ayah == 1 &&
        v.word == 0 &&
        v.isImala &&
        RegExp(r'^ال?م?ر$').hasMatch(_letters(hafs.split(' ').first))) {
      return {741};
    }
    // Nafi''s ha and ya of «كٓهيعٓصٓ» leaned between: «وَنَافِعٌ لَدَى مَرْيَمٍ هَا
    // يَا» (741) (the user, 2026-12-16).
    if (poem == Poem.shatibiyya &&
        const {'warsh', 'qalun'}.contains(v.riwayaId) &&
        v.surah == 19 &&
        v.ayah == 1 &&
        v.word == 0 &&
        v.description.contains('تقليل')) {
      return {741};
    }
    // The ha of «حمٓ» leaned between by Warsh and Abu 'Amr: «وَحَا جِيدُهُ
    // حَلَا» (741) (the user, 2026-12-16).
    if (poem == Poem.shatibiyya &&
        const {'warsh', 'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
        v.ayah == 1 &&
        v.word == 0 &&
        v.description.contains('تقليل') &&
        _letters(hafs.split(' ').first) == 'حم') {
      return {741};
    }
    // No badal for Warsh after a hamzat al-wasl (يَٰصَٰلِحُ ٱئۡتِنَا): «وَمَا بَعْدَ
    // هَمْزِ الْوَصْلِ إيتِ» (174), not 248; its hamza a ya in the start: «وَإِبْدَالُ
    // أُخْرَى الْهَمْزَتَيْنِ لِكُلِّهِمْ إِذَا سَكَنَتْ» (225) (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'warsh' &&
        v.description.contains('بعد همزة الوصل')) {
      return {174, 225};
    }
    // Warsh's sakin hamza after a hamzat al-wasl (يَٰصَٰلِحُ ٱئۡتِنَا، ٱلَّذِي
    // ٱؤۡتُمِنَ): a fa' of the verb, «إِذَا سَكَنَتْ فَاءً مِنَ الْفِعْلِ هَمْزَةٌ
    // فَوَرْشٌ يُرِيهَا حَرْفَ مَدٍّ مُبَدِّلَا» (214), not the two hamzas of two
    // words (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'warsh' &&
        v.rule.startsWith('ibdal') &&
        RegExp('^ٱ[ئؤأ]ۡ').hasMatch(hafs.split(' ').last)) {
      return {214};
    }
    // Nafi''s naql of Yunus's «ءَآلۡـَٰٔنَ» under النقل: «وَلِنَافِعٍ لَدَى يُونُسٍ
    // آلانَ بِالنَّقْلِ نُقِّلَا» (229) (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        v.rule == 'naql' &&
        const {'warsh', 'qalun'}.contains(v.riwayaId) &&
        v.surah == 10 &&
        (v.ayah == 51 || v.ayah == 91) &&
        _letters(hafs).endsWith('لن')) {
      return {229};
    }
    // «مد الفرق» (ءَآلذَّكَرَيۡنِ، ءَآللَّهُ، ءَآلۡـَٰٔنَ): «وَإِنْ هَمْزُ وَصْلٍ بَيْنَ لاَمٍ
    // مُسَكَّنٍ ... فَامْدُدْهُ مُبْدِلَا» (192) and «فَلِلْكُلِّ ذَا أَوْلَى وَيَقْصُرُهُ
    // الَّذِي يُسَهِّلُ» (193), for Warsh and Hafs alike (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        v.rule == 'hamza_wasl' &&
        !const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId)) {
      return {192, 193};
    }
    // Nafi''s «يُحۡزِنُكَ» (الأنعام ٣٣ and every other): «وَيَحْزُنُ غَيْرَ
    // الْاَنْبِيَاءِ بِضَمٍّ وَاكْسِرِ الضَّمَّ أَحْفَلَا» (578) alone, not the
    // book's 906 (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        RegExp(r'^[ولف]*[يت]حزن').hasMatch(_letters(hafs.split(' ').first))) {
      return {578};
    }
    // «يَأۡمُرُكُمۡ، يَأۡمُرُهُمۡ، تَأۡمُرُهُمۡ، يُشۡعِرُكُمۡ»: «حَلَا» of 453 on into
    // 454 to «تَلَا» and «وَيَنْصُرُكُمْ أَيْضاً ... جَلَا» (455), for every reader
    // (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        RegExp(r'^[وف]?ا?([يت]ا?مر(كم|هم)|يشعركم)$')
            .hasMatch(_letters(hafs.split(' ').first))) {
      // The bayts of the iskan and its ikhtilas, Abu 'Amr's; a raf' of
      // «وَلَا يَأۡمُرَكُمۡ» (آل عمران ٨٠) alone, of Nafi', Ibn Kathir and al-Kisa'i,
      // its «وَرَفْعُ وَلاَ يَأْمُرْكُمُو رُوحُهُ سَماَ» (564) alone (the user,
      // 2026-12-25, 2026-12-29).
      final iskan = RegExp('إسكان|اختلاس').hasMatch(v.description);
      if (v.surah == 3 && v.ayah == 80 && v.word == 1) {
        return iskan ? {564, 453, 454, 455} : {564};
      }
      if (iskan) return {453, 454, 455};
    }
    // Abu 'Amr's «يَنصُرۡكُمۡ» (آل عمران ١٦٠، الملك ٢٠): «وَإِسْكَانُ بَارِئْكُمْ ...»
    // and «وَيَنْصُرُكُمْ أَيْضاً ... مُخْتَلِساً جَلَا» (454، 455) (the user,
    // 2026-12-07); «حَلَا» of 453 before it (the user, 2026-12-29).
    if (poem == Poem.shatibiyya &&
        const {'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
        !v.isUsul &&
        _letters(hafs).contains('ينصركم')) {
      return {453, 454, 455};
    }
    // A farsh whose bayt names it otherwise than Hafs's word (the user,
    // 2026-12-01).
    if (poem == Poem.shatibiyya && !v.isUsul) {
      if (_farshBayts['${v.surah}:${v.ayah}:${v.word}']
          case (final word, final bayts) when _letters(hafs).startsWith(word)) {
        return bayts;
      }
    }
    // Abu 'Amr's «رُسۡلُنَا، رُسۡلُكُم، رُسۡلُهُم، سُبۡلَنَا» with the sin quiet:
    // «وَفي رُسُلُنَا مَعْ رُسْلُكُم ثُمَّ رُسْلُهُمْ وَفي سُبْلَنَا فِي الضَّمِّ
    // الاِسْكَانُ حُصِّلَا» (616) (the user, 2026-11-29).
    if (poem == Poem.shatibiyya &&
        const {'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
        RegExp(r'^[وفبل]*(رسل(نا|كم|هم)|سبلنا)$').hasMatch(_letters(hafs))) {
      return {616};
    }
    // «وَجَٰعِلُ ٱلَّيۡلِ» (الأنعام ٩٦) (the user, 2026-11-29).
    if (poem == Poem.shatibiyya &&
        v.surah == 6 &&
        v.ayah == 96 &&
        (v.word == 2 || v.word == 3)) {
      return {655, 656};
    }
    if (poem == Poem.shatibiyya &&
        const {'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
        v.surah == 6 &&
        v.ayah == 98 &&
        v.word == 6 &&
        !v.isUsul) {
      return {656};
    }
    // Two ra's leaned (قَرَارٖ، ٱلۡأَبۡرَارِ) by Abu 'Amr and al-Kisa'i:
    // «وَإِضْجَاعُ ذِي رَاءَيْنِ حَجَّ رُوَاتُهُ» (326) (the user, 2026-12-16).
    if (poem == Poem.shatibiyya &&
        const {
          'duri_abuamr',
          'susi',
          'duri_kisai',
          'abul_harith',
        }.contains(v.riwayaId) &&
        v.isImala &&
        RegExp(r'رار$').hasMatch(_letters(hafs))) {
      return {326};
    }
    // Warsh's «رَءَا» and its sisters, the ra and the hamza lessened: «وَحَرْفَيْ
    // رَأَى كُلاًّ أَمِلْ ... وَعَنْ عُثْمَانَ في الْكُلِّ قَلِّلَا» (646-647); before
    // a sakin, on the stop alone, «وَقَبْلَ سُكُونٍ قِفْ بِمَا فِي أُصُولِهِمْ»
    // (335) with it (the user, 2026-12-16).
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'warsh' &&
        v.description.contains('تقليل')) {
      final letters = _letters(hafs);
      final stopOnly =
          v.description.contains('وقفًا') && !v.description.contains('ووصلًا');
      if (RegExp(r'^[وف]?(رءا|راي$)').hasMatch(letters)) {
        return stopOnly ? {335, 646, 647} : {646, 647};
      }
      // «تَرَٰٓءَا ٱلۡجَمۡعَانِ» (الشعراء ٦١): a ra's, before a sakin.
      if (letters == 'ترءا') return {314, 335};
      // Two ra's (قَرَارٖ، ٱلۡأَبۡرَارِ، ٱلۡأَشۡرَارِ): «وَإِضْجَاعُ ذِي رَاءَيْنِ ...
      // وَالتَّقْلِيلُ جادَلَ فَيْصَلَا» (326).
      if (RegExp(r'رار$').hasMatch(letters)) return {326};
      // The tanweened (قُرٗى، مُّفۡتَرٗى) on the stop: «وَقَدْ فَخَّمُوا التَّنْوِينَ
      // وَقْفاً وَرَقَّقُوا ... مُسَمَّى وَمَوْلًى» (337-338) beside 314.
      if (v.description == 'بالتقليل وقفًا' &&
          RegExp('[ًٗ]').hasMatch(hafs) &&
          RegExp(r'ر[اي]$').hasMatch(letters)) {
        return {314, 337, 338};
      }
      // «يَصۡلَىٰهَا» (الإسراء ١٨): its lam thickened with the fath, or thinned
      // with the taqlil: «وَغَلَّظَ وَرْشٌ فَتْحَ لاَمٍ لِصَادِهاَ ... وَحُكْمُ ذَوَاتِ
      // الْياَءِ مِنْهاَ كَهذِهِ» (359, 360, 362).
      if (v.description.startsWith('بخلفٍ: تغليظ اللام')) {
        return {359, 360, 362};
      }
    }
    // Warsh's ذوات الراء (أَرَىٰكُمۡ، أُخۡرَىٰكُمۡ): «وَذُو الرَّاءِ وَرْشٌ بَيْنَ بَيْنَ»
    // (314) (the user, 2026-12-02).
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'warsh' &&
        v.isImala &&
        v.description.contains('تقليل') &&
        RegExp('رَىٰ|رَى').hasMatch(hafs) &&
        // «ٱلتَّوۡرَىٰةَ» by its own bayt (546).
        !RegExp('تورىة|تورية').hasMatch(_letters(hafs))) {
      return {314};
    }
    // Warsh's ذوات الياء, by khulf, the taqlil preferred: «... وَذَوَاتِ الْيَا لَهُ
    // الْخُلْفُ جُمِّلَا» (314); at the head of an ayah with its ha, «غَيْرَ مَاهَا
    // فِيهِ» (315) beside it (the user, 2026-11-29).
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'warsh' &&
        v.isImala &&
        RegExp(r'التقليل( وقفًا)? بخلف$').hasMatch(v.description)) {
      return const {79, 91}.contains(v.surah) && v.text.contains('هَا')
          ? {314, 315}
          : {314};
    }
    // The ya of the speaker opened before a hamza with a fatha (إِنِّيَ أَعۡلَمُ)
    // by Nafi', Ibn Kathir and Abu 'Amr: «فَتِسْعُونَ مَعْ هَمْزٍ بِفَتْحٍ وَتِسْعُهَا
    // سَمَا فَتْحُهَا إِلَّا مَوَاضِعَ هُمَّلَا» (390) (the user, 2026-11-26).
    if (poem == Poem.shatibiyya &&
        v.rule == 'ya_idafa' &&
        v.description.contains('فتح') &&
        const {
          'qalun',
          'warsh',
          'bazzi',
          'qunbul',
          'duri_abuamr',
          'susi',
        }.contains(v.riwayaId) &&
        yaBeforeOpenHamza.contains('${v.surah}:${v.ayah}:${v.word}')) {
      // Opened by Nafi' and Ibn Kathir alone, Abu 'Amr quiet: «وَيَحْزُنُنِيْ
      // حِرْمِيُّهُمْ تَعِدَانِنِي حَشَرْتَنِيَ أَعْمى تَأْمُرُونِيَ وَصَّلاَ» (397)
      // beside it (the user, 2026-12-16).
      return const {
            '12:13:2',
            '20:125:3',
            '39:64:3',
            '46:17:5',
          }.contains('${v.surah}:${v.ayah}:${v.word}')
          ? {390, 397}
          : {390};
    }
    // Before a hamza with a kasra: «وَثِنْتَانِ مَعْ خَمْسِينَ مَعْ كَسْرِ هَمْزَةٍ
    // بِفتْحٍ أُولِي حُكْمٍ» (400); Nafi''s alone with «بَنَاتِيْ وَأَنْصَارِيْ
    // عِبَادِيْ وَلَعْنَتِيْ وَمَا بَعْدَهُ إِنْ شَاءَ» (401) (the user, 2026-12-02).
    if (poem == Poem.shatibiyya &&
        v.rule == 'ya_idafa' &&
        v.description.contains('فتح') &&
        const {'qalun', 'warsh', 'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
        yaBeforeBrokenHamza.contains('${v.surah}:${v.ayah}:${v.word}')) {
      return RegExp('بناتي|انصاري|عبادي|لعنتي|ستجدني').hasMatch(_letters(hafs))
          ? {400, 401}
          : {400};
    }
    // The ya of the speaker before the article, its fourteen (عَهۡدِيَ
    // ٱلظَّٰلِمِينَ، رَبِّيَ ٱلَّذِي): «وَفِي اللاَّمِ لِلتَّعْرِيفِ أَرْبَعُ عَشْرَةٍ
    // فَإِسْكَانُهَا فَاشٍ وَعَهْدِيَ فِي عُلَا» (407), for every reader of the
    // Shatibiyya (the user, 2026-11-26).
    if (poem == Poem.shatibiyya &&
        (v.rule == 'ya_idafa' || v.description.contains('ياء الإضافة')) &&
        yaBeforeArticle.contains('${v.surah}:${v.ayah}:${v.word}') &&
        // Those who open it, and «عَهۡدِي» of all; a quiet one with a bayt of
        // its own keeps it («لِعِبَادِيْ»، 408).
        (v.description.contains('فتح') || v.surah == 2 && v.ayah == 124)) {
      return {407};
    }
    // «قَدَرُهُۥ» (البقرة ٢٣٦، معًا), quiet or moved: «مَعًا قَدْرُ حَرِّكْ مِنْ
    // صَحَابٍ» (513), for every reader of the Shatibiyya (the user,
    // 2026-11-27).
    if (poem == Poem.shatibiyya &&
        v.surah == 2 &&
        v.ayah == 236 &&
        (v.word == 16 || v.word == 19)) {
      return {513};
    }
    // The repeated question of «أَءِذَا ... أَءِنَّا» (الصافات ٥٣), its first or
    // its second, every reader's: «وَمَا كُرِّرَ اسْتِفْهَامُهُ نَحْوُ آئِذَا» to
    // «وَهُمْ عَلَى / أُصُولِهِمْ وَامْدُدْ لِوَى حَافِظٍ بَلَا» (789-793, boxed
    // by [evidenceFor], 792 faint); the Durrah's «وَأَخْبِرْ فِي الاُوْلَى» and
    // «وَفِي الثَّانِ أَخْبِرْ حُطْ» (25، 26) (the user, 2026-12-07).
    // Al-Susi's «فَبَشِّرۡ عِبَادِ» (الزمر ١٧): «فَبَشِّرْ عِبَادِي افْتَحْ وَقِفْ
    // سَاكِناً يَدا» (439) (the user, 2026-12-07).
    if (_susiIbad(poem, v)) return {439};
    if (_repeatedQuestion(v)) {
      return poem == Poem.durrah ? {25, 26} : {789, 790, 791, 792, 793};
    }
    // Warsh's open hamza after a damma made a waw (يُؤَاخِذُكُمُ، مُّؤَجَّلٗا،
    // يُؤَيِّدُ، فَلۡيُؤَدِّ): 214 beside, 215 boxed, in every place; the silah of
    // the mim told in the same row (وَيُؤَخِّرَكُمۡ) with its own bayt first (the
    // user, 2026-12-07).
    if (poem == Poem.shatibiyya && _warshOpenWaw(poem, v, hafs)) {
      return {if (v.description.contains('ميم الجمع')) 112, 214, 215};
    }
    // Warsh's quiet hamza, the fa' of the word, made a madd letter
    // (يَأۡلُونَكُمۡ، يُؤۡمِنُونَ، مُؤۡمِنُونَ): «إِذَا سَكَنَتْ فَاءً مِنَ الْفِعْلِ
    // هَمْزَةٌ فَوَرْشٌ يُرِيهَا حَرْفَ مَدٍّ مُبَدِّلَا» (214); not «بِئۡسَ، بِئۡرٖ،
    // ٱلذِّئۡبُ», its ain made a ya, with bayts of their own (the user,
    // 2026-12-02).
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'warsh' &&
        v.rule == 'ibdal_single' &&
        !v.description.contains('ياء') &&
        RegExp('[ءأؤئٔ]ۡ').hasMatch(hafs)) {
      return {214};
    }
    // Its «بِئۡسَ، بِئۡرٖ، ٱلذِّئۡبُ»: «وَوَالاَهُ في بِئْرٍ وَفي بِئْسَ وَرْشُهُمْ وَفي
    // الذِّئْبِ وَرْشٌ وَالْكِسَائِي فَأَبْدَلَا» (222), not al-Susi's (the user,
    // 2026-12-02).
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'warsh' &&
        v.rule == 'ibdal_single' &&
        RegExp('بئس|بئر|ذئب').hasMatch(_letters(hafs))) {
      return {222};
    }
    // Al-Susi's quiet hamza made a madd letter (يُؤۡمِنُونَ، يَأۡكُلُونَ، بِئۡرٖ):
    // «وَيُبْدَلُ لِلسُّوسِيِّ كُلُّ مُسَكَّنٍ مِنَ الْهَمْزِ مَدًّا غَيْرَ مَجْزُومٍ
    // اْهْمِلَا» (216) (the user, 2026-11-26).
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'susi' &&
        v.rule == 'ibdal_single') {
      return {216};
    }
    // Hafs's sakt left in its four places, by every reader: both bayts (the
    // user, 2026-11-24).
    if (poem == Poem.shatibiyya && _hafsSaktLeft(v)) return {830, 831};
    // Hamza's «يَبۡشُرُهُمۡ» (التوبة ٢١)، «نَبۡشُرُكَ» (الحجر ٥٣، مريم ٧) and
    // «لِتَبۡشُرَ» (مريم ٩٧): «مَعَ الْكَهْفِ وَالإِسْرَاءِ يَبْشُرُ كَمْ سَمَا … /
    // … وَفي التَّوْبَةِ اعْكِسُوا لِحَمْزَةَ مَعْ كَافٍ مَعَ الْحِجْرِ أَوَّلَا»
    // (555، 556; the user, 2026-11-24).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        const {'khalaf_hamzah', 'khallad'}.contains(v.riwayaId) &&
        const {9, 15, 19}.contains(v.surah) &&
        _letters(v.text).contains('بشر')) {
      return {555, 556};
    }
    // Hamza's ha of «عَلَيۡهُمۡ، إِلَيۡهُمۡ، لَدَيۡهُمۡ»: «عَلَيْهِمْ إِلَيْهِمْ حَمْزَةٌ
    // وَلَدَيْهِموُ جَمِيعاً بِضَمِّ الْهاءِ وَقْفاً وَمَوْصِلاَ» (110), before
    // the mim joined to a sakin, «وَمِنْ دُونِ وَصْلٍ ضَمُّهَا قَبْلَ سَاكِنٍ» (113-115),
    // too (the user, 2026-11-24).
    if (poem == Poem.shatibiyya &&
        const {'khalaf_hamzah', 'khallad'}.contains(v.riwayaId) &&
        v.rule == 'ha_damir' &&
        RegExp(r'^[وف]?(عليهم|اليهم|إليهم|لديهم)$')
            .hasMatch(_letters(hafs.split(' ').first))) {
      return RegExp(r'هُمُ$').hasMatch(v.text) ? {110, 113, 114} : {110};
    }
    // «قُلۡ كَمۡ لَبِثۡتُمۡ، قُلۡ إِن لَّبِثۡتُمۡ» (المؤمنون ١١٢، ١١٤): «وَفي قَالَ كَمْ قُلْ
    // دُونَ شَكٍّ وَبَعْدَهُ شَفَا» (911), for every reader of «قُلۡ» (the
    // user, 2026-11-24).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        v.surah == 23 &&
        (v.ayah == 112 || v.ayah == 114) &&
        v.word == 0 &&
        _letters(v.text) == 'قل') {
      return {911};
    }
    // «كٓهيعٓصٓ ذِكۡرُ» merged: both bayts (the user, 2026-11-24).
    if (poem == Poem.shatibiyya && _kafHaSad(v)) return {281, 282};
    if (poem == Poem.shatibiyya && _nabadhtuha(v)) return {279};
    if (poem == Poem.shatibiyya && _fihiMuhana(v)) return {158, 159};
    if (poem == Poem.shatibiyya && _tasin(v).isNotEmpty) return _tasin(v);
    if (poem == Poem.shatibiyya && _tumid(v)) return {937, 421, 426};
    if (poem == Poem.shatibiyya && _aatika(v)) return {329, 330};
    if (poem == Poem.shatibiyya && _ayatAnkabut(v)) return {954};
    if (poem == Poem.shatibiyya && _ukhfi(v)) return {963};
    if (poem == Poem.durrah && _ukhfi(v)) return {181};
    if (poem == Poem.shatibiyya && _tanawush(v)) return {982};
    if (poem == Poem.shatibiyya && _luluFatir(v)) return {895};
    if (poem == Poem.shatibiyya && _waliNaja(v)) return {417};
    if (poem == Poem.shatibiyya && _amman(v)) return {1005};
    if (poem == Poem.shatibiyya && _hamzaKabir(v)) return {993, 994};
    if (poem == Poem.shatibiyya && _wasSaata(v)) return {1033};
    if (poem == Poem.shatibiyya && _munshaat(v)) return {1053, 1054};
    if (poem == Poem.shatibiyya && _yulhidun(v).isNotEmpty) {
      return _yulhidun(v);
    }
    // «تُشۡرِكُونَ» with the ta (يونس ١٨، النحل ١، ٣، الروم ٤٠): «وَخَاطَبَ عَمَّا
    // يُشْرِكُونَ هُنَا شَذاً وَفي الرُّومِ وَالْحَرْفَيْنِ في النَّحْلِ أَوَّلَا»
    // (745) alone (the user, 2026-11-24).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        const {
          '10:18',
          '16:1',
          '16:3',
          '30:40',
        }.contains('${v.surah}:${v.ayah}') &&
        _letters(v.text) == 'تشركون') {
      return {745};
    }
    // Hamza's taqlil of «ٱلۡبَوَارِ» and «ٱلۡقَهَّارِ»: «... وَمَعَهُ فِي الْـ / بَوَارِ
    // وَفِي الْقَهَّارِ حَمْزَةُ قَلَّلَا» (325), its word split between the two
    // halves (the user, 2026-11-24).
    if (poem == Poem.shatibiyya &&
        const {'khalaf_hamzah', 'khallad'}.contains(v.riwayaId) &&
        v.description.contains('تقليل') &&
        RegExp(r'^[وف]?(ال|لل)(بوار|قهار)$')
            .hasMatch(_letters(hafs).replaceAll('ٱ', 'ا'))) {
      return {325};
    }
    // And of the words with two ra's (قَرَارٍ، ٱلۡقَرَارِ، ٱلۡأَبۡرَارِ، ٱلۡأَشۡرَارِ):
    // «وَإِضْجَاعُ ذِي رَاءَيْنِ حَجَّ رُوَاتُهُ كَالأَبْرَارِ وَالتَّقْلِيلُ جَادَلَ
    // فَيْصَلَا» (326) (the user, 2026-11-24).
    if (poem == Poem.shatibiyya &&
        const {'khalaf_hamzah', 'khallad'}.contains(v.riwayaId) &&
        v.description.contains('تقليل') &&
        RegExp(r'رار$').hasMatch(_letters(hafs))) {
      return {326};
    }
    // The ba of the jussive into the fa (يَغۡلِبۡ فَسَوۡفَ، تَعۡجَبۡ فَعَجَبٞ، ٱذۡهَبۡ
    // فَمَن، فَٱذۡهَبۡ فَإِنَّ، يَتُبۡ فَأُوْلَٰٓئِكَ): «وَإِدْغَامُ بَاءِ الْجَزْمِ فِي
    // الْفَاءِ قَدْ رَسَا حَمِيداً وَخَيِّرْ فِي يَتُبْ قَاصِداً وَلَا» (277) (the user,
    // 2026-11-24).
    if (poem == Poem.shatibiyya &&
        v.rule == 'idgham_saghir' &&
        v.description.contains('الباء في الفاء')) {
      return {277};
    }
    // «مَجۡر۪ىٰهَا» (هود ٤١) leaned: «وَمَا بَعْدَ رَاءٍ شَاعَ حُكْمًا وَحَفْصُهُمْ
    // يُوَالِي بِمَجْرَاهَا وَفي هُودَ أُنْزِلَا» (311), Hamza, al-Kisa'i and Abu
    // 'Amr with Hafs (the user, 2026-11-23).
    if (poem == Poem.shatibiyya &&
        v.isUsul &&
        v.isImala &&
        v.surah == 11 &&
        v.ayah == 41 &&
        v.word == 5 &&
        v.riwayaId != 'warsh') {
      return {311};
    }
    // «وَرُؤيَاكَ مَعْ مَثْوَايَ عَنْهُ لِحَفْصِهِمْ وَمَحْيَايَ مِشْكَاةٍ هُدَايَ قَدِ
    // انجَلَا» (305), its words for all who lean them (the user, 2026-11-22).
    if (poem == Poem.shatibiyya &&
        v.isImala &&
        !v.description.contains('تقليل') &&
        RegExp(r'^[وفبلك]*(رءياك|رءيك|مثواي|محياي|مشكوة|مشكاة|هداي)$')
            .hasMatch(_letters(hafs))) {
      return {305};
    }
    // «خَطَٰيَٰكُمۡ» and its like: «... أَتَى وَخَطَايَا مِثْلُهُ مُتَقَبَّلَا» (299)
    // (the user, 2026-11-22).
    if (poem == Poem.shatibiyya &&
        v.isImala &&
        !v.description.contains('تقليل') &&
        RegExp(r'^[وفبل]*خطيا?(كم|هم|نا)?$').hasMatch(_letters(hafs))) {
      return {299};
    }
    // «وَمَحْيَاهُمُو أَيْضًا ...» (300).
    if (poem == Poem.shatibiyya &&
        v.isImala &&
        RegExp(r'^[وفبل]*محياهم$').hasMatch(_letters(hafs))) {
      return {300};
    }
    // «أَحۡيَا» and its forms (فَأَحۡيَٰكُمۡ، أَحۡيَاهَا): «وَلَكِنَّ أَحْيَا عَنْهُمَا
    // بَعْدَ وَاوِهِ وَفِيمَا سِوَاهُ لِلْكِسَائِيِّ مُيِّلَا» (298) alone (the user,
    // 2026-11-23).
    if (poem == Poem.shatibiyya &&
        const {
          'khalaf_hamzah',
          'khallad',
          'abul_harith',
          'duri_kisai',
        }.contains(v.riwayaId) &&
        v.isImala &&
        RegExp(r'^[وف]*احيا?(كم|ها|هم|ه|نا)?$').hasMatch(
          hafs
              .replaceAll(RegExp('[أإآٱ]'), 'ا')
              .replaceAll(RegExp('[^ء-ي]'), ''),
        )) {
      return {298};
    }
    // The ten verbs: «وَكَيْفَ الثُّلاَثِيْ غَيْرَ زَاغَتْ بِمَاضِيٍ أَمِلْ خَابَ خَافُوا
    // طَابَ ضَاقَتْ فَتُجْمِلَا / وَحَاقَ وَزَاغُوا جَاءَ شَاءَ وَزَادَ فُزْ ...»
    // (318-319) for Hamza (the user, 2026-11-23); Ibn Dhakwan's «جَاءَ، شَاءَ،
    // زَادَ» by 319-320 below.
    if (poem == Poem.shatibiyya &&
        const {'khalaf_hamzah', 'khallad'}.contains(v.riwayaId) &&
        v.isImala &&
        hafs
            .replaceAll(RegExp('[أإآٱ]'), 'ا')
            .replaceAll(RegExp('[^ء-ي ]'), '')
            .split(' ')
            .any(
              RegExp('^[وفل]*(خاب|خاف|طاب|ضاق|حاق|زاغ|جاء|شاء|زاد)').hasMatch,
            )) {
      return {318, 319};
    }
    if (poem == Poem.shatibiyya &&
        const {
          'khalaf_hamzah',
          'khallad',
          'abul_harith',
          'duri_kisai',
        }.contains(v.riwayaId) &&
        v.isImala &&
        v.description.startsWith('بإمالة الألف')) {
      final letters = hafs
          .replaceAll(RegExp('[أإآٱ]'), 'ا')
          .replaceAll(RegExp('[^ء-ي]'), '');
      // The alif after a ra (أُسَٰرَىٰ، بُشۡرَىٰ، ٱشۡتَرَىٰهُ، ٱلۡقُرَىٰ): «وَمَا بَعْدَ رَاءٍ
      // شَاعَ حُكْمًا ...» (311) (the user, 2026-11-23).
      if (RegExp(r'ر[ىا](ه|ها|هم|هما|كم|نا|ك)?$').hasMatch(letters)) {
        return {311};
      }
      // فَعۡلَى، فُعۡلَى، فِعۡلَى (ٱلدُّنۡيَا، ٱلۡحُسۡنَىٰ، ٱلۡقُرۡبَىٰ، ٱلۡمَوۡتَىٰ، إِحۡدَى):
      // «وَكَيْفَ جَرَتْ فَعْلَى فَفِيهَا وُجُودُهَا ...» (294) (the user,
      // 2026-11-23).
      // With a pronoun after it too (إِحۡدَىٰهُمَا، نَجۡوَىٰهُمۡ، تَقۡوَىٰهَا، أُولَىٰهُمۡ)
      // (the user, 2026-12-20).
      final m = RegExp(
        r'^(?:[وفبلك][َِ])?(?:ٱلۡ?|لِلۡ?)?([^ً-ٰ])([َُِ])([^ً-ٰ])ۡ?([^ً-ٰ])َ(?:ىٰ?|ا)'
        r'(هُمَا|هُمۡ|هُمُ|هَا|هُۥ|هُ|كُمۡ|كُمُ|كَ|نَا|هُنَ)?$',
      ).firstMatch(hafs.replaceAll(RegExp('[ّٓۖ-ۜ]'), ''));
      if (m != null) {
        final stem = '${m[1]}${m[3]}${m[4]}';
        // «ٱلرُّءۡيَا», by its own bayt: «وَرُءْيَايَ وَالرُّءْيَا ...» (299);
        // «رُءۡيَاكَ» by its own.
        if (stem == 'رءي') {
          if (m[5] == null) return {299};
        } else {
          final fala = m[2] == 'َ'
              ? const {
                  'موت',
                  'سلو',
                  'تقو',
                  'طغو',
                  'صرع',
                  'مرض',
                  'قتل',
                  'نجو',
                  'دعو',
                  // «يَحۡيَىٰ», as موسى and عيسى (the user, 2026-11-26).
                  'يحي',
                }.contains(stem)
              // Not a verb's passive (يُتۡلَىٰ، تُدۡعَىٰ، نُؤۡتَىٰ).
              : !(m[2] == 'ُ' && 'يتن'.contains(m[1]!)) &&
                    // «كِلۡتَا», told by its own bayt; «مُرۡسَىٰهَا» a mif'al.
                    stem != 'كلت' &&
                    stem != 'مرس';
          if (fala) return {294};
        }
      }
      final bare = hafs.replaceAll(RegExp('[ّٓۖ-ۜ]'), '');
      // «مُوسَىٰ، عِيسَىٰ، طُوبَىٰ، ضِيزَىٰ، ٱلۡأُولَىٰ» and their weight, the middle a
      // madd letter; not a verb's passive (يُوحَىٰ): the same bayt (294) (the
      // user, 2026-11-26).
      final madd = RegExp(
        r'^(?:يَٰ|[وفبلك][َِ])?(?:ٱلۡ?|لِلۡ?)?([^ً-ٰ])([ُِ])([وي])([^ً-ٰ])َىٰ?$',
      ).firstMatch(bare);
      if (madd != null && !(madd[2] == 'ُ' && 'يتن'.contains(madd[1]!))) {
        return {294};
      }
      // «سِيمَٰهُمۡ، بِسِيمَٰهُمۡ» on the weight of فِعۡلَى, its pronoun after it:
      // the same bayt as its sisters (294) (the user, 2026-12-17).
      if (RegExp(r'^[وفب]?سيمهم$').hasMatch(letters)) return {294};
      // فَعَالَى، فُعَالَى (يَتَٰمَىٰ، كُسَالَىٰ، فُرَٰدَىٰ، ٱلۡأَيَٰمَىٰ): «وَإِنْ ضُمَّ أَوْ
      // يُفْتَحْ فَعَالَى فَحَصِّلَا» (294); with the fatha only those nouns, not
      // a verb (تَعَٰلَىٰ، فَنَادَىٰ).
      final faala = RegExp(
        r'^(?:[وفبلك][َِ])?(?:ٱلۡ?|لِلۡ?)?([^ً-ٰ])([َُ])([^ً-ٰ])َ(?:ٰ|ا)([^ً-ٰ])َىٰ?$',
      ).firstMatch(bare);
      if (faala != null &&
          (faala[2] == 'ُ' ||
              const {
                'يتم',
                'أيم',
                'نصر',
                'سكر',
              }.contains('${faala[1]}${faala[3]}${faala[4]}'))) {
        return {294};
      }
    }
    if (_dhawatYa(poem, v, hafs)) return {291, 292, 293};
    // «كَٰفِرِينَ، ٱلۡكَٰفِرِينَ» with the ya: «وَمَعْ كَافِرِينَ الْكَافِرِينَ بِيَائِهِ
    // وَهَارٍ رَوَى مُرْوٍ بِخُلْفٍ صَدٍ حَلَا» (323), for Abu 'Amr, al-Duri 'an
    // al-Kisa'i and Ruways; Warsh's taqlil with «وَوَرْشٌ جَمِيعَ الْبَابِ» (324)
    // (the user, 2026-11-22).
    if (_kafirin(v, hafs)) {
      return v.riwayaId == 'warsh' ? {323, 324} : {323};
    }
    // The alif before a final ra with its kasra (أَبۡصَٰرِهِمۡ، ٱلنَّارِ، دِيَٰرِهِمۡ):
    // «وَفِي أَلِفَاتٍ قَبْلَ رَا طَرَفٍ أَتَتْ بِكَسْرٍ أَمِلْ تُدْعَى حَمِيداً وَتُقْبَلَا
    // / كَأَبْصَارِهِمْ ...» (321-322) for Abu 'Amr and al-Duri 'an al-Kisa'i;
    // Warsh's taqlil with «وَوَرْشٌ جَمِيعَ الْبَابِ كَانَ مُقَلِّلَا» (324) (the user,
    // 2026-11-22).
    if (poem == Poem.shatibiyya &&
        const {
          'duri_abuamr',
          'susi',
          'duri_kisai',
          'warsh',
        }.contains(v.riwayaId) &&
        v.isImala &&
        _finalKasraRa(hafs)) {
      return v.riwayaId == 'warsh' ? {321, 322, 323, 324} : {321, 322};
    }
    // al-Kisa'i's feminine ha at the stop, by the letter before it (the user,
    // 2026-12-15):
    // - «فَجِثْتَ زَيْنَبُ لِذَوْدِ شَمْسٍ»: «وَفِي هَاءِ تَأْنِيثِ الْوُقُوفِ ...» (339);
    // - «حَقٌّ ضِغَاطُ عَصٍ خَظَا»: 339-340;
    // - «أَكْهَرُ» after a kasra or a quiet ya, leaned: 339-342, «لَعِبْرَهْ مِائَهْ
    //   وِجْهَهْ وَلَيْكَهْ» its examples; after a fatha or damma: 339-341.
    if (poem == Poem.shatibiyya &&
        const {'duri_kisai', 'abul_harith'}.contains(v.riwayaId) &&
        v.rule == 'imala_ha') {
      // By khulf: «وَبَعْضُهُمْ سِوَى أَلِفٍ عِنْدَ الْكِسَائِيِّ مَيَّلَا» (342),
      // the second half alone (the user, 2026-12-16); with every khulf
      // (مَيۡسَرَةٖ، تِجَٰرَةً); a bayt of every feminine ha, beside each kind's
      // own (the user, 2026-12-20).
      return switch (_kisaiHaGroup(hafs)) {
        _KisaiHa.leaned => {339, 342},
        _KisaiHa.haqq => {339, 340, 342},
        _KisaiHa.akhar => {339, 340, 341, 342},
      };
    }
    // al-Kisa'i's «أَرَيۡتَ» of the question, before any other place's rule.
    if (poem == Poem.shatibiyya && _kisaiAraita(v)) return {638};
    // Hamza's ishmam of «صِرَٰط» and «وَإِنَّ» (الأنعام ١٥٣), their bayts alone,
    // not the book's quotations beside them (the user, 2026-11-19).
    if (poem == Poem.shatibiyya && _hamzaSirat(v, hafs).isNotEmpty) {
      return _hamzaSirat(v, hafs);
    }
    // «ٱلَّٰٓـِٔي» (الأحزاب ٤، المجادلة ٢، الطلاق ٤): «وَبِالْهَمْزِ كُلُّ اللاَّءِ
    // وَالْياَءِ بَعْدَهُ ذَكَا وَبِيَاءٍ سَاكِنٍ حَجَّ هُمَّلَا / وَكَالْيَاءِ مَكْسُوراً
    // لِوَرْشٍ وَعَنْهُمَا وَقِفْ مُسْكِناً وَالْهَمْزُ زَاكِيهِ بُجِّلَا»; Abu Ja'far's
    // and Ya'qub's, «وَسَهِّلَا / أَرَيْتَ وَإِسْرَائِيْلَ كَائِنْ وَمَدَّ أُدْ مَعَ
    // اللاَّءِ هَا أَنْتُمْ وَحَقِّقْهُمَا حَلَا».
    if (v.rule == 'hamza_mutatarrif') {
      return poem == Poem.durrah ? {33, 34} : {965, 966};
    }
    // «أُورِثۡتُمُوهَا» (الأعراف ٤٣، الزخرف ٧٢) merged, for every riwaya that
    // reads it so: «... وَأُورِثْتُمُوا حَـ / لَا لَهُ شَرْعُهُ ...» (the user,
    // 2026-11-20).
    if (poem == Poem.shatibiyya &&
        v.description.contains('إدغام') &&
        _letters(v.text.isNotEmpty ? v.text : hafs).contains('ورثتموها')) {
      return {279, 280};
    }
    // «التقاء الساكنين», all its places (فَمَنِ ٱضۡطُرَّ، قُلِ ٱدۡعُواْ،
    // مَحۡظُورًا ٱنظُرۡ), for every riwaya that reads it so: «وَضَمُّكَ أَولَى
    // السَّاكِنَيْنِ لِثَالِثٍ ...»; the Durrah's «... وَأَوَّلَ السَّاكِنَيْنِ اضْمُمْ فَتىً وَبِقُلْ حَلَا
    // / بِكَسْرٍ ...» (the user, 2026-11-14).
    // «هُزُوٗا» and «كُفُوًا» in all their places: «... وَهُزْؤاً وَكُفْؤاً في
    // السَّوَاكِنِ فُصِّلَا / وَضُمَّ لِبَاقِيهِمْ وَحَمْزَةُ وَقْفُهُ بِوَاوٍ وَحَفْصٌ وَاقِفاً
    // ثُمَّ مُوصِلَا» (the user, 2026-11-14).
    if (poem == Poem.shatibiyya &&
        RegExp(r'^[وفبل]?(هز|كف)[وؤء]ا?$')
        // Its own word, though drawn with the next (هُزۡؤٗا وَّغَرَّتۡكُمُ،
        // Khalaf's tanween merged, الجاثية ٣٥; the user, 2026-11-25).
        .hasMatch(hafs.split(' ').first.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), ''))) {
      return {460, 461};
    }
    // «ٱلتَّوۡرَىٰةَ» leaned or between, all its places: «وَإِضْجَاعُكَ التَّوْرَاةَ
    // مَا رُدَّ حُسْنُهُ / وَقُلِّلَ فِي جَوْدٍ وَبِالْخُلْفِ بَلَّلَا» (546); Khalaf
    // al-'Ashir's «تَوْرَاةَ فِدْ» (the Durrah's 44) (the user, 2026-11-25).
    if (v.isUsul &&
        RegExp('إمالة|تقليل').hasMatch(v.description) &&
        RegExp(
          'تورى?ة',
        ).hasMatch(hafs.split(' ').first.replaceAll(RegExp('[ً-ٰۖ-ۭ]'), ''))) {
      if (poem == Poem.shatibiyya) return {546};
      if (poem == Poem.durrah && v.description.contains('إمالة')) return {44};
    }
    // «وَهۡوَ، فَهۡيَ، لَهۡوَ» its ha quiet, all the mushaf: «وَهَا هُوَ بَعْدَ الْوَاوِ
    // وَالْفَا وَلاَمِهَا وَهَا هِيَ أَسْكِنْ رَاضِياً ...»; the Durrah's «... هُوْ وَهِيْ
    // يُمِلَّ هْوَ ثُمَّ هْوَ اسْكِنًا أُدْ وَحُمِّلَا / فَحَرِّكْ ...» (the user,
    // 2026-11-14).
    // Abu Ja'far's «يُكۡذِبُونَكَ» (الأنعام ٣٣), as his asl: «فَتَحْنَا وَتَحْتُ
    // اشْدُدْ أَلاَ طِبْ وَالانْبِيَا مَعَ اقْتَرَبَتْ حُزْ إِذْ وَيُكْذِبُ أُصِّلَا» (the user,
    // 2026-11-14).
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        '${v.surah}:${v.ayah}:${v.word}' == '6:33:8') {
      return {105};
    }
    // The ha of silence dropped in joining (the user, 2026-11-14): «وَصِلْ
    // يَتَسَنَّهْ دُونَ هَاءٍ» (522), «وَاقْتَدِهْ حَذْفُ هَائِهِ شِفَاءً» (652),
    // Hamza's «وَيَخْفَى شِفَاءً مَالِيَهْ مَاهِيَهْ فَصِلْ / وَسُلْطَانِيَهْ مِنْ دُونِ
    // هَاءٍ» (1079); the Durrah's «وَلِهَا احْذِفَنْ بِسُلْطَانِيَهْ مَالِي وَمَا هِيَ
    // مُوْصِلَا / حِمَاهُ وَأَثْبِتْ فُزْ كَذَا احْذِفْ كِتَابِيَهْ حِسَابِي تَسَنَّ اقْتَدْ
    // لَدَى الْوَصْلِ حُفِّلَا» (48، 49).
    // Ruways's light nun: «… خَفَّفُوا طُلَا / يَغُرَّنْكَ يَحْطِمْ نَذْهَبَ اوْ نُرِيَنْكَ
    // يَسْـتَخِفَّنْ» (92، 93; the user, 2026-12-06).
    if (poem == Poem.durrah &&
        v.riwayaId == 'ruways' &&
        const {
          '3:196:1',
          '27:18:13',
          '30:60:6',
          '43:41:1',
          '43:42:1',
        }.contains('${v.surah}:${v.ayah}:${v.word}')) {
      return {92, 93};
    }
    if (v.rule == 'ha_sakt' || v.rule == 'no_sakt') {
      final at = '${v.surah}:${v.ayah}:${v.word}';
      const three = {'69:28:3', '69:29:2', '101:10:3'};
      const others = {
        '2:259:41',
        '6:90:5',
        '69:19:8',
        '69:20:4',
        '69:25:9',
        '69:26:3',
      };
      // Ruways's ha at the stop on «ثَمَّ» and on the lament (يَٰوَيۡلَتَىٰٓهۡ،
      // يَٰٓأَسَفَىٰٓهۡ، يَٰحَسۡرَتَآهۡ): «وَذُوْ نُدْبَةٍ مَعْ ثَمَّ طِبْ» (48; the user,
      // 2026-12-06).
      const ruwaysHa = {
        '2:115:5',
        '26:64:1',
        '76:20:2',
        '81:21:1',
        '5:31:12',
        '11:72:1',
        '12:84:3',
        '25:28:0',
        '39:56:3',
      };
      if (poem == Poem.durrah &&
          v.riwayaId == 'ruways' &&
          v.rule == 'ha_sakt' &&
          ruwaysHa.contains(at)) {
        return {48};
      }
      // Ya'qub's ha at the stop on «لِمَ» and its four (عَمَّ، فِيمَ، بِمَ، مِمَّ),
      // and on «هُوَ» and «هِيَ»: «وَقِفْ يَا أَبَهْ بِالْهَا أَلَا حُمْ وَلِمْ حَلَا /
      // وَسَائِرُهَا كَالْبَزِّ مَعْ هُوْ وَهِيْ» (46، 47; the user, 2026-12-06).
      if (poem == Poem.durrah &&
          const {'ruways', 'rawh'}.contains(v.riwayaId) &&
          v.rule == 'ha_sakt' &&
          _yaqubHaWord(hafs)) {
        // «هُوَ» and «هِيَ» 47 alone, not «كَقَالُونَ رَاءَاتٍ» (46) (the user,
        // 2026-12-10).
        if (RegExp(r'^[وفل]?ه[وي]$').hasMatch(skeleton(hafs))) return {47};
        return {46, 47};
      }
      if (poem == Poem.durrah) {
        if (three.contains(at)) return {48, 49};
        if (others.contains(at)) return {49};
      } else if (three.contains(at)) {
        return {1079};
      } else if (at == '2:259:41') {
        return {522};
      } else if (at == '6:90:5') {
        return {652};
      }
    }
    // A quiescent sad before a dal its sound the zay's (يَصۡدِفُونَ، أَصۡدَقُ): «وَإِشْمَامُ
    // صَادٍ سَاكِنٍ قَبْلَ دَالِهِ كَأَصْدَقُ زَايًا شَاعَ ...» (603); the Durrah's «...
    // وَأَشْمِمْ بَابَ أَصْدَقُ طِبْ وَلَا» (95) (the user, 2026-11-14).
    if (v.rule == 'ishmam_sad' && hafs.contains('صۡد')) {
      return poem == Poem.durrah ? {95} : {603};
    }
    // «فَيَغۡفِرُ … وَيُعَذِّبُ» (البقرة ٢٨٤) for every reader of the farsh:
    // «وَيَغْفِرْ مَعْ يُعَذِّبْ سَمَا الْعُلَا / شَذَا الْجَزْمِ» (543، 544)، «يَغْفِرْ
    // يُعَذِّبْ حَمَى الْعُلَا / بِرَفْعٍ» (84، 85) (the user, 2026-12-17).
    // Their idgham in the usul band too (the user, 2026-12-17).
    if ({'2:284:17', '2:284:20'}.contains('${v.surah}:${v.ayah}:${v.word}') &&
        (!v.isUsul || v.description.contains('إدغام'))) {
      if (poem == Poem.durrah) return {84, 85};
      // «وَيُعَذِّبۡ مَّن» with its idgham: «وَفِي الْبَقَرَهْ فَقُلْ يُعَذِّبْ دَنَا
      // بِالْخُلْفِ جَوْداً وَمُوبِلَا» (285) besides (the user, 2026-12-17).
      if (v.word == 20 && v.description.contains('إدغام')) {
        return {285, 543, 544};
      }
      return {543, 544};
    }
    // «يُضَٰعِفُ لِمَن يَشَآءُ» (البقرة ٢٦١): the ayn doubled and the alif dropped,
    // «وَالْعَيْنُ فِي الْكُلِّ ثُقِّلَا / كَمَا دَارَ وَاقْصُرْ مَعْ مُضَعَّفَةٍ» (516، 517)
    // (the user, 2026-12-16).
    if (poem == Poem.shatibiyya &&
        '${v.surah}:${v.ayah}:${v.word}' == '2:261:18' &&
        !v.isUsul) {
      return {516, 517};
    }
    // «لَا تُفَتَّحُ» (الأعراف ٤٠): the ya, «... وَيُفْتَحُ شَمْلَلَا» (684), with
    // the lightening, «وَخَفِّفْ شَفَا حُكْماً» (685); Abu 'Amr's lightening alone
    // (the user, 2026-11-14).
    if (poem == Poem.shatibiyya &&
        '${v.surah}:${v.ayah}:${v.word}' == '7:40:7' &&
        !v.isUsul) {
      return v.description.contains('بالياء') ? {684, 685} : {685};
    }
    // «وَيَبۡصُطُ» (البقرة ٢٤٥) and «بَصۡطَةٗ» (الأعراف ٦٩): «... وَيَبْصُطُ عَنْهُمْ
    // غَيْرَ قُنْبُلِ اعْتَلَا / وَبِالسِّينِ بَاقِيِهِمْ وَفي الْخَلْقِ بَصْطَةً ...» (514،
    // 515); the Durrah's «... وَيَبْصُطْ بَصْطَةَ الْخَلْقِ يُعْتَلَا» (81) (the user,
    // 2026-11-14).
    if ({'2:245:13', '7:69:21'}.contains('${v.surah}:${v.ayah}:${v.word}') &&
        !v.isUsul) {
      return poem == Poem.durrah ? {81} : {514, 515};
    }
    // «نُنَجِّ ٱلۡمُؤۡمِنِينَ» (يونس ١٠٣): «... الْخِفُّ نُنْجِ رِضىً عَلَا» (753); the
    // Durrah's «... يُنْجِي فَثَقِّلَا / بِثَانٍ أَتَى وَالْخِفَّ فِي الْكُلِّ حُزْ» (106،
    // 107), Ya'qub's «نُنجِي رُسُلَنَا» by the second's (the user, 2026-11-14).
    final word = '${v.surah}:${v.ayah}:${v.word}';
    if (word == '10:103:8' && !v.isUsul) {
      if (poem == Poem.shatibiyya) return {753, 754};
      // Khalaf al-'Ashir's by the Durrah's two; Abu Ja'far's by Nafi''s.
      if (qiraaOf(v.riwayaId).id == 'khalaf') return {106, 107};
    }
    // Ya'qub's light «نُنجِي» (يونس ١٠٣) and «لَمُنجُوهُمۡ» (الحجر ٥٩), Khalaf's: the
    // two, 106-107 (the user, 2026-11-14); the Shatibiyya's «وَمُنْجُوهُمُ خِفٌّ
    // ... شَفَا» (806).
    if (poem == Poem.durrah &&
        (word == '10:103:1' || word == '15:59:4') &&
        !v.isUsul) {
      return {106, 107};
    }
    if (poem == Poem.shatibiyya && word == '15:59:4' && !v.isUsul) {
      return {806};
    }
    // «نُنجِي» (مريم ٧٢) light: the Durrah's 106 and 107 together, not 107
    // alone (the user, 2026-11-15).
    if (poem == Poem.durrah && word == '19:72:1' && !v.isUsul) {
      return {106, 107};
    }
    // «عِيُونٍ» wherever it comes: «وَضَمَّ الْغُيُوبِ يَكْسِرَانِ عُيُوناً الْـعُيُونِ
    // شُيُوخاً دَانَهُ صُحْبَهٌ مِلَا» (628); the Durrah's «... اضْمُمْ غُيُوبِ عُيُونِ
    // مَعْ جُيُوبِ شُيُوخًا فِدْ» (102) (the user, 2026-11-14).
    if (!v.isUsul &&
        RegExp(r'^و?عيون(ا)?$')
            .hasMatch(hafs.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), ''))) {
      return poem == Poem.durrah ? {102} : {628};
    }
    // «أُمَّهَٰتِكُمۡ» (النحل ٧٨، النور ٦١، الزمر ٦، النجم ٣٢): «وَفِي أُمًّ مَعْ فِي
    // أُمِّهَا فَلأُمِّهِ لَدَى الْوَصْلِ ضَمُّ الهَمْزِ بِالْكَسْرِ شَمْلَلَا / وَفي
    // أُمَّهَاتِ النَّحْلِ وَالنُّورِ وَالزُّمَرْ مَعَ النَّجْمِ شَافٍ وَاكْسِرِ الْمِيمَ
    // فَيْصَلَا» (590-591); the Durrah's «... أُمِّ كُلاًّ كَحَفْصِ فُقْ» (94) (the user,
    // 2026-11-15).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        hafs.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '').startsWith('أمهت')) {
      return {590, 591};
    }
    // «لِّعِبَادِي» (إبراهيم ٣١): «وَقُلْ لِعِبَادِيْ كَانَ شَرْعاً» (408)، the Durrah's
    // «... وَقُلْ لِعِبَادِي طِبْ فَشَا» (54); «تَحۡسِبَنَّ» (إبراهيم ٤٧): «وَيَحْسَبُ
    // كَسْرُ السِّينِ مُسْتَقبِلاً سَمَا / رِضَاهُ» (538)، the Durrah's «كَيَحْسَبُ أُدْ
    // وَاكْسِرْهُ فُقْ» (83); «رُبَّمَا» (الحجر ٢): «وَرُبَّ خَفِيفٌ إِذْ نَمَا» (802)
    // (the user, 2026-11-14).
    if (word == '14:31:1') return poem == Poem.durrah ? {54} : {408};
    // «وَلَنَجۡزِيَنَّ» (النحل ٩٦) with the ya: the Durrah's «... لِيَجْزِيَ نُونٌ
    // اِذْ» (143), Abu Ja'far's nun, Ya'qub and Khalaf as their asl (the user,
    // 2026-11-15).
    if (poem == Poem.durrah && word == '16:96:7' && !v.isUsul) return {143};
    // «رُعُبٗا» (الكهف ١٨) with the damma: «وَحُرِّكَ عَيْنُ الرُّعْبِ ضَمَّا كَمَا
    // رَسَا وَرُعْباً» (572); «مِاْئَةِ» (الكهف ٢٥) without the tanween:
    // «وَحَذْفُكَ لِلتَّنْوِينِ مِنْ مِائَةٍ شَفَا» (837) (the user, 2026-11-15).
    if (poem == Poem.shatibiyya && word == '18:18:21' && !v.isUsul) {
      return {572};
    }
    if (poem == Poem.shatibiyya && word == '18:25:4' && !v.isUsul) {
      return {837};
    }
    // «وَسَلُواْ، فَسَلُوٓاْ» with the naql, wherever they come: «... وَسَلْ / فَسَلْ
    // حَرَّكُوا بِالنَّقْلِ رَاشِدُهُ دَلَا» (598); the Durrah's «... وَسَلْ مَعْ فَسَلْ
    // فَشَا» (37) (the user, 2026-11-15).
    if (v.description.contains('نقل') &&
        RegExp(r'^[وف]سل').hasMatch(_letters(v.text))) {
      return poem == Poem.durrah ? {37} : {598};
    }
    // «يَرِثۡنِي وَيَرِثۡ» (مريم ٦) quiet: «وَحَرْفَا يَرِثْ بِالْجَزْمِ حُلْوُ رِضىً»
    // (860) (the user, 2026-11-15).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        (word == '19:6:0' || word == '19:6:1')) {
      return {860};
    }
    // «ٱلسُّدَّيۡنِ» and «سُدّٗا» (الكهف ٩٣-٩٤) of the Durrah's readers: «... ضَمُّ
    // سَدَّيْنِ حُوِّلَا / كَسَدًّا هُنَا» (151-152) (the user, 2026-11-15).
    if (poem == Poem.durrah &&
        !v.isUsul &&
        (word == '18:93:4' || word == '18:94:18')) {
      return {151, 152};
    }
    // «ثُمُرٞ» and «بِثُمُرِهِۦ» (الكهف ٣٤، ٤٢) with two dammas: «وَفِي ثُمُرٍ
    // ضَمَّيْهِ يَفْتَحُ عَاصِمٌ بِحَرْفَيْهِ وَاْلإِسْكَانُ فِي الْمِيمِ حُصِّلاِ» (838);
    // Ruways's, the Durrah's «... كَثُمْرِهِ بِضَمَّيْ طُوىً» (148) (the user,
    // 2026-11-15).
    if (!v.isUsul && (word == '18:34:2' || word == '18:42:1')) {
      if (poem == Poem.shatibiyya) return {838};
      if (v.riwayaId == 'ruways') return {148};
    }
    // «وَنَـَٔا» (الإسراء ٨٣، فصلت ٥١) leaned: «نَأَى شَرْعُ يُمْنٍ بِاخْتِلاَفٍ وَشُعْبَةٌ
    // في الاِسْرَا وَهُمْ وَالنُّونُ ضَوْءُ سَنًا تَلَا» (312) (the user, 2026-11-15).
    if (poem == Poem.shatibiyya &&
        v.isImala &&
        const {'17:83:5', '41:51:5'}.contains(word)) {
      return {312};
    }
    // «يُبَشِّرُ» light in Al 'Imran, al-Isra and al-Kahf: «... مَعَ الْكَهْفِ
    // وَالإِسْرَاءِ يَبْشُرُ كَمْ سَمَا نَعَمْ ...» (555) (the user, 2026-11-15).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        const {3, 17, 18}.contains(v.surah) &&
        RegExp(r'^[وفل]?[ينت]بشر')
            .hasMatch(hafs.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), ''))) {
      return {555};
    }
    if (word == '14:47:1' && !v.isUsul) {
      return poem == Poem.durrah ? {83} : {538};
    }
    // «تَحۡسَبَنَّ» (النور ٥٧), every reader of the Shatibiyya: «وَقُلْ فِي النُّورِ
    // فَاشِيهِ كَحَّلَا» (720) and the sin's «وَيَحْسَبُ كَسْرُ السِّينِ ...
    // مُؤَصَّلَا» (538) whole, as its sisters (the user, 2026-12-03).
    if (word == '24:57:1' && !v.isUsul && poem == Poem.shatibiyya) {
      return {538, 720};
    }
    // «يَحۡسِبُ» and its like, the future (أَيَحۡسِبُونَ المؤمنون ٥٥), its sin
    // broken, every reader: «وَيَحْسَبُ كَسْرُ السِّينِ مُسْتَقبِلاً سَمَا / رِضَاهُ»
    // (538); the Durrah's «... كَيَحْسَبُ أُدْ وَاكْسِرْهُ فُقْ» (83) (the user,
    // 2026-11-16).
    if (_yahsibu.contains(word) &&
        !v.isUsul &&
        v.description.contains('بكسر السين')) {
      return poem == Poem.durrah ? {83} : {538};
    }
    if (word == '15:2:0' && !v.isUsul && poem == Poem.shatibiyya) return {802};
    // «هَلۡ يَسۡتَوِي ٱلظُّلُمَٰتُ» (الرعد ١٦): «... هَلْ يَسْتَوِي صُحْبَةٌ تَلَا» (794);
    // «خَٰلِقُ ... وَٱلۡأَرۡضِ» (إبراهيم ١٩): «... خَا / لِقُ امْدُدْهُ وَاكْسِرْ وَارْفَعِ
    // الْقَافَ ... // ... وَالأرْضَ هَا / هُنَا ...» (797، 798) (the user, 2026-11-14).
    if (poem == Poem.shatibiyya && !v.isUsul) {
      if (word == '13:16:25') return {794};
      if (word == '14:19:4' || word == '14:19:6') return {797, 798};
    }
    // «يُغَشِّي ٱلَّيۡلَ» (الأعراف ٥٤، الرعد ٣): «وَيُغْشِي بِهاَ وَالرَّعْدِ ثَقَّلَ
    // صُحْبَةٌ» (687); the Durrah's «... حَلَا / يُغَشِّيْ لَهُ ...» (113، 114) (the
    // user, 2026-11-14).
    if ({'7:54:14', '13:3:15'}.contains(word) && !v.isUsul) {
      return poem == Poem.durrah ? {113, 114} : {687};
    }
    // «فَنُـۨجِي مَن نَّشَآءُ» (يوسف ١١٠): the Durrah's «... الْخِفُّ نُجِّيَ حَامِدٌ»
    // (137) (the user, 2026-11-14).
    if (poem == Poem.durrah && word == '12:110:10' && !v.isUsul) return {137};
    // «يَرۡجِعُ ٱلۡأَمۡرُ» (هود ١٢٣): the Durrah's «... وَيُرْجَعُ كَيْفَ جَا / إِذَا
    // كَانَ لِلأُخْرَى فَسَمِّ حُلًى حَلَا // وَالامْرُ اتْلُ ...» (63، 64) (the user,
    // 2026-11-14).
    if (poem == Poem.durrah && word == '11:123:5' && !v.isUsul) {
      return {63, 64};
    }
    // «لَا تُرۡجَعُونَ» (المؤمنون ١١٥) of the Durrah's readers: the same «وَيُرْجَعُ
    // كَيْفَ جَا / إِذَا كَانَ لِلأُخْرَى فَسَمِّ حُلًى حَلَا» (63، 64) (the user,
    // 2026-11-16).
    if (poem == Poem.durrah && word == '23:115:7' && !v.isUsul) {
      return {63, 64};
    }
    // «يُرۡجَعُونَ» (القصص ٣٩) with the ya opened: «نَمَا نَفَرٌ بِالضَّمِّ وَالْفَتْحِ
    // يَرْجِعُونَ» (949); the Durrah's «وَيُرْجَعُ كَيْفَ جَا / إِذَا كَانَ لِلأُخْرَى
    // فَسَمِّ حُلًى حَلَا» (63، 64) (the user, 2026-11-16).
    if (word == '28:39:11' && !v.isUsul) {
      return poem == Poem.durrah ? {63, 64} : {949};
    }
    // «ٱرۡكَب مَّعَنَا» (هود ٤٢): «وَفِي ارْكَبْ هُدَى بَرٍّ قَرِيبٍ بِخُلْفِهِمْ / كَمَا
    // ضاَعَ جاَ ...» (284); the Durrah's «... وَفِي ارْكَبْ فَشَا أَلَا» (41); «يَٰبُنَيِّ»
    // there, «... وَفَتْحُ يَا / بُنَيِّ هُنَا نَصٌّ ...» (757) (the user, 2026-11-14).
    if (word == '11:42:13') return poem == Poem.durrah ? {41} : {284};
    // «يَلۡهَثۚ ذَّٰلِكَ» (الأعراف ١٧٦) under the idgham: «يَلْهَثْ لَهُ دَارِ جُهَّلَا»
    // (284); the Durrah's «يَلْهَثَ اَظْهِرْ أُدْ» (41) (the user, 2026-12-09).
    if (word == '7:176:19') return poem == Poem.durrah ? {41} : {284};
    // Those reading as Hafs at «يَٰصَٰلِحُ ٱئۡتِنَا» and «يَقُولُ ٱئۡذَن»: all begin with
    // the hamza a ya, «وَإِبْدَالُ أُخْرَى الْهَمْزَتَيْنِ لِكُلِّهِمْ» (225), not
    // al-Susi's 216 (the user, 2026-12-09).
    if (poem == Poem.shatibiyya &&
        v.rule == 'comparison' &&
        (word == '7:77:7' || word == '9:49:2')) {
      return {225};
    }
    if (word == '11:42:12' && poem == Poem.shatibiyya) return {757};
    // «تَزِيغُ» (التوبة ١١٧): the Durrah's «... يَزِيـغُ أَنِّثْ فَشَا ...» (127)
    // (the user, 2026-11-14).
    if (poem == Poem.durrah &&
        '${v.surah}:${v.ayah}:${v.word}' == '9:117:16' &&
        !v.isUsul) {
      return {127};
    }
    // «حَـِۧيَ» (الأنفال ٤٢): the Durrah's «... حَيَّ أَظْهِرَنْ / فَتًى حُزْ ...» (119)
    // (the user, 2026-11-14).
    if (poem == Poem.durrah &&
        '${v.surah}:${v.ayah}:${v.word}' == '8:42:28' &&
        !v.isUsul) {
      return {119};
    }
    // «طَيۡفٞ» (الأعراف ٢٠١): «وَقُلْ طَائِفٌ طَيْفٌ رِضىً حَقُّهُ» (712) (the
    // user, 2026-11-14).
    if (poem == Poem.shatibiyya &&
        '${v.surah}:${v.ayah}:${v.word}' == '7:201:5' &&
        !v.isUsul) {
      return {712};
    }
    // «ٱبۡنَ أُمِّ» (الأعراف ١٥٠) and «يَبۡنَؤُمِّ» (طه ٩٤): «وَمِيمَ ابْنَ أُمَّ اكْسِرْ
    // مَعًا كُفْؤَ صُحْبَةٍ» (701) (the user, 2026-11-14).
    if (poem == Poem.shatibiyya &&
        {'7:150:24', '20:94:1'}.contains('${v.surah}:${v.ayah}:${v.word}') &&
        !v.isUsul) {
      return {701};
    }
    // «إِنَّكُمۡ لَتَأۡتُونَ» (الأعراف ٨١): «... وَبِالإِخْبَارِ إِنَّكُمُو عَلَا» (691)
    // (the user, 2026-11-14).
    if (poem == Poem.shatibiyya &&
        '${v.surah}:${v.ayah}:${v.word}' == '7:81:0' &&
        !v.isUsul) {
      return {691};
    }
    // «وَمِنۡهَا تُخۡرَجُونَ» (الأعراف ٢٥): «هُنَا تُخْرَجُوا سَمَّى حِمًى ...» (113)
    // (the user, 2026-11-14).
    if (poem == Poem.durrah &&
        '${v.surah}:${v.ayah}:${v.word}' == '7:25:6' &&
        !v.isUsul) {
      return {113};
    }
    // «وَأَنَّ هَٰذَا صِرَٰطِي» (الأنعام ١٥٣): Ya'qub's «وَأَنْ», «... وَخِفُّ وَأَنْ
    // حِفْظٌ», Khalaf's «وَإِنَّ» as his asl beside it (the user, 2026-11-14).
    if (poem == Poem.durrah &&
        '${v.surah}:${v.ayah}:${v.word}' == '6:153:0' &&
        !v.isUsul) {
      return {111};
    }
    // «يَقۡضِ» (الأنعام ٥٧): «... وَيَقْضِ بِضَمِّ سَاكِنٍ مَعَ ضَمِّ الْكَسْرِ شَدِّدْ
    // وَأَهْمِلَا / نَعَمْ دُونَ إِلْبَاسٍ ...», not the zawaid's 421 that the book
    // quotes (the user, 2026-11-14).
    if (poem == Poem.shatibiyya &&
        '${v.surah}:${v.ayah}:${v.word}' == '6:57:17' &&
        !v.isUsul) {
      return {642, 643};
    }
    // «إِنَّهُۥ ... فَإِنَّهُۥ» (الأنعام ٥٤), Abu Ja'far's and Khalaf's their
    // hamza broken: «وَحُزْ فَتْحَ إِنَّهْ مَعْ فَإِنَّهْ ...», Ya'qub's alone named
    // (the user, 2026-11-14).
    if (poem == Poem.durrah &&
        {'6:54:13', '6:54:24'}.contains('${v.surah}:${v.ayah}:${v.word}')) {
      return {106};
    }
    final huwa = hafs.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '');
    if (v.description.contains('إسكان الهاء') &&
        RegExp(r'^[وفل]?ه[وي]$').hasMatch(huwa)) {
      // «ثُمَّ هۡوَ», alone: «وَثُمَّ هْوَ رِفْقًا بَانَ».
      // «أَن يُمِلَّ هۡوَ» (البقرة ٢٨٢): 64 alone, «فَحَرِّكْ» (65) of no use there
      // (the user, 2026-12-16).
      if (poem == Poem.durrah && v.surah == 2 && v.ayah == 282) return {64};
      return poem == Poem.durrah
          ? {64, 65}
          : huwa.length == 2
          ? {450}
          : {449};
    }
    // The Durrah's «وَأَوْ / وَلَ السَّاكِنَيْنِ اضْمُمْ فَتىً» alone; the
    // Shatibiyya's 495-497 whole, its examples «قُلِ ادْعُوا أَوِ انْقُصْ ...» and
    // Ibn Dhakwan's kasr «وَبِكَسْرِهِ / لِتَنْوِيِنهِ قالَ ابْنُ ذَكْوَانَ مُقْوِلَا»
    // with them (the user, 2026-12-30).
    if (v.rule == 'first_sakin') {
      return poem == Poem.durrah ? {72} : {495, 496, 497};
    }
    // Khalaf al-'Ashir's, the Durrah's bayt of the word (the user,
    // 2026-11-14): «يُظۡلَمُونَ» (النساء ٧٧) «وَلاَ يُظْلَمُوا أُدْ يَا»; «نِعِمَّا»
    // (البقرة ٢٧١، النساء ٥٨) «وَاكْسِرْ فَصُرْهُنَّ طِبْ أَلَا / نِعِمَّا حُزَ اسْكِنْ أُدْ».
    // Hamza's and al-Kisa'i's «فَتَثَبَّتُواْ» (النساء ٩٤ مرتين، الحجرات ٦):
    // «... شَاعَ وَارْتَاحَ أَشْمُلَا / وَفِيهَا وَتَحْتَ الْفَتْحِ قُلْ فَتَثَبَّتُوا
    // مِنَ الثَّبْتِ وَالْغَيْرُ الْبَيَانَ تَبَدَّلَا» (the user, 2026-11-14).
    if (poem == Poem.shatibiyya &&
        const {
          'khalaf_hamzah',
          'khallad',
          'abul_harith',
          'duri_kisai',
          'ishaq',
          'idris',
        }.contains(v.riwayaId) &&
        const {
          '4:94:8',
          '4:94:32',
          '49:6:7',
        }.contains('${v.surah}:${v.ayah}:${v.word}')) {
      return {603, 604};
    }
    // The user's bayts (2026-11-14), al-Ashab's: the ha and mim of the plural
    // before a quiescent, damma or kasra (وَقَتۡلِهُمُ ٱلۡأَنۢبِيَآءَ، وَأَخۡذِهُمُ
    // ٱلرِّبَوٰاْ): «وَمِنْ دُونِ وَصْلٍ ضَمُّهَا قَبْلَ سَاكِنٍ ... / مَعَ الْكَسْرِ
    // قَبْلَ الْهَا أَوِ الْيَاءِ سَاكِنًا ...»; «ٱلنَّبِيّ» and its bab, «وَجَمْعًا
    // وَفَرْدًا فِي النَّبِيءِ ...», the Durrah's «... أَجِدْ بَابَ النُّبُوَّةِ
    // وَالنَّبِيْ يِّ أَبْدِلْ لَهُ»; Hamza's «سَيُؤۡتِيهِمۡ» (النساء ١٦٢), «وَحَمْزَةٌ
    // سَيُؤتِيهِمُ», the Durrah's «... عَنِ الْيَاءِ إِنْ تَسْكُنْ سِوَى الْفَرْدِ».
    const shatibiyyaAshab = {
      'khalaf_hamzah',
      'khallad',
      'abul_harith',
      'duri_kisai',
    };
    final place = '${v.surah}:${v.ayah}:${v.word}';
    final nabi = RegExp('نبي|نبو')
        .hasMatch(v.text.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), ''));
    if (poem == Poem.shatibiyya && shatibiyyaAshab.contains(v.riwayaId)) {
      if (v.rule == 'ha_damir' && RegExp(r'هُمُ$').hasMatch(v.text)) {
        return {113, 114};
      }
      if (!v.isUsul && nabi) return {458};
      if (place == '4:162:23') return {611};
    }
    if (poem == Poem.durrah && const {'ishaq', 'idris'}.contains(v.riwayaId)) {
      if (!v.isUsul && nabi) return {35};
      if (place == '4:162:23') return {11, 12};
    }
    // Their «نُؤۡتِيهِمۡ» (النساء ١٥٢): «وَيَا سَوْفَ نُؤْتِيهِمْ عَزِيزٌ» (the user,
    // 2026-11-14).
    if (poem == Poem.shatibiyya &&
        const {
          'khalaf_hamzah',
          'khallad',
          'abul_harith',
          'duri_kisai',
        }.contains(v.riwayaId) &&
        '${v.surah}:${v.ayah}:${v.word}' == '4:152:11') {
      return {611};
    }
    // «حَسَنَةٞ» (النساء ٤٠) raised by Nafi' and Ibn Kathir: «وَفي حَسَنَهْ حِرْمِيُّ
    // رَفْعٍ» (600) alone, not the bayts of «يُضَٰعِفۡهَا» (the user, 2026-12-06).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        '${v.surah}:${v.ayah}:${v.word}' == '4:40:8') {
      return {600};
    }
    // «أُذۡن» with its dhal quiet, every place (وَٱلۡأُذۡنَ بِٱلۡأُذۡنِ، أُذۡنٞ،
    // أُذۡنَيۡهِ): «وَكَيْفَ أَتى أُذْنٌ بِهِ نَافِعٌ تَلَا» (617) (the user,
    // 2026-12-06).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        RegExp(r'^(وَ?ٱلۡ|بِٱلۡ)?أُذُن').hasMatch(hafs)) {
      return {617};
    }
    if (poem == Poem.durrah && const {'ishaq', 'idris'}.contains(v.riwayaId)) {
      final at = '${v.surah}:${v.ayah}:${v.word}';
      if (at == '4:77:46') return {96};
      // «وَاكْسِرْ فَصُرْهُنَّ طِبْ أَلَا / نِعِمَّا حُزَ اسْكِنْ أُدْ» (82-83) (the user,
      // 2026-12-30).
      if (at == '2:271:3' || at == '4:58:17') return {82, 83};
    }
    // «تَحۡسَبَنَّ، يَحۡسَبَنَّ» told by a bayt of their own (the ya or the ta):
    // the bayt of the sin with it, Qalun and Ibn Kathir's kasra «وَيَحْسَبُ
    // كَسْرُ السِّينِ مُسْتَقبِلاً سَمَا», Abu Ja'far's fatha «كَيَحْسَبُ أُدْ».
    final yahsibanna = '${v.surah}:${v.ayah}:${v.word}';
    if (!v.isUsul &&
        poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId)) {
      final own = _yahsibannaShatibiyya[yahsibanna];
      if (own != null) return {538, ...own};
    }
    if (!v.isUsul &&
        poem == Poem.durrah &&
        const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId)) {
      final own = _yahsibannaDurrah[yahsibanna];
      if (own != null) return {83, ...own};
    }
    if (poem == Poem.shatibiyya && _istuhiqqa(v)) return {627};
    if (poem == Poem.shatibiyya && _kharraqu(v)) return {656};
    if (poem == Poem.shatibiyya && _sihr(v)) return {742};
    if (poem == Poem.shatibiyya && _diya(v)) return {742};
    if (poem == Poem.shatibiyya && _nunajji(v)) return {753, 754};
    if (poem == Poem.shatibiyya && _tadhakkarun(v)) return {677};
    if (poem == Poem.shatibiyya && _aamantum(v)) return {189, 190, 191};
    if (poem == Poem.shatibiyya && _abuJafarBiis(v)) return {704};
    // «طَٰٓئِفٞ» (الأعراف ٢٠١): Ibn Kathir's «طَيۡفٞ», Qalun's as Hafs's:
    // «وَقُلْ طَائِفٌ طَيْفٌ رِضًى حَقُّهُ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        v.surah == 7 &&
        v.ayah == 201 &&
        v.word == 5) {
      return {712};
    }
    // Ibn Kathir's «ٱلرِّيحَ» (الأعراف ٥٧، النمل ٦٣، فاطر ٩): the verse that
    // starts the word, «وَفِي الرِّيحِ تَوْحِيدٌ», with the one naming them,
    // as in الروم.
    // Hamza's, al-Kisa'i's and Khalaf al-'Ashir's there too, not «وَفي النَّمْلِ
    // وَاْلأَعْرَافِ» (491) alone (the user, 2026-11-16).
    if (poem == Poem.shatibiyya &&
        (const {'bazzi', 'qunbul'}.contains(v.riwayaId) ||
            !v.isUsul && v.description == 'بإسكان الياء وحذف الألف') &&
        const {
          '7:57:3',
          '27:63:8',
          '35:9:3',
        }.contains('${v.surah}:${v.ayah}:${v.word}')) {
      return {490, 491};
    }
    // «إِنَّ ٱللَّهَ يُبَشِّرُكَ» (آل عمران ٣٩) of Ibn 'Amir and Hamza: «وَمِنْ
    // بَعْدُ أَنَّ اللهَ يُكْسَرُ فِي كِلَا» (the user, 2026-11-18).
    if (poem == Poem.shatibiyya &&
        const {'ibn_amir', 'hamzah'}.contains(qiraaOf(v.riwayaId).id) &&
        !v.isUsul &&
        '${v.surah}:${v.ayah}:${v.word}' == '3:39:7') {
      return {554};
    }
    // «يَطَّوَّعۡ» (البقرة ١٥٨، ١٨٤) of Hamza and al-Kisa'i: from «وَسَاكِنٌ
    // بِحَرْفَيْهِ يَطَّوَّعْ» to the one naming them, «وَفي التَّاءِ يَاءٌ شَاعَ»
    // (the user, 2026-11-18, 2026-12-04).
    if (poem == Poem.shatibiyya &&
        const {
          'khalaf_hamzah',
          'khallad',
          'abul_harith',
          'duri_kisai',
        }.contains(v.riwayaId) &&
        !v.isUsul &&
        const {
          '2:158:18',
          '2:184:20',
        }.contains('${v.surah}:${v.ayah}:${v.word}')) {
      return {489, 490};
    }
    // «أَرۡجِهۡ» (الأعراف ١١١، الشعراء ٣٦): Ibn Kathir's hamza, his damma and
    // its silah, Qalun's kasra without it: «وَعى نَفَرٌ أَرْجِئْهُ بِالْهَمْزِ
    // سَاكِنا / وَفي الْهَاءِ ضَمٌّ لَفَّ دَعْوَاهُ حَرْمَلَا / وَأَسْكِنْ نَصِيراً
    // فَازَ وَاكْسِرْ لِغَيْرِهِمْ / وَصِلْهَا جوَاداً دُونَ رَيْبٍ لِتُوصَلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        const {
          '7:111:1',
          '26:36:1',
        }.contains('${v.surah}:${v.ayah}:${v.word}')) {
      return {166, 167};
    }
    // «ٱلرِّيَٰحَ» (الفرقان ٤٨), Ibn Kathir's one, Qalun's many as Hafs: from the
    // bayt that starts the word to the one naming it, «وَفي الْفُرْقَانِ زَاكِيهِ
    // هَلَّلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        const {
          '25:48:3',
          // «ٱلرِّيَٰحَ» (الشورى ٣٣): «وَفي سُورَةِ الشُّورَى».
          '42:33:3',
        }.contains('${v.surah}:${v.ayah}:${v.word}')) {
      return {490, 491, 492};
    }
    // Qalun's «وَمَحْيَآيْ» (الأنعام ١٦٢): «وَمَحْيَايَ وَالإِسْكَانُ صَحَّ تَحَمُّلَا».
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'qalun' &&
        v.surah == 6 &&
        v.ayah == 162 &&
        v.word == 4) {
      return {680};
    }
    // Abu Ja'far's «حَقِيقٌ عَلَىٰٓ» (الأعراف ١٠٥) as Hafs, not as Nafi':
    // «أَلَا ... وَقُلْ عَلَى لَهُ».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        v.surah == 7 &&
        v.ayah == 105 &&
        v.word == 1) {
      return {115, 116};
    }
    final at = '${v.surah}:${v.ayah}:${v.word}';
    // Ibn Kathir's «وَلَا۟ أَدۡرَىٰكُم» (يونس ١٦), al-Bazzi's by khulf: «وَقَصْرُ
    // وَلاَ هَادٍ بِخُلْفٍ زَكَا».
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '10:16:7') {
      return {744};
    }
    // Abu Ja'far's «يَنشُرُكُمُۥ» (يونس ٢٢): «وَيَنْشُرُكُمْ أُدْ»; the others of
    // Ashab al-Silah's «يُسَيِّرُكُمْ» in the Shatibiyya's «يُسَيِّرُكُمْ قُلْ فِيهِ
    // يَنْشُرُكُمْ كَفَى».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        at == '10:22:2') {
      return {128};
    }
    // Abu Ja'far's «تَجۡمَعُونَ» (يونس ٥٨): «يَجْمَعُوا طَلَى» at the end of the
    // one, «إِذًا» at the start of the next.
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        at == '10:58:9') {
      return {129, 130};
    }
    // Abu Ja'far's «ءَآلسِّحۡرُ» (يونس ٨١): «اسْئَلَا» at the end of the one,
    // «ءَأَلسِّحْرُ أَمْ أَخْبِرْ حُلىً» at the start of the next.
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        at == '10:81:7') {
      return {130, 131};
    }
    // Abu Ja'far's «يُضَعَّفُ» and its like, every place: «يُضَاعِفُهُ انْصِبْ حُزْ
    // وَشَدِّدْهُ كَيْفَ جَا».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        const {
          '2:245:7',
          '2:261:18',
          '4:40:8',
          '4:40:9',
          '11:20:14',
          '25:69:0',
          '33:30:7',
          '57:11:7',
          '57:18:7',
          '64:17:5',
        }.contains(at)) {
      return {81};
    }
    // Abu Ja'far's «أَنِّي لَكُمۡ» (هود ٢٥): «وَافْتِحِ اتْلُ فَا / قَ إِنِّي لَكُمْ».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        at == '11:25:5') {
      return {131};
    }
    // «مُجۡرَىٰهَا» and «يَٰبُنَيِّ» (هود ٤١، ٤٢) of Qalun and Ibn Kathir: «وَفِي
    // ضَمِّ مَجْرَاهَا سِوَاهُمْ وَفَتْحُ يَا / بُنَيِّ هُنَا نَصٌّ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        const {'11:41:5', '11:42:12'}.contains(at)) {
      return {757};
    }
    // «أَصَلَوَٰتُكَ» (هود ٨٧) of all who read the plural: «صَلاَتَكَ
    // وَحِّدْ ... شَذًّا عَلَا» and «وَوَحِّدْ لَهُمْ في هُودَ» (Abu 'Amr, Warsh
    // and Ibn 'Amir too; the user, 2026-12-29).
    if (poem == Poem.shatibiyya &&
        const {
          'qalun',
          'warsh',
          'bazzi',
          'qunbul',
          'duri_abuamr',
          'susi',
          'hisham',
          'ibn_dhakwan',
        }.contains(v.riwayaId) &&
        at == '11:87:2') {
      return {733, 734};
    }
    // Ibn Kathir's «حَيۡثُ نَشَآءُ» (يوسف ٥٦): «وَحَيْثُ يَشَاءُ نُو / نُ دَارٍ».
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '12:56:8') {
      return {780};
    }
    // Ibn Kathir's «وَسَلۡ، فَسَلِ، فَسَلۡهُۥ، وَسَلُواْ» wherever they come: «وَسَلْ /
    // فَسَلْ حَرَّكُوا بِالنَّقْلِ رَاشِدُهُ دَلَا».
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        RegExp('^ب(نقل حركة الهمزة إلى|فتح) السين').hasMatch(v.description) &&
        // Its «وَسَلْ، فَسَلْ» alone, not «ٱلسِّلۡمِ» (البقرة ٢٠٨; the user,
        // 2026-12-16).
        RegExp('^[وف]سل').hasMatch(_letters(v.text))) {
      return {598};
    }
    // Al-Bazzi's «ٱسۡتَٰيَسُواْ» and its kin by khulf (يوسف ٨٠، ٨٧، ١١٠، الرعد
    // ٣١): «وَيَيْأَسْ مَعًا وَاسْتَيْأَسَ اسْتَيْأَسُوا وَتَيْـ / ـأَسُوا اقْلِبْ عَنِ
    // الْبَزِّيْ بِخُلْفٍ وَأَبْدِلَا».
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'bazzi' &&
        const {
          '12:80:1',
          '12:87:7',
          '12:87:13',
          '12:110:2',
          '13:31:19',
        }.contains(at)) {
      return {782};
    }
    // Ibn Kathir's «وَكَآئِن» wherever it comes: «وَمَعْ مَدِّ كَائِنْ كَسْرُ هَمْزَتِهِ
    // دَلَا».
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        // Its madd written either way: آ, or the alif and its sign.
        RegExp('كَ(آ|آ)ئ').hasMatch(v.text)) {
      return {570};
    }
    // Qalun's «ٱللَّهُ ٱلَّذِي» (إبراهيم ٢): «وَفِي الْخَفْضِ فِي اللهِ الَّذِي الرَّفْعُ
    // عَمَّ».
    if (poem == Poem.shatibiyya && v.riwayaId == 'qalun' && at == '14:2:0') {
      return {797};
    }
    // Ibn Kathir's «رُّبَّمَا» (الحجر ٢) doubled, not named with those who
    // lighten it: «وَرُبَّ خَفِيفٌ إِذْ نَمَا».
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '15:2:0') {
      return {802};
    }
    // «وَنَـَٔا» (الإسراء ٨٣، فصلت ٥١), of every reader, its hamza after the
    // alif or before it: «نَآى أَخِّرْ مَعاً هَمْزَهُ مَلَا».
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        const {'17:83:5', '41:51:5'}.contains(at)) {
      return {826};
    }
    // «أَنسَىٰنِيهِ» (الكهف ٦٣) of Qalun and Ibn Kathir, the ha broken: «وَهَا
    // كَسْرِ أَنْسَانِيهِ ضُمَّ لِحَفْصِهِمْ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        at == '18:63:10') {
      return {844};
    }
    // Ibn Kathir's «تَسۡـَٔلۡنِي» (الكهف ٧٠) light, as Hafs: «وَتَسْئَلْنِ خِفُّ الْكَهْفِ
    // ظِلٌّ»; his «نُّكۡرٗا» (الكهف ٧٤): «وَنُكْرًا شَرْعُ حَقٍ لَهُ عُلَا».
    // «وَوَٰعَدۡنَٰكُمۡ»، «أَنجَيۡنَٰكُم»، «رَزَقۡنَٰكُمۡ» (طه ٨٠، ٨١) of Qalun and
    // Ibn Kathir, as Hafs: «وَأَنْجَيْتُكُمْ وَاعَدْتُكُمْ مَا رَزَقْتُكُمْ / شَفَا»,
    // and the alif of «وَاعَدْنَا»: «وَعَدْنَا جَمِيعاً دُونَ مَا أَلِفَ حَلَا».
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId)) {
      if (at == '20:80:6') return {453, 879};
      if (at == '20:80:3' || at == '20:81:4') return {879};
    }
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId)) {
      if (at == '18:70:4') return {760};
      if (at == '18:74:15' || at == '18:87:12') return {618};
    }
    // «ٱلسَّدَّيۡنِ» and «سَدّٗا» (الكهف ٩٣، ٩٤): Qalun's damma, Ibn Kathir's
    // fatha as Hafs's: «السُّدَّيْنِ سُدًّا صِحَابُ حَقْ / قٍ الضَّمُّ مَفْتُوحٌ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        const {'18:93:4', '18:94:18'}.contains(at)) {
      return {851};
    }
    // «دَكًّا» (الكهف ٩٨) of Qalun and Ibn Kathir: «وَدَكَّاءَ لاَ تَنْوِينَ
    // وَامْدُدْهُ هَامِزاً شَفَا وَعَنِ الْكُوفِيِّ فِي الْكَهْفِ وُصِّلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '18:98:10') {
      return {697};
    }
    // «زَكَرِيَّآءَ» with its hamza, wherever it comes, for Qalun and Ibn Kathir
    // (and Abu Ja'far as Nafi'): «وَقُلْ زَكَرِيَّا دُونَ هَمْزِ جَمِيعِهِ صِحَابٌ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        _letters(v.text).contains('زكرياء')) {
      return {553};
    }
    // Qalun's «لِأَهَبَ» (مريم ١٩) by khulf: «وَهَمْزُ أَهَبْ بِالْيَا جَرَى حُلْوُ
    // بَحْرِهِ بِخُلْفٍ».
    if (poem == Poem.shatibiyya && v.riwayaId == 'qalun' && at == '19:19:5') {
      return {862};
    }
    // Ibn Kathir's «يُدۡخَلُونَ» (النساء ١٢٤، مريم ٦٠، غافر ٤٠) and
    // «سَيُدۡخَلُونَ» (غافر ٦٠): the bayt of its ruling, «وَضَمُّ يَدْ / خُلُونَ
    // وَفَتحُ الضَّمِّ حَقٌّ».
    // In مريم ٦٠ for all its readers, on to «وَفي مَرْيَمٍ» of the next
    // (the user, 2026-12-03).
    // And غافر ٤٠ alike, on to «وَالطَّوْلِ الاَوَّلِ عَنْهُمُ» (the user,
    // 2026-12-07).
    if (poem == Poem.shatibiyya &&
        (at == '19:60:7' || at == '40:40:17') &&
        const {
          'bazzi',
          'qunbul',
          'duri_abuamr',
          'susi',
          'shubah',
        }.contains(v.riwayaId)) {
      return {606, 607};
    }
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        const {'4:124:11', '19:60:7', '40:40:17', '40:60:10'}.contains(at)) {
      return {606};
    }
    // «يُقَٰتِلُونَ» (الحج ٣٩) of Ibn Kathir, its ta broken, and «لَّهُدِمَتۡ»
    // (الحج ٤٠) light of Qalun and Ibn Kathir: «وَالْفَتْحُ فِي تَا يُقَاتِلُو / نَ
    // عَمَّ عُلاَهُ هُدِّمَتْ خَفَّ إِذْ دُلَا».
    if (poem == Poem.shatibiyya &&
        (at == '22:40:17' &&
                const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) ||
            at == '22:39:2' &&
                const {'bazzi', 'qunbul'}.contains(v.riwayaId))) {
      return {899};
    }
    // Ibn Kathir's «قُل كَم» (المؤمنون ١١٢): «وَفي قَالَ كَمْ قُلْ دُونَ شَكٍّ».
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '23:112:0') {
      return {911};
    }
    // Al-Bazzi stops on «هَيۡهَاتَ» (المؤمنون ٣٦) with the ha: «وَلاَتَ رِضًى
    // هَيْهَاتَ هَادِيِه رُفِّلَا».
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'bazzi' &&
        (at == '23:36:0' || at == '23:36:1')) {
      return {379};
    }
    // Ibn Kathir's kasra of «عِيُون، شِيُوخ، جِيُوب» (دَانَهُ), and Qalun's damma
    // as Hafs's: «وَضَمَّ الْغُيُوبِ يَكْسِرَانِ عُيُوناً الْـ / ـعُيُونِ شُيُوخاً
    // دَانَهُ صُحْبَهٌ مِلَا / جُيُوبِ مُنِيرٌ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul) {
      final bare = v.text.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '');
      if (bare.contains('جيوب')) return {628, 629};
      if (RegExp('عيون|شيوخ').hasMatch(bare)) return {628};
    }
    // «بُيُوت» in every place, its ba broken by Qalun and Ibn Kathir, joined
    // by the rest (حفص عن عاصم among them): «وَكَسْرُ بُيُوتٍ وَالْبُيُوتَ
    // يُضَمُّ عَنْ / حِمَى جِلَّةٍ».
    if (poem == Poem.shatibiyya && _buyut.contains(at) && !v.isUsul) {
      return {503};
    }
    // Khalaf al-'Ashir's, the Durrah's «بُيُوتَ اضْمُمًا» (77) (the user,
    // 2026-11-16).
    if (poem == Poem.durrah && _buyut.contains(at) && !v.isUsul) return {77};
    // «يَحۡسِبُ» and its like, the future, its sin broken by Qalun and Ibn
    // Kathir: «وَيَحْسَبُ كَسْرُ السِّينِ مُسْتَقبِلاً سَمَا / رِضَاهُ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        _yahsibu.contains(at)) {
      return {538};
    }
    // Ibn Kathir's «أُفَّ» (الإسراء ٢٣، الأنبياء ٦٧، الأحقاف ١٧), its fa opened:
    // «وَفَا أُفِّ كُلِّهاَ / بِفَتْحٍ دَناَ كُفْؤًا وَنَوِّنْ عَلَى اعْتِلَا».
    // Every riwaya's, broken or opened, the Durrah's «وَأُفِّ افْتَحَنْ حَقًّا»
    // (145) its own (the user, 2026-11-15).
    // «صَلَوٰتِهِمۡ» (المؤمنون ٩) one prayer: «... صَلاَتِهِمُ شَافٍ» (903) (the user,
    // 2026-11-16).
    if (poem == Poem.shatibiyya && !v.isUsul && at == '23:9:3') return {903};
    // «يُقَٰتِلُونَ» (الحج ٣٩) its ta broken: «... وَالْفَتْحُ فِي تَا يُقَاتِلُو / نَ
    // عَمَّ عُلاَهُ» (899) (the user, 2026-11-15).
    if (poem == Poem.shatibiyya && !v.isUsul && at == '22:39:2') return {899};
    // «وَيَتَّقۡهِ» (النور ٥٢) of the Durrah's readers: «كَيَتَّقْهِ وَامْدُدْ جُدْ
    // وَسَكِّنْ بِهِ» (19) (the user, 2026-11-16).
    if (poem == Poem.durrah && !v.isUsul && at == '24:52:6') return {19};
    // «نَحۡشُرُهُمۡ» (الفرقان ١٧) with the nun: «وَنَحْشُرُ يَا دَارٍ عَلاَ» (921); the
    // Durrah's «وَنَحْشُرُ يَا حُزْ إِذْ» (172) (the user, 2026-11-16).
    if (!v.isUsul && at == '25:17:1') {
      return poem == Poem.durrah ? {172} : {921};
    }
    // «تَأۡمُرُنَا» (الفرقان ٦٠) with the ya: «وَيَأْمُرُ شَافٍ» (923) (the user,
    // 2026-11-16).
    if (poem == Poem.shatibiyya && !v.isUsul && at == '25:60:10') return {923};
    // «وَذُرِّيَّـٰتِنَا» (الفرقان ٧٤) as one: the Durrah's «جَمْعُ ذُرِّيَّةٍ حَلَا»
    // (172) (the user, 2026-11-16).
    if (poem == Poem.durrah && !v.isUsul && at == '25:74:7') return {172};
    // «يُصَدِّقۡنِيٓ» (القصص ٣٤) with the qaf quiet: the Durrah's «وَيُصَدِّقْ فِه»
    // (176) (the user, 2026-11-16).
    if (poem == Poem.durrah && !v.isUsul && at == '28:34:9') return {176};
    // «مَّوَدَّةَۢ بَيۡنَكُمۡ» (العنكبوت ٢٥): the Durrah's «وَانْصِبْ مَوَدَّةُ يُجْتَلَا /
    // وَنَوِّنْهُ وَانْصِبْ بَيْنَكُمْ» (177، 178), not the second alone (the user,
    // 2026-11-16).
    if (poem == Poem.durrah && !v.isUsul && at == '29:25:7') return {177, 178};
    // «إِنَّكُمۡ» (العنكبوت ٢٨) asked, «أَءِنَّكُمۡ»: the repeated question, «وَمَا
    // كُرِّرَ اسْتِفْهَامُهُ نَحْوُ آئِذَا» to «وَهُمْ عَلَى / أُصُولِهِمُ ...»
    // (789-793); the Durrah's «وَأَخْبِرْ فِي الاُوْلَى إِنْ تَكَرَّرْ» and «وَفِي الثَّانِ
    // أَخْبِرْ حُطْ سِوَى الْعَنْكَبُ اعْكِسَا» (25، 26) (the user, 2026-11-16).
    // «لَنُنَجِّيَنَّهُۥ» and «مُنَجُّوكَ» (العنكبوت ٣٢، ٣٣) light: «وَفِي
    // الْعَنْكَبُوتِ نُنْـ / ـجِيَنَّ شَفَا مُنْجُوكَ صُحْبَتُهُ دَلَا» (806); the
    // Durrah's «يُنْجِي فَثَقِّلَا / بِثَانٍ أَتَى وَالْخِفَّ فِي الْكُلِّ حُزْ» (106،
    // 107) (the user, 2026-11-16).
    if (!v.isUsul &&
        (at == '29:32:9' || at == '29:33:16') &&
        v.description.contains('تخفيف الجيم')) {
      return poem == Poem.durrah ? {106, 107} : {806};
    }
    // «وَثَمُودَاْ» (العنكبوت ٣٨) with the tanween: «ثَمُودَ مَعَ الْفُرْقَانِ
    // وَالْعَنْكَبُوتِ لَمْ / يُنَوَّنْ عَلَى فَصْلٍ» (762); the Durrah's «وَنَوِّنُوا /
    // ثَمُودَ فِدًا» (132) (the user, 2026-11-16).
    if (!v.isUsul && at == '29:38:1' && v.description.contains('بتنوين')) {
      return poem == Poem.durrah ? {132} : {762};
    }
    // «لَنُبَوِّئَنَّهُم» (العنكبوت ٥٨): «وَذَاتُ ثَلاَثٍ سُكِّنَتْ بَا نُبُوِّئَنْـ / ـنَ
    // مَعْ خِفِّهِ وَالْهَمْزُ بِالْيَاءِ شَمْلَلَا» (956); the Durrah's «نُبَوِّيْ
    // يُبَطِّيْ شَانِئَكْ خَاسِئًا أَلَا» (30) (the user, 2026-11-16).
    if (!v.isUsul && at == '29:58:4') {
      return poem == Poem.durrah ? {30} : {956};
    }
    // «يَٰبُنَيَّ إِنَّهَآ إِن تَكُ» (لقمان ١٦) as the two around it (١٣، ١٧): «وَفَتْحُ
    // يَا / بُنَيِّ هُنَا نَصٌّ وَفِي الْكُلِّ عُوِّلَا» (757، 758) (the user,
    // 2026-11-16).
    if (poem == Poem.shatibiyya && !v.isUsul && at == '31:16:0') {
      return {757, 758};
    }
    // «لِمَا صَبَرُواْ» (السجدة ٢٤): the Durrah's «وَفَتْـ / ـحُهُ مَعْ لِمَا فَصْلٌ
    // وَبِالْكَسْرِ طِبْ» (181) (the user, 2026-11-16).
    if (poem == Poem.durrah && !v.isUsul && at == '32:24:5') return {181};
    // «أُذِنَ لَهُۥ» (سبأ ٢٣): the Durrah's «أُذِنْ فُزِّعْ يُسَمِّي حِمًى كِلَا»
    // (186) (the user, 2026-11-16).
    if (poem == Poem.durrah && !v.isUsul && at == '34:23:6') return {186};
    // Ya'qub's added ya in both states: «وَتَثْبُتُ فِي الْحَالَيْنِ لا يَتَّقِي
    // بِيُوسُفَ حُزْ» (56) (ٱتَّبَعَنِۦ، the user, 2026-12-20).
    if (poem == Poem.durrah &&
        v.rule == 'ya_zaida' &&
        const {'ruways', 'rawh'}.contains(v.riwayaId) &&
        v.description.contains('وصلاً ووقفًا')) {
      return {56};
    }
    // «عَلَىٰ بَيِّنَتٖ» (فاطر ٤٠) many: «بَيِّناتٍ قَصْرُ حَقٍّ فَتًى عَلَا» (985)
    // (the user, 2026-11-16).
    if (poem == Poem.shatibiyya && !v.isUsul && at == '35:40:23') return {985};
    // «ٱلۡعِيُونِ» and its like with the ayn broken: «وَضَمَّ الْغُيُوبِ يَكْسِرَانِ
    // عُيُوناً الْـ / ـعُيُونِ شُيُوخاً ...» (628، 629) (the user, 2026-11-16).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        v.riwayaId != 'ibn_dhakwan' &&
        v.description == 'بكسر العين' &&
        v.text.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '').contains('عيون')) {
      return {628, 629};
    }
    // «مِن ثَمَرِهِۦ» (يس ٣٥) with both dammas: «وَضَمَّانِ مَعْ يَاسِينَ فِي ثَمَرٍ
    // شَفَا» (657) (the user, 2026-11-16).
    if (poem == Poem.shatibiyya && !v.isUsul && at == '36:35:2') return {657};
    // «رَءُوفٞ» (الحشر ١٠) short, as in its other places: «... وَرَءُوفٌ قَصْرُ
    // صُحْبَتِهِ حَلَا» (487); the book reads Ya'qub with them there (the
    // user, 2026-11-17).
    if (poem == Poem.shatibiyya && !v.isUsul && at == '59:10:21') return {487};
    // «فَسَيَعۡلَمُونَ» (الملك ٢٩) with the ya: «مَعْ غَيْبِ يَعْلَمُو / نَ مَنْ رُضْ»
    // (the user, 2026-11-17).
    if (poem == Poem.shatibiyya && !v.isUsul && at == '67:29:7') return {1077};
    // «كِذَٰبٗا» (النبأ ٣٥) light: «وقُلْ وَلاَ / كِذَاباً بِتَخْفِيفِ الْكِسَائِيِّ أَقْبَلَا»
    // (the user, 2026-11-17).
    if (poem == Poem.shatibiyya && !v.isUsul && at == '78:35:5') return {1099};
    // «نُنَكِّسۡهُ» (يس ٦٨) light: the Durrah's «نَنْكُسِ افْتَحْ ضُمَّ خَفِّفْ فِدًا»
    // (192) (the user, 2026-11-16).
    if (poem == Poem.durrah && !v.isUsul && at == '36:68:2') return {192};
    // «عِبَٰدَهُۥ» (الزمر ٣٦): the Durrah's «... فِدْ عِبَادَهُ أَوْصَلَا» (197) (the
    // user, 2026-11-16).
    if (poem == Poem.durrah && !v.isUsul && at == '39:36:3') return {197};
    // «يَصُدُّونَ» (الزخرف ٥٧) with the damma: the Durrah's «وَفِي سُلُفًا فَتْحَانِ
    // ضُمَّ يَصِدُّ فُقْ» (203) (the user, 2026-11-16).
    if (poem == Poem.durrah && !v.isUsul && at == '43:57:8') return {203};
    // «أَفَتَمۡرُونَهُۥ» (النجم ١٢): the Durrah's «تَمْرُونَهُ حُمْ» (212) (the user,
    // 2026-11-17).
    if (poem == Poem.durrah && !v.isUsul && at == '53:12:0') return {212};
    // «تُؤۡمِنُونَ» (الجاثية ٦) with the ta: the Durrah's «... خَاطِبًا يُؤْمِنُوا
    // طُلَا» (205) (the user, 2026-11-16).
    if (poem == Poem.durrah && !v.isUsul && at == '45:6:11') return {205};
    // «شِيُوخٗا» (غافر ٦٧) broken: «... عُيُوناً الْـعُيُونِ شُيُوخاً دَانَهُ صُحْبَهٌ
    // مِلَا» (628) (the user, 2026-11-16).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        at == '40:67:19' &&
        v.description == 'بكسر الشين') {
      return {628};
    }
    // «يَظۡهَرَ ... ٱلۡفَسَادُ» (غافر ٢٦): the Durrah's «... أَوْ أَنْ وَقَلْبِ لَا /
    // تُنَوِّنْهُ وَاقْطَعِ ادْخُلُوا حُمْ» (199), as Abu Ja'far's (the user, 2026-11-16).
    if (poem == Poem.durrah &&
        !v.isUsul &&
        (at == '40:26:14' || at == '40:26:17')) {
      return {199};
    }
    // Ibn 'Amir's «كُن فَيَكُونَ» (آل عمران ٤٧، مريم ٣٥، غافر ٦٨): «وَكُنْ
    // فَيَكُونُ النَّصْبُ في الرَّفْعِ كُفِّلَا» (476) with its place of 477,
    // «وَفي آلِ عِمْرَانٍ في الاُولَى» ([citedPart]; the user, 2026-12-24).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        const {'3:47:22', '19:35:15', '40:68:11'}.contains(at) &&
        v.description == 'بنصب النون') {
      return {476, 477};
    }
    // «لَمَآ ءَاتَيۡتُكُم» (آل عمران ٨١): «وَبِالتَّاءِ آتَيْناَ مَعَ الضَّمِّ خُوِّلَا ۝
    // وَكَسْرُ لِماَ فِيهِ» (564، 565) for both words (the user, 2026-12-25).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        const {'3:81:5', '3:81:6'}.contains(at)) {
      return {564, 565};
    }
    // «كُن فَيَكُونَ» (النحل ٤٠، يس ٨٢) with the nasb: «وَكُنْ فَيَكُونُ النَّصْبُ»
    // (476) with «وَفي النَّحْلِ مَعْ يس بِالْعَطْفِ نَصْبُهُ» (478), not the second
    // alone (the user, 2026-11-16).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        (at == '36:82:9' || at == '16:40:9') &&
        v.description == 'بنصب النون') {
      return {476, 478};
    }
    // «يَٰبُنَيِّ» (الصافات ١٠٢) broken as Luqman's: «وَفَتْحُ يَا / بُنَيِّ هُنَا
    // نَصٌّ وَفِي الْكُلِّ عُوِّلَا» (757) alone, not Luqman's 758 (the user,
    // 2026-11-16, 2026-12-07).
    if (poem == Poem.shatibiyya && !v.isUsul && at == '37:102:5') {
      return {757};
    }
    // Khalaf al-'Ashir's «ضُعۡفٖ» (الروم ٥٤): the Durrah's «وَضَعْفًا بِضَمٍّ ...
    // فُزْ» (180).
    if (poem == Poem.durrah &&
        !v.isUsul &&
        const {'30:54:4', '30:54:9', '30:54:16'}.contains(at) &&
        v.description == 'بضم الضاد') {
      return {180};
    }
    // Abu Ja'far's «لَنُبَوِّيَنَّهُمُۥ» there, its hamza a ya: the same (30) (the
    // user, 2026-11-16).
    if (poem == Poem.durrah && at == '29:58:4' && v.rule == 'ibdal_single') {
      return {30};
    }
    if (!v.isUsul && at == '29:28:4') {
      return poem == Poem.durrah ? {25, 26} : {789, 790, 791, 792, 793};
    }
    // «لَخَسَفَ» (القصص ٨٢) read «لَخُسِفَ»: «وَفِي خُسِفَ الْفَتْحَتَيْنِ حَفْصٌ
    // تَنَخَّلَا» (950); the Durrah's «وَسَمِّ خُسِفْ» (177) (the user, 2026-11-16).
    if (!v.isUsul && at == '28:82:20') {
      return poem == Poem.durrah ? {177} : {950};
    }
    // «فِيٓ أُمِّهَا» (القصص ٥٩) and «فِيٓ أُمِّ» (الزخرف ٤) with the hamza broken:
    // «وَفِي أُمًّ مَعْ فِي أُمِّهَا فَلأُمِّهِ» (590) (the user, 2026-11-16).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        (at == '28:59:8' || at == '43:4:2') &&
        v.description == 'بكسر الهمزة') {
      return {590};
    }
    // «أَرۡجِهِۦ» (الأعراف ١١١، الشعراء ٣٦), its ha broken and joined: «وَعى
    // نَفَرٌ أَرْجِئْهُ بِالْهَمْزِ سَاكِنا / وَفي الْهَاءِ ضَمٌّ لَفَّ دَعْوَاهُ
    // حَرْمَلَا» (166) and the next naming the rest (167); the Durrah's
    // «وَبِالْقَصْرِ طُفْ وَأَرْ / جِهِ بِنْ وَأَشْبِعْ جُدْ» (20) (the user,
    // 2026-11-16).
    // «تَلَقَّفُ» (الشعراء ٤٥) as in al-A'raf: «وَفِي الْكُلِّ تَلْقَفْ خِفُّ حَفْصٍ»
    // (694) (the user, 2026-11-16).
    if (poem == Poem.shatibiyya &&
        !v.isUsul &&
        at == '26:45:5' &&
        v.description.contains('وتشديد القاف')) {
      return {694};
    }
    if (!v.isUsul &&
        (at == '7:111:1' || at == '26:36:1') &&
        // «بإشباع كسرة الهاء» (the user, 2026-12-03).
        const {
          'بكسر الهاء وصلتها',
          'بإشباع كسرة الهاء',
        }.contains(v.description)) {
      return poem == Poem.durrah ? {20} : {166, 167};
    }
    // «لِتُحۡصِنَكُم» (الأنبياء ٨٠): the Durrah's «وَطِبْ نُوْنَ يُحْصِنْ أَنِّثاً أُدْ»
    // (162) (the user, 2026-11-15).
    if (poem == Poem.durrah && !v.isUsul && at == '21:80:4') return {162};
    if (!v.isUsul && const {'17:23:18', '21:67:0', '46:17:3'}.contains(at)) {
      return poem == Poem.durrah ? {145} : {818};
    }
    // «فَٱسۡرِ» (هود ٨١، الحجر ٦٥، الدخان ٢٣) and «أَنِ ٱسۡرِ» (طه ٧٧، الشعراء
    // ٥٢), the hamza of wasl for Nafi' and Ibn Kathir: «وَفَاسْرِ أَنِ اسْرِ
    // الْوَصْلُ أَصْلٌ دَناَ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        const {
          '11:81:8',
          '15:65:0',
          '44:23:0',
          '20:77:4',
          '26:52:3',
        }.contains(at)) {
      return {765};
    }
    // «يَتۡبَعُوكُمۡ» (الأعراف ١٩٣) and «يَتۡبَعُهُمُ» (الشعراء ٢٢٤) light for
    // Nafi', Ibn Kathir as Hafs: «وَلاَ يَتْبَعُوكُمْ خَفَّ مَعْ فَتْحِ بَائِهِ
    // / وَيَتْبَعُهُمْ فِي الظُّلَّةِ احْتَلَّ وَاعْتَلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        (at == '7:193:5' || at == '26:224:1')) {
      return {711};
    }
    // «أَلَا يَا ٱسۡجُدُواْ» (النمل ٢٥): al-Kisa'i's, «أَلاَ يَسْجُدُوا رَاوٍ
    // وَقِفْ مُبْتَلىً أَلاَ / وَياَ وَاسْجُدُوا ... أَرَادَ أَلاَ يَا هؤُلاَءِ
    // اسْجُدُوا»; Abu Ja'far's and Ruways's, «وَإِذْ طَابَ قُلْ أَلَا».
    // «سَأۡقَيۡهَا» (النمل ٤٤), «بِٱلسُّوقِ» (ص ٣٣), «سُؤۡقِهِۦ» (الفتح ٢٩):
    // Qunbul's hamza, Qalun and al-Bazzi as Hafs: «مَعَ السُّوقِ سَاقَيهاَ
    // وَسُوقِ اهْمِزُوا زَكَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        const {'27:44:10', '38:33:4', '48:29:38'}.contains(at)) {
      return {938};
    }
    // «تَذَّكَّرُونَ» (النمل ٦٢): the ta, «يَذَّكَّرُونَ لَهُ حُلَا», its dhal
    // shaddaed, «وَتَذَّكَّرُونَ الْكُلُّ خَفَّ عَلَى شَذَا»; Abu Ja'far's,
    // «وَطَرَى خِطَا / بُ يَذَّكَّرُوا».
    if (at == '27:62:15' && !v.isUsul) {
      if (poem == Poem.shatibiyya &&
          const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId)) {
        return {941, 677};
      }
      if (poem == Poem.durrah &&
          const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId)) {
        return {175};
      }
    }
    // The nun shaddaed by Ibn Kathir (النساء ١٦، طه ٦٣، الحج ١٩، القصص ٢٧ و٣٢،
    // فصلت ٢٩): «وَهذَانِ هاتَيْنِ الَّلذَانِ الَّلذَيْنِ قُلْ / يُشَدَّدُ لِلْمَكِّيْ
    // فَذَانِكَ دُمْ حَلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        const {
          '4:16:0',
          '20:63:2',
          '22:19:0',
          '28:27:7',
          '28:32:14',
          '41:29:5',
        }.contains(at)) {
      return {593};
    }
    // «لِأَهۡلِهِ ٱمۡكُثُوٓاْ» (طه ١٠، القصص ٢٩), its ha broken as Hafs's, Hamza's
    // put: «لِحَمْزَةَ فَاضْمُمْ كَسْرَهاَ أَهْلِهِ امْكُثُوا / مَعاً»; Abu Ja'far's,
    // «وَهَا أَهْلِهِ قَبْلَ امْكُثُوا الْكَسْرُ فُصِّلَا».
    if (at == '20:10:4' || at == '28:29:12') {
      if (poem == Poem.shatibiyya &&
          const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId)) {
        return {871};
      }
      if (poem == Poem.durrah &&
          const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId)) {
        return {21};
      }
    }
    // «لَا يُرۡجَعُونَ» (القصص ٣٩): Qalun's named, Ibn Kathir's with Hafs,
    // «نَمَا نَفَرٌ بِالضَّمِّ وَالْفَتْحِ يَرْجِعُو / نَ»; Abu Ja'far's as Hafs's,
    // «وَيُرْجَعُ كَيْفَ جَا / إِذَا كَانَ لِلأُخْرَى فَسَمِّ حُلًى حَلَا / وَالامْرُ
    // اتْلُ وَاعْكِسْ أَوَّلَ الْقَصِّ».
    if (at == '28:39:11' && !v.isUsul) {
      if (poem == Poem.shatibiyya &&
          const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId)) {
        return {949};
      }
      if (poem == Poem.durrah &&
          const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId)) {
        return {63, 64};
      }
    }
    // «لَخُسِفَ» (القصص ٨٢): «وَفِي خُسِفَ الْفَتْحَتَيْنِ حَفْصٌ تَنَخَّلَا»; Abu
    // Ja'far's, «وَسَمِّ خُسِفْ وَنَشْـ / أَةً حَافِظٌ».
    if (at == '28:82:20' && !v.isUsul) {
      if (poem == Poem.shatibiyya &&
          const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId)) {
        return {950};
      }
      if (poem == Poem.durrah &&
          const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId)) {
        return {177};
      }
    }
    // «سِيٓءَ، سِيٓـَٔتۡ» (هود ٧٧، العنكبوت ٣٣، الملك ٢٧), the ishmam Qalun's:
    // «وَحِيلَ بِإِشْمَامٍ وَسِيقَ كَمَا رَسَا / وَسِيءَ وَسِيئَتْ كَانَ رَاوِيهِ
    // أَنْبَلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        const {'11:77:4', '29:33:5', '67:27:3'}.contains(at)) {
      return {448};
    }
    // «مَالِيَهۡۜ هَلَكَ» (الحاقة ٢٨): «وَيَخْفَى شِفَاءً مَالِيَهْ مَاهِيَهْ فَصِلْ /
    // وَسُلْطَانِيَهْ مِنْ دُونِ هَاءٍ فَتُوصلَا»; Abu Ja'far and Yaqub: «وَلِهَا
    // احْذِفَنْ / بِسُلْطَانِيَهْ مَالِي وَمَا هِيَ مُوْصِلَا / حِمَاهُ ...».
    if (at == '69:28:3') {
      if (poem == Poem.durrah) return {48, 49};
      if (poem == Poem.shatibiyya) return {1079};
    }
    // «مَنۡۜ رَاقٖ» (القيامة ٢٧) joined: «وَسَكْتَةُ حَفْصٍ دُونَ قَطْعٍ لَطِيفَةٌ ... /
    // وَفِي نُونِ مَنْ رَاق ... وَالْبَاقُونَ لاَ سَكْتَ مُوصَلَا».
    if (poem == Poem.shatibiyya && (at == '75:27:1' || at == '83:14:1')) {
      return {830, 831};
    }
    // «سَلَٰسِلَاْ» (الإنسان ٤): «يُمْنَى حُلًى وَسَلاسِلَا / لَدَى الْوَقْفِ فَاقْصُرْ
    // طُلْ».
    if (poem == Poem.durrah && at == '76:4:3') return {223, 224};
    // Abu Ja'far's «مُنذِرٞ» (النازعات ٤٥): «وَنُونُ مُنْـ / ـذِرٌ … شَدِّدْ أَلاَ».
    if (poem == Poem.durrah && at == '79:45:2') return {228};
    // «تُكَذِّبُونَ» (الانفطار ٩) with the ta, as Hafs: «تُكَذِّبُ غَيْبًا أُدْ».
    if (poem == Poem.durrah && at == '82:9:2') return {229};
    // «وَيَصۡلَىٰ» (الانشقاق ١٢) as Hafs: «وَاتْلُ يَصْلَى وَآخِرَ الْـ / بُرُوجِ كَحَفْصٍ».
    // «لِإِيلَٰفِ … إِۦلَٰفِهِمۡ» (قريش ١، ٢): «لِيْلافِ اتْلُ مَعْهُ إِلاَفِهِمْ».
    // And «كُفُؤًا» (الإخلاص ٤) with the damma, as Hafs: «وَكُفْؤًا سُكُونُ الْفَاءِ
    // حِصْنٌ تَكَمَّلَا».
    if (poem == Poem.durrah &&
        const {'106:1:0', '106:2:0', '112:4:3'}.contains(at)) {
      return {234};
    }
    if (poem == Poem.durrah && (at == '84:12:0' || at == '85:22:2')) {
      return {230};
    }
    // «وَيُعَلِّمُهُ» (آل عمران ٤٨) with the ya: «بِرَفْعٍ نُفَرِّقْ يَاءُ نَرْفَعُ مَنْ
    // نَشَاءُ يُوْسُفَ نَسْلُكْهُ نُعَلِّمُهُ حَلَا» (the user, 2026-12-25).
    if (poem == Poem.durrah && at == '3:48:0' && !v.isUsul) {
      return {85};
    }
    // «نُذۡرًا» (المرسلات ٦): «وَفي سُبْلَنَا فِي الضَّمِّ الاِسْكَانُ حُصِّلَا ... / وَنُذْرًا
    // صِحَابُهُمْ حَمَوْهُ»; the Durrah: «وَالْعُسْرُ وَالْيُسْرُ أُثْقِلَا / ... وَنُذْرًا».
    if (at == '77:6:2' && !v.isUsul) {
      if (poem == Poem.shatibiyya) return {616, 618};
      if (poem == Poem.durrah) return {74, 76};
    }
    // Abu Ja'far's: «وَاشْمِمًا طِلَا / بِقِيْلَ وَمَا مَعْهُ».
    if (poem == Poem.durrah &&
        const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId) &&
        const {'11:77:4', '29:33:5', '67:27:3'}.contains(at)) {
      return {62, 63};
    }
    // «لَنُنَجِّيَنَّهُۥ، مُنَجُّوكَ» (العنكبوت ٣٢، ٣٣): «وَفِي الْعَنْكَبُوتِ نُنْـ /
    // ـجِيَنَّ شَفَا مُنْجُوكَ صُحْبَتُهُ دَلَا»; Abu Ja'far's shaddaed, «يُنْجِي
    // فَثَقِّلَا / بِثَانٍ أَتَى وَالْخِفَّ فِي الْكُلِّ حُزْ».
    if ((at == '29:32:9' || at == '29:33:16') && !v.isUsul) {
      if (poem == Poem.shatibiyya &&
          const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId)) {
        return {806};
      }
      if (poem == Poem.durrah &&
          const {'ibn_wardan', 'ibn_jammaz'}.contains(v.riwayaId)) {
        return {106, 107};
      }
    }
    // «ءَايَٰتٞ مِّن رَّبِّهِۦ» (العنكبوت ٥٠), one for Ibn Kathir: «وَمُوَحِّدٌ / هُنَا
    // آيَةٌ مِنْ رَبِّهِ صُحْبَةٌ دَلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '29:50:4' &&
        !v.isUsul) {
      return {954};
    }
    // «لِنُذِيقَهُم» (الروم ٤١): Qunbul's nun, Qalun and al-Bazzi as Hafs:
    // «وَبِالنُّونِ نُذِيقُ زَكَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '30:41:9' &&
        !v.isUsul) {
      return {958};
    }
    // «كِسَفًا» (الإسراء ٩٢، الشعراء ١٨٧، الروم ٤٨، سبأ ٩): «وَعَمَّ نَدىً كِسْفاً
    // بِتَحْرِيكِهِ وَلَا / وَفي سَبَأٍ حَفْصٌ مَعَ الشُّعَرَاءِ قُلْ / وَفِي الرُّومِ
    // سَكِّنْ لَيْسَ بِالْخُلْفِ مُشْكِلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        _letters(v.text) == 'كسفا') {
      return {827, 828};
    }
    // «تُسۡمِعُ ٱلصُّمَّ» (النمل ٨٠، الروم ٥٢): Ibn Kathir's «يَسۡمَعُ ٱلصُّمُّ»,
    // Qalun as Hafs: «وَتُسْمِعُ فَتْحُ الضَّمِّ وَالْكَسْرِ غَيْبَةً / سِوَى الْيَحْصَبِيْ
    // وَالصُّمَّ بِالرَّفْعِ وُكِّلا / وَقَالَ بِهِ فِي النَّمْلِ وَالرُّومِ دَارِمٌ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        const {'27:80:5', '27:80:6', '30:52:5', '30:52:6'}.contains(at)) {
      return {888, 889};
    }
    // «ضُعۡف» of al-Rum (30:54, three times): «وَضُعْفاً بِفَتْحِ الضَّمِّ فَاشِيهِ
    // نُفِّلا / وِفي الرُّومِ صِفْ عَنْ خُلْفِ فَصْلٍ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        const {'30:54:4', '30:54:9', '30:54:16'}.contains(at)) {
      return {722, 723};
    }
    // «أُذُن» (المائدة ٤٥، التوبة ٦١، لقمان ٧، الحاقة ١٢): Nafi''s quiet dhal,
    // Ibn Kathir as Hafs: «وَكَيْفَ أَتى أُذْنٌ بِهِ نَافِعٌ تَلَا» (617) alone, as
    // Warsh's (the user, 2026-12-06).
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        _udhun.contains(at)) {
      return {617};
    }
    // «إِسۡوَةٌ» (الأحزاب ٢١، الممتحنة ٤ و٦), its kasra Hafs's damma: «وَفِي
    // الْكُلِّ ضَمُّ الْكَسْرِ فِي إِسْوَةٌ نَدىً».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        const {'33:21:6', '60:4:3', '60:6:4'}.contains(at)) {
      return {971};
    }
    // «تُرۡجِئُ» (الأحزاب ٥١), Ibn Kathir's hamza, Qalun as Hafs: «تُرْجِئُ هَمْزُهُ
    // صَفَا نَفَرٍ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        at == '33:51:0') {
      return {734};
    }
    // Abu 'Amr's «مُرۡجَـُٔونَ» (التوبة ١٠٦): «تُرْجِئُ هَمْزُهُ صَفَا نَفَرٍ مَعْ
    // مُرْجَئُونَ وَقَدْ حَلَا» (the user, 2026-12-01).
    if (poem == Poem.shatibiyya &&
        const {'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
        at == '9:106:1') {
      return {734};
    }
    // «مَّيِّتٖ، ٱلۡمَيِّتِ» shaddaed, Qalun as Hafs: «وَفي بَلَدٍ مَيْتٍ مَعَ
    // المَيْتِ خَفَّفُوا صَفَا نَفَرًا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        RegExp(r'^(ال)?ميت$').hasMatch(_letters(v.text))) {
      return {550};
    }
    // «بَيِّنَتٖ» (فاطر ٤٠), Ibn Kathir's as Hafs's (his stop with the ha too),
    // Qalun's plural: «بَيِّناتٍ قَصْرُ حَقٍّ فَتًى عَلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '35:40:23') {
      return {985};
    }
    // «يسٓ ۝ وَٱلۡقُرۡءَانِ», its nun shown: «وَيَاسِيْنَ أَظْهِرْ عنْ فَتًى حَقُهُ
    // بَدَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '36:1:0') {
      return {281};
    }
    // «بِخَالِصَةٖ» (ص ٤٦), Qalun's added to «ذِكۡرَى», Ibn Kathir as Hafs:
    // «خَالِصَةٍ أَضِفْ / لَهُ الرَّحْبُ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        at == '38:46:2') {
      return {1001};
    }
    // «أَمَنۡ» (الزمر ٩) light: «أَمَنْ خَفَّ حِرْمِيٌّ فَشَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        !v.isUsul &&
        at == '39:9:0') {
      return {1005};
    }
    // Al-Kisa'i's stop with the ha on «مَرۡضَاتِ، ٱللَّٰتَ، ذَاتَ بَهۡجَةٖ، وَّلَاتَ»: «وَفي اللاَّتَ مَعْ مَرْضَاتِ مَعْ
    // ذَاتَ بَهْجَةٍ / وَلاَتَ رِضًى» (379), wherever it is (the user, 2026-12-17).
    if (poem == Poem.shatibiyya &&
        const {'duri_kisai', 'abul_harith'}.contains(v.riwayaId) &&
        v.rule == 'rasm_stop' &&
        RegExp(r'^(مرضت|مرضتي|للت|ذت|ولت)$').hasMatch(skeleton(hafs))) {
      return {379};
    }
    // «فَمَالِ، مَالِ» stopped on the alif, Abu 'Amr's and al-Kisa'i's by a
    // khulf: «وَمَالِ لَدَى الْفُرْقَانِ وَالْكَهْفِ وَالنِّسَا / وَسَالَ عَلَى مَا حَجَّ
    // وَالْخُلْفُ رُتِّلَا» (381) (the user, 2026-12-30).
    if (poem == Poem.shatibiyya &&
        v.rule == 'rasm_stop' &&
        RegExp(r'^ف?مل$').hasMatch(skeleton(hafs))) {
      return {381};
    }
    // Ibn Kathir's stop with the ya: «هَادِ، وَالِ، وَاقِ، بَاقِ»: «وَهَادٍ وَوَالٍ قِفْ
    // وَوَاقٍ بِيَائِهِ / وَبَاقٍ دَنَا».
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        v.rule == 'rasm_stop' &&
        RegExp(r'^(هاد|وال|واق|باق)$').hasMatch(_letters(v.stopText))) {
      return {794};
    }
    // «وَصَدَّ» (غافر ٣٧) with the fatha: «وَضَمُّهُمْ / وَصُدُّوا ثَوَى مَعْ صُدَّ
    // فِي الطَّوْلِ وَانْجَلَا».
    if (poem == Poem.shatibiyya && at == '40:37:14' && !v.isUsul) {
      return {795};
    }
    // «ٱدۡخُلُوٓاْ» (غافر ٤٦) with a hamzat al-wasl: «أَدْخِلُوا نَفَرٌ صِلَا / عَلَى
    // الْوَصْلِ وَاضْمُمْ كَسْرَهُ»; «يَتَذَكَّرُونَ» (غافر ٥٨): «يَتَذَكَّرُو / نَ
    // كَهْفٌ سَماَ».
    if (poem == Poem.shatibiyya && at == '40:46:8' && !v.isUsul) {
      return {1012, 1013};
    }
    if (poem == Poem.shatibiyya && at == '40:58:12' && !v.isUsul) {
      return {1013};
    }
    // «وَهۡيَ» (فصلت ١١): «وَهَا هُوَ بَعْدَ الْوَاوِ … / وَهَا هِيَ أَسْكِنْ».
    // «يُبَشِّرُ» (الشورى ٢٣): «يَبْشُرُ كَمْ سَمَا / نَعَمْ ضُمَّ حَرِّكْ وَاكْسِرِ
    // الضَّمَّ أَثْقَلَا / نعَمْ عَمَّ فِي الشُّورَى».
    if (poem == Poem.shatibiyya && at == '42:23:2' && !v.isUsul) {
      return {555, 556};
    }
    // «يَفۡعَلُونَ» (الشورى ٢٥) with the ya: «وَيَفْعَلُو / نَ غَيْرُ صِحَابٍ».
    if (poem == Poem.shatibiyya && at == '42:25:11' && !v.isUsul) {
      return {1018};
    }
    if (poem == Poem.shatibiyya && at == '41:11:4' && !v.isUsul) {
      return {449};
    }
    // «ثَمَرَتٖ» (فصلت ٤٧) singular: «وَالْجَمْعُ عَمَّ عَقَنْقَلَا / لَدَى ثَمَرَاتٍ».
    if (poem == Poem.shatibiyya && at == '41:47:7' && !v.isUsul) {
      return {1016, 1017};
    }
    // «سَقۡفٗا» (الزخرف ٣٣): «وَسَقْفاً بِضَمِّهِ / وَتَحْرِيكِهِ بِالضَّمِّ ذَكَّرَ
    // أَنْبَلَا».
    if (poem == Poem.shatibiyya && at == '43:33:11' && !v.isUsul) {
      return {1023};
    }
    // «مِّن رِّجۡزٍ أَلِيمٞ» (سبأ ٥، الجاثية ١١): «وَرَفْعُ خَفْـ / ـضِهِ عَمَّ مِنْ
    // رِجْزٍ أَلِيْمٍ مَعاً وِلَا / عَلَى رَفْعِ خَفْضِ الْمِيمِ دَلَّ عَلِيمُهُ».
    if (poem == Poem.shatibiyya &&
        (at == '34:5:10' || at == '45:11:10') &&
        !v.isUsul) {
      return {975, 976};
    }
    // «وَلِيُوَفِّيَهُمۡ» (الأحقاف ١٩): «نُوَفيَهُمْ بِالْيَا لَهُ حَقُّ نَهْشَلَا».
    if (poem == Poem.shatibiyya && at == '46:19:4' && !v.isUsul) {
      return {1035};
    }
    // «يُدۡخِلۡهُ، يُعَذِّبۡهُ» (الفتح ١٧): «وَنُدْخِلْهُ نُونٌ مَعْ طَلاَقٍ وَفَوْقُ
    // مَعْ / نُكَفِّرْ نُعَذِّبْ مَعْهُ في الْفَتْحِ إِذْ كَلَا».
    if (poem == Poem.shatibiyya &&
        const {
          '48:17:16',
          '48:17:24',
          '64:9:12',
          '64:9:15',
          '65:11:20',
        }.contains(at) &&
        !v.isUsul) {
      return {592};
    }
    // Ibn Kathir's «شَطَـَٔهُۥ» (الفتح ٢٩): «حَرَّكَ شَطْأَهُ دُعَا مَاجِدٍ».
    if (poem == Poem.shatibiyya && at == '48:29:33' && !v.isUsul) {
      return {1043};
    }
    // The second «ذُرِّيَّتَهُمۡ» (الطور ٢١): «وَيَقْصُرُ ذُرِّيَّاتِ مَعْ فَتْحِ تَائِهِ /
    // وَفِي الطُّورِ فِي الثَّانِي ظَهِيرٌ تَحَمَّلَا / ... وَبِالْمَدِّ كَمْ حَلَا».
    if (poem == Poem.shatibiyya && at == '52:21:7' && !v.isUsul) {
      return {706, 707};
    }
    // «عَادًا ٱلۡأُولَىٰ» (النجم ٥٠): «وَقُلْ عَادًا الأُوْلَى بِإِسْكَانِ لامِهِ» to
    // «وَتَبْدَاْ بِهَمْزِ الْوَصْلِ في النَّقْلِ كُلِّهِ وَإِنْ كُنْتَ مُعْتَدًّا بِعَارِضِهِ فَلَا».
    if (poem == Poem.shatibiyya &&
        (at == '53:50:2' || at == '53:50:3') &&
        !v.isUsul) {
      return {230, 231, 232, 233};
    }
    // «شُوَاظٞ … وَنُحَاسٞ» (الرحمن ٣٥): «شُوَاظٌ بِكَسْرِ الضَّمِّ مَكِّيُّهُمْ جَلَا /
    // وَرَفْعَ نُحَاسٌ جَرَّ حَقٌّ».
    if (poem == Poem.shatibiyya && at == '55:35:2' && !v.isUsul) {
      return {1054, 1055};
    }
    // «وَنُحَاسٖ» alone: «وَرَفْعَ نُحَاسٌ جَرَّ حَقٌّ» (the user, 2026-12-07).
    if (poem == Poem.shatibiyya && at == '55:35:5' && !v.isUsul) {
      return {1055};
    }
    // «لِيُحۡزِنَ» (المجادلة ١٠): «وَيَحْزُنُ غَيْرَ اْلاَنْـ / ـبِيَاءِ بِضَمٍّ وَاكْسِرِ
    // الضَّمَّ أَحْفَلَا».
    if (poem == Poem.shatibiyya && at == '58:10:4' && !v.isUsul) return {578};
    // Ibn Kathir's «نُّكۡرٍ» (القمر ٦): «وَفي سُبْلَنَا فِي الضَّمِّ الاِسْكَانُ
    // حُصِّلَا ... / وَنُكْرٍ دَنَا».
    if (poem == Poem.shatibiyya && at == '54:6:7' && !v.isUsul) {
      return {616, 619};
    }
    // «نُّكۡرٗا» (الطلاق ٨): «وَفي سُبْلَنَا فِي الضَّمِّ الاِسْكَانُ حُصِّلَا ... /
    // وَنُكْرًا شَرْعُ حَقٍ لَهُ عُلَا».
    if (poem == Poem.shatibiyya && at == '65:8:13' && !v.isUsul) {
      return {616, 618};
    }
    // «وَجِبۡرِيلُ» (التحريم ٤): «وَجِبْرِيلَ فَتْحُ الْجِيمِ وَالرَّا وَبَعْدَهَا / وَعَى
    // هَمْزَةً مَكْسُورَةً صُحْبَةٌ وِلَا / بِحَيْثُ أَتَى ... / وَمَكِيُّهُمْ في الْجِيمِ
    // بالْفَتْحِ وُكِّلَا».
    if (poem == Poem.shatibiyya && at == '66:4:14' && !v.isUsul) {
      return {471, 472};
    }
    // Ibn Kathir's «وَمَنَوٰٓءَةَ» (النجم ٢٠): «مَناءَةَ لِلْمَكِّيْ زِدِ الْهَمْزَ».
    if (poem == Poem.shatibiyya && at == '53:20:0' && !v.isUsul) return {1050};
    // «ٱلنَّشَآءَةَ» (النجم ٤٧): «وَحَرِّكْ وَمُدَّ فِي النْـ / ـنَشَاءَةِ حَقاًّ».
    if (poem == Poem.shatibiyya && at == '53:47:2' && !v.isUsul) return {952};
    // «فَسَنُؤۡتِيهِ» (الفتح ١٠) with the nun: «وَفي ياَءِ يُؤْتيِهِ غَدِيرٌ تَسَلْسَلَا».
    if (poem == Poem.shatibiyya && at == '48:10:22' && !v.isUsul) {
      return {1041};
    }
    // «لِيَجۡزِيَ» (الجاثية ١٤) with the ya, as Hafs: «لِنَجْزِيَ يَا نَصٍّ سَمَا».
    if (poem == Poem.shatibiyya && at == '45:14:9' && !v.isUsul) {
      return {1032};
    }
    if (at == '27:25:0') {
      if (poem == Poem.shatibiyya &&
          const {'duri_kisai', 'abul_harith'}.contains(v.riwayaId)) {
        return {934, 935};
      }
      if (poem == Poem.durrah &&
          const {'ibn_wardan', 'ibn_jammaz', 'ruways'}.contains(v.riwayaId)) {
        return {174};
      }
    }
    // «بِشِهَابِ» (النمل ٧) without the tanween: «شِهَابٍ بِنُونٍ ثِقْ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '27:7:12') {
      return {932};
    }
    // «سَبَإٖ» (النمل ٢٢، سبأ ١٥): Qalun's as Hafs's, al-Bazzi's open without
    // the tanween, Qunbul's quiet: «مَعاً سَبَأَ افْتَحْ دُونَ نُونٍ حِمًى هُدًى
    // / وَسَكِّنْهُ وَانْوِ الْوَقْفَ زُهْراً وَمَنْدَلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        (at == '27:22:11' || at == '34:15:2')) {
      return {933};
    }
    // «فَرِهِينَ» (الشعراء ١٤٩) without the alif, the madd «ذَاعَ» others':
    // «وَفِي حَاذِرُونَ الْمدُّ مَا ثُلَّ فَارِهِيْـ / ـنَ ذَاعَ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '26:149:4') {
      return {927};
    }
    // «ٱرۡكَب مَّعَنَا» (هود ٤٢): al-Bazzi and Qalun by khulf, Qunbul not named,
    // reading it merged: «وَفِي ارْكَبْ هُدَى بَرٍّ قَرِيبٍ بِخُلْفِهِمْ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        at == '11:42:13') {
      return {284};
    }
    // Abu Ja'far's, shown: «يَلْهَثَ اَظْهِرْ أُدْ وَفِي ارْكَبْ فَشَا أَلَا».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        at == '11:42:13') {
      return {41};
    }
    // «وَإِن كُلّٗا لَّمَا» (هود ١١١) of Qalun and Ibn Kathir: «وَخِفُّ وَإِنْ
    // كُلاًّ إِلَى صَفْوِهِ دَلَا» and «وَفِيها ... يُشَدِّدُ لَمَّا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        const {'11:111:0', '11:111:2'}.contains(at)) {
      return {766, 767};
    }
    // «خُشُبٞ» (المنافقون ٤) as Hafs, for every reader of the Durrah:
    // «وَالْعُسْرُ وَالْيُسْرُ أُثْقِلَا … خُشْبُ سُبْلَنَا حِمًا» (the user,
    // 2026-11-17).
    if (poem == Poem.durrah && !v.isUsul && at == '63:4:9') return {74, 76};
    // «رِسَالَتَهُۥ» (المائدة ٦٧): «رِسَالَتَهُ اجْمَعْ وَاكْسِرِ التَّا كَمَا اعْتَلَا /
    // صَفَا» (623-624) (the user, 2027-01-01).
    if (poem == Poem.shatibiyya && !v.isUsul && _at(v) == '5:67:13') {
      return {623, 624};
    }
    // «وَالصَّٰبُونَ» (المائدة ٦٩) a farsh: «وَفي الصَّابِئِينَ الْهَمْزُ وَالصَّابِئُونَ
    // خُذْ» (460) (the user, 2027-01-01).
    if (poem == Poem.shatibiyya && !v.isUsul && _at(v) == '5:69:5') {
      return {460};
    }
    // The Durrah's «وَمِثْلِ ارْفَعْ رِسَالَاتِ حُوِّلَا» (101) (the user,
    // 2027-01-01).
    if (poem == Poem.durrah && !v.isUsul && _at(v) == '5:67:13') return {101};
    // Ya'qub's «ٱلۡأَوَّلِينَ» (المائدة ١٠٧): «حُوِّلَا مَعَ الأَوَّلِيْنَ»، its symbol
    // the last word of 101 (the user, 2027-01-01).
    if (poem == Poem.durrah && !v.isUsul && _at(v) == '5:107:13') {
      return {101, 102};
    }
    // «يُصۡرَفۡ» (الأنعام ١٦) for Ya'qub: «وَيُصْرَفْ فَسَمَّ …» (103) to its symbol
    // «حَوَى» (104) (the user, 2027-01-01).
    if (poem == Poem.durrah && !v.isUsul && _at(v) == '6:16:1') {
      return {103, 104};
    }
    // «يَحۡشُرُهُمۡ - يَقُولُ» (الأنعام ٢٢) for Ya'qub: «نَحْشُرُ الْيَا … وَالْوِلَا»
    // (103) to its symbol «حَوَى» (104) (the user, 2027-01-01).
    if (poem == Poem.durrah &&
        !v.isUsul &&
        // «وَانْصِبْ نُكَذِّبُ وَالْوِلَا» (103) «حَوَى ارْفَعْ يَكُنْ أَنِّثْ فِدًا»
        // (104) for «نُكَذِّبَ - وَنَكُونَ» (٢٧) too (the user, 2027-01-01).
        const {'6:22:1', '6:22:4', '6:27:10', '6:27:13'}.contains(_at(v))) {
      return {103, 104};
    }
    // «ٱلۡغُيُوبِ» with the kasra: «فَطِبْ صِلَا» (627) «وَضَمَّ الْغُيُوبِ
    // يَكْسِرَانِ» (628); the Durrah's «اضْمُمْ غُيُوبِ عُيُونِ مَعْ جُيُوبِ
    // شُيُوخًا فِدْ» (102) (the user, 2027-01-01).
    if (!v.isUsul && _letters(hafs).contains('غيوب')) {
      return poem == Poem.shatibiyya ? {627, 628} : {102};
    }
    // «لِلسُّحۡتِ، ٱلسُّحۡتَ»: «وَفِي كَلِمَاتِ السُّحْتِ عَمَّ نُهَى فَتًى» (617)
    // alone (the user, 2027-01-01).
    if (poem == Poem.shatibiyya &&
        RegExp(r'^[وفل]*(ال)?سحت$').hasMatch(_letters(hafs))) {
      return {617};
    }
    // «رُسۡلُنَا، سُبۡلَنَا» with the sin quiet: «أُثْقِلَا … رُسْلُنَا خُشْبُ
    // سُبْلَنَا حِمًا» (the user, 2026-12-31).
    if (poem == Poem.durrah &&
        RegExp(r'^[وفبل]*(رسل(نا|كم|هم)|سبلنا)$').hasMatch(_letters(hafs))) {
      return {74, 76};
    }
    // «وَٱلرُّجۡزَ» (المدثر ٥): «الرِّجْزَ إِذْ حَلاَ / فَضُمَّ», for every reader
    // of the Durrah (the user, 2026-11-17).
    if (poem == Poem.durrah && !v.isUsul && at == '74:5:0') return {222, 223};
    // «فَكُّ رَقَبَةٍ أَوۡ إِطۡعَٰمٞ» (البلد ١٣-١٤): «فَكُّ إِطْعَامٌ كَحَفْصٍ حُلًى
    // حَلَا» (the user, 2026-11-17).
    if (poem == Poem.durrah &&
        !v.isUsul &&
        const {'90:13:0', '90:13:1', '90:14:1'}.contains(at)) {
      return {232};
    }
    // «بِضَنِينٖ» (التكوير ٢٤): «وَضَادُ ظَنِينِ يَا» (the user, 2026-11-17).
    if (poem == Poem.durrah && !v.isUsul && at == '81:24:4') return {229};
    // «رَّبُّ ٱلۡمَشۡرِقِ» (المزمل ٩): «وَرَبُّ اخْفِضْ حَوَى» (the user,
    // 2026-11-17).
    if (poem == Poem.durrah && !v.isUsul && at == '73:9:0') return {222};
    // «وَوَلَدُهُۥٓ» (نوح ٢١): «وَفُزْ وَلَدًا لاَ نُوْحَ فَافْتَحْ», Abu Ja'far's
    // fatha and Khalaf al-'Ashir's «لا نوح»; «قَالَ إِنَّمَآ» (الجن ٢٠):
    // «وَقُلْ إِنَّمَا أَلَا / وَقَالَ فَتًى» (the user, 2026-11-17).
    if (poem == Poem.durrah &&
        !v.isUsul &&
        const {'abu_jafar', 'khalaf'}.contains(qiraaOf(v.riwayaId).id)) {
      if (at == '71:21:10') return {156};
      if (at == '72:20:0') return {221, 222};
    }
    // Abu Ja'far's «وَإِنَّ» doubled: «إِنْ كُلاًّ اتْلُ مُثَقِّلَا»; his «وَزُلُفٗا»:
    // «وَخِفُّ الْكُلِّ فُقْ زُلَفَا أَلَا».
    if (poem == Poem.durrah && qiraaOf(v.riwayaId).id == 'abu_jafar') {
      if (at == '11:111:0') return {133};
      if (at == '11:114:4') return {134};
      // «يَتَّبِعُوكُمۡ، يَتَّبِعُهُمُ» shaddaed, as Hafs: «نَكِدًا أَلاَ افْـ /
      // تَحَنْ يَقْتُلُوا مَعْ يَتْبَعُ اشْدُدْ».
      if ((at == '7:193:5' || at == '26:224:1') && !v.isUsul) return {115};
      // «ٱلۡمَيِّتِ» shaddaed, as Hafs (آل عمران ٢٧، الأنعام ٩٥، يونس ٣١، الروم
      // ١٩): «وَاشْدُدَنْ مَيْتَهْ وَمَيْتًا أُدْ وَالانْعَامُ حُلِّلَا / وَفِي
      // حُجُرَاتٍ طُلْ وَفِي الْمَيْتِ حُزْ».
      if (!v.isUsul && RegExp(r'^(ال)?ميت$').hasMatch(_letters(v.text))) {
        return {71, 72};
      }
      // «بِشِهَابِ» and «سَبَإٖ», the tanween Ya'qub's: «وَنَوِّنْ سَبَأْ شِهَا /
      // بِ حُزْ».
      if (const {'27:7:12', '27:22:11', '34:15:2'}.contains(at) && !v.isUsul) {
        return {174};
      }
      // «لِيُذِيقَهُم» (الروم ٤١) with the ya, as Hafs: «يُذِيْقَهُمُ نُوْنٌ يَعِيْ».
      if (at == '30:41:9' && !v.isUsul) return {179};
      // «وَيَتَّخِذُهَا» (لقمان ٦) with the damma, the nasb Ya'qub's: «وَيَتْـ /
      // ـتَخِذْ حُزْ».
      if (at == '31:6:12' && !v.isUsul) return {180};
      // «نِعَمَهُۥ» (لقمان ٢٠) the plural, as Hafs: «نِعْمَةً حَلَا».
      if (at == '31:20:14' && !v.isUsul) return {180};
      // «تُوعَدُونَ» (ص ٥٣) with the ta, as Hafs: «وَحُزْ يُوْعَدُوا خَاطِبْ».
      if (at == '38:53:2' && !v.isUsul) return {197};
      // «إِنَّمَا أَنَا۠ نَذِيرٞ» (ص ٧٠) with the kasra: «وَأُدْ كَسْرَ أَنَّمَا».
      if (at == '38:70:4' && !v.isUsul) return {197};
      // «يَدۡعُونَ» (غافر ٢٠) with the ya, as Hafs: «يَدْعُو اتْلُ».
      if (at == '40:20:4' && !v.isUsul) return {198};
      // «دِينَكُمُۥ وَأَن» (غافر ٢٦) with the waw: «أَوْ أَنْ وَقَلْبِ لَا»; and
      // «يُظۡهِرَ … ٱلۡفَسَادَ» as Hafs: «… تُنَوِّنْهُ وَاقْطَعِ ادْخُلُوا حُمْ».
      if ((at == '40:26:11' || at == '40:26:12') && !v.isUsul) return {198};
      if ((at == '40:26:14' || at == '40:26:17') && !v.isUsul) return {199};
      // «وَصَدَّ» (غافر ٣٧) with the fatha, the damma Ya'qub's: «صَدَّ اضْمُمَنْ حَلَا».
      if (at == '40:37:14' && !v.isUsul) return {137};
      // «يُدۡخَلُونَ» (غافر ٤٠) unnamed of its doer: «وَيَدْ / خُلُوا سَمِّ طِبْ
      // جَهِّلْ كَطَوْلٍ وَكَافَ الَا».
      if (at == '40:40:17' && !v.isUsul) return {97};
      // «سَيُدۡخَلُونَ» (غافر ٦٠): «سَيَدْخُلُو / نَ جَهِّلْ أَلاَ طِبْ»; «شُيُوخٗا»
      // (غافر ٦٧) with the damma, as Hafs: «اضْمُمْ … شُيُوخًا فِدْ».
      if (at == '40:60:10' && !v.isUsul) return {199};
      if (at == '40:67:19' && !v.isUsul) return {102};
      // «تَكَادُ» (الشورى ٥) with the ta, as Hafs: «يَكَادُ أَنْ / نِثِ».
      if (at == '42:5:0' && !v.isUsul) return {156};
      // «يُبَشِّرُ» (الشورى ٢٣) doubled, as Hafs: «يُبَشِّرُ فِي حِمًى».
      if (at == '42:23:2' && !v.isUsul) return {201};
      // «يَصُدُّونَ» (الزخرف ٥٧): «ضُمَّ يَصِدُّ فُقْ».
      if (at == '43:57:8' && !v.isUsul) return {203};
      // «تُرۡجَعُونَ» (الزخرف ٨٥) as Hafs, beside Ruways's ya: «وَطِبْ يَرْجِعُونَ».
      if (at == '43:85:12' && !v.isUsul) return {204};
      // «عَسَيۡتُمۡ» (البقرة ٢٤٦، محمد ٢٢) with the fatha, as Hafs: «عَسِيْتُ افْتَحِ
      // اذْ».
      if ((at == '2:246:23' || at == '47:22:1') && !v.isUsul) return {82};
      // «يُسُرٗا» (الذاريات ٣) with the damma: «وَالْعُسْرُ وَالْيُسْرُ أُثْقِلَا».
      if (at == '51:3:1' && !v.isUsul) return {74};
      // «عُسۡرٖ يُسۡرٗا» (الطلاق ٧) with the damma: «وَالْعُسْرُ وَالْيُسْرُ أُثْقِلَا».
      if (at == '65:7:23' && !v.isUsul) return {74};
      // «يُبَدِّلَهُ» (التحريم ٥) doubled: «كُلَّ يُبْدِلَ خِفَّ حُطْ».
      if ((at == '66:5:5' || at == '68:32:3') && !v.isUsul) return {151};
      // «تُؤۡمِنُونَ، تَذَكَّرُونَ» (الحاقة ٤١، ٤٢) with the ta: «وَحُطْ يُؤْمِنُوا يَذَّكَّرُوا».
      if ((at == '69:41:6' || at == '69:42:5') && !v.isUsul) return {220};
      // «وَنُحَاسٞ» (الرحمن ٣٥) raised, as Hafs: «نُحَاسٌ طَوَى».
      if (at == '55:35:5' && !v.isUsul) return {213};
      // «تَكُونُ» (المجادلة ٧) and «تَكُونَ دُولَةٌۢ» (الحشر ٧): «أَنِّثْ مَعًا يَكُو / نُ دُوْلَةٌ اِذْ رَفْعٌ».
      if (at == '58:7:12' && !v.isUsul) return {216};
      // «ٱلنَّشۡأَةَ» (العنكبوت ٢٠، النجم ٤٧، الواقعة ٦٢) as Hafs: «وَنَشْـأَةً حَافِظٌ».
      if (const {'29:20:11', '53:47:2', '56:62:2'}.contains(at) && !v.isUsul) {
        return {177};
      }
      // «لَٰكِنَّ ٱلَّذِينَ» (آل عمران ١٩٨، الزمر ٢٠): «وَشَدِّدْ لَكِنِ الَّذْ مَعًا أَلَا».
      if ((at == '3:198:0' || at == '39:20:0') && !v.isUsul) return {93};
      // «أَمَّنۡ» (الزمر ٩) doubled, as Hafs: «أَمَنْ شَدِّدِ اعْلَمْ فِدْ».
      if (at == '39:9:0' && !v.isUsul) return {197};
      // «ٱصۡطَفَى» (الصافات ١٥٣) with a hamzat al-wasl: «وَصْلُ اصْطَفَى أَصْلُهُ
      // اعْتَلَا».
      if (at == '37:153:0' && !v.isUsul) return {195};
      // «ٱللَّهُ رَبُّكُمۡ وَرَبُّ» (الصافات ١٢٦) raised: «وَاللهُ رَبُّ انْصِبَنْ حَلَا /
      // وَرَبُّ … أُدْ».
      if (const {'37:126:0', '37:126:1', '37:126:2'}.contains(at) &&
          !v.isUsul) {
        return {194, 195};
      }
      // «أَوۡ ءَابَآؤُنَا» (الصافات ١٧، الواقعة ٤٨): «وَاسْكِنَنْ أَوْ أُدْ».
      if ((at == '37:17:0' || at == '56:48:0') && !v.isUsul) return {193};
      // «نَنكُسۡهُ» (يس ٦٨): «نَنْكُسِ افْتَحْ ضُمَّ خَفِّفْ فِدًا».
      if (at == '36:68:2' && !v.isUsul) return {192};
      // Ya'qub's «يُؤۡتِ» (البقرة ٢٦٩): «وَبِالْيَاءِ إِنْ تُحْذَفْ لِسَاكِنِهِ حَلَا / كَتُغْنِ
      // النُّذُرْ مَنْ يُؤْتَ وَاكْسِرْ» (50، 51) (the user, 2026-12-16).
      if (at == '2:269:5' && !v.isUsul) return {50, 51};
      // «فَلَا تُذۡهِبۡ نَفۡسَكَ» (فاطر ٨): «تَذْهَبْ فَضُمَّ اكْسِرَنْ أَلَا / لَهُ
      // نَفْسُكَ انْصِبْ».
      if (at == '35:8:16' && !v.isUsul) return {187, 188};
      // «مِنسَاتَهُۥ» (سبأ ١٤), its hamza an alif: «وَمِنْسَأْتَهْ حَمَى الْهَمْزَ
      // فَاتِحًا».
      if (at == '34:14:12') return {184};
      // «مُعَٰجِزِينَ» (الحج ٥١، سبأ ٥ و٣٨) with the alif, as Hafs: «وَمُعَاجِزِيْنَ
      // بِالْمَدِّ حُلِّلَا».
      if (const {'22:51:4', '34:5:4', '34:38:4'}.contains(at) && !v.isUsul) {
        return {165};
      }
      // «أُذُن» doubled, as Hafs: «وَالْعُسْرُ وَالْيُسْرُ أُثْقِلَا / وَالاذْنُ».
      if (_udhun.contains(at) && !v.isUsul) return {74, 75};
      // «إِنَّكَ لَأَنتَ يُوسُفُ» (يوسف ٩٠) on the khabar: «وَإِنَّكْ لأَنْتَ أُدْ».
      if (at == '12:90:1') return {24};
      // «لِأَهَبَ» (مريم ١٩) with its hamza: «وَالْهَمْزُ فِي لأَهَبْ أَلاَ».
      if (at == '19:19:5') return {153};
      // «وَرِيًّا» (مريم ٧٤), its quiet hamza made a ya: «وَأَبْدِلَنْ إِذَنْ غَيْرَ
      // أَنْبِئْهُمْ وَنَبِّئْهُمْ فَلَا».
      if (at == '19:74:8') return {28};
      // «فَيَسۡحَتَكُم» (طه ٦١), its ya and ha opened: «وَطُولًا فَيَسْحَتَ ضُمَّ
      // اكْسِرْ».
      if (at == '20:61:9') return {158};
      // «لِتُحۡصِنَكُم» (الأنبياء ٨٠) with the ta, as Hafs: «وَطِبْ نُوْنَ يُحْصِنْ
      // أَنِّثاً أُدْ».
      if (at == '21:80:4' && !v.isUsul) return {162};
      // «يَتَأَلَّ» (النور ٢٢) for «يَأۡتَلِ»: «وَلاَ يَتَأَلَّ اعْلَمْ».
      if (at == '24:22:1') return {170};
      // «أَرۡجِهِ» (الأعراف ١١١، الشعراء ٣٦): Ibn Wardan's kasra short, Ibn
      // Jammaz's with its silah: «وَبِالْقَصْرِ طُفْ وَأَرْ / جِهِ بِنْ وَأَشْبِعْ جُدْ».
      if ((at == '7:111:1' || at == '26:36:1') && !v.isUsul) return {20};
      // «وَيَتَّقِهِ» (النور ٥٢): Ibn Jammaz's silah, Ibn Wardan's sukun:
      // «كَيَتَّقْهِ وَامْدُدْ جُدْ وَسَكِّنْ بِهِ».
      if (at == '24:52:6') return {19};
      // «يَحۡسَبُ» and its like opened, as Hafs: «وَمَيْسَرَةِ افْتَحَاً / كَيَحْسَبُ
      // أُدْ».
      if (_yahsibu.contains(at) && !v.isUsul) return {83};
      // «بُيُوت» with the ba joined, as Hafs: «بُيُوتَ اضْمُمًا».
      if (_buyut.contains(at) && !v.isUsul) return {77};
      // «رَبُّ» (الأنبياء ١١٢) and «وَرَبَـَٔتۡ» (الحج ٥، فصلت ٣٩): «وَبَا رَبِّ
      // ضُمَّ اهْمِزْ مَعًا رَبَأَتْ أَتَى».
      if (const {'21:112:1', '22:5:63', '41:39:11'}.contains(at)) return {164};
      // «مِن تَحۡتِهَآ» (مريم ٢٤): «وَمَنْ تَحْتَهَا اكْسِرِ اخْـ / ـفِضًا يَعْلُ».
      if (at == '19:24:1' || at == '19:24:2') return {154};
      // «وَلَنَجۡزِيَنَّ» (النحل ٩٦) with the nun: «لِيَجْزِيَ نُونٌ اِذْ».
      if (at == '16:96:7') return {143};
      // «وَيُخۡرَجُ» (الإسراء ١٣): «نخْرِجُ انْجَلَا» at the end of the one,
      // «حَوَى الْيَا وَضُمَّ افْتَحْ أَلاَ» at the start of the next.
      if (at == '17:13:6') return {143, 144};
      // «خَطَـًٔا» (الإسراء ٣١): «وَقُلْ خَطَأً أَتَى».
      if (at == '17:31:11') return {145};
      // «ٱللَّهُ ٱلَّذِي» (إبراهيم ٢) in the raf': «وَطِبْ رَفْعَ أَللهِ ابْتِدَاءً».
      if (at == '14:2:0') return {138};
      // «ٱلۡأُكُلِ» (الرعد ٤) and «رُعُبٗا» (الكهف ١٨) with the damma: «أُثْقِلَا / وَالاذْنُ وَسُحْقًا
      // الاُكْلُ إِذْ».
      // «رُحُمٗا» (الكهف ٨١): «شُغْلِ رُحْمًا حَوَى الْعُلَا».
      if (at == '13:4:20' || at == '18:18:21' || at == '18:81:8') {
        return {74, 75};
      }
      // «عُسُرٗا» (الكهف ٧٣): «وَالْعُسْرُ وَالْيُسْرُ أُثْقِلَا».
      // «يُسُرٗا» (الكهف ٨٨) too.
      if (at == '18:73:9' || at == '18:88:12') return {74};
      // «ثَمَرٞ» and «بِثَمَرِهِۦ» (الكهف ٣٤، ٤٢) open: «كَثُمْرِهِ بِضَمَّيْ طُوىً
      // فَتْحَا اتْلُ».
      if (at == '18:34:2' || at == '18:42:1') return {148};
      // «يَرۡجِعُ ٱلۡأَمۡرُ» (هود ١٢٣): «وَيُرْجَعُ كَيْفَ جَا / إِذَا كَانَ لِلأُخْرَى
      // فَسَمِّ» and «وَالامْرُ اتْلُ».
      if (at == '11:123:5') return {63, 64};
      // «يَٰٓأَبَتَ» with its ta open, wherever it comes: «وَيَا أَبَتِ افْتَحْ أُدْ».
      if (!v.isUsul && v.text.contains('أَبَتَ')) return {136};
    }
    // Khalaf's «وَسَلۡ، فَسَلِ، وَسَلُواْ» wherever they come: «وَسَلْ مَعْ فَسَلْ فَشَا».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'khalaf' &&
        v.description == 'بفتح السين وحذف الهمزة') {
      return {37};
    }
    // Khalaf's «تَحۡسِبَنَّ» (الأنفال ٥٩) with the ta, Abu Ja'far's with the ya
    // as Hafs's: «وَيَحْسَبْ أُدْ وَخَاطَبَ فَاعْتَلَا».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'khalaf' &&
        at == '8:59:1') {
      return {119};
    }
    // Abu Ja'far's «ٱثۡنَآ عۡشَرَ» (التوبة ٣٦)، «أَحَدَ عۡشَرَ» (يوسف ٤)، «تِسۡعَةَ عۡشَرَ»
    // (المدثر ٣٠): «وَعَيْنَ عَشَرْ أَلَا» at the end
    // of the one, «فَسَكِّنْ جَمِيْعًا وَامْدُدْ اثْنَا» at the start of the next.
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        const {'9:36:5', '12:4:8', '74:30:2'}.contains(at)) {
      return {122, 123};
    }
    // Abu Ja'far's «يُقَتِّلُونَ» (الأعراف ١٤١) with the shadda, as Hafs:
    // «أَلَا افْـتَحَنْ يَقْتُلُوا مَعْ يَتْبَعُ اشْدُدْ».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        at == '7:141:8') {
      return {115};
    }
    // Abu Ja'far's «يَبۡطُشُونَ» (الأعراف ١٩٥، القصص ١٩، الدخان ١٦): «ضُمَّ طَا
    // يَبْطِشُ اسْجِلَا».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        const {'7:195:7', '28:19:4', '44:16:1'}.contains(at)) {
      return {117};
    }
    // Abu Ja'far's «يَتَّبِعُوكُمۡ» (الأعراف ١٩٣) doubled, as Hafs's: «مَعْ
    // يَتْبَعُ اشْدُدْ»; his mim's silah keeps its own verse.
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        !v.isUsul &&
        at == '7:193:5') {
      return {115};
    }
    // Abu Ja'far's «أَنَا۠» before a broken hamza short, as Hafs's (الأعراف
    // ١٨٨، الشعراء ١١٥، الأحقاف ٩): «وَقَصْرَ أَنَا مَعْ كَسْرٍ اعْلَمْ».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        const {'7:188:22', '26:115:1', '46:9:20'}.contains(at)) {
      return {118};
    }
    // Abu Ja'far's «وَسۡـَٔلۡهُمۡ» (الأعراف ١٦٣) with its hamza: the naql is
    // Khalaf's alone, «وَسَلْ مَعْ فَسَلْ فَشَا».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        at == '7:163:0') {
      return {37};
    }
    // Abu Ja'far's «خَطِيٓـَٰٔتُكُمۡ» (الأعراف ١٦١): «تُغْفَرْ خَطِيْئَاتُ حُمِّلَا
    // / كَوَرْشٍ».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        at == '7:161:17') {
      return {116, 117};
    }
    // «وَٰعَدۡنَا» (البقرة ٥١، الأعراف ١٤٢، طه ٨٠): Abu Ja'far's without the
    // alif, «وَعَدْنَا اتْلُ»; Qalun's and Ibn Kathir's with it, «وَعَدْنَا
    // جَمِيعًا دُونَ مَا أَلِفٍ حَلَا».
    if (const {'2:51:1', '7:142:0', '20:80:6'}.contains(at)) {
      if (poem == Poem.durrah && qiraaOf(v.riwayaId).id == 'abu_jafar') {
        return {66};
      }
      if (poem == Poem.shatibiyya &&
          const {'qalun', 'bazzi', 'qunbul'}.contains(v.riwayaId)) {
        return {453};
      }
    }
    // Abu Ja'far's «بَصۡطَةٗ» (الأعراف ٦٩): «وَيَبْصُطْ بَصْطَةَ الْخَلْقِ يُعْتَلَا».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        v.surah == 7 &&
        v.ayah == 69 &&
        v.word == 21) {
      return {81};
    }
    // Abu Ja'far's «كَهَيَّةِ» (آل عمران ٤٩، المائدة ١١٠): «وَجُزْءًا ادْغِمْ كَهَيْئَهْ».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        const {
          '3:49:15',
          '5:110:30',
        }.contains('${v.surah}:${v.ayah}:${v.word}')) {
      return {33};
    }
    // Abu Ja'far's «وَمَحْيَآيْ» (الأنعام ١٦٢): «وَغَيْرَ مَحْيَايَ».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        v.surah == 6 &&
        v.ayah == 162 &&
        v.word == 4) {
      return {53};
    }
    if (poem == Poem.shatibiyya && _hisad(v)) return {675, 676};
    // «أُكْلُهُۥ» (الأنعام ١٤١) of Nafi' and Ibn Kathir: «ضَمَّ الاِسْكَانَ صِفْ وَحَيْثُمَا
    // أُكْلُهَا ذِكْرًا وَفي الْغَيْرِ ذُو حُلَا».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'warsh', 'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        v.surah == 6 &&
        v.ayah == 141 &&
        v.word == 10) {
      return {524};
    }
    // Ibn Kathir's «فَمُسۡتَقِرّٞ» (الأنعام ٩٨): «وَاكْسِرْ بِمُسْتَقَرْ رِ الْقَافَ حَقًّا».
    if (poem == Poem.shatibiyya &&
        qiraaOf(v.riwayaId).id == 'ibn_kathir' &&
        v.surah == 6 &&
        v.ayah == 98 &&
        v.word == 6) {
      return {656};
    }
    // Abu Ja'far's «يُنَجِّيكُم» (الأنعام ٦٣، ٦٤): «يُنْجِي فَثَقِّلَا بِثَانٍ أَتَى
    // وَالْخِفَّ فِي الْكُلِّ حُزْ».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        v.surah == 6 &&
        (v.ayah == 63 || v.ayah == 64) &&
        v.word == 2) {
      return {106, 107};
    }
    // Abu Ja'far's «فَإِنَّهُۥ» (الأنعام ٥٤): «وَحُزْ فَتْحَ إِنَّهْ مَعْ فَإِنَّهْ».
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        v.surah == 6 &&
        v.ayah == 54 &&
        v.word == 24) {
      return {106};
    }
    // «إِنَّهُۥ مَنۡ عَمِلَ» and «فَإِنَّهُۥ» (الأنعام ٥٤): «وَإِنَّ بِفَتْحٍ عَمَّ
    // نَصْرًا وَبَعْدُ كَمْ نَمَا».
    if (poem == Poem.shatibiyya &&
        v.surah == 6 &&
        v.ayah == 54 &&
        (v.word == 13 || v.word == 24)) {
      return {641};
    }
    // «وَيَحْذِفُ مُسْتَهْزُونَ وَالْبَابَ»: his bab, before what the book quotes.
    final hamzaBab = _abuJafarHamzaBab(poem, v);
    if (hamzaBab.isNotEmpty) return hamzaBab;
    // The ya of the speaker before a hamza with a damma: «وَعَشْرٌ يَلِيهَا الْهَمْزُ
    // بِالضَّمِّ مُشْكِلًا فَعَنْ نَافِعٍ فَافْتَحْ»; Abu Ja'far: «كَقَالُونَ أُدْ».
    if (v.rule == 'ya_idafa' &&
        const {
          '3:36:17',
          '5:29:0',
          '5:115:9',
          '6:14:13',
          '7:156:12',
          '11:54:8',
          '12:59:11',
          '28:27:1',
          '39:11:1',
        }.contains('${v.surah}:${v.ayah}:${v.word}')) {
      // Warsh too, Nafi''s other; Abu 'Amr's quiet ya by them (the user,
      // 2026-12-02).
      if (poem == Poem.shatibiyya &&
          const {
            'qalun',
            'warsh',
            'duri_abuamr',
            'susi',
          }.contains(v.riwayaId)) {
        return {405, 406};
      }
      if (poem == Poem.durrah && qiraaOf(v.riwayaId).id == 'abu_jafar') {
        return {52};
      }
    }
    // Ibn Kathir's «يُنزِلَ» and its like: «وَيُنْزِلُ خَفِّفْهُ وَتُنْزِلُ مِثْلُهُ
    // وَنُنْزِلُ حَقٌّ»; of الأنعام with its own, and «يُنْزِلُ الْغَيْثَ».
    // Abu 'Amr's as well, «حَقٌّ» (the user, 2026-11-28); his of الإسراء
    // with «وَخُفِّفَ لِلْبَصْرِيْ بِسُبْحَانَ».
    if (poem == Poem.shatibiyya &&
        (const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
                const {
                  'بإسكان النون وتخفيف الزاي',
                  'بإسكان النون وكسر الزاي وتخفيفها',
                }.contains(v.description) ||
            const {'duri_abuamr', 'susi'}.contains(v.riwayaId) &&
                RegExp('تخفيف الزاي|الزاي مخففة').hasMatch(v.description)) &&
        RegExp('^[وفل]*[يتن]نزل').hasMatch(_letters(v.text))) {
      if (v.surah == 6 && v.ayah == 37 || v.surah == 17) return {468, 469};
      if (v.surah == 31 && v.ayah == 34 || v.surah == 42 && v.ayah == 28) {
        return {470};
      }
      return {468};
    }
    // «طَٰٓئِرَۢا»: «وَفِي طَائِرًا طَيْرًا بِهَا وَعُقُودِهَا خُصُوصًا»; and Abu
    // Ja'far's, with «ٱلطَّٰٓئِرِ»: «قُلِ الطَّائِرِ اتْلُ طَائِرًا حُزْ».
    if (poem == Poem.shatibiyya &&
        const {'qalun', 'warsh'}.contains(v.riwayaId) &&
        const {'3:49:20', '5:110:36'}.contains(at)) {
      return {558};
    }
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        const {'3:49:16', '3:49:20', '5:110:31', '5:110:36'}.contains(at)) {
      return {87};
    }
    if (_nafiUdhn(poem, v)) return {617};
    if (_ibnKathirQuran(poem, v, hafs)) return {502};
    if (_abuJafarMinAjli(poem, v)) return {100};
    if (_abuJafarMuminan(poem, v)) return {96};
    if (_abuJafarAmani(poem, v, hafs)) return {66};
    if (_abuJafarSakinHa(poem, v)) return {18};
    if (_haAntum(poem, v)) return {559};
    if (_firstSakinOfSilah(poem, v)) return {495};
    if (_abuJafarFirstSakin(poem, v)) return {72, 73};
    if (_abuJafarYuzlamun(poem, v, hafs)) return {96};
    if (_abuJafarYadurrukum(poem, v)) return {88};
    if (_abuJafarKaayin(poem, v)) return {34};
    if (_abuJafarYahzun(poem, v, hafs)) return {91};
    if (poem == Poem.durrah &&
        qiraaOf(v.riwayaId).id == 'abu_jafar' &&
        v.rule == 'ha_antum') {
      return {33, 34};
    }
    if (poem == Poem.durrah &&
        v.riwayaId == 'ibn_wardan' &&
        v.rule == 'naql' &&
        _letters(v.text) == 'مل') {
      return {36};
    }
    if (poem == Poem.shatibiyya) {
      if (v.surah == 4 && v.ayah == 24 && v.word == 10) return {597};
      if (v.surah == 3 && v.ayah == 146 && v.word == 3) return {571};
      if (_qalunTawrat(v)) return {546};
      if (const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
          v.rule == 'ha_antum' &&
          v.surah == 3 &&
          v.ayah == 73) {
        return {188};
      }
      if (const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
          _ibnAmirQuttilu(v)) {
        return {576, 577};
      }
    }
    return const {};
  }

  Set<int> _ruleVerses(Poem poem, Variant v, [String hafs = '']) {
    final reviewed = _reviewedVerses(poem, v, hafs);
    if (reviewed.isNotEmpty) return reviewed;
    final yaqub = _yaqubShatibiyya(v);
    if (yaqub != null) return yaqub;
    final sirat = _sirat(poem, v);
    if (sirat.isNotEmpty) return sirat;
    final hamzaBab = _abuJafarHamzaBab(poem, v);
    if (hamzaBab.isNotEmpty) return hamzaBab;
    // Ibn Kathir's «ءَا۬ن» (٧٣): «وَفِي آلِ عِمْرَانٍ عَنِ ابْنِ كَثِيرِهِمْ يُشَفَّعُ
    // أَنْ يُؤْتَى».
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        v.rule == 'ha_antum' &&
        v.surah == 3 &&
        v.ayah == 73) {
      return {188};
    }
    // «وَأُحِلَّ» (النساء ٢٤): «وَضَمٌّ وَكَسْرٌ فِي أَحَلَّ صِحَابُهُ وُجُوهٌ».
    if (poem == Poem.shatibiyya &&
        v.surah == 4 &&
        v.ayah == 24 &&
        v.word == 10) {
      return {597};
    }
    // «وَلَا يُظۡلَمُونَ» (النساء ٧٧): «وَلَا يُظْلَمُوا أُدْ يَا».
    if (_abuJafarYuzlamun(poem, v, hafs)) return {96};
    if (_ibnKathirQuran(poem, v, hafs)) return {502};
    if (_abuJafarMinAjli(poem, v)) return {100};
    if (_firstSakinOfSilah(poem, v)) return {495};
    if (_abuJafarFirstSakin(poem, v)) return {72, 73};
    if (_abuJafarAmani(poem, v, hafs)) return {66};
    if (_abuJafarSakinHa(poem, v)) return {18};
    if (_haAntum(poem, v)) return {559};
    if (_abuJafarMuminan(poem, v)) return {96};
    if (_abuJafarYadurrukum(poem, v)) return {88};
    if (_abuJafarKaayin(poem, v)) return {34};
    if (_abuJafarYahzun(poem, v, hafs)) return {91};
    // «قَٰتَلَ» (آل عمران ١٤٦), for all who read it either way: «وَقَاتَلَ بَعْدَهُ
    // يُمَدُّ وَفَتْحُ الضَّمِّ وَالْكَسْرِ ذُو وِلَا».
    if (poem == Poem.shatibiyya &&
        v.surah == 3 &&
        v.ayah == 146 &&
        v.word == 3) {
      return {571};
    }
    final israil = _abuJafarIsrail(poem, v);
    if (israil.isNotEmpty) return israil;
    if (_nansaha(poem, v)) return {475};
    if (_innaQuwwa(poem, v)) return {70};
    if (_abuJafarYahsab(poem, v)) return {83};
    final yaghfir = _yaghfirYuadhib(poem, v);
    if (yaghfir.isNotEmpty) return yaghfir;
    final bazziTa = _bazziTa(poem, v);
    if (bazziTa.isNotEmpty) return bazziTa;
    final huwa = _abuJafarHuwa(poem, v);
    if (huwa.isNotEmpty) return huwa;
    // Ibn Wardan's naql of «ٱلۡـَٰٔنَ», and of Yunus's «ءَآلۡـَٰٔنَ»: «وَلاَ
    // نَقْلَ إِلاَّ الآنَ مَعْ يُوْنُسٍ بَدَا».
    if (poem == Poem.durrah &&
        v.riwayaId == 'ibn_wardan' &&
        const {'naql', 'hamza_wasl'}.contains(v.rule) &&
        RegExp(r'^مل$|لا?ن$').hasMatch(_letters(v.text))) {
      return {36};
    }
    if (poem == Poem.shatibiyya && _idghamDhal(v, hafs)) return {283};
    if (poem == Poem.shatibiyya && _idghamQad(v, hafs)) return {262, 263};
    if (poem == Poem.shatibiyya && _idghamTa(v, hafs)) return {266, 267};
    if (poem == Poem.shatibiyya && _idghamIdh(v, hafs)) return {259, 260, 261};
    if (poem == Poem.shatibiyya && _idghamHalBal(v, hafs)) {
      return {270, 271, 272, 273};
    }
    if (poem == Poem.shatibiyya && _idghamLabith(v, hafs)) return {282};
    // Khalaf's idgham of the nun and the tanween in the waw and the ya
    // without the ghunna: «وَفِي الْوَاوِ وَالْيَا دُونَهَا خَلَفٌ تَلَا» (the
    // user, 2026-11-20).
    if (poem == Poem.shatibiyya && v.rule == 'idgham_bila_ghunna') {
      return {287};
    }
    if (poem == Poem.shatibiyya && _hamzaSirat(v, hafs).isNotEmpty) {
      return _hamzaSirat(v, hafs);
    }
    if (poem == Poem.shatibiyya && _raaaAnam(v, hafs).isNotEmpty) {
      return _raaaAnam(v, hafs);
    }
    final nafi = _nafiHamza(poem, v);
    if (nafi.isNotEmpty) return nafi;
    // Al-Bazzi's «فَلِمَهۡ» and the four with it: «وَفِيمَهْ وَمِمَّهْ قِفْ وَعَمَّهْ
    // لِمَهْ بِمَهْ بِخُلْفٍ عَنِ الْبَزِّيِّ».
    if (poem == Poem.shatibiyya &&
        v.riwayaId == 'bazzi' &&
        v.rule == 'ha_sakt') {
      return {386};
    }
    final d = v.shownDescription;
    if (poem == Poem.shatibiyya && _anaWasl(v)) return {521};
    if (poem == Poem.shatibiyya && (_araayta(v) || _kisaiAraita(v))) {
      return {638};
    }
    if (poem == Poem.durrah) {
      // Abu Ja'far's sakt on each letter that opens a sura: «حُرُوفَ
      // التَّهَجِّي افْصِلْ بِسَكْتٍ كَحَا أَلِفْ».
      if (v.rule == 'fawatih') return {62};
      // His ikhfa of the nun before kha and ghayn: «وَبِخَا وَغَيْنِ الاِخْفَا
      // سِوَى يُنْغِضْ يَكُنْ مُنْخَنِقْ أَلَا».
      if (v.rule == 'ikhfa') return {42};
      // 14:2 Ruways's «ٱللَّهُ» when starting: «وَطِبْ رَفْعَ أَللهِ ابْتِدَاءً».
      if (v.riwayaId == 'ruways' && v.surah == 14 && v.ayah == 2) {
        if (v.word == 0) return {138};
      }
      // 28:82 Ya'qub stops on the kaf of وَيۡكَأَنَّ as Abu Amr:
      // «...مَعْ وَيْكَأَنَّهْ وَيْكَأَنَّ كَذَا تَلَا».
      if (const {'ruways', 'rawh'}.contains(v.riwayaId) &&
          v.rule == 'rasm_stop' &&
          v.surah == 28 &&
          v.ayah == 82) {
        return {51};
      }
      // 28:34 «وَيُصَدِّقْ فِه»: the book's entry begins two words before.
      if (const {'ruways', 'rawh'}.contains(v.riwayaId) &&
          v.surah == 28 &&
          v.ayah == 34 &&
          v.word == 9) {
        return {176};
      }
      // «بِيَدِهِ» shortened by Ruways: «وَفِي يَدِهِ اقْصُرْ طُلْ» (21) alone (the
      // user, 2026-12-16).
      if (const {'ruways', 'rawh'}.contains(v.riwayaId) &&
          v.rule == 'ha_silah' &&
          _letters(v.text).contains('يده')) {
        return {21};
      }
      if (const {'ruways', 'rawh'}.contains(v.riwayaId)) {
        final specific = switch (v.rule) {
          'ishmam' when v.riwayaId == 'ruways' => <int>{62, 63},
          'ha_damir' => <int>{11, 12},
          'mim_jam' => <int>{13},
          'madd_munfasil' || 'madd_muttasil' => <int>{22},
          'imala' || 'fath' => <int>{44, 45},
          'ha_silah' || 'ha_kinaya' => <int>{18, 19, 20, 21},
          'no_sakt' => <int>{37},
          'naql' when v.surah == 55 && v.ayah == 54 => <int>{37},
          'idgham_saghir' when v.surah == 36 || v.surah == 68 => <int>{41},
          'idgham_saghir' => <int>{40},
          'idgham_kabir' when v.surah == 27 => <int>{15, 16},
          'idgham_kabir' => <int>{14, 15},
          _ => <int>{},
        };
        if (specific.isNotEmpty) return specific;
      }
      return switch (v.rule) {
        'tasheel_word' => {23},
        'tasheel_pair' || 'ibdal_waw' || 'ibdal_ya' => {27},
        'silah' when d.contains('ميم الجمع') => {13},
        _ => {},
      };
    }
    if (poem == Poem.shatibiyya &&
        const {
          'qalun',
          'bazzi',
          'qunbul',
          'duri_abuamr',
          'susi',
        }.contains(v.riwayaId)) {
      final ibnKathir = const {'bazzi', 'qunbul'}.contains(v.riwayaId);
      final abuAmr = const {'duri_abuamr', 'susi'}.contains(v.riwayaId);
      // The separated madd shortened: «فَإِنْ يَنْفَصِلْ فَالْقَصْرَ بَادِرْهُ
      // طَالِباً بِخُلْفِهِماَ يُرْوِيكَ دَرًّا» (169) after its 168.
      if (v.rule.isEmpty && v.description == 'بالقصر') return {168, 169};
      // Ibn Kathir's silah of the ha after a quiet letter: «وَمَا قَبْلَهُ
      // التَّسْكِينُ لاِبْنِ كَثِيرِهِمْ».
      if (ibnKathir && v.rule == 'ha_kinaya' && d.startsWith('بصلة الهاء')) {
        return {158, 159};
      }
      final plain = hafs.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '');
      switch (v.rule) {
        case 'tasheel_word':
          if (!RegExp('^(بتسهيل|بوجهين: تسهيل) الهمزة الثانية')
              .hasMatch(v.description)) {
            break;
          }
          // «وَآئِمَّةً ... وَسَهِّلْ سَمَا وَصْفاً» (199).
          if (plain.contains('أئمة')) return {183, 199};
          // Three hamzas, no madd between them: «وَلاَ مَدَّ بَيْنَ الْهَمْزَتَيْنِ
          // هُنَا وَلاَ بِحَيْثُ ثَلاَثٌ يَتَّفِقْنَ» (194).
          if (plain.contains('ءآلهت') || plain.contains('أآلهت')) {
            return {183, 194};
          }
          if (ibnKathir || !v.description.contains('مع الإدخال')) return {183};
          // The idkhal of Qalun and Abu Amr: «وَمَدُّكَ قَبْلَ الْفَتْحِ وَالْكَسْرِ
          // حُجَّةٌ بِهَا لُذُّ» (196); before the damma «لَبَّى حَبِيبُهُ
          // بِخُلْفهِمَا بَرَّا» (200).
          return RegExp('^[ءأ]َ[ءؤ]ُ').hasMatch(v.usulText)
              ? {183, 200}
              : {183, 196};
        case 'tasheel_pair_first':
          // The agreeing pair: Abu Amr drops the first (202-203); Qalun and
          // al-Bazzi with him in the fatha and easing the rest (204); «بِالسُّوءِ
          // إِلاَّ» (205); the madd before the altered hamza both ways (208).
          if (abuAmr) return {202, 203, 208};
          if (v.description.contains('إدغام')) return {204, 205, 208};
          return v.description.contains('إسقاط')
              ? {202, 203, 204, 208}
              : {204, 208};
        case 'tasheel_pair':
          // Qunbul's second of the agreeing pair: «وَالاُخْرَى كَمَدٍّ عِنْدَ وَرْشٍ
          // وَقُنْبُلٍ» (206); the differing pair: «وَتَسْهِيلُ الاُخْرَى في
          // اخْتِلاَفِهِماَ سَمَا» (209).
          return v.description.contains('؛') ? {206, 208} : {209};
        case 'ibdal_waw':
        case 'ibdal_ya':
          return {209, 210, 211};
      }
    }
    if (v.riwayaId == 'warsh') {
      // Every «لِئَلَّا» with its hamza a ya: «وَوَرْشٌ لِئَلاَّ» (224) (the user,
      // 2026-12-06).
      if (hafs.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '').contains('لئلا')) {
        return {224};
      }
      switch (v.rule) {
        case 'naql':
          return {226};
        case 'badal':
          return {171, 172};
        case 'lin_hamz':
          return {179, 180};
        case 'lin_hamz_exception':
        case 'lin_hamz_sawat':
          return {182};
        case 'tarqiq':
          // ذِكْرًا وسِتْرًا وبابه: «وَتَفْخِيمُهُ ذِكْرًا وَسِتْرًا وَبَابَهُ».
          // Every thin ra by 343 alone, not 344 (the user, 2026-12-02).
          if (v.description.contains('تفخيم')) return {346};
          // A quiet letter between the kasra and the ra (إِسۡرَافٗا، إِخۡرَاجٗا),
          // not one of the isti'la but the kha: «وَلَمْ يَرَ فَصْلاً سَاكِنًا
          // بَعْدَ كَسْرَةٍ» boxed alone, 343 shown beside it (the user,
          // 2026-12-06).
          return RegExp('ِ[ء-ي]ۡر').hasMatch(hafs) &&
                  !RegExp('ِ[صضطظقغ]ۡر').hasMatch(hafs)
              ? {343, 344}
              : {343};
        case 'taghliz':
          // طال and the lam stilled at the stop (يُوصَلَ): «وَفي طَالَ خُلْفٌ ...
          // وَعِنْدَماَ يُسَكَّنُ وَقْفاً وَالمُفَخَّمُ فُضِّلَا» (361).
          // With the taqlil at the stop (مُصَلّٗى): «وَحُكْمُ ذَوَاتِ الْياَءِ مِنْهاَ
          // كَهذِهِ» (362).
          if (v.description.contains('ولم يقلل')) return {359, 360, 362};
          return RegExp('وقفًا|وترقيقها').hasMatch(v.description)
              ? {359, 360, 361}
              : {359, 360};
        case 'tasheel_word':
          return v.usulWays.length == 1 ? {183} : {183, 184};
        case 'tasheel_pair':
          // The two hamzas of differing vowels, the second eased alone
          // (ٱلۡبَغۡضَآءَ إِلَىٰ، جَآءَ أُمَّةٗ): «وَتَسْهِيلُ الاُخْرَى في
          // اخْتِلاَفِهِماَ سَمَا» (209), not the agreeing ones' 206 (the user,
          // 2026-12-06).
          return v.description.contains('؛') ? {206} : {209};
        case 'ibdal_waw':
        case 'ibdal_ya':
          // هَٰٓؤُلَآءِ ءَالِهَةٗ، يَشَآءُ أَصَبۡنَٰهُم: 209 and 210 boxed, not 211
          // (the user, 2026-12-20).
          return {209, 210};
      }
      // Warsh's silah before the hamza with the others' 111 above it: «وَمِنْ
      // قَبْلِ هَمْزِ الْقَطْعِ صِلْهَا لِوَرْشِهِمْ» (the user, 2026-12-08).
      if (d.contains('ميم الجمع')) return {111, 112};
      if (d.contains('نقل') && v.isUsul) return {226};
    }
    if (v.rule == 'sakt') return {227, 228, 229};
    // «وَقِيلَ وَغِيضَ ثُمَّ جِيءَ يُشِمُّهَا ... لَدَى كَسْرِهَا ضَمًّا رِجَالٌ لِتَكْمُلَا».
    // «وَحِيلَ بِإِشْمَامٍ وَسِيقَ كَمَا رَسَا وَسِيءَ وَسِيئَتْ كَانَ رَاوِيهِ أَنْبَلَا».
    if (v.rule == 'ishmam') return _ishmamVerses(v, hafs);
    // Hisham's hamza with damma after one with fatha: «وَمَدُّكَ قَبْلَ الضَّمِّ
    // لَبَّى حَبِيبُهُ بِخُلْفهِمَا ... وَفي آلِ عِمْرَانَ رَووْا لِهِشَامِهِمْ كَحَفْصٍ».
    if (v.riwayaId == 'hisham' &&
        v.rule == 'tasheel_word' &&
        RegExp('^[ءأ]َ[ءؤ]ُ').hasMatch(v.usulText)) {
      return {200, 201};
    }
    // With kasra: «وَمَدُّكَ قَبْلَ الْفَتْحِ وَالْكَسْرِ حُجَّةٌ بِهَا لُذْ وَقَبْلَ
    // الْكَسْرِ خُلْفٌ لَهُ», but «وَفي سَبْعَةٍ لاَ خُلْفَ عَنْهُ».
    if (v.riwayaId == 'hisham' &&
        v.rule == 'tasheel_word' &&
        RegExp('^[ءأ]َ[ءئإ]ِ').hasMatch(v.usulText)) {
      // The seven: مريم، حرفا الأعراف، الشعراء، حرفا الصافات، فصلت.
      const seven = {
        '19:66',
        '7:81',
        '7:113',
        '26:41',
        '37:52',
        '37:86',
        '41:9',
      };
      return v.usulWays.length > 1 && !v.description.contains('تسهيل') ||
              !seven.contains('${v.surah}:${v.ayah}') &&
                  !v.description.contains('تسهيل')
          ? {196}
          : {196, 197, 198};
    }
    // Hisham stops on the last hamza as Hamza does: «وَمِثْلُهُ يَقُولُ هِشَامٌ
    // مَا تَطَرَّفَ مُسْهِلَا», with the ways of the chapter.
    if (v.rule == 'hisham_waqf') return {236, 237, 239, 242, 250, 252};
    // «وَجَاءَ ابْنُ ذَكْوَانٍ وَفِي شَاءَ مَيَّلَا»; and «زاد», «فَزَادَهُمُ
    // الأُولَى وَفِي الْغَيْرِ خُلْفُهُ».
    // Any word of the reading (وَلَقَدۡ جَآءَكُم), without its marks:
    // skeleton() drops the alef and the hamza.
    if (v.riwayaId == 'ibn_dhakwan' && v.isImala) {
      final words = hafs.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '').split(' ');
      if (words.any(RegExp('^[وفل]?[شج][اآ]ء').hasMatch)) return {319};
      if (words.any(RegExp('^[وف]?ز[اآ]د').hasMatch)) return {319, 320};
      // «حِمَارِكَ وَالمِحْرَابِ إِكْرَاهِهِنَّ وَالْحِمَارِ وَفي الإِكْرَامِ عِمْرَانَ
      // مُثِّلَا، وَكُلٌّ بِخُلْفٍ لاِبْنِ ذَكْوَانَ غَيْرَ مَا يُجَرُّ مِنَ الْمِحْرَابِ».
      if (words.any(RegExp('حمار|محراب|إكراه|إكرام|عمر[اٰ]?ن').hasMatch)) {
        return {332, 333};
      }
    }
    if (poem == Poem.shatibiyya && (_ibnDhakwanTawrat(v) || _qalunTawrat(v))) {
      return {546};
    }
    if (poem == Poem.shatibiyya && _ibnAmirQuttilu(v)) {
      // The last of Al 'Imran (3:195): «وَالآخِرُ كَمَّلَا دَرَاكِ».
      return v.surah == 3 && v.ayah == 195 ? {576, 577} : {576};
    }
    if (poem == Poem.shatibiyya) {
      final farsh = _ibnAmirFarsh(v);
      if (farsh.isNotEmpty) return farsh;
    }
    // The silah of the mim before a moving letter: «وَصِلْ ضَمَّ مِيمِ الْجَمْعِ
    // قَبْلَ مُحَرَّكٍ دِرَاكًا» (111) alone; before a hamza al-qat', where Warsh
    // joins them, with «وَمِنْ قَبْلِ هَمْزِ الْقَطْعِ صِلْهَا لِوَرْشِهِمْ» (112)
    // (the user, 2026-12-08).
    // Abu 'Amr's kasr of the mim after a kasr ha before a sakin (عَلَيۡهِمِ
    // ٱلذِّلَّةُ): «وَبَعْدَ الْهَاءِ كَسْرٌ فَتَى الْعَلَا مَعَ الْكَسْرِ قَبْلَ الْهَا أَوِ
    // الْيَاءِ سَاكِنًا» (113-114), not the silah's 111.
    if (d.contains('بكسر ميم الجمع')) return {113, 114};
    if (d.contains('ميم الجمع')) {
      return mimBeforeHamza.contains(
            '${v.surah}:${v.ayah}:${v.word + v.count - 1}',
          )
          ? {111, 112}
          : {111};
    }
    return {};
  }

  /// The chapter of the usul a reading belongs to, by its rule or by the
  /// words of its description.
  String? _usulChapter(Poem poem, Variant v, [String hafs = '']) {
    final reviewed = _reviewedVerses(poem, v, hafs);
    if (reviewed.isNotEmpty) {
      return verses(poem).firstWhere((b) => reviewed.contains(b.n)).chapter;
    }
    for (final own in [
      _sirat(poem, v),
      _abuJafarHamzaBab(poem, v),
      _abuJafarIsrail(poem, v),
      _abuJafarHuwa(poem, v),
      if (poem == Poem.shatibiyya &&
          v.riwayaId == 'bazzi' &&
          v.rule == 'ha_sakt')
        {386},
      if (poem == Poem.durrah &&
          v.riwayaId == 'ibn_wardan' &&
          const {'naql', 'hamza_wasl'}.contains(v.rule) &&
          RegExp(r'^مل$|لا?ن$').hasMatch(_letters(v.text)))
        {36},
      if (poem == Poem.shatibiyya && _idghamDhal(v, hafs)) {283},
      if (poem == Poem.shatibiyya && _idghamQad(v, hafs)) {262, 263},
      if (poem == Poem.shatibiyya && _idghamTa(v, hafs)) {266, 267},
      if (poem == Poem.shatibiyya && _idghamIdh(v, hafs)) {259},
      if (poem == Poem.shatibiyya && _idghamHalBal(v, hafs)) {270},
      if (poem == Poem.shatibiyya && _idghamLabith(v, hafs)) {282},
      if (poem == Poem.shatibiyya && v.rule == 'idgham_bila_ghunna') {287},
      if (poem == Poem.shatibiyya) _hamzaSirat(v, hafs),
      if (poem == Poem.shatibiyya) _raaaAnam(v, hafs),
      _nafiHamza(poem, v),
    ]) {
      if (own.isNotEmpty) {
        return verses(poem).firstWhere((b) => b.n == own.first).chapter;
      }
    }
    if (_ibnKathirQuran(poem, v, hafs)) {
      return verses(poem).firstWhere((b) => b.n == 502).chapter;
    }
    if (_abuJafarMinAjli(poem, v)) {
      return verses(poem).firstWhere((b) => b.n == 100).chapter;
    }
    if (_firstSakinOfSilah(poem, v)) {
      return verses(poem).firstWhere((b) => b.n == 495).chapter;
    }
    if (_abuJafarFirstSakin(poem, v)) {
      return verses(poem).firstWhere((b) => b.n == 72).chapter;
    }
    if (_abuJafarAmani(poem, v, hafs)) {
      return verses(poem).firstWhere((b) => b.n == 66).chapter;
    }
    if (_abuJafarSakinHa(poem, v)) {
      return verses(poem).firstWhere((b) => b.n == 18).chapter;
    }
    if (_haAntum(poem, v)) {
      return verses(poem).firstWhere((b) => b.n == 559).chapter;
    }
    if (_abuJafarMuminan(poem, v)) {
      return verses(poem).firstWhere((b) => b.n == 96).chapter;
    }
    if (_abuJafarYadurrukum(poem, v)) {
      return verses(poem).firstWhere((b) => b.n == 88).chapter;
    }
    if (_abuJafarYuzlamun(poem, v, hafs)) {
      return verses(poem).firstWhere((b) => b.n == 96).chapter;
    }
    if (_abuJafarKaayin(poem, v)) {
      return verses(poem).firstWhere((b) => b.n == 34).chapter;
    }
    if (_abuJafarYahzun(poem, v, hafs)) {
      return verses(poem).firstWhere((b) => b.n == 91).chapter;
    }
    // Told in the farsh of al-Baqara, not under «السكت».
    if (poem == Poem.durrah && v.rule == 'fawatih') {
      return verses(poem).firstWhere((b) => b.n == 62).chapter;
    }
    if (poem == Poem.durrah && v.rule == 'ikhfa') {
      return verses(poem).firstWhere((b) => b.n == 42).chapter;
    }
    if (poem == Poem.durrah &&
        const {'ruways', 'rawh'}.contains(v.riwayaId) &&
        v.isUsul) {
      final evidence = _ruleVerses(poem, v);
      if (evidence.isNotEmpty) {
        return verses(poem).firstWhere((b) => evidence.contains(b.n)).chapter;
      }
    }
    if (poem == Poem.shatibiyya && _anaWasl(v)) {
      return verses(poem).firstWhere((b) => b.n == 521).chapter;
    }
    if (poem == Poem.shatibiyya && _araayta(v)) {
      return verses(poem).firstWhere((b) => b.n == 638).chapter;
    }
    if (poem == Poem.shatibiyya && v.rule == 'ishmam') {
      final ishmam = _ishmamVerses(v);
      return verses(poem).firstWhere((b) => ishmam.contains(b.n)).chapter;
    }
    if (poem == Poem.shatibiyya && (_ibnDhakwanTawrat(v) || _qalunTawrat(v))) {
      return verses(poem).firstWhere((b) => b.n == 546).chapter;
    }
    if (poem == Poem.shatibiyya && _ibnAmirQuttilu(v)) {
      return verses(poem).firstWhere((b) => b.n == 576).chapter;
    }
    // Al-Bazzi's ta's, told together in the farsh of al-Baqara, and Ibn Kathir's
    // «ءَا۬ن», told in its chapter: not in the sura of the word.
    final bazziTa = _bazziTa(poem, v);
    if (bazziTa.isNotEmpty) {
      return verses(poem).firstWhere((b) => bazziTa.contains(b.n)).chapter;
    }
    if (poem == Poem.shatibiyya &&
        const {'bazzi', 'qunbul'}.contains(v.riwayaId) &&
        v.rule == 'ha_antum' &&
        v.surah == 3 &&
        v.ayah == 73) {
      return verses(poem).firstWhere((b) => b.n == 188).chapter;
    }
    if (poem == Poem.shatibiyya) {
      final farsh = _ibnAmirFarsh(v);
      if (farsh.isNotEmpty) {
        return verses(poem).firstWhere((b) => farsh.contains(b.n)).chapter;
      }
    }
    final d = v.shownDescription;
    final topics = <String>[
      // Before the hamza topics its ways name (تسهيلها، إبدالها).
      if (v.rule == 'hisham_waqf') 'وقف حمزة وهشام',
      if (v.rule == 'ya_zaida') 'الزوائد',
      if (v.rule == 'ya_idafa') 'الإضافة',
      if (const {'rasm_stop', 'waqf_rasm', 'ha_sakt'}.contains(v.rule))
        'المرسوم',
      if (v.rule == 'naql') 'نقل',
      if (v.rule == 'tasheel_word' || v.rule == 'hamza_wasl')
        'الهمزتين من كلمة',
      if (const {'tasheel_pair', 'ibdal_waw', 'ibdal_ya'}.contains(v.rule))
        'الهمزتين من كلمتين',
      if (v.rule == 'badal' || v.isLinHamz) 'المد',
      if (v.rule == 'tarqiq') 'الراء',
      if (v.rule == 'taghliz') 'اللام',
      if (v.rule == 'sakt' || d.contains('سكت')) 'نقل',
      if (v.isImala) 'الإمالة',
      if (d.contains('ميم الجمع')) 'أم القرآن', // the mim al-jam' is there
      if (d.contains('هاء') && d.contains('صلة')) 'الكناية',
      if (d.contains('إدغام') || d.contains('ادغام')) 'الإدغام',
      if (d.contains('تسهيل') ||
          d.contains('الهمزتين') ||
          d.contains('الهمزة الثانية'))
        'الهمزتين',
      if (d.contains('نقل')) 'نقل',
      if (d.contains('إبدال') || d.contains('بالهمز')) 'الهمز المفرد',
      if (d.contains('المد') || d.contains('مد ') || d.contains('القصر'))
        'المد',
      if (d.contains('الياء') && (d.contains('فتح') || d.contains('إسكان')))
        'الإضافة',
      if (d.contains('إثبات الياء') || d.contains('بإثبات ياء')) 'الزوائد',
    ];
    if (!v.isUsul) {
      return null; // a farsh: the chapter of its surah
    }
    final all = chapters(poem);
    for (final t in topics) {
      final hit = all
          .where((c) => skeleton(c).contains(skeleton(t)))
          .firstOrNull;
      if (hit != null) return hit;
    }
    return null;
  }

  /// The chapter of the farsh of [surah]: the one naming it, or covering it
  /// («ومن سورة الأحقاف إلى سورة الرحمن»).
  String? _surahChapter(Poem poem, int surah, List<String> surahNames) {
    // Surah numbers named in a chapter title, in order: as whole words with
    // their alefs («الحج» is not «الحجر», «الناس» not «النساء»), by the
    // poem's own names (المؤمن، الشريعة، ن), or else anywhere in the title.
    String words(String s) => s
        .replaceAll(RegExp('[()]'), ' ')
        .split(RegExp(r'\s+'))
        .map(_letters)
        .join(' ');
    const poemNames = {
      38: 'ص',
      40: 'المؤمن',
      45: 'الشريعة',
      60: 'الامتحان',
      68: 'ن',
    };
    List<int> named(String title, {required bool whole}) {
      final t = skeleton(title);
      final spaced = ' ${words(title)} ';
      final found = <(int, int)>[];
      for (var s = 1; s <= surahNames.length; s++) {
        final k = skeleton(surahNames[s - 1]);
        var at = -1;
        if (whole) {
          for (final name in [surahNames[s - 1], ?poemNames[s]]) {
            final w = words(name);
            at = spaced.contains(' $w ')
                ? spaced.indexOf(' $w ')
                : spaced.indexOf(' و$w ');
            if (at >= 0) break;
          }
        } else if (k.length >= 2) {
          at = t.indexOf(k);
        }
        if (at >= 0) found.add((at, s));
      }
      if (t.contains('ملقرن')) found.add((0, 1)); // أم القرآن
      if (t.contains('خرلقرن')) found.add((t.length, 115)); // آخر القرآن
      found.sort((a, b) => a.$1.compareTo(b.$1));
      return [for (final f in found) f.$2];
    }

    for (final whole in const [true, false]) {
      for (final c in chapters(poem)) {
        // A chapter of the usul («باب الفتح والإمالة»، «الفتح والإمالة»)
        // names no surah.
        if (!skeleton(c).contains('سوره') && !skeleton(c).contains('ملقرن')) {
          continue;
        }
        final s = named(c, whole: whole);
        if (s.isEmpty) continue;
        // «ومن سورة … إلى سورة …»: from the first up to the last, excluded.
        final range = c.replaceAll(RegExp('[ً-ْٰ]'), '').contains('إلى');
        if (range && s.length >= 2 && surah >= s.first && surah < s.last) {
          return c;
        }
        if (!range && s.contains(surah)) return c;
      }
    }
    return null;
  }
}

/// «يَحۡسِبُ» and its like, the future (أَيَحۡسِبُونَ، تَحۡسِبُهُمۡ): Qalun and Ibn
/// Kathir break its sin, Abu Ja'far opens it. Not those told by a bayt of
/// their own (وَلَا يَحۡسَبَنَّ in آل عمران، الأنفال ٥٩، النور ٥٧).
const _yahsibu = {
  '2:273:11',
  '3:78:6',
  '7:30:13',
  '14:42:1',
  '14:47:1',
  '18:18:0',
  '18:104:7',
  '23:55:0',
  '24:11:7',
  '24:15:10',
  '24:39:5',
  '25:44:1',
  '27:88:2',
  '33:20:0',
  '43:37:4',
  '43:80:1',
  '58:18:9',
  '59:14:14',
  '63:4:11',
  '75:3:0',
  '75:36:0',
  '90:5:0',
  '90:7:0',
  '104:3:0',
};

/// «بُيُوت» and its like (ٱلۡبُيُوتَ، بُيُوتِكُمۡ، بُيُوتِهِنَّ), every place: Qalun
/// and Ibn Kathir break its ba, Abu Ja'far joins it.
const _buyut = {
  '2:189:12',
  '2:189:20',
  '3:49:36',
  '3:154:54',
  '4:15:13',
  '7:74:16',
  '10:87:8',
  '10:87:10',
  '15:82:4',
  '16:68:8',
  '16:80:4',
  '16:80:11',
  '24:27:5',
  '24:27:7',
  '24:29:5',
  '24:36:1',
  '24:61:18',
  '24:61:20',
  '24:61:23',
  '24:61:26',
  '24:61:29',
  '24:61:32',
  '24:61:35',
  '24:61:38',
  '24:61:41',
  '24:61:59',
  '26:149:3',
  '27:52:1',
  '29:41:13',
  '33:13:16',
  '33:33:2',
  '33:34:4',
  '33:53:5',
  '43:33:10',
  '43:34:0',
  '59:2:33',
  '65:1:15',
};

/// The Shatibiyya's bayt of a farsh its words did not find (Warsh's and his
/// companions' readings, the user, 2026-12-01), by «surah:ayah:word».
const _farshBayts = <String, (String, Set<int>)>{
  '3:49:10': ('اني', {557}), // وَبِالْكَسْرِ أَنِّيْ أَخْلُقُ
  '4:152:11': ('يؤتيهم', {611}), // وَيَا سَوْفَ نُؤْتِيِهِمْ عَزيزٌ
  // «ٱلدَّرۡكِ» (النساء ١٤٥): «الدَّرْكِ كُوفٍ تَحَمَّلَا / بِالاِسْكَانِ» (the user,
  // 2026-12-31).
  '4:145:3': ('الدرك', {611, 612}),
  '6:96:2': ('وجعل', {655, 656}), // وَجَٰعِلُ ٱلَّيۡلِ
  '6:96:3': ('اليل', {655, 656}),
  '7:176:19': ('يلهث', {284}), // يَلْهَثْ لَهُ دَارِ جُهَّلَا
  '9:61:8': ('اذن', {617}), // وَكَيْفَ أَتى أُذْنٌ بِهِ نَافِعٌ تَلَا
  // يَسَّمَّعُونَ شَذاً عَلَا / بِثِقْلَيْهِ: the next bayt's first word with it
  // (the user, 2026-12-07).
  '37:8:1': ('يسمعون', {995, 996}),
  // فُتِّحَتْ خَفِّفْ وَفِي النَّبإ الْعُلَا / لِكُوفٍ: the next bayt's first word
  // with it (الزمر ٧١، ٧٣; the user, 2026-12-07).
  '39:71:9': ('فتحت', {1008, 1009}),
  // «وَأَن» (غافر ٢٦): «أَوْ أَنْ زِدِ الْهَمْزَ ثُمَّلَا» with «إِلَى عَاقِلٍ حَلَا» of the
  // next bayt (the user, 2026-12-07).
  '40:26:12': ('او', {1010, 1011}),
  // وَيَنْشَأُ فِي ضَمٍّ وَثِقْلٍ صِحاَبُهُ alone, not the ha's nor the hamza's
  // usul (الزخرف ١٨; the user, 2026-12-07).
  '43:18:1': ('ينشؤا', {1021}),
  // «لَمَّا» of الزخرف ٣٥: «يُشَدِّدُ لَمَّا كَامِلٌ نَصَّ فَاعْتَلا» with «وَفي زُخْرُفٍ
  // فِي نَصِّ لُسْنٍ بِخُلْفِهِ» (the user, 2026-12-07).
  '43:35:4': ('لما', {767, 768}),
  // «وَٱتَّبَعَتۡهُمۡ ذُرِّيَّتُهُم ... ذُرِّيَّتَهُمۡ» (الطور ٢١): «وَبَصْرٍ وَأَتْبَعنَا
  // بِوَاتَّبَعَتْ» (1047); both «ذُرِّيَّٰتِهِم» 706 and 707's «وَيُكْسَرُ رَفْعُ أَوَّلِ
  // الطُّورِ لِلْبَصْرِيْ وَبِالْمَدِّ كَمْ حَلَا» (the user, 2026-12-07).
  '52:21:2': ('وات', {1047}),
  '52:21:3': ('ذري', {706, 707}),
  // «وِطَآءٗ» (المزمل ٦): «وَوَطْئاً وِطَاءً فَاكْسِرُوهُ كَمَا حَكَوْا» (the user,
  // 2026-12-07).
  '73:6:5': ('وط', {1088}),
  // «إِذَا دَبَرَ» (المدثر ٣٣): «... عَنِ اجْتِلَا / فَبَادِرْ» (the user, 2026-12-07).
  '74:33:1': ('اذ', {1090, 1091}),
  // «وُقِّتَتۡ» (المرسلات ١١): «وُقِّتَتْ وَاوُهُ حَلَا / وَبِالْهَمْزِ بَاقِيهِمْ» (the user,
  // 2026-12-07).
  '77:11:2': ('اقت', {1097, 1098}),
  // «وَفُتِّحَتِ» (النبأ ١٩): «فُتِحَتْ خَفِّفْ وَفي النَّبَأِ الْعُلَا / لِكُوفٍ» as in الزمر
  // (the user, 2026-12-07).
  '78:19:0': ('وفتحت', {1008, 1009}),
  // «يُسۡمَعُ ... لَٰغِيَةٞ» (الغاشية ١١): «تُسْمَعُ التَّذْكِيرُ حَقٌّ وَذُو جِلَا /
  // وَضَمَّ أُولُوا حَقٍّ وَلاَغِيَةٌ لَهُمْ» (the user, 2026-12-07).
  '88:11:1': ('تسمع', {1108, 1109}),
  '88:11:3': ('لغية', {1108, 1109}),
  // «أُخِذَ مِيثَٰقُكُمۡ» (الحديد ٨): «وَقَدْ أَخَذَ اضْمُمْ وَاكْسِرِ الْخَاءَ حُوَّلَا»
  // with «ومِيثَاقُكُمْ عَنْهُ» (the user, 2026-12-07).
  '57:8:10': ('اخذ', {1061, 1062}),
  // «ٱلسُّوٓءِ» (الفتح ٦): «وَحَقٌّ بِضَمِّ السَّوْءِ مَعْ ثَانِ فَتْحِهَا» alone, not
  // the stop on the hamza (the user, 2026-12-07).
  '48:6:11': ('السوء', {732}),
  '9:98:12': ('السوء', {732}),
  '39:73:10': ('وفتحت', {1008, 1009}),
  '10:2:24': ('لسحر', {742}), // سَاحِرٌ ظُبَى، not 751 of «آلسِّحْرُ»
  '11:27:18': (
    'بادي',
    {755},
  ), // وَبَادِيءَ بَعْدَ الدَّالِ بِالْهَمْزِ حُلِّلَا
  // وَيُوحَى إِلَيْهِمْ كَسْرُ حَاءِ جَمِيعِهَا، not 110 of «إِلَيْهِمْ»
  // (the user, 2026-12-02).
  '12:109:6': ('نوحي', {783}),
  '16:43:6': ('نوحي', {783}),
  '21:7:5': ('نوحي', {783}),
  '21:25:7': ('نوحي', {783}),
  // «يَتَفَيَّؤُاْ» (النحل ٤٨): its own bayt alone, not the book's usul
  // bayts beside it (the user, 2026-12-03).
  '16:48:8': ('يتفيؤا', {811}),
  // «سَيِّئَةً» (الإسراء ٣٨): its own bayt alone (the user, 2026-12-03).
  '17:38:3': ('سيئه', {821}),
  // «يَقُولُونَ» (الإسراء ٤٢، ٤٣): «يَقُولُونَ عَنْ دَارٍ وَفِي الثَّانِ نُزِّلَا /
  // سَمَا كِفْلُهُ», over two bayts (the user, 2026-12-03).
  '17:42:6': ('يقولون', {823, 824}),
  '17:43:3': ('يقولون', {823, 824}),
  // «وَنُنزِلُ» (الإسراء ٨٢) of Abu 'Amr: «وَنُنْزِلُ حَقٌّ وَهْوَ فِي الْحِجْرِ ثُقِّلَا /
  // وَخُفِّفَ لِلْبَصْرِيْ بِسُبْحَانَ» (the user, 2026-12-03).
  '17:82:0': ('وننزل', {468, 469}),
  // «نُسَيِّرُ ٱلۡجِبَالَ» (الكهف ٤٧): «وَيَا نُسَيِّرُ وَالَى فَتْحَهَا نَفَرٌ مَلَا /
  // وَفِي النُّونِ أَنِّثْ وَالْجِبَالَ بِرَفْعِهِمْ» (the user, 2026-12-03).
  '18:47:1': ('نسير', {841, 842}),
  '18:47:2': ('الجبال', {841, 842}),
  // «ٱلصَّدَفَيۡنِ» (الكهف ٩٦): «وَسَكَّنُوا مَعَ الضَّمِّ فِي الصُّدْفَيْنِ عَنْ شُعْبَةَ
  // الْمَلَا / كَمَا حَقُّهُ ضَمَّاهُ» (the user, 2026-12-03).
  '18:96:7': ('الصدفين', {854, 855}),
  // «دَكًّا» (الكهف ٩٨): «وَدَكَّاءَ لَا تَنْوِينَ ...» (697) alone, not 660 of
  // «قِبَلًا» (the user, 2026-12-03).
  '18:98:10': ('دكاء', {697}),
  // «قِبَلًا» (الكهف ٥٥): 660 alone, not 697 of «دَكًّا» (the user, 2026-12-03).
  '18:55:18': ('قبلا', {660}),
  // «سِوٗى» (طه ٥٨): «وَاضْمُمْ سِوىً فِي نَدٍ كَلَا / وَيَكْسِرُ بَاقِيهِمْ», not 883
  // of «عَنْ سِوَى» (the user, 2026-12-03).
  '20:58:13': ('سوي', {874, 875}),
  // «حُمِّلۡنَآ» (طه ٨٧): «وَحَمَلْناَ ضُمَّ وَاكْسِرْ مُثَقِّلاَ / كَمَا عِنْدَ حِرْمِيٍّ»
  // (the user, 2026-12-03).
  '20:87:6': ('حملنا', {881, 882}),
  // «تُخۡلَفَهُۥ» (طه ٩٧): «وَبِكَسْرِ اللاَّمِ تُخْلِفَهُ حَلَا / دَرَاكِ» (the user,
  // 2026-12-03).
  '20:97:14': ('تخلفه', {882, 883}),
  // «وَإِنَّ هَٰذِهِۦٓ» (المؤمنون ٥٢): «وَاكْسِرِ الْوِلَا / وَأَنَّ ثَوَى وَالنُّونَ
  // خَفِّفْ كَفَى» (the user, 2026-12-03).
  '23:52:0': ('وان', {905, 906}),
  // «أَرۡبَعُ» (النور ٦): «وَأَرْبَعُ أَوَّلَا / صِحَابٌ» (the user, 2026-12-03).
  '24:6:11': ('اربع', {912, 913}),
  // «وَٱلۡخَٰمِسَةَ» (النور ٩): «وَغَيْرُ الْحَفْصِ خَامِسَةُ الأَخِيْـ / ـرُ أَنْ
  // غَضِبَ التَّخْفِيفُ وَالْكَسْرُ أُدْخِلَا» alone, not 797 of «ٱللَّهِ ٱلَّذِي»
  // (the user, 2026-12-03).
  '24:9:0': ('والخمسة', {913}),
  // «بُشۡرَۢا» (الفرقان ٤٨): «وَنُشْراً سُكُونُ الضَّمِّ فِي الْكُلِّ ذَلِّلَا» and
  // «وَفي النُّونِ فَتْحُ الضمِّ شَافٍ ...» (688، 689), not 508 of «كَبِيرٞ» for
  // its «بِالْبَاءِ نُقْطَةٌ اسْفَلَا» (the user, 2026-12-03).
  '25:48:4': ('بشرا', {688, 689}),
  // «بُشۡرَۢا» (النمل ٦٣): the same.
  '27:63:9': ('بشرا', {688, 689}),
  // «خُلُقُ» (الشعراء ١٣٧): «وَخَلْقُ اضْمُمْ وَحَرِّكْ بِهِ الْعُلَا / كَمَا فِي
  // نَدٍ» (the user, 2026-12-03).
  '26:137:3': ('خلق', {927, 928}),
  // «سَبَإِۭ» (النمل ٢٢، سبأ ١٥): «مَعاً سَبَأَ افْتَحْ دُونَ نُونٍ ...» (933) alone
  // (the user, 2026-12-03).
  '27:22:11': ('سبا', {933}),
  '34:15:2': ('لسبا', {933}),
  // «تَعۡمَلُونَ» (النمل ٩٣): «وَخَاطَبَ عَمَّا يَعْمَلُونَ هُنَا وَآ / خِرَ
  // النَّمْلِ ...» (769) alone, not 488 of al-Baqara (the user, 2026-12-03).
  '27:93:10': ('تعملون', {769}),
  // «فَذَٰنِكَ» (القصص ٣٢), Ibn Kathir's and Abu 'Amr's: «الَّلذَيْنِ قُلْ /
  // يُشَدَّدُ لِلْمَكِّيْ فَذَانِكَ دُمْ حَلَا» (593) (the user, 2026-12-03).
  '28:32:14': ('فذنك', {593}),
  // «تَعۡقِلُونَ» (القصص ٦٠): «يَعْقِلُونَ حَفِظْتُهُ» (950) alone, not 636 of
  // al-An'am (the user, 2026-12-03).
  '28:60:14': ('تعقلون', {950}),
  // «ٱلنَّشۡأَةَ» (العنكبوت ٢٠): «وَحَرِّكْ وَمُدَّ فِي النْـ / ـنَشَاءَةِ حَقاًّ»
  // (952) alone, not 237 of Hamza's stop (the user, 2026-12-03).
  '29:20:11': ('النشاة', {952}),
  // «تُرۡجَعُونَ» (الروم ١١): «وَيُرْجَعُو / نَ صَفْوٌ وَحَرْفُ الرُّومِ صَافِيهِ
  // حُلِّلاَ» (955) (the user, 2026-12-03).
  '30:11:7': ('ترجعون', {955}),
  // «ضَعۡفٖ ... ضَعۡفٗا» (الروم ٥٤): «وَضُعْفاً بِفَتْحِ الضَّمِّ فَاشِيهِ نُفِّلا /
  // وِفي الرُّومِ صِفْ عَنْ خُلْفِ فَصْلٍ» (722، 723) (the user, 2026-12-03).
  '30:54:4': ('ضعف', {722, 723}),
  '30:54:9': ('ضعف', {722, 723}),
  '30:54:16': ('ضعفا', {722, 723}),
  // «وَخَاتَمَ» (الأحزاب ٤٠): «وَخَاتِمَ وُكِّلَا / بِفَتْحٍ نَمَا» (973، 974)
  // (the user, 2026-12-03).
  '33:40:10': ('وخاتم', {973, 974}),
  // «كِسَفٗا» (سبأ ٩): «وَعَمَّ نَدىً كِسْفاً بِتَحْرِيكِهِ وَلَا / وَفي سَبَأٍ
  // حَفْصٌ» (827، 828) (the user, 2026-12-03).
  '34:9:19': ('كسفا', {827, 828}),
  // «مَّيِّتٖ» (فاطر ٩): «وَفي بَلَدٍ مَيْتٍ مَعَ المَيْتِ خَفَّفُوا / صَفَا نَفَرًا»
  // (550), as «ٱلۡمَيِّتِ» (the user, 2026-12-03).
  '35:9:9': ('ميت', {550}),
  '14:2:0': (
    'الله',
    {797},
  ), // وَفِي الْخَفْضِ فِي اللهِ الَّذِي الرَّفْعُ عَمَّ
  '18:70:4': ('تسلني', {760}), // وَتَسْئَلْنِ خِفُّ الْكَهْفِ
  '18:74:15': ('نكرا', {618}), // وَنُكْرًا شَرْعُ حَقٍ
  '18:87:12': ('نكرا', {618}),
  '18:88:6': ('جزاء', {850}), // جَزَاءُ فَنَوِّنْ وَانْصِبِ الرَّفْعَ
  '18:94:18': ('سدا', {851}), // سُدًّا صِحَابُ حَقْقٍ الضَّمُّ مَفْتُوحٌ
  '19:2:4': ('زكريا', {553}), // وَقُلْ زَكَرِيَّا دُونَ هَمْزِ جَمِيعِهِ
  '19:7:0': ('يزكريا', {553}),
  '22:40:17': ('لهدمت', {899}), // هُدِّمَتْ خَفَّ إِذْ دُلَا
  '26:36:1': ('ارجه', {166, 167}), // أَرْجِئْهُ، وَصِلْهَا جوَاداً
  '26:149:4': ('فرهين', {927}), // فَرِهِينَ
  '27:7:12': ('بشهاب', {932}), // شِهَابٍ بِنُونٍ ثِقْ
  '34:16:9': ('اكل', {524}), // أُكْلُهَا ذِكْراً
  '36:1:0': ('يس', {281}), // وَيَاسِيْنَ أَظْهِرْ … عَنْ وَرْشِهِمْ
  '38:46:2': ('بخالصة', {1001}), // خَالِصَةٍ أَضِفْ لَهُ الرَّحْبُ
  '41:19:2': ('اعداء', {1016}), // وَنَحْشُرُ يَاءٌ … وَأَعْدَاءُ خُذْ
  '42:30:3': ('مصيبة', {1019}), // بِمَا كَسَبَتْ لاَ فَاءَ عَمَّ
  '42:30:4': ('فبما', {1019}),
  '43:24:0': ('قل', {1023}), // وَقُلْ قَالَ عَنْ كُفْؤٍ
  '43:38:2': ('جاءنا', {1024}), // قَصْرُ هَمْزَةِ جَاءَنَا
  '72:14:0': ('وانا', {1084}), // مَعَ الْوَاوِ فَافْتَحْ إِنَّ
  '98:6:15': ('البرية', {1116}), // وَحَرْفَي الْبَرِيَّةِ فَاهْمِزْ
  '98:7:8': ('البرية', {1116}),
};

/// «تَحۡسَبَنَّ، يَحۡسَبَنَّ» with a bayt of their own for Qalun and Ibn Kathir
/// (ghayb or khitab, the ba of يَحۡسَبُنَّهُمۡ), told beside the sin's.
const _yahsibannaShatibiyya = <String, Set<int>>{
  '3:169:1': {577},
  '3:178:1': {579},
  '3:180:1': {579},
  '3:188:1': {583, 584},
  '3:188:13': {583, 584},
  '8:59:1': {720},
  '24:57:1': {720},
};

/// The same for Abu Ja'far, in the Durrah.
const _yahsibannaDurrah = <String, Set<int>>{
  '3:169:1': {},
  '3:178:1': {},
  '3:180:1': {},
  '3:188:1': {90},
  '3:188:13': {90},
  '8:59:1': {119},
  '24:57:1': {171},
};

/// Khalaf al-'Ashir's «فَتَثَبَّتُواْ» (النساء ٩٤ مرتين، الحجرات ٦), the
/// Durrah silent: the Shatibiyya's bayts of Hamza's and al-Kisa'i's (the
/// user, 2026-11-14).
bool _khalafFatathabbatu(Variant v) =>
    const {'ishaq', 'idris'}.contains(v.riwayaId) &&
    const {
      '4:94:8',
      '4:94:32',
      '49:6:7',
    }.contains('${v.surah}:${v.ayah}:${v.word}');

/// Hafs's four sakts left (عِوَجٗا، مَّرۡقَدِنَا، مَن رَّاقٖ، بَل رَّانَ): the
/// Shatibiyya's «وَسَكْتَةُ حَفْصٍ … وَالْبَاقُونَ لاَ سَكْتَ مُوصَلَا» (830، 831)
/// for every reader, the Durrah's too (the user, 2026-11-24).
bool _hafsSaktLeft(Variant v) =>
    const {
      '18:1:10',
      '36:52:5',
      '75:27:1',
      '83:14:1',
    }.contains('${v.surah}:${v.ayah}:${v.word}') &&
    (v.rule == 'no_sakt' || v.description.contains('سكت'));

/// The sad of «كٓهيعٓصٓ» merged into the dhal of «ذِكۡرُ» (مريم ١-٢): «وَيَاسِيْنَ
/// أَظْهِرْ … / وَحِرْمِيُّ نَصْرٍ صَادَ مَرْيَمَ» (281، 282), for Khalaf
/// al-'Ashir too (the user, 2026-11-24).
bool _kafHaSad(Variant v) =>
    v.rule == 'idgham_saghir' &&
    v.surah == 19 &&
    (v.ayah == 1 || v.ayah == 2) &&
    v.word == 0;

/// «فَنَبَذتُّهَا» (طه ٩٦) merged: «وَعُذْتُ عَلَى إِدْغَامِهِ وَنَبَذْتُهاَ شَوَاهِدُ
/// حَمَّادٍ» (279), for Khalaf al-'Ashir too (the user, 2026-11-24).
bool _nabadhtuha(Variant v) =>
    (v.surah == 20 && v.ayah == 96 && v.word == 11 ||
        // «عُذتُّ» (غافر ٢٧، الدخان ٢٠) too (the user, 2026-11-25).
        v.surah == 40 && v.ayah == 27 && v.word == 3 ||
        v.surah == 44 && v.ayah == 20 && v.word == 1) &&
    v.description.contains('إدغام');

/// «فِيهِ مُهَانًا» (الفرقان ٦٩) without the silah: «وَلَمْ يَصِلُوا هَا مُضْمَرٍ قَبْلَ
/// سَاكِنٍ … / … وَفِيهِ مُهَاناً مَعْهُ حَفْصٌ أَخُو وِلَا» (158، 159), for every
/// reader but Ya'qub's, told in the Durrah (the user, 2026-11-24).
bool _fihiMuhana(Variant v) =>
    v.surah == 25 &&
    v.ayah == 69 &&
    v.word == 6 &&
    v.rule == 'ha_silah' &&
    !const {'ruways', 'rawh'}.contains(v.riwayaId);

/// «طسٓمٓ، طسٓ» (الشعراء، النمل، القصص): the ta leaned, «وَإِضْجَاعُ رَا كُلِّ
/// الْفَوَاتِحِ ذِكْرُهُ حِمًى غَيْرَ حَفْصٍ طَا وَيَا صُحْبَةٌ وَلَا» (738); the nun
/// of «سين» shown before the mim, «وَيَاسِيْنَ أَظْهِرْ … / … وَطاسِيْنَ عِنْدَ
/// الْمِيْمِ فَازَ» (281، 283) (the user, 2026-11-24).
Set<int> _tasin(Variant v) {
  if (v.ayah != 1 || v.word != 0) return const {};
  if (const {26, 27, 28}.contains(v.surah) && v.description.contains('إظهار')) {
    return const {281, 283};
  }
  // Every leaned ra, ta and the ya of «يس»: «وَإِضْجَاعُ رَا كُلِّ الْفَوَاتِحِ
  // ذِكْرُهُ / حِمًى غَيْرَ حَفْصٍ طَا وَيَا صُحْبَةٌ وَلَا» (738); the ha of «طه»
  // «وَهَا صِفْ رِضًى حُلْوًا» (739) (the user, 2026-11-25).
  if (!v.description.contains('إمالة')) return const {};
  if (const {10, 11, 12, 13, 14, 15, 26, 27, 28, 36}.contains(v.surah)) {
    return const {738};
  }
  // «حمٓ» leaned: «شَفَا صادِقًا حَم مُخْتَارُ صُحْبَةٍ» (740) (the user,
  // 2026-11-25).
  if (v.surah >= 40 && v.surah <= 46) return const {740};
  if (v.surah == 20) {
    return {
      if (v.description.contains('الطاء')) 738,
      if (v.description.contains('الهاء') || !v.description.contains('الطاء'))
        739,
    };
  }
  return const {};
}

/// Hamza's «أَتُمِدُّوٓنِّۦ» (النمل ٣٦), the nuns merged and the ya kept in both
/// states: «تُمِدُّونَنِي الْإِدْغَامُ فَازَ فَثَقِّلَا» (937), «وَتَثْبُتُ فِي
/// الْحَالَيْنِ … وَأُولَى النَّمْلِ حَمْزَةُ كَمَّلَا» (421), «وَإِنْ تَرَنِ عَنْهُمْ
/// تُمِدُّونَنِي سَمَا فَرِيقًا» (426) (the user, 2026-11-24).
bool _tumid(Variant v) =>
    v.surah == 27 &&
    v.ayah == 36 &&
    v.word == 4 &&
    v.description == 'بإدغام النون مع المد المشبع' &&
    Poem.of(v.riwayaId) == Poem.shatibiyya;

/// «ءَاتِيكَ» (النمل ٣٩، ٤٠) leaned: «ضِعَافًا وَحَرْفَا النَّمْلِ آتِيكَ قَوْلُهُ /
/// بِخُلْفٍ ضَمَمْنَاهُ» (329، 330), Khallad's dispute and Khalaf's in the second
/// (the user, 2026-11-24).
bool _aatika(Variant v) =>
    v.surah == 27 &&
    (v.ayah == 39 && v.word == 5 || v.ayah == 40 && v.word == 7) &&
    v.description.startsWith('بإمالة الألف');

/// «ءَايَتٞ» (العنكبوت ٥٠) by the singular: «هُنَا آيَةٌ مِنْ رَبِّهِ صُحْبَةٌ دَلَا»
/// (954), Khalaf al-'Ashir's after the Durrah's silence (the user, 2026-11-24).
bool _ayatAnkabut(Variant v) =>
    v.surah == 29 &&
    v.ayah == 50 &&
    v.word == 4 &&
    v.kind == VariantKind.farsh &&
    v.description == 'بحذف الألف';

/// Hamza's «أُخۡفِي» (السجدة ١٧), its ya quiet: «… وَالْبَحْرُ أُخْفِي سُكُونُهُ /
/// فَشَا …» (963) (the user, 2026-11-24).
bool _ukhfi(Variant v) =>
    v.surah == 32 &&
    v.ayah == 17 &&
    v.word == 4 &&
    v.rule == 'ya_idafa' &&
    v.description.contains('إسكان');

/// «ٱلتَّنَآؤُشُ» (سبأ ٥٢) with the hamza: «… وَيَهْمِزُ التَّنَاوُشُ حُلْوًا
/// صُحْبَةً …» (982), Khalaf al-'Ashir's after the Durrah's silence (the user,
/// 2026-11-25).
bool _tanawush(Variant v) =>
    v.surah == 34 &&
    v.ayah == 52 &&
    v.word == 5 &&
    v.description.startsWith('بالهمز');

/// «وَلُؤۡلُؤٖ» (فاطر ٣٣، الحج ٢٣) with the kasra: «وَمَعْ فَاطِرِ انْصِبْ لُؤْلُؤًا نَظْمُ
/// أُلْفَةٍ» (895), the rest reading it so; Ya'qub's and Khalaf al-'Ashir's
/// after the Durrah's silence, its 165 al-Hajj's (the user, 2026-11-25).
bool _luluFatir(Variant v) =>
    (v.surah == 35 && v.ayah == 33 && v.word == 9 ||
        v.surah == 22 && v.ayah == 23 && v.word == 18) &&
    v.description.contains('تنوين الهمزة بالكسر');

/// «وَلِي نَعۡجَةٞ» (ص ٢٣) and «مَا كَانَ لِي مِنۡ عِلۡمِۭ» (ص ٦٩), the ya
/// quiet: «وَلِيْ نَعْجَةٌ مَا كَانَ لِيْ اثْنَيْنِ … عُلاً» (417), Hafs alone
/// opening them; the Durrah's readers after its silence (the user,
/// 2026-11-25).
bool _waliNaja(Variant v) =>
    v.surah == 38 &&
    (v.ayah == 23 && v.word == 7 || v.ayah == 69 && v.word == 2) &&
    v.description.contains('إسكان');

/// «أَمَنۡ هُوَ قَٰنِتٌ» (الزمر ٩) lightened: «أَمَنْ خَفَّ حِرْمِيٌّ فَشَا» (1005)
/// (the user, 2026-11-25).
bool _amman(Variant v) =>
    v.surah == 39 &&
    v.ayah == 9 &&
    v.word == 0 &&
    v.description == 'بتخفيف الميم';

/// «يَلۡحَدُونَ» (الأعراف ١٨٠، النحل ١٠٣، فصلت ٤٠): «وَحَيْثُ يُلْحِدُونَ بِفَتْحِ
/// الضَّمِّ وَالْكَسْرِ فُصِّلَا» (708) alone, the other bayts of the chapter
/// left out (the user, 2026-11-25); in النحل «وَفِي النَّحْلِ وَالَاهُ
/// الْكِسَائِيْ» (709) with it, Khalaf al-'Ashir's after the Durrah's silence.
Set<int> _yulhidun(Variant v) {
  if (!v.description.startsWith('بفتح الياء وفتح الحاء')) return const {};
  if (v.surah == 7 && v.ayah == 180 && v.word == 7 ||
      v.surah == 41 && v.ayah == 40 && v.word == 2) {
    return const {708};
  }
  if (v.surah == 16 && v.ayah == 103 && v.word == 9) return const {708, 709};
  return const {};
}

/// Hamza's «وَٱلسَّاعَةَ» (الجاثية ٣٢): «وَوَالسَّاعَةَ ارْفَعْ غَيْرَ حَمْزَةَ»
/// (1033); Khalaf al-'Ashir reads it as Hafs, «وَالسَّاعَةَ الرَّفْعُ فُصِّلَا»
/// (the Durrah's 206) (the user, 2026-11-25).
bool _wasSaata(Variant v) =>
    v.surah == 45 &&
    v.ayah == 32 &&
    v.word == 6 &&
    v.description == 'بفتح التاء';

/// «ٱلۡمُنشِـَٔاتُ» (الرحمن ٢٤) with the kasra: «وَفِى الْمُنْشَآتُ الشِّينُ
/// بِالْكَسْرِ فَاحْمِلَا / صَحِيحاً بِخُلْفٍ» (1053، 1054), Hamza's alone and
/// Shu'ba's by khulf (the user, 2026-11-25).
bool _munshaat(Variant v) =>
    v.surah == 55 && v.ayah == 24 && v.word == 2 && v.kind == VariantKind.farsh;

/// Hamza's big idgham of the ta (الصافات ١-٣، الذاريات ١), Khallad's by khulf
/// (المرسلات ٥، العاديات ٣): «وَصَفًّا وَزَجْراً ذِكْراً ادْغَمَ حَمْزَةٌ … / وَخَلاَّدُهُمْ
/// بِالْخُلْفِ فَالْمُلْقِياَتِ فَالْمُغِيرَاتِ فِي ذِكْراً وَصُبْحاً» (993، 994) (the
/// user, 2026-11-25).
bool _hamzaKabir(Variant v) =>
    v.rule == 'idgham_kabir' &&
    v.word == 0 &&
    const {
      '37:1',
      '37:2',
      '37:3',
      '51:1',
      '77:5',
      '100:3',
    }.contains('${v.surah}:${v.ayah}') &&
    const {'khalaf_hamzah', 'khallad'}.contains(v.riwayaId);

/// al-Kisa'i's letters before the feminine ha (339-342).
enum _KisaiHa { leaned, haqq, akhar }
