import 'package:flutter/material.dart';

import '../data/manzumat.dart';
import '../data/rumuz.dart';
import 'theme.dart';

/// The evidence's colour, its rumuz red (the user, 2026-12-08).
const evidenceBlue = Color(0xFF0D3C8C);

/// The other readers' rumuz in the evidence, their names over them: red
/// as the reader's own (the user, 2026-12-08).
const otherRamz = Color(0xFFC62828);

/// A verse: its number and its two halves, one under the other; marked when
/// it names the word.
class PoemVerse extends StatefulWidget {
  const PoemVerse({
    super.key,
    required this.bayt,
    required this.named,
    required this.explanation,
    required this.bookExplanation,
    this.fontSize = 16,
    this.cue,
    this.after = const [],
    this.evidence,
    this.description = '',
    this.faded = false,
    this.reader,
    this.poem = Poem.shatibiyya,
    this.rumuz = const {},
    this.contrary = false,
  });

  /// The reader the verse is cited for: his ramz or name in the evidence
  /// red, a hand over it and his name above; the rest of the evidence dark
  /// blue (the user, 2026-12-08).
  final String? reader;
  final Poem poem;

  /// The bayt's words that are rumuz or names (assets/data/rumuz.json).
  final Set<int> rumuz;

  /// A farsh: where the evidence names not [reader], he reads «من الضد».
  final bool contrary;

  /// Shown beside the evidence in another bayt, thin and faint, no box
  /// (343 beside 344's «وَلَمْ يَرَ فَصْلاً سَاكِنًا»; the user, 2026-12-06).
  final bool faded;

  /// The bayt's evidence reviewed by hand, chosen by [cue] or by the
  /// reading's [description]; the rule finds it where none is chosen.
  final List<EvidenceSpan>? evidence;
  final String description;

  /// The word the verse is cited for: its evidence drawn bold and red, the
  /// rest of the verse thin and faint (the user, 2026-12-01).
  final String? cue;

  /// The Quran's words after [cue]: the evidence stops before the verse
  /// names one (وَتَصَّدَّقُوا خِفٌّ نَمَا، not تُرْجَعُونَ).
  final List<String> after;

  final Bayt bayt;
  final bool named;
  final BaytExplanation? explanation;
  final String bookExplanation;
  final double fontSize;

  @override
  State<PoemVerse> createState() => _PoemVerseState();
}

class _PoemVerseState extends State<PoemVerse> {
  /// The verse's two halves; where [cue] is named in it, its evidence, from
  /// the clause it opens (the «و» before it, or itself) to the
  /// verse's end or the next word of the Quran it names, bold and red,
  /// the rest thin and faint («وَحَيْـ / ثُماَ أُكْلُهَا ذِكْراً وَفي الْغَيْرِ ذُو
  /// حُلَا», البقرة ٢٦٥).
  static List<Widget> _halves(
    Bayt bayt,
    String? cue,
    List<String> after,
    List<EvidenceSpan>? evidence,
    String description,
    TextStyle style, {
    Poem poem = Poem.shatibiyya,
    String? reader,
    Set<int> rumuz = const {},
    bool contrary = false,
  }) {
    final halves = [bayt.sadr, if (bayt.ajz.isNotEmpty) bayt.ajz];
    final words = [
      for (final (h, half) in halves.indexed)
        for (final w in half.split(' '))
          if (w.isNotEmpty) (h, w),
    ];
    final span = cue == null
        ? null
        : reviewedSpan(
                evidence,
                words.length,
                withNext(cue, after),
                description,
              ) ??
              citedSpan([for (final (_, w) in words) w], cue, after);
    const red = Color(0xFFC62828);
    const bold = TextStyle(fontWeight: FontWeight.bold, color: red);
    // The evidence dark blue, the reader's ramz or name red in it.
    const blue = TextStyle(fontWeight: FontWeight.bold, color: evidenceBlue);
    const otherBold = TextStyle(fontWeight: FontWeight.bold, color: otherRamz);
    bool ramz(int i) =>
        reader != null &&
        rumuz.contains(i) &&
        namesReader(words[i].$2, reader, durrah: poem == Poem.durrah);
    // Another reader's ramz: his name over it too, in its own colour
    // («رَاوِيهِ نَاصِرٌ»: الكسائي، عاصم; the user, 2026-12-08).
    bool other(int i) => reader != null && rumuz.contains(i) && !ramz(i);
    final fromContrary =
        contrary &&
        reader != null &&
        span != null &&
        ![for (var i = span.$1; i < span.$2; i++) i].any(ramz);
    // Evidence from within the bayt: in a box, «الدليل» and a hand pointing
    // at it above (the user, 2026-12-01); the whole bayt too, not red alone
    // (رسلهم، إبراهيم ٩, the user, 2026-12-03).
    final boxed =
        span != null &&
        !plainEvidence(evidence, withNext(cue ?? '', after), description);
    Widget half(int h) {
      final own = [
        for (final (i, (at, w)) in words.indexed)
          if (at == h) (i, w),
      ];
      bool inSpan(int i) => span != null && i >= span.$1 && i < span.$2;
      final evidence = [
        for (final (i, w) in own)
          if (inSpan(i)) (i, w),
      ];
      final labelSize = (style.fontSize ?? 16) * .7;
      // A hand over the ramz, the rawi's name above it, in the box: the
      // words a row of their own, right to left (inline widgets came out of
      // order, «نَاصِرٌ رَاوِيهِ»).
      Widget word(int i, String w) => ramz(i) || other(i)
          ? Column(
              key: ValueKey('evidence-ramz:$i'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ramz(i)
                      ? rawiNames[reader] ?? ''
                      : readerNames(namedBy(w, durrah: poem == Poem.durrah)),
                  style: style.copyWith(
                    fontSize: labelSize,
                    height: 1.2,
                    fontWeight: FontWeight.bold,
                    color: ramz(i) ? red : otherRamz,
                  ),
                ),
                Transform.rotate(
                  angle: 3.14159,
                  child: Icon(
                    Icons.pan_tool_alt,
                    size: labelSize * 1.3,
                    color: ramz(i) ? red : otherRamz,
                  ),
                ),
                // The ramz letter alone red, the rest of its word blue; a
                // name or a group's word red whole (the user, 2026-12-08).
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: w.substring(
                          0,
                          ramzLength(w, durrah: poem == Poem.durrah),
                        ),
                        style: ramz(i) ? bold : otherBold,
                      ),
                      TextSpan(
                        text: w.substring(
                          ramzLength(w, durrah: poem == Poem.durrah),
                        ),
                        style: blue,
                      ),
                    ],
                  ),
                  textDirection: TextDirection.rtl,
                  style: style,
                ),
              ],
            )
          : Text(w, textDirection: TextDirection.rtl, style: style.merge(blue));
      // The label over the evidence's first box only, where it opens.
      final labelled = own.any((e) => e.$1 == span?.$1);
      InlineSpan box() => WidgetSpan(
        alignment: PlaceholderAlignment.bottom,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (labelled) ...[
              Text(
                fromContrary ? 'الدليل (من الضد)' : 'الدليل',
                key: fromContrary ? const ValueKey('evidence-contrary') : null,
                style: style.copyWith(
                  fontSize: (style.fontSize ?? 16) * .7,
                  height: 1.2,
                  fontWeight: FontWeight.bold,
                  color: red,
                ),
              ),
              Transform.rotate(
                angle: 3.14159,
                child: Icon(
                  Icons.pan_tool_alt,
                  size: (style.fontSize ?? 16) * 1.1,
                  color: red,
                ),
              ),
            ],
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                border: Border.all(color: red, width: 1.5),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Wrap(
                textDirection: TextDirection.rtl,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: labelSize * .4,
                // The words between the rumuz one text, as written.
                children: [
                  for (final run in _runs(evidence, (i) => ramz(i) || other(i)))
                    run.length == 1 && (ramz(run[0].$1) || other(run[0].$1))
                        ? word(run[0].$1, run[0].$2)
                        : Text(
                            [for (final (_, w) in run) w].join(' '),
                            textDirection: TextDirection.rtl,
                            style: style.merge(blue),
                          ),
                ],
              ),
            ),
          ],
        ),
      );
      return Text.rich(
        TextSpan(
          children: [
            for (final (n, (i, w)) in own.indexed)
              if (boxed && inSpan(i))
                if (i == own.firstWhere((e) => inSpan(e.$1)).$1) ...[
                  if (n > 0) const TextSpan(text: ' '),
                  box(),
                ] else
                  const TextSpan()
              else
                TextSpan(
                  text: n == 0 ? w : ' $w',
                  style: span == null
                      ? null
                      : inSpan(i)
                      ? (ramz(i)
                            ? bold
                            : other(i)
                            ? otherBold
                            : blue)
                      : TextStyle(
                          fontWeight: FontWeight.w300,
                          color: MushafColors.ink.withValues(alpha: .5),
                        ),
                ),
          ],
        ),
        textDirection: TextDirection.rtl,
        textAlign: h == 1 ? TextAlign.end : TextAlign.start,
        style: style,
      );
    }

    return [for (var h = 0; h < halves.length; h++) half(h)];
  }

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final bayt = widget.bayt;
    final named = widget.named;
    final explanation = widget.explanation;
    final style = TextStyle(
      fontSize: widget.fontSize,
      height: 1.8,
      color: widget.faded
          ? MushafColors.ink.withValues(alpha: .5)
          : MushafColors.ink,
      fontWeight: widget.faded
          ? FontWeight.w300
          : named
          ? FontWeight.w600
          : FontWeight.normal,
    );
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: named ? MushafColors.goldLight.withAlpha(90) : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 38,
                  child: Text(
                    '${bayt.n}',
                    style: TextStyle(color: MushafColors.frame, fontSize: 12),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ..._halves(
                        bayt,
                        named ? widget.cue : null,
                        widget.after,
                        widget.evidence,
                        widget.description,
                        style,
                        poem: widget.poem,
                        reader: widget.reader,
                        rumuz: widget.rumuz,
                        contrary: widget.contrary,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _expanded
                      ? 'إخفاء شرح البيت ${bayt.n}'
                      : 'شرح البيت ${bayt.n}',
                  onPressed: () => setState(() => _expanded = !_expanded),
                  icon: Icon(
                    _expanded ? Icons.expand_less : Icons.help_outline,
                    color: MushafColors.green,
                    size: 21,
                  ),
                ),
              ],
            ),
          ),
          if (_expanded) ...[
            const Divider(),
            if (widget.bookExplanation.isNotEmpty) ...[
              Text(
                'بيان القراءة في هذا الموضع — التسهيل لقراءات التنزيل',
                style: TextStyle(color: MushafColors.green, fontSize: 12),
              ),
              SelectableText(
                widget.bookExplanation,
                textDirection: TextDirection.rtl,
              ),
              const SizedBox(height: 8),
            ],
            if (explanation != null) ...[
              if (explanation.group.length > 1)
                Text(
                  'شرح مشترك للأبيات: ${explanation.group.join('، ')}',
                  style: TextStyle(color: MushafColors.frame, fontSize: 12),
                ),
              SelectableText(
                explanation.text,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontSize: widget.fontSize,
                  height: 1.8,
                  color: MushafColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${explanation.source}\n${explanation.page}',
                style: TextStyle(color: MushafColors.frame, fontSize: 11),
              ),
            ] else if (widget.bookExplanation.isEmpty)
              const Text(
                'لا يتوفر شرح موثق لهذا البيت ضمن المصادر المحملة حاليًا.',
              ),
          ],
        ],
      ),
    );
  }
}

/// A word's letters for matching a verse's: no marks or kashida, the hamza's
/// seats and the wasl alif one alif, the ta marbuta a ha, the alif maqsura a ya.
String _bare(String w) => w
    .replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '')
    .replaceAll(RegExp('[أإآٱء]'), 'ا')
    .replaceAll('ؤ', 'و')
    .replaceAll('ئ', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

/// The core letters a verse names a word by: no alifs (the print's small
/// alif, the verse's full one: مَٰلِكِ، وَمَالِكِ), nor its «و»/«ف» or «ل».
String _core(String w) {
  var core = _plain(w).replaceFirst(RegExp('^[وف](?=.{2})'), '');
  return core.replaceFirst(RegExp('^ل(?=.{3})'), '');
}

String _plain(String w) => _bare(w).replaceAll('ا', '');

/// Whether a verse's word (its letters plain) names [core].
bool _names(String w, String core) {
  // A short word, as it stands, after its «و» or «ف» (هُوَ، وَهْوَ).
  if (core.length < 3) return w.replaceFirst(RegExp('^[وف]'), '') == core;
  return w.contains(core) ||
      core.length >= 4 && w.contains(core.substring(0, core.length - 1));
}

/// The evidence for [cue] in [words], as indices from and before: from the
/// first word naming it, or the «و» opening its clause up to three words
/// before, to the verse's end or the next word naming another of [after];
/// null where the verse names it not.
@visibleForTesting
(int, int)? citedSpan(
  List<String> words,
  String cue, [
  List<String> after = const [],
]) {
  final core = _core(cue);
  if (core.length < 2) return null;
  final bare = [for (final w in words) _plain(w)];
  final at = bare.indexWhere((w) => _names(w, core));
  if (at < 0) return null;
  // The Quran's next words, long enough not to be the verse's own words
  // (قُلْ، مِنْ), and not the cited word again.
  final others = {
    for (final w in after)
      if (_core(w) case final c when c.length >= 4 && c != core) c,
  };
  bool another(String w) => others.any((c) => _names(w, c));
  var from = at;
  // The word opening its clause itself (وَمَيْسَرَةٍ), else a «و» before it.
  if (!bare[at].startsWith('و')) {
    for (var i = at - 1; i >= 0 && i >= at - 3; i--) {
      if (another(bare[i])) break;
      if (bare[i].startsWith('و') && bare[i].length > 1) {
        from = i;
        break;
      }
    }
  }
  var to = at + 1;
  while (to < bare.length && !another(bare[to])) {
    to++;
  }
  return (from, to);
}

/// The span [evidence] gives [cue] in a bayt of [length] words: the entry
/// whose key names one of its words, or whose «~» fragment is in the
/// reading's [description], else the «*» one; null where none is given.
@visibleForTesting
(int, int)? reviewedSpan(
  List<EvidenceSpan>? evidence,
  int length,
  String cue,
  String description,
) {
  if (evidence == null) return null;
  (int, int) clamp((int, int)? s) =>
      s == null ? (0, length) : (s.$1.clamp(0, length), s.$2.clamp(0, length));
  for (final e in evidence) {
    if (e.keys.any((k) => k != '*' && _keyNames(k, cue, description))) {
      return clamp(e.span);
    }
  }
  for (final e in evidence) {
    if (e.keys.contains('*')) return clamp(e.span);
  }
  return null;
}

/// Whether the entry [evidence] gives [cue] is told plain: a key marked
/// «!», its bayt all red with no box, «الدليل» nor hand (تَنَزَّلُ
/// ٱلۡمَلَٰٓئِكَةُ, الحجر ٨, its three bayts; the user, 2026-12-03).
bool plainEvidence(
  List<EvidenceSpan>? evidence,
  String cue,
  String description,
) {
  if (evidence == null) return false;
  for (final e in evidence) {
    if (e.keys.any((k) => k != '*' && _keyNames(k, cue, description))) {
      return e.keys.any((k) => k.startsWith('!'));
    }
  }
  return false;
}

/// [cue] with the Quran's word after it, marked «>», for a «>» key.
String withNext(String cue, List<String> after) =>
    after.isEmpty ? cue : '$cue >${after.first}';

/// Whether an evidence entry's [key] names a word of [cue], or its «~»
/// fragment is in the reading's [description]; a «!» before it marks the
/// entry plain ([plainEvidence]).
bool _keyNames(String key, String cue, String description) {
  if (key.startsWith('!')) key = key.substring(1);
  if (key.startsWith('~')) return description.contains(key.substring(1));
  final words = cue.split(' ');
  // «>» the Quran's word after the cited one, the same: «نُوحِيٓ إِلَيۡهِ»
  // (الأنبياء ٢٥) apart from «إِلَيۡهِمۡ» (the user, 2026-12-03).
  if (key.startsWith('>')) {
    final k = _plain(key.substring(1));
    return words.any((w) => w.startsWith('>') && _plain(w.substring(1)) == k);
  }
  final k = _plain(key);
  if (k.isEmpty) return false;
  return words.where((w) => !w.startsWith('>')).any((w) {
    final p = _plain(w);
    // A short key, the word itself after its «و» or «ف» (أَن، وَأَن).
    if (k.length < 3) {
      // Short but for its alifs (أكل، أذن، ءايت): the word as written
      // with them (أُكُلَهَا).
      final b = _bare(key);
      if (b.length >= 3 && _bare(w).contains(b)) return true;
      return p == k ||
          p.replaceFirst(RegExp('^[وف]'), '') == k ||
          _core(w) == k;
    }
    return p.contains(k);
  });
}

/// The words of [bayt] that are [cue]'s evidence, and whether an entry was
/// given for the word itself, not the bayt's default: the lamp tells that
/// alone, of the one bayt that has it (the user, 2026-12-01).
({List<String> words, bool own, bool whole}) evidenceOf(
  Bayt bayt,
  String cue, {
  List<String> after = const [],
  List<EvidenceSpan>? evidence,
  String description = '',
}) {
  final words = [
    for (final half in [bayt.sadr, bayt.ajz])
      for (final w in half.split(' '))
        if (w.isNotEmpty) w,
  ];
  final own =
      evidence != null &&
      evidence.any(
        (e) => e.keys.any(
          (k) => k != '*' && _keyNames(k, withNext(cue, after), description),
        ),
      );
  final span =
      reviewedSpan(evidence, words.length, withNext(cue, after), description) ??
      citedSpan(words, cue, after);
  return (
    words: span == null ? words : words.sublist(span.$1, span.$2),
    own: own,
    whole: span == null || span.$2 - span.$1 >= words.length,
  );
}

/// Whether the evidence [bayt] gives for [cue] names [reader] by his ramz or
/// name: where none of his bayts does, he reads «من الضد» (the user,
/// 2026-12-08).
bool evidenceNames(
  Bayt bayt,
  String cue,
  String reader, {
  required Poem poem,
  required Set<int> rumuz,
  List<String> after = const [],
  List<EvidenceSpan>? evidence,
  String description = '',
}) {
  final words = [
    for (final half in [bayt.sadr, bayt.ajz])
      for (final w in half.split(' '))
        if (w.isNotEmpty) w,
  ];
  final span =
      reviewedSpan(evidence, words.length, withNext(cue, after), description) ??
      citedSpan(words, cue, after) ??
      (0, words.length);
  return [for (var i = span.$1; i < span.$2; i++) i].any(
    (i) =>
        rumuz.contains(i) &&
        namesReader(words[i], reader, durrah: poem == Poem.durrah),
  );
}

/// [words] cut into runs: each ramz alone, the words between them together.
List<List<(int, String)>> _runs(
  List<(int, String)> words,
  bool Function(int) isRamz,
) {
  final runs = <List<(int, String)>>[];
  for (final e in words) {
    if (isRamz(e.$1) || runs.isEmpty || isRamz(runs.last.last.$1)) {
      runs.add([e]);
    } else {
      runs.last.add(e);
    }
  }
  return runs;
}
