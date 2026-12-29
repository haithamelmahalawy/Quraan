/// The kinds of «الوقف على الهمز», by the guide of al-Ashab (أصول الأصحاب من
/// الشاطبية والدرة، ص3–7), for Hamza and for Hisham with him in the final
/// hamza: the same divisions for every reader of the chapter.
library;

/// The kinds, in the order they are told: the article, the separated sakin,
/// then the hamza by what it is and what is before it.
const waqfHamzaKinds = [
  'الوقف على لام التعريف',
  'الوقف على الساكن المفصول',
  'الهمز الساكن',
  'الهمز المتحرك بعد ساكن صحيح',
  'الهمز المتوسط بعد ألف',
  'الهمز المتطرف بعد ألف',
  'الهمز بعد واو أو ياء ساكنتين',
  'الهمز المتحرك بعد متحرك',
  'الهمز المتوسط بحرف زائد',
];

typedef _Letter = ({String base, String marks});

/// A word's letters, each with its marks, the pause marks aside.
List<_Letter> _letters(String word) => [
  for (final m in RegExp(
    r'([^ً-ٰٟۖ-ۭ])([ً-ٰٟۖ-ۭ]*)',
  ).allMatches(word.replaceAll(RegExp('[ۖ-ۛ]'), '')))
    (base: m[1]!, marks: m[2]!),
];

bool _isHamza(_Letter c) =>
    'ءأإؤئآ'.contains(c.base) || RegExp('[ٕٔ]').hasMatch(c.marks);

String _vowelOf(_Letter c) {
  if (c.base == 'آ') return 'a';
  if (RegExp('[ًَٗ]').hasMatch(c.marks)) return 'a';
  if (RegExp('[ٌُٞ]').hasMatch(c.marks)) return 'u';
  if (RegExp('[ٍِٖ]').hasMatch(c.marks)) return 'i';
  if (c.base == 'إ') return 'i';
  return '';
}

/// The bare letters of a word, each hamza and the article's alif a «ء».
String _bare(List<_Letter> cs) => cs
    .map((x) => _isHamza(x) && x.base != 'ٱ' ? 'ء' : x.base)
    .join()
    .replaceAll(RegExp('[ٱأإؤئآ]'), 'ء')
    .replaceAll('ـ', '');

bool _prefixed(List<_Letter> cs, int k) {
  // Each added letter moved: not the madd of «سُوٓءَ».
  bool added(_Letter x, String of) =>
      // Not one with an alif after it (أَسَٰٓـُٔواْ: the hamza after an alif).
      of.contains(x.base) && _vowelOf(x) != '' && !x.marks.contains('ٰ') ||
      (x.base == 'ه' || x.base == 'ي') && x.marks.contains('ٰ');
  // One letter (بِأَيِّكُمُ), or two: a waw, fa, lam or hamza of the question
  // before another (وَلِأَبَوَيۡهِ، فَبِأَيِّ، أَفَأَمِنَ، لَبِإِمَامٖ), not سَبَإِ nor بَلَٰٓؤُاْ.
  final ok = k == 1
      ? added(cs[0], 'وفبلكسءأ')
      : k == 2 && added(cs[0], 'وفءأل') && added(cs[1], 'وفبلكس');
  return ok && _notRoot(cs);
}

bool _notRoot(List<_Letter> cs) {
  final bare = _bare(cs);
  // فِئَةٞ، فِئَتَيۡنِ: the fa of the root, with its kasra; the added fa is opened
  // (فَأَتَمَّهُنَّ، فَأَتَىٰ).
  if (RegExp('^(فءة|فءت)').hasMatch(bare)) return _vowelOf(cs[0]) != 'i';
  // The sin of «سَأَلَ» of the root, not the future's (سَـَٔاوِيٓ، سَأُصۡرِفُ،
  // سَأُلۡقِي); the ba before «إِسۡحَٰق» added, not «بَأۡس»'s (نهج حمزة; the
  // user, 2026-11-18).
  return !RegExp('^(سءل(?!قي)|سا|فءاد|بءيس|بءس(?!م|حق)|لءلء|كءس|ءءمة)')
      .hasMatch(bare);
}

/// The hamza at the letter [k] of [word] made a middle one by a letter added
/// before it: «هيا لكسب الوفاء» (وَأَوۡحَىٰ، هَٰٓأَنتُمۡ). Not «سَأَلَ»، its sin
/// of the root, nor «بَأۡس».
bool waqfHamzaPrefixedAt(String word, int k) => _prefixed(_letters(word), k);

/// The kind of the hamza at the letter [k] of [word], [k] counted as the
/// word's letters with their marks.
String waqfHamzaKindAt(String word, int k) {
  final cs = _letters(word);
  final c = cs[k];
  final before = k > 0 ? cs[k - 1] : null;
  final last = cs.sublist(k + 1).every((x) => x.base == 'ا');
  if (before == null) return 'الوقف على الساكن المفصول';
  // «لۡـَٔيۡكَةِ» (الشعراء ١٧٦، ص ١٣): the article, its alif unwritten (the
  // user, 2026-11-25).
  if (before.base == 'ل' && k == 1 && _vowelOf(before) == '') {
    return 'الوقف على لام التعريف';
  }
  if (before.base == 'ل' &&
      k >= 2 &&
      (cs[k - 2].base == 'ٱ' ||
          cs[k - 2].base == 'ا' ||
          // لِلۡإِيمَٰنِ: the article's alif dropped after the lam (لَلۡأَخِرَةُ too).
          cs[k - 2].base == 'ل' && _vowelOf(cs[k - 2]) != '') &&
      _vowelOf(before) == '') {
    return 'الوقف على لام التعريف';
  }
  if (_vowelOf(c) == '' && c.base != 'آ' && !last) return 'الهمز الساكن';
  if (_prefixed(cs, k)) return 'الهمز المتوسط بحرف زائد';
  if (before.base == 'ا' || before.base == 'آ' || before.marks.contains('ٰ')) {
    return last ? 'الهمز المتطرف بعد ألف' : 'الهمز المتوسط بعد ألف';
  }
  if (_vowelOf(before) == '' || RegExp('[ْۡ]').hasMatch(before.marks)) {
    return const {'و', 'ي', 'ى'}.contains(before.base)
        ? 'الهمز بعد واو أو ياء ساكنتين'
        : 'الهمز المتحرك بعد ساكن صحيح';
  }
  // A final hamza after a moved letter is quiet in the stop (ٱقۡرَأۡ، يَبۡدَؤُاْ).
  return last ? 'الهمز الساكن' : 'الهمز المتحرك بعد متحرك';
}

/// The kind of [word]'s last hamza, read as the stop meets it; null when the
/// word has no hamza after its first letter.
String? waqfHamzaKindOfFinal(String word) {
  final cs = _letters(word);
  for (var k = cs.length - 1; k > 0; k--) {
    if (_isHamza(cs[k])) return waqfHamzaKindAt(word, k);
  }
  return null;
}

/// Khallad's two faces of the sakt on the article and on «شيء»: the sakt,
/// and without it the first, «المقدّم» (the user, 2026-11-24).
const khalladSaktWays = ['السكت', 'عدم السكت، وهو المقدّم'];

/// The rawm's easing with the madd of a final hamza after an alif, for
/// Hamza and Hisham each by his own length of the joined madd (Hamza's six,
/// Hisham's less): one wording for both (the user, 2026-12-02).
/// Hisham and Hamza in one row: «على مذهب الراوي»; each alone by his own
/// (السَّمَاءِ، يَشَاءُ, the user, 2026-12-20).
const rawmMaddOwn =
    'تسهيلها بالروم مع المد (على مذهب الراوي في المد المتصل: فلهشام التوسط، ولحمزة الإشباع)';
const rawmMaddHisham =
    'تسهيلها بالروم مع المد (على مذهب هشام في المد المتصل وهو التوسط)';
const rawmMaddHamza =
    'تسهيلها بالروم مع المد (على مذهب حمزة في المد المتصل وهو الإشباع)';

/// A reader's own rawm with the madd as the shared one, to group by.
String rawmMaddShared(String way) =>
    way == rawmMaddHisham || way == rawmMaddHamza ? rawmMaddOwn : way;

/// [told] of a row of [readers]: the shared rawm with the madd each one's
/// own where he is alone.
String rawmMaddOf(String told, Iterable<String> readers) {
  if (!told.contains(rawmMaddOwn)) return told;
  final hisham = readers.contains('hisham');
  final hamza = readers.any((r) => r == 'khalaf_hamzah' || r == 'khallad');
  if (hisham && !hamza) return told.replaceAll(rawmMaddOwn, rawmMaddHisham);
  if (hamza && !hisham) return told.replaceAll(rawmMaddOwn, rawmMaddHamza);
  return told;
}

/// A final hamza on a waw after an alif (أَبۡنَٰٓؤُاْ، ٱلۡعُلَمَٰٓؤُاْ،
/// جَزَٰٓؤُاْ): its five faces of the qiyas, then its seven of the rasm, for
/// Hamza and Hisham alike (the user, 2026-12-02).
const qiyasFive = [
  'إبدالها ألفًا مع القصر',
  'إبدالها ألفًا مع التوسط',
  'إبدالها ألفًا مع الإشباع',
  rawmMaddOwn,
  'تسهيلها بالروم مع القصر',
];
const rasmSevenWaw = [
  'إبدالها واوًا على الرسم مع السكون والقصر',
  'إبدالها واوًا على الرسم مع السكون والتوسط',
  'إبدالها واوًا على الرسم مع السكون والمد',
  'إبدالها واوًا على الرسم مع الإشمام والقصر',
  'إبدالها واوًا على الرسم مع الإشمام والتوسط',
  'إبدالها واوًا على الرسم مع الإشمام والمد',
  'إبدالها واوًا على الرسم مع الروم والقصر',
];

/// [ways] as told: «باثني عشر وجهًا: أولًا الخمس القياس (…)، ثانيًا السبع
/// على الرسم (…)» (the user, 2026-12-02),
/// any other joined by «أو».
String waqfWaysText(List<String> ways) {
  final rasm = [
    for (final w in ways)
      if (w.contains('على الرسم')) w,
  ];
  final qiyas = [
    for (final w in ways)
      if (!w.contains('على الرسم')) w,
  ];
  if (qiyas.length != 5 || rasm.length != 7) return ways.join('، أو ');
  return 'باثني عشر وجهًا: أولًا الخمس القياس (${qiyas.join('، أو ')})، ثانيًا السبع على الرسم '
      '(${rasm.map((w) => w.replaceFirst(' على الرسم', '')).join('، أو ')})';
}
