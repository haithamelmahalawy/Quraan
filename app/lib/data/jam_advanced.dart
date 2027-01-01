import '../models/qiraat_catalog.dart';
import '../models/quran.dart';
import 'jam.dart';
import 'variant_repository.dart';

/// «الجمع المتقدم»: the ten joined on a part of an ayah (مقطع) by the way of
/// «الجمع بالوقف» (the user, 2026-12-17). Qalun's first face opens it; the
/// readers who read the part alike are «مندرج» with him. Then the face read
/// next is the one whose first difference from the face just read is the
/// nearest to the part's end, so the reader goes back the least; on a tie
/// the same riwaya's next face, then the order of the Shatibiyya and the
/// Durrah. So on until every face of every reader is read.
///
/// The faces of a riwaya are every choice of its khulf in the part: its
/// munfasil (Qalun and al-Duri: القصر then التوسط), Qalun's mim al-jam'
/// (سكون then صلة), Warsh's badal (قصر، توسط، إشباع) and its taqlil (فتح
/// then تقليل, with their tahrir), and each «بوجهين»، «بخلف» or the ways of a
/// row; one choice of a bab throughout the part. The part's last word is
/// stopped on, with the stop's faces.

/// A part of an ayah: its words [from] to [to], both counted.
class JamSegment {
  const JamSegment(this.ayah, this.from, this.to);

  final Ayah ayah;
  final int from;
  final int to;

  int get length => to - from + 1;

  @override
  bool operator ==(Object other) =>
      other is JamSegment &&
      other.ayah.surah == ayah.surah &&
      other.ayah.number == ayah.number &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(ayah.surah, ayah.number, from, to);
}

/// The marks after which one may stop: صلى، قلى، ج، م; of the two of the
/// mu'anaqa (ۛ) the first.
final _stopMark = RegExp('[ۖۗۚۘ]');
const _muanaqa = 'ۛ';

/// The parts of [ayah], cut at its first stop marks: the ayah up to each
/// mark the reader may stop at, then the rest to its end.
List<JamSegment> jamSegments(Ayah ayah) {
  final parts = <JamSegment>[];
  var from = 0;
  var muanaqa = false;
  for (var w = 0; w < ayah.words.length; w++) {
    final word = ayah.words[w];
    var cut = _stopMark.hasMatch(word);
    if (word.contains(_muanaqa)) {
      // The first of the pair is stopped on, not the second.
      cut = !muanaqa;
      muanaqa = !muanaqa;
    }
    if (cut && w < ayah.words.length - 1) {
      parts.add(JamSegment(ayah, from, w));
      from = w + 1;
    }
  }
  parts.add(JamSegment(ayah, from, ayah.words.length - 1));
  return parts;
}

/// One choice of a khulf.
class _Alt {
  const _Alt(this.label, this.sign, {this.text, this.description});

  /// How the face is told: «قصر المنفصل»، «صلة ميم الجمع».
  final String label;

  /// What sets it apart in the reading; empty when read as Hafs reads.
  final String sign;

  /// The word as written with it, when it writes it otherwise.
  final String? text;

  /// Its description in the face's notes; none when read as Hafs reads.
  final String? description;
}

/// What a riwaya reads at a word: fixed, or one of a khulf's choices.
class _Part {
  _Part.fixed(this.sign, {this.text, this.description})
    : key = null,
      alts = const [];
  _Part.khulf(this.key, this.alts) : sign = '', text = null, description = null;

  final String? key;
  final List<_Alt> alts;
  final String sign;
  final String? text;
  final String? description;
}

/// A face read in the jam': the riwayat that read the part so, the first
/// read with, the words as they read them, and its choices told.
class JamFace {
  JamFace({
    required this.riwayat,
    required this.words,
    required this.signs,
    required this.choices,
    required this.notes,
  });

  /// Who read it so; the first is the one it is read with, the others
  /// «مندرج» with him.
  final List<String> riwayat;

  /// The part's words as the first of [riwayat] writes them.
  final List<String> words;

  /// What sets each word apart, by its place in the part; empty as Hafs.
  final List<String> signs;

  /// The choices of his khulf this face takes: «قصر المنفصل، سكون ميم الجمع».
  final List<String> choices;

  /// Each word's reading told, by its place in the part.
  final Map<int, List<String>> notes;

  /// Where it was first read differently from the face before it, by its
  /// place in the part: the reader goes back to it. 0 for the first face.
  int restartAt = 0;

  String get lead => riwayat.first;
  List<String> get agreeing => riwayat.skip(1).toList();

  String get key => signs.join('|');

  /// Those «مندرج» with him, each with his own choices beside his name:
  /// «خلاد عن حمزة بعدم السكت».
  List<String> agreeingNamed(String Function(String) name) => [
    for (final id in agreeing)
      () {
        final own = [
          for (final m in members)
            if (m.riwaya == id)
              for (final c in m.choices)
                if (!choices.contains(c)) c,
        ];
        return own.isEmpty
            ? name(id)
            : '${name(id)} ${own.map((c) => c.startsWith('ب') ? c : 'ب$c').join('، ')}';
      }(),
  ];

  /// Each riwaya's face read in it, with its choices, in the order the
  /// riwaya's faces come: Khallad's sakt with Khalaf's.
  final members = <JamMember>[];
}

/// A riwaya's face, as its row on the board tells it.
class JamMember {
  const JamMember(this.riwaya, this.choices, this.order);

  final String riwaya;

  /// Its khulf's choices; empty when it reads the part one way.
  final List<String> choices;

  /// Its place among the riwaya's faces.
  final int order;
}

/// Each riwaya's faces of [faces] in their own order, with the place of the
/// face (of [faces]) it is read in: the board of «الجمع المتقدم».
Map<String, List<(int, JamMember)>> jamBoard(List<JamFace> faces) {
  final board = <String, List<(int, JamMember)>>{};
  for (final (i, f) in faces.indexed) {
    for (final m in f.members) {
      (board[m.riwaya] ??= []).add((i, m));
    }
  }
  for (final faces in board.values) {
    faces.sort((a, b) => a.$2.order.compareTo(b.$2.order));
  }
  return {
    for (final id in jamOrder)
      if (board.containsKey(id)) id: board[id]!,
  };
}

/// The munfasil of each riwaya: its faces in their order (an empty label is
/// Hafs's tawassut).
const _munfasil = <String, List<String>>{
  'qalun': ['قصر المنفصل', 'توسط المنفصل'],
  'duri_abuamr': ['قصر المنفصل', 'توسط المنفصل'],
  'bazzi': ['قصر المنفصل'],
  'qunbul': ['قصر المنفصل'],
  'susi': ['قصر المنفصل'],
  'ibn_wardan': ['قصر المنفصل'],
  'ibn_jammaz': ['قصر المنفصل'],
  'ruways': ['قصر المنفصل'],
  'rawh': ['قصر المنفصل'],
  'warsh': ['إشباع المنفصل'],
  'khalaf_hamzah': ['إشباع المنفصل'],
  'khallad': ['إشباع المنفصل'],
};

/// Warsh and Hamza lengthen the muttasil six; the others as Hafs.
const _muttasilLong = {'warsh', 'khalaf_hamzah', 'khallad'};

/// A madd letter, its madd sign, then a hamza in the word (جَآءَ، ٱلسَّمَآءِ).
final _muttasil = RegExp('[اويىٰۥۦ]ٓ[ءأإؤئ]');

/// A word's letters and marks, without the stops' signs over it.
String _plain(String text) => text.replaceAll(RegExp('[ۖ-ۜ۩‏]'), '');

/// Its name in the jam': «قالون»، «الدوري عن أبي عمرو».
String jamFaceName(String riwaya) => jamName(riwaya);

/// The faces of [segment] by [riwayat] (the twenty when null), in the order
/// they are read by the way of «الجمع بالوقف».
List<JamFace> jamAdvanced(
  JamSegment segment,
  VariantRepository variants, {
  Iterable<String>? riwayat,
  int maxFacesEach = 48,
}) {
  final ids = [
    for (final id in riwayat ?? jamOrder)
      if (id == hafsId || variants.isAvailable(id)) id,
  ];
  final ayah = segment.ayah;
  // The munfasil: where Qalun's qasr is told.
  final munfasil = <int>{
    for (var w = segment.from; w <= segment.to; w++)
      if (variants
          .at(['qalun'], ayah.surah, ayah.number, w)
          .any((v) => v.word == w && v.description == 'بالقصر'))
        w,
  };
  // Every face of every riwaya, in their order; alike ones once.
  final faces = <String, JamFace>{};
  for (final id in ids) {
    final parts = _partsOf(id, segment, variants, munfasil);
    for (final (order, face) in _facesOf(
      id,
      segment,
      parts,
      maxFacesEach,
    ).indexed) {
      final member = JamMember(id, face.choices, order);
      final same = faces[face.key];
      if (same != null) {
        if (!same.riwayat.contains(id)) same.riwayat.add(id);
        same.members.add(member);
      } else {
        faces[face.key] = face..members.add(member);
      }
    }
  }
  return _ordered(faces.values.toList());
}

/// The faces in the order they are read: Qalun's first; then each time the
/// one that differs from the face read last the nearest to the end.
List<JamFace> _ordered(List<JamFace> faces) {
  if (faces.isEmpty) return faces;
  final left = [...faces];
  final read = <JamFace>[left.removeAt(0)];
  while (left.isNotEmpty) {
    final last = read.last;
    var best = 0;
    var bestAt = -1;
    for (var i = 0; i < left.length; i++) {
      final at = _firstDifference(last, left[i]);
      final better =
          at > bestAt ||
          at == bestAt &&
              left[i].lead == last.lead &&
              left[best].lead != last.lead;
      if (better) {
        best = i;
        bestAt = at;
      }
    }
    final next = left.removeAt(best)..restartAt = bestAt;
    read.add(next);
  }
  return read;
}

int _firstDifference(JamFace a, JamFace b) {
  final n = a.signs.length;
  for (var i = 0; i < n; i++) {
    if (a.signs[i] != b.signs[i] || _plain(a.words[i]) != _plain(b.words[i])) {
      return i;
    }
  }
  return n;
}

/// What [id] reads at each word of [segment].
List<List<_Part>> _partsOf(
  String id,
  JamSegment segment,
  VariantRepository variants,
  Set<int> munfasil,
) {
  final ayah = segment.ayah;
  final all = <List<_Part>>[];
  for (var w = segment.from; w <= segment.to; w++) {
    final stop = w == segment.to;
    final parts = <_Part>[];
    final hafs = ayah.words[w];
    final rows = [
      if (id != hafsId)
        for (final v in variants.at([id], ayah.surah, ayah.number, w))
          // The stop's rows on the word stopped on alone.
          if (v.word == w && (!v.stopOnly || stop)) v,
    ];
    // Its madd: the munfasil by its table, the muttasil six for Warsh and
    // Hamza.
    if (munfasil.contains(w) && w < segment.to) {
      final faces = _munfasil[id];
      if (faces != null && faces.length > 1) {
        parts.add(
          _Part.khulf('munfasil', [
            for (final f in faces)
              f == 'توسط المنفصل'
                  ? const _Alt('توسط المنفصل', '')
                  : _Alt(f, f, description: 'ب$f'),
          ]),
        );
      } else if (faces != null) {
        parts.add(_Part.fixed(faces.first, description: 'ب${faces.first}'));
      }
    }
    // The stop that changes the hamza tells its madd itself (يشاء: إبدالها
    // ألفًا مع القصر …): Hamza's ishba' not told beside it, so he joins Hisham.
    final stopHamza =
        stop &&
        rows.any(
          (v) =>
              v.stopOnly &&
              RegExp('إبدال|تسهيل|بالروم').hasMatch(v.description),
        );
    if (_muttasilLong.contains(id) && _muttasil.hasMatch(hafs) && !stopHamza) {
      parts.add(_Part.fixed('إشباع المتصل', description: 'بإشباع المتصل'));
    }
    for (final v in rows) {
      // The munfasil's qasr told by the table above.
      if (v.description == 'بالقصر') continue;
      parts.add(_partOf(id, v, hafs));
    }
    all.add(parts);
  }
  return all;
}

/// The row as read: fixed, or its khulf.
_Part _partOf(String id, Variant v, String hafs) {
  final sign = _signOf(v);
  final d = v.description;
  // Qalun's mim al-jam': سكون then صلة.
  if (id == 'qalun' && d.contains('صلة ميم الجمع')) {
    final sukun = v.text.replaceAll('مُۥ', 'مۡ');
    final rest = d
        .replaceAll(RegExp('،? ?بصلة ميم الجمع'), '')
        .trim()
        .replaceFirst(RegExp('^،'), '');
    return _Part.khulf('mim', [
      _Alt(
        'سكون ميم الجمع',
        rest.isEmpty ? '' : '${_plain(sukun)}:$rest',
        text: rest.isEmpty ? null : sukun,
        description: rest.isEmpty ? null : rest,
      ),
      _Alt('صلة ميم الجمع', sign, text: v.text, description: d),
    ]);
  }
  // Warsh's badal: قصر، توسط، إشباع.
  if (v.rule == 'badal') {
    return _Part.khulf('badal', const [
      _Alt('قصر البدل', 'قصر البدل', description: 'بقصر البدل'),
      _Alt('توسط البدل', 'توسط البدل', description: 'بتوسط البدل'),
      _Alt('إشباع البدل', 'إشباع البدل', description: 'بإشباع البدل'),
    ]);
  }
  // Ways of its own: one of them.
  final ways = v.usulWays;
  // The stop's faces on the hamza, each by itself: Hisham's and Hamza's
  // alike where they read alike (إبدالها ألفًا مع القصر …).
  // All of them told together, as one face: «أوجه الوقف الخمسة على يشاء»;
  // the rawm's madd each by his own muttasil (Hisham's tawassut, Hamza's
  // madd) one face.
  if (ways.length > 1 && v.stopOnly && v.text.isEmpty) {
    final muttasil = _muttasil.hasMatch(hafs);
    final faces = <String>[];
    for (final way in ways) {
      var f = _short(way);
      if (muttasil) {
        f = f.replaceFirst(
          RegExp('بالروم مع (التوسط|المد)'),
          'بالروم مع المد (كلٌّ على أصله في المتصل)',
        );
      }
      if (!faces.contains(f)) faces.add(f);
    }
    final word = _plain(hafs).replaceAll(RegExp('[ۣ-ۭ]'), '');
    return _Part.khulf('w${v.word}:waqf', [
      _Alt(
        'أوجه الوقف ${_count(faces.length)} على «$word»',
        ':waqf/${faces.join('|')}',
        description: 'وقفًا: ${faces.join('، أو ')}',
      ),
    ]);
  }
  if (ways.length > 1) return _Part.khulf(_keyOf(v), _altsOf(v, sign, ways));
  // «بوجهين: …؛ أو …».
  if (d.startsWith('بوجهين')) {
    final faces = d
        .replaceFirst(RegExp(r'^بوجهين[^:]*:\s*'), '')
        .split(RegExp('؛ ?أو '));
    if (faces.length > 1) {
      return _Part.khulf(_keyOf(v), _altsOf(v, sign, faces));
    }
  }
  // «بخلف»: read so, or as Hafs; the taqlil's fath first.
  if (_khulfOf(id, d)) {
    final row = _Alt(
      _short(d.replaceAll(RegExp('،? ?بخلف( عن[^،]*| عنه)?'), '')),
      sign,
      text: v.text.isEmpty ? null : v.text,
      description: d,
    );
    final taqlil = d.contains('التقليل') || v.rule.startsWith('taqlil');
    if (taqlil) {
      // The fath: the word as written without the taqlil's dot, its naql
      // kept (وَهَلَ اَتَىٰكَ); as Hafs when nothing else is in it.
      final open = v.text.replaceAll('۪', 'َ');
      final rest = d
          .replaceAll(RegExp('،? ?بالتقليل( بخلف( عنه)?)?'), '')
          .trim();
      final asHafs = open.isEmpty || _plain(open) == _plain(hafs);
      return _Part.khulf('taqlil', [
        asHafs
            ? const _Alt('الفتح', '')
            : _Alt(
                'الفتح',
                '${_plain(open)}:',
                text: open,
                description: rest.isEmpty ? null : rest,
              ),
        _Alt('التقليل', sign, text: row.text, description: d),
      ]);
    }
    return _Part.khulf(_keyOf(v), [row, _Alt(_withoutLabel(v), '')]);
  }
  return _Part.fixed(
    sign,
    text: v.text.isEmpty ? null : v.text,
    description: d,
  );
}

/// The faces of a row's ways: one «عدم …، ترك …» read as Hafs; the first of
/// the others as the row is written (Khallad's sakt as Khalaf's); the rest
/// by their names.
List<_Alt> _altsOf(Variant v, String sign, List<String> ways) {
  var written = false;
  return [
    for (final way in ways)
      if (RegExp(r'^(عدم|ترك|بترك|بعدم)').hasMatch(way.trim()))
        _Alt(_short(way), '', description: way)
      else if (!written && (written = true))
        _Alt(
          _short(way),
          sign,
          text: v.text.isEmpty ? null : v.text,
          description: way,
        )
      else
        _Alt(
          _short(way),
          '$sign#${_short(way)}',
          text: v.text.isEmpty ? null : v.text,
          description: way,
        ),
  ];
}

String _count(int n) => switch (n) {
  2 => 'الاثنان',
  3 => 'الثلاثة',
  4 => 'الأربعة',
  5 => 'الخمسة',
  6 => 'الستة',
  7 => 'السبعة',
  8 => 'الثمانية',
  9 => 'التسعة',
  10 => 'العشرة',
  _ => '$n',
};

/// A bab read alike through the part: one choice for all its words.
String _keyOf(Variant v) => switch (v.rule) {
  'sakt' || 'tarqiq' || 'lin_hamz' || 'idgham_kabir' || 'taghliz' => v.rule,
  _ => 'w${v.word}:${v.rule}:${v.description}',
};

/// Whether the «بخلف» of [description] is [id]'s: «بخلف عنه» or bare, or
/// naming him or his qari.
bool _khulfOf(String id, String description) {
  final m = RegExp('بخلف( عن ([^،؛]+))?').firstMatch(description);
  if (m == null) return false;
  final who = m.group(2)?.trim();
  if (who == null || who == 'ه' || who.startsWith('ه')) return true;
  if (id == hafsId) return false;
  final name = riwayaById(id).nameAr;
  final qari = qiraaOf(id).shortAr;
  return who.startsWith(name) || who.startsWith(qari);
}

String _withoutLabel(Variant v) {
  final d = v.description;
  if (d.contains('التقليل')) return 'الفتح';
  if (d.contains('الإمالة') || d.contains('بإمالة')) return 'الفتح';
  if (d.contains('إدغام') || d.contains('الإدغام')) return 'الإظهار';
  if (d.contains('السكت')) return 'عدم السكت';
  return 'كحفص';
}

/// A face's label without its trimmings: «وهو المقدّم»، the stop's «وقفًا:».
String _short(String s) => s
    .replaceAll(RegExp('،? ?وهو (المقدّم|المقدم|الأرجح)'), '')
    .replaceFirst(RegExp(r'^وقفًا:\s*'), '')
    .replaceFirst(RegExp('^ب'), '')
    .trim();

String _signOf(Variant v) =>
    '${_plain(v.text)}:${v.text.isEmpty ? (v.rule.isEmpty ? v.description : '${v.rule}/${v.description}') : ''}';

/// Every face of [id] in [segment]: each choice of its khulf, the earlier
/// word's khulf the outer; those Warsh's tahrir forbids left out.
List<JamFace> _facesOf(
  String id,
  JamSegment segment,
  List<List<_Part>> parts,
  int max,
) {
  // Its khulf, by the word it first comes at.
  final keys = <String, List<_Alt>>{};
  for (final word in parts) {
    for (final p in word) {
      if (p.key == null) continue;
      final had = keys[p.key!];
      if (had == null || p.alts.length > had.length) keys[p.key!] = p.alts;
    }
  }
  final names = keys.keys.toList();
  final choices = <Map<String, int>>[{}];
  for (final k in names) {
    final next = <Map<String, int>>[];
    for (final c in choices) {
      for (var i = 0; i < keys[k]!.length; i++) {
        next.add({...c, k: i});
      }
    }
    choices
      ..clear()
      ..addAll(next.take(max));
  }
  final faces = <JamFace>[];
  final seen = <String>{};
  for (final c in choices) {
    if (!_allowed(id, c)) continue;
    final words = <String>[];
    final signs = <String>[];
    final notes = <int, List<String>>{};
    for (final (i, word) in parts.indexed) {
      final hafs = segment.ayah.words[segment.from + i];
      String? text;
      final sign = <String>[];
      final told = <String>[];
      for (final p in word) {
        if (p.key == null) {
          text ??= p.text;
          if (p.sign.isNotEmpty) sign.add(p.sign);
          if (p.description != null) told.add(p.description!);
        } else {
          final alts = p.alts;
          final a = alts[(c[p.key!] ?? 0).clamp(0, alts.length - 1)];
          text ??= a.text;
          if (a.sign.isNotEmpty) sign.add(a.sign);
          if (a.description != null) told.add(a.description!);
        }
      }
      words.add(text ?? hafs);
      signs.add(sign.join(';'));
      if (told.isNotEmpty) notes[i] = told;
    }
    final face = JamFace(
      riwayat: [id],
      words: words,
      signs: signs,
      choices: [
        for (final k in names)
          if (keys[k]!.length > 1 || k.endsWith(':waqf'))
            keys[k]![(c[k] ?? 0).clamp(0, keys[k]!.length - 1)].label,
      ],
      notes: notes,
    );
    if (seen.add(face.key)) faces.add(face);
  }
  return faces;
}

/// Warsh's tahrir of the badal with the taqlil: its qasr with the fath, its
/// tawassut with the taqlil, its ishba' with either.
bool _allowed(String id, Map<String, int> c) {
  if (id != 'warsh') return true;
  final badal = c['badal'];
  final taqlil = c['taqlil'];
  if (badal == null || taqlil == null) return true;
  return switch (badal) {
    0 => taqlil == 0,
    1 => taqlil == 1,
    _ => true,
  };
}
