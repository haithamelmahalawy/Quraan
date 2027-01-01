part of 'build_ashab_usul.dart';

/// «الوقف على الهمز» of Hamza: the final hamza as Hisham's rows («وَقَفَ
/// هِشَامٌ مَعَهُ فِي الْمُتَطَرِّفِ»), worded as his; both narrators add the
/// rasm's faces where the hamza is written on a waw or a ya (the guide gives
/// the rasmi school to Khallad alone; the user, 2026-11-12, to Khalaf too).
int _waqfFinal(
  String id,
  Map<String, _Word> index,
  List<List> hisham,
  void Function(List v) copy,
  void Function(List row) put,
) {
  if (!_hamza.contains(id)) return 0;
  var n = 0;
  // A hamza after an alif with the tanween of the nasb (بِنَآءٗ، مَآءٗ، نِدَآءٗ،
  // جَزَآءَۢ بِمَا with the iqlab's mim): middle at the stop, eased bayna bayna
  // by Hamza (the user, 2026-11-16); Hisham's row there, a final hamza of his
  // own reading or as Hafs's, not Hamza's (نهج حمزة, 2026-11-18).
  // Hisham's own farsh, where his stop may not be Hamza's (وِطَٰٓءً).
  final hisFarsh = {
    for (final v in hisham)
      if (v.length > 5 && v[5] != 'u' && v[3] == 1 && '${v[4]}'.isNotEmpty)
        _key(v[0], v[1], v[2]): '${v[4]}',
  };
  final nasb = [
    for (final word in index.values)
      if (RegExp('[اٰ]ٓ?ء(?:[ًٗ]|َۢ|َۢ)ا?\$')
          .hasMatch(word.t.replaceAll(RegExp('[ۖ-ۛ]'), '')))
        [
          word.s,
          word.a,
          word.w,
          1,
          '',
          'u',
          'وقفًا: تسهيلها بين بين مع المد المشبع، أو تسهيلها بين بين مع القصر',
          'hisham_waqf',
          {
            'stopOnly': true,
            'ways': [
              'تسهيلها بين بين مع المد المشبع',
              'تسهيلها بين بين مع القصر',
            ],
            'context': word.t,
            '_nasbOf': true,
          },
        ],
  ];
  final nasbAt = {for (final v in nasb) _key(v[0], v[1], v[2])};
  for (final raw in [...hisham, ...nasb]) {
    if (raw.length < 9 || raw[7] != 'hisham_waqf') continue;
    // Not Hisham's own reading there (سَوَآءٌ), told by the reader's word.
    if (!nasb.contains(raw) &&
        nasbAt.contains(_key(raw[0], raw[1], raw[2])) &&
        !hisFarsh.containsKey(_key(raw[0], raw[1], raw[2]))) {
      continue;
    }
    // Hisham's rawm with the tawassut (the user, 2026-11-16); Hamza's as it
    // was, with the madd.
    String his(String s) => s
        .replaceAll(rawmMaddHisham, rawmMaddHamza)
        .replaceAll('تسهيلها بالروم مع التوسط', rawmMaddHamza);
    final v = [
      ...raw.take(6),
      his('${raw[6]}'),
      raw[7],
      {
        ...(raw[8] as Map),
        if ((raw[8] as Map)['ways'] is List)
          'ways': [
            for (final w in ((raw[8] as Map)['ways'] as List)) his('$w'),
          ],
      },
    ];
    final word = index[_key(v[0], v[1], v[2])];
    // On Hisham's own word where he reads another (وَلُؤۡلُؤٖ).
    final text = hisFarsh[_key(v[0], v[1], v[2])] ?? word?.t;
    final rasm = text != null ? _rasmFaces(text, '${v[6]}') : const <String>[];
    var hisWays = ((v[8] as Map)['ways'] as List).cast<String>();
    var naql = false;
    // تَبُوٓأَ، لَتَنُوٓأُ: the waw of the root, moved onto as well as merged,
    // as «سُوٓءَ» (نهج حمزة; the user, 2026-11-18).
    if (word != null &&
        // وَجِاْيٓءَ: its ya of the root too.
        RegExp(r'((تبو|تنو)أ|جا?يء|يضيء|تفيء)$').hasMatch(_bare(word.t)) &&
        !hisWays.any((w) => w.contains('نقل') || w.contains('النقل'))) {
      naql = true;
      hisWays = [
        ...hisWays,
        for (final w in hisWays)
          if (w.startsWith('إبدالها من جنس ما قبلها وإدغامه فيه مع '))
            'نقل حركتها إلى الساكن قبلها مع ${w.substring('إبدالها من جنس ما قبلها وإدغامه فيه مع '.length)}'
          else if (w.startsWith('الإبدال والإدغام مع '))
            'النقل مع ${w.substring('الإبدال والإدغام مع '.length)}',
      ];
    }
    final ordered = word == null ? hisWays : _hamzaOrder(word.t, hisWays);
    final meta = Map<String, Object?>.from(v[8] as Map);
    if (hisFarsh[_key(v[0], v[1], v[2])] case final t?
        when !nasb.contains(raw)) {
      meta['_hisFarsh'] = t;
    }
    final kind = word == null ? null : waqfHamzaKindOfFinal(word.t);
    if (kind != null) meta['kind'] = kind;
    if (rasm.isEmpty && identical(ordered, hisWays) && !naql) {
      copy([...v.take(8), meta]);
    } else {
      // Hisham's rows have the rasm's seven already (the user, 2026-12-02).
      var ways = [
        ...ordered,
        for (final r in rasm)
          if (!ordered.contains(r)) r,
      ];
      // The twelve: the rawm's madd by each one's joined madd.
      if (ways.where(rasmSevenWaw.contains).length == 7) {
        ways = [
          for (final w in ways)
            w == 'تسهيلها بالروم مع المد' ? rawmMaddHamza : w,
        ];
      }
      put([
        ...v.take(5),
        'u',
        'وقفًا: ${waqfWaysText(ways)}',
        'hisham_waqf',
        meta
          ..['ways'] = ways
          ..['source'] = ashabSource,
      ]);
    }
    n++;
  }
  return n;
}

/// The rasm's faces of a final hamza written on a waw or a ya, which the
/// qiyasi faces ([qiyasi], Hisham's wording) do not already give.
List<String> _rasmFaces(String word, String qiyasi) {
  final t = word.replaceAll(RegExp('[ۖ-ۛ]'), '');
  // And «ٱللُّؤۡلُوِٕ», its hamza under the waw.
  final waw = RegExp(r'(ؤ[ًٌٍَُِٖٗٞ]?(ا[ْ۟])?|و[ٍِٖ]ٕ|وٕ[ٍِٖ]?)$').hasMatch(t);
  // The hamza's kasra: the rawm, no ishmam (وَلُؤۡلُؤٖ، شَٰطِيِٕ).
  final hamza = _letters(t).where(_isHamza).lastOrNull;
  final kasra = hamza != null && RegExp('[ٍِٖ]').hasMatch(hamza.marks);
  // ئُ، وَإِيتَآيِٕ (the hamza under the ya)، نَّبَإِيْ.
  // And «ٱمۡرِيِٕۭ، ٱمۡرِيٕٖ».
  final ya = RegExp(r'(ئ[ًٌٍَُِٖ]?|يٕ[ٍِٖ]?|ي[ٍِٖ]ٕ|إِي[ْۡ]?)ۭ?$').hasMatch(t);
  if (!waw && !ya) return const [];
  final afterAlif = qiyasi.contains('إبدالها ألفًا مع القصر');
  if (waw && afterAlif) {
    // ٱلۡعُلَمَٰٓؤُاْ: the waw with the sukun or the ishmam, each with the
    // three lengths, or the rawm with the qasr.
    return const [
      'إبدالها واوًا على الرسم مع السكون والقصر',
      'إبدالها واوًا على الرسم مع السكون والتوسط',
      'إبدالها واوًا على الرسم مع السكون والمد',
      'إبدالها واوًا على الرسم مع الإشمام والقصر',
      'إبدالها واوًا على الرسم مع الإشمام والتوسط',
      'إبدالها واوًا على الرسم مع الإشمام والمد',
      'إبدالها واوًا على الرسم مع الروم والقصر',
    ];
  }
  if (ya && afterAlif) {
    // وَإِيتَآيِٕ: the ya with the sukun and the three lengths, or the rawm.
    return const [
      'إبدالها ياءً على الرسم مع السكون والقصر',
      'إبدالها ياءً على الرسم مع السكون والتوسط',
      'إبدالها ياءً على الرسم مع السكون والمد',
      'إبدالها ياءً على الرسم مع الروم والقصر',
    ];
  }
  if (waw && qiyasi.contains('إبدالها ألفًا ساكنة')) {
    // يَبۡدَؤُاْ: the waw with the sukun, the rawm or the ishmam.
    return const [
      'إبدالها واوًا على الرسم مع السكون',
      'إبدالها واوًا على الرسم مع الروم',
      'إبدالها واوًا على الرسم مع الإشمام',
    ];
  }
  if (ya && qiyasi.contains('إبدالها ألفًا ساكنة')) {
    // نَّبَإِيْ: the ya with the sukun or the rawm.
    return const [
      'إبدالها ياءً على الرسم مع السكون',
      'إبدالها ياءً على الرسم مع الروم',
    ];
  }
  if (waw && qiyasi.contains('إبدالها واوًا ساكنة')) {
    // ٱمۡرُؤٌاْ: the waw by the rasm with the ishmam or the rawm, its sukun
    // the qiyas's (نهج حمزة; the user, 2026-11-18).
    return [
      if (!kasra) 'إبدالها واوًا على الرسم مع الإشمام',
      'إبدالها واوًا على الرسم مع الروم',
    ];
  }
  if (ya && kasra && qiyasi.contains('إبدالها ياءً ساكنة')) {
    // شَٰطِيِٕ: the ya by the rasm with the rawm (نهج حمزة).
    return const ['إبدالها ياءً على الرسم مع الروم'];
  }
  if (ya && t.contains(RegExp('ئُ\$')) && qiyasi.contains('ياءً ساكنة')) {
    // يَسۡتَهۡزِئُ: the ya moved by the rasm, then quiet as the first face,
    // or with the ishmam or the rawm.
    return const [
      'إبدالها ياءً مضمومة على الرسم مع الإشمام',
      'إبدالها ياءً مضمومة على الرسم مع الروم',
    ];
  }
  return const [];
}

/// The final hamza after a waw or ya of the root, or the lin of «شيء»: the
/// naql and the merging both, the naql first for Khalaf and the merging for
/// Khallad (the guide). Hisham's rows tell «سوء» with both, unordered (the
/// user, 2026-11-20).
List<String> _hamzaOrder(String word, List<String> ways) {
  final bare = _letters(word)
      .map((x) => _isHamza(x) && x.base != 'ٱ' ? 'ء' : x.base)
      .join()
      .replaceAll(RegExp('[أإؤئآ]'), 'ء')
      .replaceAll('ـ', '');
  final shay = RegExp('شيء').hasMatch(bare);
  if (!shay && !_asliMadd(bare)) return ways;
  const merge = 'إبدالها من جنس ما قبلها وإدغامه فيه';
  final merged = [
    for (final w in ways)
      if (w.startsWith(merge) || w.startsWith('الإبدال والإدغام')) w,
  ];
  var moved = [
    for (final w in ways)
      if (w.startsWith('نقل') || w.startsWith('النقل')) w,
  ];
  if (moved.isEmpty) {
    // سُوٓءٞ: the naql with what goes with the merging.
    moved = [
      for (final w in merged)
        w
            .replaceFirst(merge, 'نقل حركتها إلى الساكن قبلها')
            .replaceFirst('الإبدال والإدغام', 'النقل'),
    ];
  }
  if (merged.isEmpty) return ways;
  String first(String w) => '$w، وهو المقدّم';
  // «شيء»: the naql then the merging, alike for both and neither first (the
  // user, 2026-11-12); a waw or ya of the root (السوء، المسيء): the merging
  // first for both.
  if (shay) return [...moved, ...merged];
  return [first(merged.first), ...merged.skip(1), ...moved];
}
