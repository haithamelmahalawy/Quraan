part of 'build_ashab_usul.dart';

/// A letter of a word and its marks.
typedef _Cluster = ({String base, String marks});

List<_Cluster> _letters(String word) => [
  for (final m in RegExp(
    r'([^ً-ٰٟۖ-ۭ])([ً-ٰٟۖ-ۭ]*)',
  ).allMatches(word.replaceAll(RegExp('[ۖ-ۛ]'), '')))
    (base: m[1]!, marks: m[2]!),
];

bool _isHamza(_Cluster c) =>
    'ءأإؤئآ'.contains(c.base) || RegExp('[ٕٔ]').hasMatch(c.marks);

/// The vowel of a letter: 'a', 'u', 'i', or '' when quiet or unmarked.
String _vowelOf(_Cluster c) {
  if (c.base == 'آ') return 'a';
  if (RegExp('[ًَٗ]').hasMatch(c.marks)) return 'a';
  if (RegExp('[ٌُٞ]').hasMatch(c.marks)) return 'u';
  if (RegExp('[ٍِٖ]').hasMatch(c.marks)) return 'i';
  if (c.base == 'إ') return 'i';
  return '';
}

/// «الوقف على الهمز» of Hamza in the middle of the word, by the guide's
/// divisions, worded as Hisham's rows («وقفًا: إبدالها ألفًا ساكنة»): the
/// quiet hamza made a letter of the vowel before it; the moved one after a
/// sakin moved onto it (النقل), after an alif eased with the madd or the
/// qasr, after a waw or a ya merged or moved; after a moved letter by the
/// nine forms; after a prefix (وَأَوۡحَىٰ، هَٰٓأَنتُمۡ) kept or eased, Khalaf's
/// first face the tahqiq and Khallad's the easing.
int _waqfMiddle(String id, List<_Word> words, void Function(List row) put) {
  if (!_hamza.contains(id)) return 0;
  final khallad = id == 'khallad';
  var n = 0;
  for (final w in words) {
    final m = _middleOf(w.t, khallad);
    if (m.faces.isEmpty) continue;
    put(_middleRow(w.s, w.a, w.w, w.t, m));
    n++;
  }
  return n;
}

typedef _Middle = ({List<List<String>> faces, String? kind, int? nasbAt});

/// The stop row of [m], the faces of the hamzas of [text].
List _middleRow(int s, int a, int w, String text, _Middle m) {
  // Two hamzas of a word: each with its own faces, told hamza by hamza.
  final ways = m.faces.length == 1 ? m.faces.single : [_byHamza(m.faces)];
  return [
    s,
    a,
    w,
    1,
    '',
    'u',
    'وقفًا: ${ways.join('، أو ')}',
    'hisham_waqf',
    {
      'source': ashabSource,
      'stopOnly': true,
      'ways': ways,
      'context': text,
      'kind': m.kind,
      '_parts': m.faces,
      '_nasbAt': ?m.nasbAt,
    },
  ];
}

/// The faces of the hamzas of [text] not at its head nor its end (the end's
/// are Hisham's rows), and its kind. [finalSakin]: a final quiet hamza too
/// (Hamza's own «ٱلسَّيِّئۡ», which no row of Hisham's tells).
_Middle _middleOf(String text, bool khallad, {bool finalSakin = false}) {
  final cs = _letters(text);
  final faces = <List<String>>[];
  String? kind;
  int? nasbAt;
  for (var k = 1; k < cs.length; k++) {
    if (!_isHamza(cs[k])) continue;
    // The final hamza (a silent alif after it aside): Hisham's rows; but
    // «شَيۡـًٔا», which his rows do not tell: the naql or the merging (the
    // guide, p3: «والنقل في ﴿شَيْءٍ﴾ و﴿شَيْئًا﴾»).
    // The rasm's silent letters after it (نَّبَإِيْ) as the alif.
    if (cs
        .sublist(k + 1)
        .every(
          (x) =>
              x.base == 'ا' ||
              'وي'.contains(x.base) && RegExp('[ْ۟]').hasMatch(x.marks),
        )) {
      if (RegExp('شَيۡ').hasMatch(text) && RegExp('[ًٗ]').hasMatch(text)) {
        faces.add(const [
          'نقل حركتها إلى الساكن قبلها',
          'إبدالها من جنس ما قبلها وإدغامه فيه',
        ]);
        kind ??= waqfHamzaKindAt(text, k);
        continue;
      }
      // With the tanween of the nasb and its alif (جُزۡءٗا، خَطَـٔٗا، سُوٓءٗا،
      // هَنِيٓـٔٗا), not after an alif (told apart): a middle hamza at the
      // stop, by its divisions (نهج حمزة; the user, 2026-11-18).
      final before = cs[k - 1];
      // Or its fatha and the iqlab's mim (هَنِيٓـَٔۢا).
      final nasb =
          (RegExp('[ًٗ]').hasMatch(cs[k].marks) ||
              cs[k].marks.contains('َ') && cs[k].marks.contains('ۢ')) &&
          k + 1 < cs.length &&
          before.base != 'ا' &&
          !before.marks.contains('ٰ');
      // Its fatha before a read alif (رَءَا، تَبَوَّءَا، تَرَٰٓءَا): middle
      // too (نهج حمزة; the user, 2026-11-18).
      final fatha =
          cs[k].marks.contains('َ') &&
          k + 1 < cs.length &&
          !RegExp('[ْۡ۟]').hasMatch(cs[k + 1].marks);
      final quiet =
          finalSakin &&
          k + 1 == cs.length &&
          RegExp('[ْۡ]').hasMatch(cs[k].marks);
      if (nasb || fatha || quiet) {
        final f = _middleFaces(text, cs, k, khallad);
        if (f.isNotEmpty) {
          if (nasb) nasbAt = faces.length;
          faces.add(f);
          kind ??= waqfHamzaKindAt(text, k);
        }
      }
      continue;
    }
    final f = _middleFaces(text, cs, k, khallad);
    if (f.isEmpty) continue;
    faces.add(f);
    kind ??= waqfHamzaKindAt(text, k);
  }
  return (faces: faces, kind: kind, nasbAt: nasbAt);
}

const _lamNote = 'من سكت فله السكت والنقل، ومن لم يسكت فله النقل';

/// The stop on the hamzas of Hamza's reading that Hafs's text has not
/// (هُزۡؤٗا، جَبۡرَئِيلَ، مِيكَٰٓئِيلَ), from «نهج حمزة في الوقف على كل همزة»
/// (the user, 2026-11-17).
int _waqfOwn(String id, List<_Word> words, void Function(List row) put) {
  if (!_hamza.contains(id)) return 0;
  final own = [
    (
      RegExp('هُزُو[ًٗ]ا'),
      (String t) =>
          t.replaceFirstMapped(RegExp('هُزُو([ًٗ])ا'), (m) => 'هُزۡؤ${m[1]}ا'),
      'الهمز المتحرك بعد ساكن صحيح',
      const ['نقل حركتها إلى الساكن قبلها', 'إبدالها واوًا على الرسم'],
    ),
    (
      RegExp('جِبۡرِيل'),
      (String t) =>
          t.replaceFirst('جِبۡرِيل', 'جَبۡرَئِيل').replaceAll('ـ', ''),
      'الهمز المتحرك بعد متحرك',
      const ['تسهيلها بين بين'],
    ),
    (
      RegExp('مِيكَىٰل'),
      (String t) => t.replaceFirst('مِيكَىٰل', 'مِيكَٰٓئِيل'),
      'الهمز المتوسط بعد ألف',
      const ['تسهيلها بين بين مع المد', 'تسهيلها بين بين مع القصر'],
    ),
  ];
  var n = 0;
  for (final w in words) {
    for (final (match, text, kind, ways) in own) {
      if (!match.hasMatch(w.t)) continue;
      put([
        w.s,
        w.a,
        w.w,
        1,
        '',
        'u',
        'وقفًا: ${ways.join('، أو ')}',
        'hisham_waqf',
        {
          'source': ashabSource,
          'stopOnly': true,
          'ways': ways,
          'context': text(w.t).replaceAll(RegExp('[ۖ-ۛ]'), ''),
          'kind': kind,
          // His own hamza, kept where his farsh comes later (التحريم ٤).
          '_own': true,
        },
      ]);
      n++;
    }
  }
  return n;
}

/// The faces of the hamza at [k] of the word [cs], not its first letter.
List<String> _middleFaces(String word, List<_Cluster> cs, int k, bool khallad) {
  // The rasm's silent alif before it (مِاْئَةَ، مِاْئَتَيۡنِ): after the letter
  // before that, the ya of the kasra (نهج حمزة; the user, 2026-11-18).
  if (k >= 2 &&
      cs[k - 1].base == 'ا' &&
      RegExp('[ْ۟]').hasMatch(cs[k - 1].marks)) {
    return _middleFaces(
      word,
      [...cs.sublist(0, k - 1), ...cs.sublist(k)],
      k - 1,
      khallad,
    );
  }
  final c = cs[k], before = cs[k - 1];
  final vowel = _vowelOf(c);
  final bare = cs
      .map((x) => _isHamza(x) && x.base != 'ٱ' ? 'ء' : x.base)
      .join()
      .replaceAll(RegExp('[ٱأإؤئآ]'), 'ء')
      .replaceAll('ـ', '');
  const quietMark = '[ْۡ]';
  // After «أل»: the sakt and the naql; «لۡـَٔيۡكَةِ» too, the article's alif
  // not written (نهج حمزة; the user, 2026-11-18).
  if (k == 1 && before.base == 'ل' && RegExp('[ْۡ]').hasMatch(before.marks)) {
    return const ['النقل', 'السكت ($_lamNote)'];
  }
  if (before.base == 'ل' &&
      k >= 2 &&
      (cs[k - 2].base == 'ٱ' ||
          cs[k - 2].base == 'ا' ||
          // لِلۡإِيمَٰنِ: the article's alif dropped after the lam (لَلۡأَخِرَةُ too).
          cs[k - 2].base == 'ل' && _vowelOf(cs[k - 2]) != '') &&
      _vowelOf(before) == '') {
    // The naql and the sakt for both narrators, as «نهج حمزة في الوقف على كل
    // همزة» (the user, 2026-11-17, over the guide's Khallad the naql alone),
    // with who takes which.
    return const ['النقل', 'السكت ($_lamNote)'];
  }
  // A quiet hamza: the letter of the vowel before it.
  if (vowel == '' && c.base != 'آ') {
    final pv = _vowelOf(before);
    final letter = switch (pv) {
      'u' => 'واوًا',
      'i' => 'ياءً',
      _ => 'ألفًا',
    };
    // وَرِءۡيٗا، ٱلرُّءۡيَا، تُـٔۡوِيٓ، تُـٔۡوِيهِ، رُءۡيَاكَ: merged into the
    // letter after it too.
    // (The article's alif is a hamza in [bare]: ءلرءيا.)
    if (RegExp(r'^((و|ف|ءل|ل|لل|ول)?رءي(ا|اك|ي)|و?تءوي|تءويه)$')
        .hasMatch(bare)) {
      final merged = 'إبدالها $letter وإدغامها فيما بعدها';
      final plain = 'إبدالها $letter ساكنة';
      return khallad
          ? ['$plain، وهو المقدّم', merged]
          : ['$merged، وهو المقدّم', plain];
    }
    // أَنۢبِئۡهُم، وَنَبِّئۡهُمۡ: the ha with the damma or the kasra, alike for
    // both narrators, the damma told first and neither preferred (the user,
    // 2026-11-17).
    if (RegExp(r'^و?(ءنب|نب)ءهم$').hasMatch(bare)) {
      return const [
        'إبدالها ياءً ساكنة مع ضم الهاء',
        'إبدالها ياءً ساكنة مع كسر الهاء',
      ];
    }
    return ['إبدالها $letter ساكنة'];
  }
  // After a prefix (وَأَوۡحَىٰ، فَأَوَىٰ، بِأَيِّكُمُ، سَأُوْرِيكُمۡ، كَأَنَّهُمۡ،
  // ءَأَنتُمۡ، هَٰٓأَنتُمۡ، يَٰٓـَٔادَمُ): the tahqiq or the easing, alike for
  // both narrators and neither first (the user, 2026-11-12, over the guide's
  // Khalaf the tahqiq first, Khallad the easing). Not «سَأَلَ», its sin of
  // the root.
  if (waqfHamzaPrefixedAt(word, k)) {
    final pv = _vowelOf(before);
    // After the alif of «ها» or «يا» (هَٰٓأَنتُمۡ، يَٰٓـَٔادَمُ): the easing with
    // the madd or the qasr.
    if (before.marks.contains('ٰ')) {
      return const [
        'التحقيق',
        'تسهيلها بين بين مع المد',
        'تسهيلها بين بين مع القصر',
      ];
    }
    // وَلِأُتِمَّ: eased, or al-Akhfash's ya (وَلِيُتِمَّ), as «نهج حمزة»
    // (the user, 2026-11-18).
    if (vowel == 'u' && pv == 'i') {
      return const ['التحقيق', 'تسهيلها بين بين', 'إبدالها ياءً مضمومة'];
    }
    final ease = vowel == 'a' && pv == 'u'
        ? 'إبدالها واوًا مفتوحة'
        : vowel == 'a' && pv == 'i'
        ? 'إبدالها ياءً مفتوحة'
        : 'تسهيلها بين بين';
    return ['التحقيق', ease];
  }
  // After an alif: eased with the madd or the qasr.
  if (before.base == 'ا' || before.marks.contains('ٰ')) {
    return const ['تسهيلها بين بين مع المد', 'تسهيلها بين بين مع القصر'];
  }
  final pv = _vowelOf(before);
  if (pv == '' || RegExp(quietMark).hasMatch(before.marks)) {
    // A waw or a ya of madd (خَطِيٓـَٔةٗ، بَرِيٓـُٔونَ): merged; of lin
    // (سَوۡءَٰتِ، كَهَيۡـَٔةِ، شَيۡـًٔا): moved, or merged.
    if (before.base == 'و' || before.base == 'ي' || before.base == 'ى') {
      // The letter before the waw or ya, a silent alif aside (تَاْيۡـَٔسُواْ).
      var j = k - 2;
      while (j >= 0 && cs[j].base == 'ا' && _vowelOf(cs[j]) == '') {
        j--;
      }
      final lin =
          j >= 0 &&
              _vowelOf(cs[j]) == 'a' &&
              RegExp(quietMark).hasMatch(before.marks) ||
          // A waw or ya of the root (ٱلسُّوٓأَىٰٓ، سِيٓـَٔتۡ).
          _asliMadd(bare);
      const naql = 'نقل حركتها إلى الساكن قبلها';
      const merge = 'إبدالها من جنس ما قبلها وإدغامه فيه';
      if (!lin) return const [merge];
      // A waw or ya of the root (ٱلسُّوٓأَىٰ): the merging first for both
      // narrators (the user, 2026-11-12); the lin, Khallad's merging first.
      return khallad || _asliMadd(bare)
          ? ['$merge، وهو المقدّم', naql]
          : ['$naql، وهو المقدّم', merge];
    }
    // ٱلنَّشۡأَةَ: the naql, and the alif of the rasm, for both narrators (the
    // user, 2026-11-12, over the guide's «دون خلف»).
    return [
      'نقل حركتها إلى الساكن قبلها',
      if (c.base == 'أ') 'إبدالها ألفًا على الرسم',
      // كُفۡؤٗا: the waw of the rasm (نهج حمزة).
      if (c.base == 'ؤ') 'إبدالها واوًا على الرسم',
    ];
  }
  // After a moved letter: the nine forms.
  if (vowel == 'a' && pv == 'u') return const ['إبدالها واوًا مفتوحة'];
  if (vowel == 'a' && pv == 'i') return const ['إبدالها ياءً مفتوحة'];
  final next = k + 1 < cs.length ? cs[k + 1].base : '';
  // سُئِلَ: eased, or al-Akhfash's waw, سُوِلَ (نهج حمزة, the user, 2026-11-17).
  if (vowel == 'i' && pv == 'u') {
    return const ['تسهيلها بين بين', 'إبدالها واوًا مكسورة'];
  }
  // وَٱلصَّٰبِـِٔينَ، خَٰسِـِٔينَ: a hamza with no seat before the ya, eased or
  // dropped as the rasm (نهج حمزة, the user, 2026-11-17).
  if (vowel == 'i' && pv == 'i' && next == 'ي' && 'ـء'.contains(c.base)) {
    return const ['تسهيلها بين بين', 'حذفها على الرسم'];
  }
  // تَبَرَّءُواْ، رُءُوسَكُمۡ: a hamza with no seat before the waw, eased or
  // dropped as the rasm (نهج حمزة, the user, 2026-11-18); not «رَءُوفٞ»,
  // which Hamza reads «رَءُفٞ», eased alone.
  if (vowel == 'u' &&
      (pv == 'a' || pv == 'u') &&
      next == 'و' &&
      'ـء'.contains(c.base) &&
      !bare.contains('رءوف')) {
    return const ['تسهيلها بين بين', 'حذفها على الرسم'];
  }
  if (vowel == 'u' && pv == 'i' && next == 'و') {
    // أَنۢبِـُٔونِي، مُسۡتَهۡزِءُونَ: eased, or dropped (the guide); and the
    // ya with its damma, مُسۡتَهۡزِيُونَ (the user, 2026-11-12), though the
    // guide tells al-Dani did not take it, against the rasm.
    return const ['تسهيلها بين بين', 'حذفها', 'إبدالها ياءً مضمومة'];
  }
  if (vowel == 'u' && pv == 'i' && c.base == 'ئ') {
    // سَنُقۡرِئُكَ، أُنَبِّئُكُم: al-Akhfash's ya, which the rasm writes, for
    // both narrators as «نهج حمزة» (the user, 2026-11-18).
    return const ['تسهيلها بين بين', 'إبدالها ياءً مضمومة'];
  }
  return const ['تسهيلها بين بين'];
}

/// A word whose waw or ya before the hamza is of the root, read with the
/// naql too (السوء، سيء، المسيء، السوأى), not an added one (خطيئة، بريء).
bool _asliMadd(String bare) =>
    RegExp(r'(^|[وفبل]|ٱل|ال)(سوء|سيء|مسيء|سيـ?ء)').hasMatch(bare);

/// The hamza of a word after a sakin ending the word before it (مَنۡ ءَامَنَ،
/// عَذَابٌ أَلِيمٌ، لَكُمۡ إِنِّيٓ), when stopping on it: at every such word.
int _waqfSeparated(String id, List<_Word> words, void Function(List row) put) {
  if (!_hamza.contains(id)) return 0;
  // Every such word, with who takes which, for both narrators; after the mim
  // of the plural no naql (the user, 2026-11-17).
  const ways = [
    'التحقيق',
    'النقل',
    'السكت (من سكت فله السكت والنقل، ومن لم يسكت فله التحقيق والنقل)',
  ];
  const mimWays = [
    'التحقيق',
    'السكت (من سكت فله السكت، ومن لم يسكت فله التحقيق؛ ولا نقل بعد ميم الجمع)',
  ];
  final sakinEnd = RegExp(r'(ۡ|[ًࣰٌࣱٍࣲ])([اى]?[ۖ-ۛ]*)$|(ۡ)(ا[ْ۟][ۖ-ۛ]*)$');
  final mimJam = RegExp(r'(ه[ُِ]|ك[ُ]|ت[ُ])مۡ[ۖ-ۛ]*$');
  var n = 0;
  for (var i = 1; i < words.length; i++) {
    final w = words[i], before = words[i - 1];
    if (before.s != w.s || before.a != w.a) continue;
    if (!RegExp('^[ءأإآ]').hasMatch(w.t)) continue;
    if (sakinEnd.firstMatch(before.t) == null) continue;
    final faces = mimJam.hasMatch(before.t) ? mimWays : ways;
    put([
      w.s,
      w.a,
      w.w,
      1,
      '',
      'u',
      'وقفًا: ${faces.join('، أو ')}',
      'hisham_waqf',
      {
        'source': ashabSource,
        'stopOnly': true,
        'ways': faces,
        'context': '${before.t} ${w.t}',
        'kind': 'الوقف على الساكن المفصول',
      },
    ]);
    n++;
  }
  return n;
}

const _ordinals = ['الهمزة الأولى', 'الهمزة الثانية', 'الهمزة الثالثة'];

/// The faces of a word's hamzas told one by one (the user, 2026-11-12):
/// «الأولى: التحقيق، وهو المقدّم، أو إبدالها ياءً مفتوحة؛ والثانية: …»,
/// then how many faces they make together.
String _byHamza(List<List<String>> parts) {
  // The madds kept alike (هَٰٓؤُلَآءِ وأمثالها): the second's rawm with the
  // madd barred when the first is eased with the qasr, and the reverse (the
  // user, 2026-11-28); still told among the faces counted.
  const eased = 'تسهيلها بين بين مع ';
  const rawm = 'تسهيلها بالروم مع ';
  const why = 'لمراعاة التسوية بين المدود';
  parts = [...parts];
  for (var i = 1; i < parts.length; i++) {
    final before = parts.take(i).expand((p) => p).toSet();
    parts[i] = [
      for (final f in parts[i])
        // The rawm's madd by the reader's joined madd («على مذهب …») told
        // plainly where barred.
        if ((f == '$rawmالمد' || rawmMaddShared(f) == rawmMaddOwn) &&
            before.contains('$easedالقصر'))
          '$rawmالمد (ممتنع عند تسهيل ${_ordinals[i - 1]} مع القصر $why)'
        else if (f == '$rawmالمد' && before.contains('$easedالقصر'))
          '$f (ممتنع عند تسهيل ${_ordinals[i - 1]} مع القصر $why)'
        else if (f == '$rawmالقصر' && before.contains('$easedالمد'))
          '$f (ممتنع عند تسهيل ${_ordinals[i - 1]} مع المد $why)'
        else
          f,
    ];
  }
  final told = [
    // The twelve of a waw after an alif told by their two groups.
    for (final (i, p) in parts.indexed) '${_ordinals[i]}: ${waqfWaysText(p)}',
  ].join('؛ و');
  // «مع المد أو القصر» is two faces told together.
  int count(List<String> p) =>
      p.fold(0, (n, f) => n + (f.contains('مع المد أو القصر') ? 2 : 1));
  final n = parts.fold(1, (n, p) => n * count(p));
  if (n < 2) return told;
  // Each barred face with one face of the hamza before it: «خمسة عشر وجهًا
  // (ثلاثة عشر معمول بها ووجهان ممتنعان)» (the user, 2026-11-28).
  final barred = parts
      .expand((p) => p)
      .where((f) => f.contains('(ممتنع'))
      .length;
  if (barred == 0) return '$told؛ فذلك ${_facesCount(n)}';
  final used = _facesCount(n - barred)
      .replaceFirst(RegExp(r' (وجهًا|أوجه)$'), '');
  final barredTold = barred == 2
      ? 'ووجهان ممتنعان'
      : 'و${_facesCount(barred)} ممتنعة';
  return '$told؛ فذلك ${_facesCount(n)} ($used معمول بها $barredTold)';
}

String _facesCount(int n) => switch (n) {
  2 => 'وجهان',
  3 => 'ثلاثة أوجه',
  4 => 'أربعة أوجه',
  5 => 'خمسة أوجه',
  6 => 'ستة أوجه',
  7 => 'سبعة أوجه',
  8 => 'ثمانية أوجه',
  9 => 'تسعة أوجه',
  10 => 'عشرة أوجه',
  11 => 'أحد عشر وجهًا',
  12 => 'اثنا عشر وجهًا',
  13 => 'ثلاثة عشر وجهًا',
  14 => 'أربعة عشر وجهًا',
  15 => 'خمسة عشر وجهًا',
  16 => 'ستة عشر وجهًا',
  18 => 'ثمانية عشر وجهًا',
  20 => 'عشرون وجهًا',
  _ => '${String.fromCharCodes('$n'.codeUnits.map((c) => c + 0x0630))} وجهًا',
};
