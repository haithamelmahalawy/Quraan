class Surah {
  const Surah({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.ayahCount,
    required this.startPage,
  });

  final int number;
  final String nameAr;
  final String nameEn;
  final int ayahCount;
  final int startPage;
}

class Ayah {
  Ayah({
    required this.surah,
    required this.number,
    required this.page,
    required this.juz,
    required this.words,
  });

  final int surah;
  final int number;
  final int page;
  final int juz;

  /// Reading-independent quarter boundary (1..240), and juz boundary.
  int? rubStart;
  bool juzStart = false;

  /// Hafs words (KFGQPC Uthmanic encoding), without the ayah number.
  final List<String> words;

  /// The same words as glyphs of the QCF V2 page font (empty for a word
  /// drawn together with the previous one), and the ayah-end ornament.
  List<String>? glyphs;
  String? endGlyph;
}

/// Word-level difference between a riwaya and Hafs.
class Variant {
  const Variant({
    required this.riwayaId,
    required this.surah,
    required this.ayah,
    required this.word,
    required this.count,
    required this.text,
    required this.kind,
    this.description = '',
    this.rule = '',
    this.certified = false,
    this.bookHow = '',
    this.bookFarsh = false,
    this.bookWujuh = '',
    this.stopOnly = false,
    this.stopText = '',
    this.marginText = '',
    this.ownWays = false,
    this.omission = false,
    this.usulText = '',
    this.usulWays = const [],
    this.usulKind = '',
    this.hamesh = false,
    this.bandOnly = false,
    this.noBand = false,
    this.bandNote = '',
    this.circledHamza = '',
  });

  /// A comparison's word read as Hafs's but for the second hamza of two
  /// words changed: the letter circled in the hamza's place (ٱلشُّهَدَآءِ أَن
  /// for Warsh and Ruways, the user, 2026-12-16).
  final String circledHamza;

  /// A word on the reading told beside the word in the usul below the page,
  /// under its chapter (Ibn Dhakwan's «وَزَادَهُۥ (بخلف)», the user,
  /// 2026-11-21), not in the hamesh of the farsh.
  final String bandNote;

  /// Told in the usul below the page alone (رَءَا كَوۡكَبٗا، الأنعام ٧٦, the two
  /// words): never drawn, coloured nor in the hamesh (the user, 2026-11-19).
  final bool bandOnly;

  /// Colours its letters but is not told in the usul below the page, a row
  /// of [bandOnly] telling it there.
  final bool noBand;

  final String riwayaId;
  final int surah;
  final int ayah;

  /// Index of the first Hafs word in the ayah.
  final int word;

  /// Number of Hafs words the reading replaces (usually 1).
  final int count;

  /// The words as read in this riwaya (empty when the words are dropped).
  final String text;

  /// Only an explicit raw farsh omission may erase a word. A blank book note
  /// or a rule without written text is an annotation, never a Quran deletion.
  bool get canReplaceText =>
      !stopOnly &&
      (text.isNotEmpty ||
          omission ||
          (kind == VariantKind.farsh && rule.isEmpty && description.isEmpty));
  final VariantKind kind;

  /// How the reading differs, in Arabic: "بالتاء", "بضم الهاء", ...
  final String description;

  /// The recitation rule it applies, for readings made by applying a rule
  /// to the Hafs text (tool/build_usul.dart): 'badal' (madd al-badal),
  /// 'tarqiq' (of the ra), 'taghliz' (of the lam), 'sakt'; empty otherwise.
  /// 'kharouf' when the reading comes from the certified source alone.
  final String rule;

  /// Stated by the certified source, «التسهيل لقراءات التنزيل»: this riwaya
  /// reads the word differently from Hafs.
  final bool certified;

  /// How the certified source words the reading (بتسهيل الهمزة الثانية),
  /// told in place of [description] once [certified]; may be empty.
  final String bookHow;

  /// Stated in the farsh of the certified source (ya' al-idafa, عليهُم, ...),
  /// not only among its imala or idgham.
  final bool bookFarsh;

  /// The riwaya's two ways, as the certified source states them
  /// (بوجهين: الأول كحفص، والثاني: «بَيْئَسٍ»); empty when it has one.
  final String bookWujuh;

  /// This rule applies on stopping, rather than in continuous recitation.
  final bool stopOnly;

  /// Reviewed stopping form, shown in the margin without changing wasl text.
  final String stopText;

  /// How the margin writes the reading when the page keeps the rasm form
  /// (أَاءِنَّا beside the page's أَٰءِنَّا); empty otherwise.
  final String marginText;

  /// The note tells the riwaya's ways itself: the certified source's ways
  /// (when they belong to another word of the place) are not added.
  final bool ownWays;

  /// An explicitly reviewed lexical omission, rather than an empty annotation.
  final bool omission;

  /// Both Hafs words of a rule at a word boundary (also across ayahs).
  final String usulText;

  /// The accepted ways of this general rule, shown once in its margin key.
  final List<String> usulWays;

  /// The kind of its chapter this row is, when its builder tells it: the
  /// divisions of «الوقف على الهمز» by the guide of al-Ashab.
  final String usulKind;

  /// A general rule with a reviewed note of its faces, told in the hamesh
  /// as well as by its colour (يَصۡلَىٰهَا: taghliz with fath, or tarqiq
  /// with taqlil).
  final bool hamesh;

  String? get hamzaReplacement => switch (rule) {
    'ibdal_waw' => 'و',
    'ibdal_ya' => 'ي',
    // ٱلۡهُدَى ٱئۡتِنَا: after the fatha, an alif in wasl.
    'ibdal_single' when description.startsWith('بإبدال الهمزة ألفًا وصلاً') =>
      'ا',
    // Abu Ja'far's «يَٰصَٰلِحُ ٱئۡتِنَا»، «ٱؤۡتُمِنَ»: the hamza after the wasl
    // a waw or a ya, its mark on Hafs's word, not the letter written in.
    // Not al-Susi's: his written with the letter, as his «جِيتَنَا» (the
    // user, 2026-12-01).
    'ibdal_single'
        when RegExp('^ٱ[وي]').hasMatch(text) &&
            !const {'duri_abuamr', 'susi'}.contains(riwayaId) =>
      text[1],
    'tasheel_pair'
        when riwayaId == 'warsh' &&
            usulText.contains(' ') &&
            RegExp(r'ءِ[ۖ-ۭ]*$').hasMatch(usulText.split(' ').first) &&
            usulText.split(' ').last.startsWith('إِ') =>
      'ي',
    // Al-Bazzi's, Abu 'Amr's and Abu Ja'far's ibdal, their first face
    // (يَشَآءُ إِلَىٰ): the waw in a circle (the user, 2026-11-27).
    'tasheel_pair'
        when const {
              'bazzi',
              'ibn_wardan',
              'ibn_jammaz',
              'duri_abuamr',
              'susi',
            }.contains(riwayaId) &&
            (usulWays.firstOrNull?.startsWith('إبدال الهمزة الثانية واوًا') ??
                false) =>
      'و',
    // Abu Ja'far's «وُقِتَتۡ» (المرسلات ١١): the waw in a circle on Hafs's
    // alif, its own description and bab kept.
    _
        when surah == 77 &&
            ayah == 11 &&
            word == 2 &&
            const {'ibn_wardan', 'ibn_jammaz'}.contains(riwayaId) &&
            text.startsWith('أ') =>
      'و',
    _ => null,
  };

  /// Told in the hamesh: the riwaya's farsh, and what the certified source
  /// states in its farsh. Usul are told by their colour, in the page's key.
  bool get inHamesh =>
      rule == 'comparison' ||
      rule == 'reviewed_farsh' ||
      hamesh ||
      !isUsul &&
          !(rule.isNotEmpty && rule != 'kharouf') &&
          (bookFarsh || (!isUsul && (certified || kind == VariantKind.farsh)));

  /// The short explanation to show: the riwaya file's (بفتح النون وتشديد
  /// الجيم), else the certified source's wording.
  String get shownDescription {
    // The opposite reading shown beside Yaqub is malik without the alif.
    // Do not repeat an unrelated preceding-mim explanation at this word.
    if (surah == 1 && ayah == 4 && word == 0 && text == 'مَلِكِ') {
      return 'بحذف الألف';
    }
    final own = description.isNotEmpty ? description : bookHow;
    // Ways the riwaya's own note already tells are not told again; nor the
    // book's beginning with the word where the note tells it (إِمِّهَٰتِكُمۡ،
    // النور ٦١, the user, 2026-12-01).
    // The book's two ways on a line of their own, «بوجهين» at its head
    // (خَطِيٓـَٔتُهُۥ: «بإثبات الألف» then «بوجهين: …», the user, 2026-12-10).
    return [
      own,
      if (!own.contains('بوجهين') && !own.contains('حالة الابتداء')) bookWujuh,
    ].where((s) => s.isNotEmpty).join('\n');
  }

  Variant withCertified([
    String how = '',
    bool farsh = false,
    String wujuh = '',
  ]) => Variant(
    riwayaId: riwayaId,
    surah: surah,
    ayah: ayah,
    word: word,
    count: count,
    text: text,
    // A certified tanween change stays farsh even when its source also
    // mentions a madd face and originally tagged the row as usul.
    kind: farsh && rule.isEmpty && description.contains('تنوين')
        ? VariantKind.farsh
        : kind,
    description: description,
    rule: rule,
    certified: true,
    bookHow: how,
    bookFarsh: farsh,
    // Retain an explicitly reviewed ordering/wording of the book's faces.
    bookWujuh: bookWujuh.isNotEmpty || ownWays ? bookWujuh : wujuh,
    stopOnly: stopOnly,
    stopText: stopText,
    marginText: marginText,
    ownWays: ownWays,
    omission: omission,
    usulText: usulText,
    usulWays: usulWays,
    usulKind: usulKind,
    hamesh: hamesh,
    bandOnly: bandOnly,
    noBand: noBand,
    bandNote: bandNote,
  );

  /// A reading with imala (or taqlil, the lesser imala).
  bool get isImala =>
      (text.contains('۪') &&
          // The easing dot on a hamza's tooth (اَىِ۪نَّكُمْ), no imala.
          !text.contains('\u0649\u0650\u06ea') &&
          !const {
            'tasheel_word',
            'tasheel_pair',
            'tasheel_pair_first',
            'hamza_wasl',
            'ha_antum',
            // «ٱلَّــٰٓى۪», Warsh's dot under its ya.
            'hamza_mutatarrif',
          }.contains(rule)) ||
      RegExp(r'إمالة|الإمالة|تقليل|التقليل|بين اللفظين')
          .hasMatch(description) ||
      (description.contains('بين بين') &&
          !RegExp('همز|تسهيل').hasMatch(description));

  /// Qalun's «ٱلتَّوۡرَىٰةَ», fath and taqlil with the fath preferred: told as
  /// taqlil, and written as Hafs's without its sign.
  bool get fathPreferred => rule == 'fath_taqlil';

  /// Lesser imala that applies only when stopping on this word.
  bool get isStoppingTaqlil =>
      stopOnly && isImala && description.contains('تقليل');

  /// Shown in green, like imala: madd al-badal.
  bool get isBadal => rule == 'badal';

  bool get isLinHamz =>
      const {'lin_hamz', 'lin_hamz_exception', 'lin_hamz_sawat'}.contains(rule);

  /// Shown in orange: tarqiq of the ra, taghliz of the lam.
  bool get isTarqiqOrTaghliz => rule == 'tarqiq' || rule == 'taghliz';

  /// A source reminder of a rule's exception, not a difference from Hafs.
  bool get isMarginNote =>
      hamesh ||
      riwayaId == 'warsh' &&
          text.isEmpty &&
          RegExp('لا ترقق راؤه.*أعجمي').hasMatch('$description $bookHow');

  /// Written and read as Hafs on the page: Khalaf's idgham without ghunna
  /// in the waw and the ya is all that differs. Told only in the readings
  /// of the word.
  bool get readsAsHafs => rule == 'ghunna';

  /// Sakt (Khalaf) before a hamza, on ال and on شيء.
  bool get isSakt => rule == 'sakt';

  /// A reading by one of the riwaya's general rules (usul) alone: imala or
  /// taqlil (with the madd that goes with it), madd al-badal, tarqiq,
  /// taghliz, sakt, and the rest of the usul kind (silah, idgham, madd).
  /// The page explains these once by their colour instead
  /// of a note at each word.
  bool get isUsul =>
      rule != 'comparison' &&
      rule != 'reviewed_farsh' &&
      ((rule.isNotEmpty && rule != 'kharouf') ||
          (kind == VariantKind.usul && rule != 'kharouf') ||
          isQasr ||
          (isImala &&
              (description.isEmpty || _imalaOnly.hasMatch(description))) ||
          _onlyGeneralRules(description) ||
          _hamzaUntold);

  /// A hamza told by no rule and outside the book's farsh (يَامُرُكُمُۥ
  /// «بإبدال الهمزة وضم الراء»): usul, as the page's key tells it, so that it
  /// is compared and coloured. Its hamza kept is as Hafs (بتحقيق الهمزتين،
  /// فَٱدَّٰرَْٰٔتُمۡ «الهمز وحذف الهمزة»).
  bool get _hamzaUntold =>
      kind == VariantKind.hamza &&
      rule.isEmpty &&
      !certified &&
      !bookFarsh &&
      !description.contains('تحقيق') &&
      !RegExp('^ب?الهمز وحذف').hasMatch(description);

  /// Qasr of the separated madd (Qalun, Ibn Kathir, al-Susi): بِمَا أُنزِلَ.
  bool get isQasr => description == 'بالقصر';

  static final _imalaOnly = RegExp(
    r'^(ب?ال|ب)?(إمالة|تقليل)( الألف| الراء والألف)?'
    r'( و?مدها \d حركات| ومد المتصل \d حركات| والقصر)?$',
  );

  // A source may combine silah, hamza handling and madd in a row tagged
  // farsh. A remaining lexical/vowel change keeps it a farsh reading.
  static bool _onlyGeneralRules(String description) {
    if (description.isEmpty) return false;
    final plain = description.replaceAll(RegExp('[ً-ٰٟ]'), '');
    final rest = plain
        .replaceAll(_generalRules, '')
        .replaceAll(RegExp(r'[بو،\s]'), '');
    return rest.isEmpty;
  }

  static final _generalRules = RegExp(
    r'صلة (ميم الجمع|الميم|هاء الضمير|الهاء)|ترك صلة الهاء|'
    r'تخفيف الهمزة|تسهيل الهمزة( الثانية| الأولى)?( بين بين)?|'
    r'إبدال الهمزة( الثانية| الأولى)? (ألفا|واوا|ياء)( خالصة| خالصا| مكسورة| مفتوحة)?( وصلا)?|حذف الهمزة|'
    r'نقل حركة الهمزة (إلى اللام|إليها)|'
    // The madd before an eased hamza (إِسۡرَٰٓءِ۬يلَ): «مع التوسط أو القصر».
    r'مع (التوسط|المد) (?:أو |و)القصر|'
    r'ثلاثة البدل|مد البدل|الإمالة|التقليل|الإدغام|المد|القصر',
  );
}

enum VariantKind {
  /// Letters or vowels differ (farsh, ya'at al-idafa, ...).
  farsh('f', 'الفرش والحركات', 'Letters & vowels'),

  /// Hamza handled differently (ibdal, tasheel, naql, isqat).
  hamza('h', 'الهمزات', 'Hamza'),

  /// Only recitation marks differ: madd, silah, imala, idgham.
  usul('u', 'المدود والإمالة والصلة والإدغام', 'Madd, imala, silah, idgham');

  const VariantKind(this.code, this.labelAr, this.labelEn);

  final String code;
  final String labelAr;
  final String labelEn;

  static VariantKind fromCode(String code) =>
      values.firstWhere((k) => k.code == code);
}
