import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show mapEquals, setEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;

import '../data/reading_comparison.dart';
import '../data/kharouf.dart';
import '../data/manzumat.dart';
import '../models/qiraat_catalog.dart';
import '../models/quran.dart';
import 'kharouf_section.dart';
import 'poem_verse.dart';
import 'theme.dart';
import 'quran_word_text.dart';

/// Where the readings of a word are stated: for each, the verses of the
/// Shatibiyya (the seven) or the Durrah (the three) that name the word, in
/// the chapter of its surah or of its rule, and the whole chapter on demand.
class ReferenceSheet extends StatelessWidget {
  const ReferenceSheet({
    super.key,
    required this.readings,
    required this.word,
    required this.surah,
    required this.surahNames,
    this.after = const [],
    this.hafs,
  });

  final List<Variant> readings;

  /// The Quran's words after it, where its evidence stops.
  final List<String> after;

  /// The word as shown on the page.
  final String word;

  /// Hafs's words there, the evidence found by them: the riwaya shown in
  /// Hafs's place (تُوقِدُونَ) names none of the bayt's keys (يوقدون), its
  /// whole bayt red with no box (the user, 2026-12-03). [word] when null.
  final String? hafs;
  final int surah;
  final List<String> surahNames;

  static Future<void> show(
    BuildContext context, {
    required List<Variant> readings,
    required String word,
    required int surah,
    required List<String> surahNames,
    List<String> after = const [],
    String? hafs,
  }) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: MushafColors.paper,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, controller) => PrimaryScrollController(
        controller: controller,
        child: ReferenceSheet(
          readings: readings,
          word: word,
          surah: surah,
          surahNames: surahNames,
          after: after,
          hafs: hafs,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListView(
    controller: PrimaryScrollController.of(context),
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
    children: [
      QuranWordText(
        word,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Hafs',
          fontSize: 26,
          color: MushafColors.ink,
        ),
      ),
      const SizedBox(height: 4),
      ReadingReferences(
        readings: readings,
        word: hafs ?? word,
        surah: surah,
        surahNames: surahNames,
        after: after,
      ),
    ],
  );
}

/// Shared evidence for the word-details sheet and the margin's reference
/// sheet. It joins the parent's scroll view rather than creating another one.
class ReadingReferences extends StatefulWidget {
  const ReadingReferences({
    super.key,
    required this.readings,
    required this.word,
    required this.surah,
    required this.surahNames,
    this.showBook = true,
    this.after = const [],
    this.plain = false,
  });

  final List<Variant> readings;
  final String word;
  final int surah;
  final List<String> surahNames;
  final bool showBook;
  final List<String> after;

  /// The word's screen: no ramz nor reader's name coloured, the evidence
  /// all blue (the user, 2026-12-10).
  final bool plain;

  @override
  State<ReadingReferences> createState() => _ReadingReferencesState();
}

class _ReadingReferencesState extends State<ReadingReferences> {
  final Future<(Manzumat, Kharouf)> _sources = _loadSources();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Manzumat, Kharouf)>(
      future: _sources,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (snapshot.hasError) {
          return const Center(child: Text('تعذر تحميل مصادر الأدلة.'));
        }
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final (manzumat, book) = data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'الدليل من الشاطبية والدرة',
              textAlign: TextAlign.center,
              style: TextStyle(color: MushafColors.frame),
            ),
            // The certified source first: the verses it cites for the word.
            if (widget.showBook && widget.readings.isNotEmpty)
              KharoufSection(
                surah: widget.readings.first.surah,
                ayah: widget.readings.first.ayah,
                word: widget.readings.first.word,
                to: widget.readings
                    .map((v) => v.word + v.count)
                    .reduce((a, b) => a > b ? a : b),
                riwayat: {for (final v in widget.readings) v.riwayaId},
                showVerses: false,
              ),
            // The readers alike in the reading and its evidence one card,
            // their names joined by «و», the evidence told once (the user,
            // 2026-12-08).
            for (final g in _alike([
              for (final v in citedReadings(widget.readings))
                (
                  v,
                  manzumat.referenceOf(
                    v,
                    widget.word,
                    widget.surah,
                    widget.surahNames,
                    entries: book.at(v.surah, v.ayah, v.word),
                  ),
                ),
            ])) ...[
              const SizedBox(height: 14),
              _ReadingReference(
                // Its own state for each reading: the chapter shown or not.
                key: ValueKey(
                  'reading-reference:${g.first.$1.riwayaId}:'
                  '${g.first.$1.surah}:${g.first.$1.ayah}:'
                  '${g.first.$1.word}:${g.first.$1.rule}:${g.first.$1.text}',
                ),
                reading: g.first.$1,
                together: [for (final (v, _) in g.skip(1)) v],
                word: widget.word,
                after: widget.after,
                reference: g.first.$2,
                manzumat: manzumat,
                plain: widget.plain,
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'أولوية اختيار الدليل لما اقتبسه كتاب التسهيل لقراءات التنزيل '
              'في الموضع. نص المنظومتين: ${Manzumat.source}.',
              style: TextStyle(color: MushafColors.frame, fontSize: 11),
            ),
          ],
        );
      },
    );
  }

  /// [cited] grouped: the readings alike in text, description and
  /// evidence together, in the order of their first.
  static List<List<(Variant, Reference)>> _alike(
    List<(Variant, Reference)> cited,
  ) {
    String key((Variant, Reference) e) {
      final (v, r) = e;
      return [
        v.isUsul,
        v.rule,
        v.text,
        v.shownDescription,
        r.poem.name,
        r.chapter,
        (r.mention.toList()..sort()).join(','),
        [for (final b in r.asl) b.n].join(','),
        r.fromBook,
      ].join('|');
    }

    final groups = <String, List<(Variant, Reference)>>{};
    for (final e in cited) {
      (groups[key(e)] ??= []).add(e);
    }
    return groups.values.toList();
  }

  static Future<(Manzumat, Kharouf)> _loadSources() async {
    final poem = Manzumat.load();
    final book = Kharouf.load();
    return (await poem, await book);
  }
}

/// Readings' evidence in the lamp's panel, under their description: for
/// each, the words of its bayt that are its evidence, boxed, its poem and
/// number beside, smaller than the sheet's; the Shatibiyya's first, the
/// Durrah's under it; «(من الضد)» before a farsh's bayt that names none of
/// them; the bayt's explanation behind a button, the panel growing with it
/// (the user, 2026-12-01, 2026-12-08).
/// Which of the bayts cited are shown: all; those naming the readings, by a
/// ramz or a name; or those naming none of them, told once under all the
/// farsh (the user, 2026-12-09).
enum EvidenceRows { all, named, unnamed }

/// Printed with each row's own bayts, never «راجع دليل» to another's, even
/// on the same page (the user, 2026-12-23).
bool evidenceEveryRow = false;

/// The bayts shown under a row of [readings], and the words of each boxed:
/// two rows of an asl alike in this one row (the user, 2026-12-23); null
/// while the poems are not read yet.
String? evidenceSignature(
  List<Variant> readings,
  (String, List<String>) Function(Variant) placeOf,
  List<String> surahNames,
) {
  final data = ReadingEvidence._loaded;
  if (data == null) {
    ReadingEvidence._sources;
    return null;
  }
  final (manzumat, book) = data;
  final keys = <String>{};
  for (final v in readings) {
    final (word, after) = placeOf(v);
    final r = manzumat.referenceOf(
      v,
      word,
      v.surah,
      surahNames,
      entries: book.at(v.surah, v.ayah, v.word),
    );
    for (final poem in [r.poem, if (r.asl.isNotEmpty) Poem.durrah]) {
      final of = [
        if (poem == Poem.durrah) ...r.asl,
        if (poem == r.poem)
          for (final b in r.verses)
            if (r.mention.contains(b.n)) b,
      ];
      for (final b in of) {
        if (poem == Poem.durrah && _durrahAsl(b)) continue;
        final ev = evidenceOf(
          b,
          word,
          after: after,
          evidence: manzumat.evidenceFor(poem, v, b.n, word),
          description: v.shownDescription,
        );
        keys.add('${poem.name}:${b.n}:${ev.from}:${ev.words.join(' ')}');
      }
    }
  }
  return (keys.toList()..sort()).join('|');
}

class ReadingEvidence extends StatefulWidget {
  const ReadingEvidence({
    super.key,
    required this.readings,
    required this.word,
    required this.surahNames,
    this.after = const [],
    this.fontSize = 13,
    this.width,
    this.rows = EvidenceRows.all,
    this.placeOf,
    this.byPoem = false,
    this.claims,
    this.owner,
    this.printed = false,
    this.mergeCuts = false,
  });

  /// Several places in one row: a bayt cut for each of them shown once,
  /// from the first cut's start to the last one's end (المائدة ٤٥; the user,
  /// 2026-12-31).
  final bool mergeCuts;

  /// Printed: each bayt once on the page, shown under the first row that
  /// cites it ([owner] its claim; the stop on the hamza's 236-239 under
  /// each kind, the user, 2026-12-18).
  final EvidenceClaims? claims;
  final Object? owner;

  /// Printed: no button to show more, as nothing can be pressed on paper.
  final bool printed;

  /// The lamp's farsh: all the bayts of all the readers, under the table, a
  /// cell for the Shatibiyya's and one for the Durrah's, each whole (the
  /// user, 2026-12-14).
  final bool byPoem;

  /// Each reading's own word and the words after it, where the readings are
  /// of several words (an asl's evidence for all its words on the page, the
  /// user, 2026-12-09); else [word] and [after].
  final (String, List<String>) Function(Variant)? placeOf;

  /// The bayts shown.
  final EvidenceRows rows;

  /// The width it is shown in, where known.
  final double? width;

  /// The readings told together, those who read as Hafs among them
  /// (مَٰلِكِ: عاصم والكسائي ويعقوب وخلف).
  final List<Variant> readings;

  /// The page's word the bayts are cited for.
  final String word;
  final List<String> surahNames;
  final List<String> after;
  final double fontSize;

  static final Future<(Manzumat, Kharouf)> _sources =
      _ReadingReferencesState._loadSources()..then((v) => _loaded = v);

  /// The sources once read: drawn at once, not a frame empty first (a row
  /// moved to the other column printed its number late).
  static (Manzumat, Kharouf)? _loaded;

  @override
  State<ReadingEvidence> createState() => _ReadingEvidenceState();
}

class _ReadingEvidenceState extends State<ReadingEvidence> {
  final _expanded = <String>{};

  /// All the bayts shown, not the first alone.
  bool _all = false;

  /// The bayts shown in their poem, by the middle one of the three shown.
  final _context = <String, int>{};

  /// [bayt] in its poem: three bayts, [center] in the middle, moved up or
  /// down one at a time, one leaving at the other end; [bayt] shaded, its
  /// evidence in the red box (the user, 2026-12-14).
  Widget _inPoem(
    Manzumat manzumat,
    Poem poem,
    Map<int, CitedEvidence> cited,
    int center,
    double size,
    String key,
  ) {
    const red = Color(0xFFC62828);
    final all = manzumat.verses(poem);
    final at = all.indexWhere((b) => b.n == center);
    if (at < 0) return const SizedBox.shrink();
    final from = (at - 1).clamp(0, all.length - 1);
    final to = (at + 1).clamp(0, all.length - 1);
    Widget verse(Bayt b) {
      final style = TextStyle(
        fontSize: size,
        height: 1.5,
        color: MushafColors.ink,
      );
      final halves = [b.sadr, if (b.ajz.isNotEmpty) b.ajz];
      final lines = <Widget>[];
      var i = 0;
      for (final half in halves) {
        final words = half.split(' ').where((w) => w.isNotEmpty).toList();
        final spans = <InlineSpan>[];
        final boxed = <String>[];
        void flush() {
          if (boxed.isEmpty) return;
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  border: Border.all(color: red, width: 1.3),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  boxed.join(' '),
                  style: style.copyWith(
                    fontWeight: FontWeight.bold,
                    color: evidenceBlue,
                  ),
                ),
              ),
            ),
          );
          boxed.clear();
        }

        final ev = cited[b.n];
        for (final w in words) {
          final inEvidence =
              ev != null && i >= ev.from && i < ev.from + ev.words.length;
          if (inEvidence) {
            boxed.add(w);
          } else {
            flush();
            spans.add(TextSpan(text: spans.isEmpty ? w : ' $w'));
          }
          i++;
        }
        flush();
        lines.add(
          Text.rich(
            TextSpan(children: spans),
            style: style,
            textDirection: TextDirection.rtl,
          ),
        );
      }
      return Container(
        key: ValueKey('lamp-context-bayt:${b.n}'),
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: cited.containsKey(b.n)
              ? MushafColors.goldLight.withAlpha(200)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 30,
              child: Text(
                '${b.n}',
                style: TextStyle(
                  fontSize: size * .8,
                  color: MushafColors.frame,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: lines,
              ),
            ),
          ],
        ),
      );
    }

    Widget move(IconData icon, String tip, int? to, String k) => IconButton(
      key: ValueKey(k),
      tooltip: tip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      visualDensity: VisualDensity.compact,
      onPressed: to == null ? null : () => setState(() => _context[key] = to),
      icon: Icon(icon, size: 20, color: MushafColors.green),
    );
    return Container(
      key: const ValueKey('lamp-evidence-in-poem'),
      margin: const EdgeInsets.only(top: 3, bottom: 3),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: MushafColors.page,
        border: Border.all(color: MushafColors.frame.withAlpha(90)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [for (var j = from; j <= to; j++) verse(all[j])],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              move(
                Icons.keyboard_arrow_up,
                'البيت السابق',
                at > 1 ? all[at - 1].n : null,
                'lamp-context-up',
              ),
              move(
                Icons.keyboard_arrow_down,
                'البيت التالي',
                at < all.length - 2 ? all[at + 1].n : null,
                'lamp-context-down',
              ),
            ],
          ),
        ],
      ),
    );
  }

  (String, List<String>) _place(Variant v) =>
      widget.placeOf?.call(v) ?? (widget.word, widget.after);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: ReadingEvidence._sources,
    initialData: ReadingEvidence._loaded,
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (data == null) return const SizedBox.shrink();
      final (manzumat, book) = data;
      // Each bayt once, with the readings it is cited for.
      final cited = <String, (Poem, Bayt, CitedEvidence, List<Variant>)>{};
      for (final v in widget.readings) {
        final (word, after) = _place(v);
        final r = manzumat.referenceOf(
          v,
          word,
          v.surah,
          widget.surahNames,
          entries: book.at(v.surah, v.ayah, v.word),
        );
        (Poem, Bayt, CitedEvidence) evidence(Poem poem, Bayt b) => (
          poem,
          b,
          evidenceOf(
            b,
            word,
            after: after,
            evidence: manzumat.evidenceFor(poem, v, b.n, word),
            description: v.shownDescription,
          ),
        );
        // Every bayt the sheet cites, none left out (the user, 2026-12-08).
        for (final poem in [r.poem, if (r.asl.isNotEmpty) Poem.durrah]) {
          final of = [
            if (poem == Poem.durrah)
              for (final b in r.asl) evidence(poem, b),
            if (poem == r.poem)
              for (final b in r.verses)
                if (r.mention.contains(b.n)) evidence(poem, b),
          ];
          for (final (_, bayt, ev) in of) {
            if (poem == Poem.durrah && _durrahAsl(bayt)) continue;
            // Another cut of a bayt shown once more: Durrah 13 «وَصِلْ ضَمَّ مِيمِ
            // الْجَمْعِ أَصْلٌ» under صلة ميم الجمع, «وَقَبْلَ سَاكِنٍ ...» under هاء
            // الكناية (the user, 2026-12-31).
            final key = widget.mergeCuts || ev.whole
                ? '${poem.name}:${bayt.n}'
                : '${poem.name}:${bayt.n}:${ev.words.join(' ')}';
            final had = cited[key];
            cited[key] = (
              poem,
              bayt,
              had == null ? ev : _mergedCuts(bayt, had.$3, ev),
              [...?had?.$4, v],
            );
          }
        }
      }
      // Printed: the bayts shown before only pointed at, «راجع دليل ١»;
      // those shown here first under a number (the user, 2026-12-18).
      int? number;
      final refs = <int>{};
      if (widget.claims case final claims?) {
        // Where it is drawn, for the numbers in the order they are read.
        claims.place(widget.owner!, this.context);
        cited.removeWhere((key, _) {
          final at = claims.claim(key, widget.owner!);
          if (at == null) return false;
          refs.add(at);
          return true;
        });
        if (cited.isNotEmpty) number = claims.numberOf(widget.owner!);
        // A star beside the readers in place of «راجع دليل».
        if (claims.starred(widget.owner!)) {
          claims.pointTo(widget.owner!, refs);
          refs.clear();
        }
      }
      if (cited.isEmpty) {
        return refs.isEmpty
            ? const SizedBox.shrink()
            : _pointer(refs, widget.fontSize);
      }
      // Each poem's bayts in their order (108 then 109، الدرة 10 then 11; the
      // user, 2026-12-15).
      final ordered = [
        for (final poem in [Poem.shatibiyya, Poem.durrah])
          ...[
            for (final c in cited.values)
              if (c.$1 == poem) c,
          ]..sort((a, b) => a.$2.n.compareTo(b.$2.n)),
      ];
      const red = Color(0xFFC62828);
      final size = widget.fontSize;
      bool contraryOf((Poem, Bayt, CitedEvidence, List<Variant>) c) {
        final (poem, bayt, _, readings) = c;
        return readings.every((v) => !v.isUsul) &&
            !readings.any(
              (v) => evidenceNames(
                bayt,
                _place(v).$1,
                v.riwayaId,
                poem: poem,
                rumuz: manzumat.rumuz(poem, bayt.n),
                after: _place(v).$2,
                evidence: manzumat.evidenceFor(poem, v, bayt.n, _place(v).$1),
                description: v.shownDescription,
              ),
            );
      }

      // A bayt going on from the one before it («حَلَا» of 453 into 454 for
      // «بَارِئِكُمۡ»): its «من الضد» that one's (the user, 2026-12-09).
      final contraryOver = <String, bool>{};
      // Bayts whose evidence goes on from one into the next («وَالصِّرَاطَ
      // فَاسْجُلَا / وَبِالسِّينِ طِبْ», الدرة ١٠-١١) one box (the user,
      // 2026-12-15).
      // The bayt's two halves apart, a space of three letters or so between
      // them (the user, 2026-12-16).
      List<InlineSpan> halves(Poem poem, Bayt bayt, CitedEvidence ev) {
        final cut =
            bayt.sadr.split(' ').where((w) => w.isNotEmpty).length - ev.from;
        if (cut <= 0 ||
            cut >= ev.words.length ||
            _wordAcrossHalves(poem, bayt)) {
          return [TextSpan(text: _joined(ev.words))];
        }
        return [
          TextSpan(text: _joined(ev.words.take(cut))),
          // Spaces, not a box: at the end of a line they take no line of their
          // own.
          const TextSpan(text: ' \u2003\u2002'),
          TextSpan(text: _joined(ev.words.skip(cut))),
        ];
      }

      // A bayt cited twice, each by its own cut (الدرة ٣٣ for «أَرَءَيۡتَكُمۡ»):
      // each its own key.
      final seen = <String, int>{};
      Widget row(List<(Poem, Bayt, CitedEvidence, List<Variant>)> group) {
        final (poem, bayt, _, _) = group.first;
        final key = '${poem.name}:${bayt.n}';
        final again = seen.update(key, (n) => n + 1, ifAbsent: () => 0);
        final explanations = [
          for (final c in group)
            if (manzumat.explanation(poem, c.$2.n) case final e?) (c.$2, e),
        ];
        final explanation = explanations.firstOrNull;
        final open = _expanded.contains(key);
        final numbers = group.length == 1
            ? '${bayt.n}'
            : '${bayt.n}-${group.last.$2.n}';
        return Column(
          key: ValueKey(
            'lamp-evidence:${poem.name}:${bayt.n}${again > 0 ? ':$again' : ''}',
          ),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  // Printed: «ش» and «د», not the poems' names (the user,
                  // 2026-12-27).
                  widget.byPoem || widget.printed
                      ? '${poem == Poem.durrah ? 'د' : 'ش'} $numbers: '
                      : '${poem.nameAr} $numbers: ',
                  style: TextStyle(
                    fontSize: size * .8,
                    color: MushafColors.frame,
                  ),
                ),
                // No «(من الضد)» before it, the evidence alone (the user,
                // 2026-12-14).
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: red, width: 1.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    // The evidence all dark blue, no ramz red (the user,
                    // 2026-12-10).
                    // Two bayts in one box: the first's number in a circle
                    // between them (the user, 2026-12-16).
                    // Its circles told in their order by
                    // [_CircledBayts] (the user, 2026-12-29).
                    child: _CircledBayts(
                      parts: [for (final c in group) halves(c.$1, c.$2, c.$3)],
                      labels: [
                        for (final c in group.skip(1).toList().indexed)
                          group[c.$1].$2.n,
                      ],
                      size: size,
                      style: TextStyle(
                        fontSize: size,
                        height: 1.35,
                        fontWeight: FontWeight.bold,
                        color: evidenceBlue,
                      ),
                    ),
                  ),
                ),
                // Printed: no icons, the bayt alone (the user, 2026-12-27).
                if (explanation != null && !widget.printed)
                  // Small, the rows close together (the user, 2026-12-08).
                  IconButton(
                    key: const ValueKey('lamp-evidence-explain'),
                    tooltip: open
                        ? 'إخفاء شرح البيت ${bayt.n}'
                        : 'شرح البيت ${bayt.n}',
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    constraints: const BoxConstraints(),
                    style: const ButtonStyle(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => setState(
                      () => open ? _expanded.remove(key) : _expanded.add(key),
                    ),
                    icon: Icon(
                      open ? Icons.expand_less : Icons.help_outline,
                      color: MushafColors.green,
                      size: 17,
                    ),
                  ),
                // The bayt in its poem, the one before and after it: an eye
                // struck through till opened (the user, 2026-12-14).
                if (!widget.printed)
                  IconButton(
                    key: const ValueKey('lamp-evidence-context'),
                    tooltip: _context.containsKey(key)
                        ? 'إخفاء'
                        : 'عرض في ${poem.nameAr}',
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    constraints: const BoxConstraints(),
                    style: const ButtonStyle(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => setState(
                      () => _context.containsKey(key)
                          ? _context.remove(key)
                          : _context[key] = bayt.n,
                    ),
                    icon: Icon(
                      _context.containsKey(key)
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: MushafColors.green,
                      size: 17,
                    ),
                  ),
              ],
            ),
            if (_context[key] case final center?)
              _inPoem(
                manzumat,
                poem,
                {for (final c in group) c.$2.n: c.$3},
                center,
                size,
                key,
              ),
            if (open)
              for (final (bayt, explanation) in explanations) ...[
                const Divider(height: 8),
                Text(
                  '${bayt.sadr}\n${bayt.ajz}',
                  style: TextStyle(fontSize: size, color: MushafColors.ink),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  explanation.text,
                  key: const ValueKey('lamp-evidence-explanation'),
                  style: TextStyle(
                    fontSize: size,
                    height: 1.7,
                    color: MushafColors.ink,
                  ),
                ),
                Text(
                  '${explanation.source}\n${explanation.page}',
                  style: TextStyle(
                    fontSize: size * .8,
                    color: MushafColors.frame,
                  ),
                ),
              ],
          ],
        );
      }

      // An evidence going on into the next bayt (الدرة ٦٢-٦٣: «وَاشْمِمًا
      // طِلَا بِقِيْلَ») one with it, not counted.
      bool goesOnIn(
        List<(Poem, Bayt, CitedEvidence, List<Variant>)> list,
        int i, {
        bool whole = true,
      }) {
        if (i == 0) return false;
        final (poem, bayt, ev, _) = list[i];
        final (before, last, lastEv, _) = list[i - 1];
        final words = '${last.sadr} ${last.ajz}'
            .split(' ')
            .where((w) => w.isNotEmpty)
            .length;
        // Two whole bayts going on one into the other as well (136-137,
        // 156-157; the user, 2026-12-15).
        return poem == before &&
            bayt.n == last.n + 1 &&
            (whole && lastEv.whole ||
                !lastEv.whole && lastEv.from + lastEv.words.length >= words) &&
            (whole && ev.whole || ev.from == 0);
      }

      // [list] with the bayts going on into the next one together.
      List<List<(Poem, Bayt, CitedEvidence, List<Variant>)>> joined(
        List<(Poem, Bayt, CitedEvidence, List<Variant>)> list,
      ) => [
        for (final (i, c) in list.indexed)
          if (!goesOnIn(list, i))
            [
              c,
              for (var j = i + 1; j < list.length && goesOnIn(list, j); j++)
                list[j],
            ],
      ];

      if (widget.byPoem) {
        final groups = joined(ordered);
        // The Shatibiyya's bayts, then the Durrah's, a little space between
        // them, no heading nor line: «ش» or «د» before each number (the
        // user, 2026-12-14).
        return Padding(
          key: const ValueKey('lamp-evidence-by-poem'),
          // Printed: the bayts close together (the user, 2026-12-27).
          padding: EdgeInsets.symmetric(
            horizontal: 4,
            vertical: widget.printed ? 1 : 3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, g) in groups.indexed) ...[
                if (i > 0)
                  SizedBox(
                    height: g.first.$1 == groups[i - 1].first.$1
                        ? (widget.printed ? 1 : 3)
                        : (widget.printed ? 3 : 10),
                  ),
                row(g),
              ],
            ],
          ),
        );
      }

      // Two bayts at most, the Shatibiyya's first; the rest behind «عرض
      // المزيد» (the user, 2026-12-08).
      {
        for (final (i, c) in ordered.indexed) {
          if (!goesOnIn(ordered, i, whole: false)) continue;
          final (poem, bayt, _, _) = ordered[i - 1];
          contraryOver['${c.$1.name}:${c.$2.n}'] =
              contraryOver['${poem.name}:${bayt.n}'] ??
              contraryOf(ordered[i - 1]);
        }
        bool contrary((Poem, Bayt, CitedEvidence, List<Variant>) c) =>
            contraryOver['${c.$1.name}:${c.$2.n}'] ?? contraryOf(c);
        final kept = [
          for (final c in ordered)
            if (switch (widget.rows) {
              EvidenceRows.all => true,
              EvidenceRows.named => !contrary(c),
              EvidenceRows.unnamed => contrary(c),
            })
              c,
        ];
        if (kept.isEmpty) return const SizedBox.shrink();
        bool goesOn(int i) => goesOnIn(kept, i);

        // Each poem's first bayt shown (Ya'qub's Durrah 13 beside Hamza's
        // two, عَلَيۡهُمُ ٱلذِّلَّةُ; the user, 2026-12-09), then the rest to two.
        final firstOf = <Poem, int>{};
        for (final (i, c) in kept.indexed) {
          firstOf.putIfAbsent(c.$1, () => i);
        }
        final shown = <int>{};
        void take(int i) {
          shown.add(i);
          for (var j = i + 1; j < kept.length && goesOn(j); j++) {
            shown.add(j);
          }
        }

        for (final i in firstOf.values) {
          take(i);
        }
        for (var i = 0; i < kept.length; i++) {
          final heads = {
            for (final j in shown)
              if (!goesOn(j)) j,
          };
          // Printed: all of them, five at most, nothing behind a button
          // (the user, 2026-12-18).
          if (widget.printed ? shown.length >= 5 : heads.length >= 2) break;
          if (!shown.contains(i) && !goesOn(i)) take(i);
        }
        final first = [
          for (final (i, c) in kept.indexed)
            if (shown.contains(i)) c,
        ];
        final rows = _all ? kept : first;
        final more = kept.length - first.length;
        return _labelled(
          number,
          refs,
          widget.fontSize,
          Container(
            margin: const EdgeInsets.only(top: 3),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: MushafColors.goldLight.withAlpha(70),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // A small space after each bayt; two bayts in a row side by
                // side where there is room (the user, 2026-12-08).
                for (final (i, run) in _consecutive(rows).indexed) ...[
                  if (i > 0) const SizedBox(height: 3),
                  Wrap(
                    spacing: 10,
                    runSpacing: 3,
                    children: [for (final g in joined(run)) row(g)],
                  ),
                ],
                if (more > 0 && !widget.printed)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      key: const ValueKey('lamp-evidence-more'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => setState(() => _all = !_all),
                      icon: Icon(
                        _all ? Icons.unfold_less : Icons.unfold_more,
                        size: 16,
                      ),
                      label: Text(
                        _all ? 'إخفاء المزيد' : 'عرض المزيد ($more)',
                        style: TextStyle(fontSize: size * .85),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      }
    },
  );
}

/// The arabic digits of [n].
String _digits(int n) => n
    .toString()
    .split('')
    .map((d) => String.fromCharCode(0x0660 + int.parse(d)))
    .join();

/// «راجع دليل ١، ٢»: the bayts printed before, under those numbers.
Widget _pointer(Set<int> refs, double size) => Padding(
  padding: const EdgeInsets.only(top: 2),
  child: Text(
    'راجع ${refs.length == 1 ? 'دليل' : 'أدلة'} '
    '${(refs.toList()..sort()).map(_digits).join('، ')}',
    key: const ValueKey('evidence-pointer'),
    style: TextStyle(
      fontSize: size * .9,
      fontWeight: FontWeight.bold,
      color: MushafColors.green,
    ),
  ),
);

/// [body] under its number, «دليل ١», boxed with it; then those shown
/// before it points at.
Widget _labelled(int? number, Set<int> refs, double size, Widget body) {
  if (number == null && refs.isEmpty) return body;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (number == null)
        body
      else
        Container(
          key: ValueKey('evidence-number-$number'),
          margin: const EdgeInsets.only(top: 3),
          padding: const EdgeInsets.fromLTRB(3, 1, 3, 2),
          decoration: BoxDecoration(
            border: Border.all(color: MushafColors.green, width: 1),
            borderRadius: BorderRadius.circular(6),
          ),
          // The number beside the bayts, not a line over them (the user,
          // 2026-12-27).
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: MushafColors.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'دليل ${_digits(number)}',
                    style: TextStyle(
                      fontSize: size * .85,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      if (refs.isNotEmpty) _pointer(refs, size),
    ],
  );
}

/// Printed with the evidence: which row shows each bayt, the first to cite
/// it, and the numbers of those rows, in the order they first showed one.
///
/// Drawn once, the rows put in the order they are read ([resolve]): the
/// first of them to cite a bayt shows it, and the numbers go in that order
/// (the user, 2026-12-19: «ترقم الأدلة بشكل منتظم»).
class EvidenceClaims {
  final _owners = <String, Object>{};
  final _numbers = <Object, int>{};

  /// The bayts each row cites, and where it is drawn.
  final _cites = <Object, Set<String>>{};
  final _places = <Object, List<BuildContext>>{};

  /// [owner]'s row as drawn now, if it is.
  BuildContext? _placeOf(Object owner) {
    final all = _places[owner];
    if (all == null) return null;
    all.removeWhere((c) => !c.mounted);
    return all.lastOrNull;
  }

  /// By [resolve]: each bayt's row, and the rows' numbers, in reading order.
  Map<String, Object>? _resolvedOwners;
  Map<Object, int>? _resolvedNumbers;

  /// How many times resolved since [clear]: a few at most.
  int resolves = 0;

  /// The rows only pointing at the bayts the row just above them on the
  /// same sheet cites: not drawn, «راجع دليل ١٩» told once, not under each
  /// word (the user, 2026-12-19: the ten on two sheets).
  final _quiet = <Object>{};

  bool quiet(Object owner) => _quiet.contains(owner);

  /// The rows whose pointer is a star beside their readers, and its numbers
  /// (the user, 2026-12-28: no «راجع دليل»).
  final _starred = <Object>{};
  final _stars = <Object, ValueNotifier<Set<int>>>{};

  void starAt(Object owner) => _starred.add(owner);
  bool starred(Object owner) => _starred.contains(owner);
  ValueNotifier<Set<int>> starOf(Object owner) =>
      _stars[owner] ??= ValueNotifier(const {});

  /// [owner]'s star told [refs], after this frame.
  void pointTo(Object owner, Set<int> refs) {
    final star = starOf(owner);
    if (setEquals(star.value, refs)) return;
    final now = {...refs};
    WidgetsBinding.instance.addPostFrameCallback((_) => star.value = now);
  }

  /// [key] taken by [owner] if no other row has it; else that row's number.
  int? claim(String key, Object owner) {
    // Each row its own bayts, those of the rows before it too.
    if (evidenceEveryRow) key = '$key@$owner';
    (_cites[owner] ??= {}).add(key);
    final resolved = _resolvedOwners?[key];
    if (resolved != null && _placeOf(resolved) != null) {
      if (resolved == owner) return null;
      return numberOf(resolved);
    }
    final had = _owners.putIfAbsent(key, () => owner);
    if (had == owner) {
      numberOf(owner);
      return null;
    }
    return numberOf(had);
  }

  int numberOf(Object owner) =>
      _resolvedNumbers?[owner] ??
      _numbers.putIfAbsent(owner, () => _numbers.length + 1);

  /// [owner]'s row drawn at [context].
  void place(Object owner, BuildContext context) {
    final all = _places[owner] ??= [];
    if (!all.contains(context)) all.add(context);
  }

  /// The rows ordered by [rankOf] of where they are drawn (each a list of
  /// numbers compared one after another): each bayt to the first citing
  /// it, the numbers in that order. True when that changed anything.
  bool resolve(List<double>? Function(RenderBox box) rankOf) {
    final ranked = <(Object, List<double>)>[];
    for (final owner in _places.keys) {
      final at = _placeOf(owner);
      if (at == null) continue;
      if (!at.mounted || !_cites.containsKey(owner)) continue;
      final box = at.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final rank = rankOf(box);
      if (rank != null) ranked.add((owner, rank));
    }
    int compare(List<double> a, List<double> b) {
      for (var i = 0; i < a.length && i < b.length; i++) {
        final c = a[i].compareTo(b[i]);
        if (c != 0) return c;
      }
      return a.length.compareTo(b.length);
    }

    ranked.sort((a, b) => compare(a.$2, b.$2));
    // A few times the rows showing the bayts chosen anew; after that only
    // numbered again, so that the page, drawn the same, settles.
    final settled = resolves >= 3 && _resolvedOwners != null;
    final owners = settled ? _resolvedOwners! : <String, Object>{};
    final numbers = <Object, int>{};
    final showing = settled ? owners.values.toSet() : null;
    final quietWas = {..._quiet};
    Set<String>? above;
    double? aboveSheet;
    // Whether the row just above shows its bayts itself: the row after it
    // points at them, «راجع دليل ٣» (فَنَظِرَةٌ under مَيۡسَرَةٖ's, the user,
    // 2026-12-20); only the rows after that one are quiet.
    var aboveOwns = false;
    for (final (owner, rank) in ranked) {
      if (showing != null) {
        if (showing.remove(owner)) numbers[owner] = numbers.length + 1;
        continue;
      }
      var owns = false;
      final cites = _cites[owner]!;
      for (final key in cites) {
        if (owners.containsKey(key)) continue;
        owners[key] = owner;
        owns = true;
      }
      if (owns) numbers[owner] = numbers.length + 1;
      if (!evidenceEveryRow &&
          !owns &&
          cites.isNotEmpty &&
          above != null &&
          !aboveOwns &&
          aboveSheet == rank.first &&
          above.containsAll(cites)) {
        _quiet.add(owner);
      } else {
        _quiet.remove(owner);
      }
      above = cites;
      aboveSheet = rank.first;
      aboveOwns = owns;
    }
    // Those not drawn just now after the rest, in their old order.
    if (showing != null && showing.isNotEmpty) {
      final rest = showing.toList()
        ..sort(
          (a, b) =>
              (_resolvedNumbers?[a] ?? 0).compareTo(_resolvedNumbers?[b] ?? 0),
        );
      for (final o in rest) {
        numbers[o] = numbers.length + 1;
      }
    }
    final same =
        _resolvedOwners != null &&
        mapEquals(_resolvedOwners, owners) &&
        mapEquals(_resolvedNumbers, numbers) &&
        setEquals(quietWas, _quiet);
    if (same) return false;
    _resolvedOwners = owners;
    _resolvedNumbers = numbers;
    resolves++;
    return true;
  }

  void clear() {
    _owners.clear();
    _numbers.clear();
    // The rows drawn kept: one not built again since still told where.
    _resolvedOwners = null;
    _resolvedNumbers = null;
    _quiet.clear();
    resolves = 0;
  }
}

class _ReadingReference extends StatefulWidget {
  const _ReadingReference({
    super.key,
    required this.reading,
    required this.word,
    required this.reference,
    required this.manzumat,
    this.after = const [],
    this.together = const [],
    this.plain = false,
  });

  final Variant reading;

  /// No ramz nor reader's name coloured ([ReadingReferences.plain]).
  final bool plain;

  /// The readings alike in all with [reading], told in its card.
  final List<Variant> together;
  final List<String> after;

  /// The page's word the verses are cited for.
  final String word;
  final Reference reference;
  final Manzumat manzumat;

  @override
  State<_ReadingReference> createState() => _ReadingReferenceState();
}

class _ReadingReferenceState extends State<_ReadingReference> {
  bool _whole = false;

  /// No bayt names the word: the chapter's are shown only when asked for.
  bool _chapter = false;

  @override
  Widget build(BuildContext context) {
    final v = widget.reading;
    final r = widget.reference;
    final q = qiraaOf(v.riwayaId);
    final named = [
      for (final b in r.verses)
        if (r.mention.contains(b.n) &&
            !(r.poem == Poem.durrah && _durrahAsl(b)))
          b,
    ];
    final asl = [
      for (final b in r.asl)
        if (!_durrahAsl(b)) b,
    ];
    final readers = [v, ...widget.together];
    // A farsh none of whose bayts names the readers: «من الضد».
    final contrary =
        !v.isUsul &&
        !readers.any(
          (v) => named.any(
            (b) => evidenceNames(
              b,
              widget.word,
              v.riwayaId,
              poem: r.poem,
              rumuz: widget.manzumat.rumuz(r.poem, b.n),
              after: widget.after,
              evidence: widget.manzumat.evidenceFor(
                r.poem,
                v,
                b.n,
                widget.word,
              ),
              description: v.shownDescription,
            ),
          ),
        );
    final preview = named.isEmpty ? r.verses.take(5).toList() : named;
    final canExpand = preview.length < r.verses.length;
    final shown = named.isEmpty && !_chapter
        ? const <Bayt>[]
        : _whole
        ? r.verses
        : preview;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MushafColors.page,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (widget.plain ? MushafColors.frame : q.color).withAlpha(120),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _title(readers),
            key: const ValueKey('reference-readers'),
            style: TextStyle(
              color: widget.plain ? MushafColors.ink : q.color,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (v.text.isNotEmpty)
            QuranWordText(
              v.text,
              style: TextStyle(
                fontFamily: 'Hafs',
                fontSize: 20,
                color: MushafColors.ink,
              ),
            ),
          if (v.shownDescription.isNotEmpty)
            Text(
              v.shownDescription,
              style: TextStyle(color: MushafColors.frame),
            ),
          const Divider(height: 18),
          // The Durrah silent: Abu Ja'far as his asl, Nafi', then the
          // Shatibiyya's bayt of Nafi''s reading.
          if (asl.isNotEmpty) ...[
            Text(
              '${Poem.durrah.nameAr} • ${asl.first.chapter}',
              style: TextStyle(
                color: MushafColors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            for (final b in asl)
              PoemVerse(
                key: ValueKey('asl-${b.n}'),
                bayt: b,
                named: true,
                cue: widget.word,
                after: widget.after,
                evidence: widget.manzumat.evidence(Poem.durrah, b.n),
                description: v.shownDescription,
                explanation: widget.manzumat.explanation(Poem.durrah, b.n),
                bookExplanation: '',
                // Its rumuz red too (روح: «فَأَسْجِلَا»، «طِبْ»).
                reader: v.riwayaId,
                together: [for (final t in widget.together) t.riwayaId],
                poem: Poem.durrah,
                plain: widget.plain,
                rumuz: widget.manzumat.rumuz(Poem.durrah, b.n),
              ),
            const SizedBox(height: 10),
          ],
          Text(
            '${r.poem.nameAr} • ${r.chapter}',
            style: TextStyle(
              color: MushafColors.green,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          if (r.fromBook)
            Text(
              'الدليل المقتبس في التسهيل لقراءات التنزيل',
              style: TextStyle(color: MushafColors.green, fontSize: 12),
            ),
          // No witness: told so, the chapter's first bayts behind a button.
          if (named.isEmpty && !_chapter) ...[
            Text(
              'لم تذكر ${r.poem.nameAr} هذه الكلمة، فليس لها شاهد فيها.',
              key: const ValueKey('reference-no-witness'),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('reference-show-chapter'),
                onPressed: () => setState(() => _chapter = true),
                icon: const Icon(Icons.unfold_more),
                label: const Text('اعرض أول 5 أبيات من الباب'),
              ),
            ),
          ],
          if (named.isEmpty && _chapter)
            Text(
              _whole || !canExpand
                  ? 'أبيات الباب كاملة'
                  : 'أول 5 أبيات من الباب',
            ),
          if (_whole && canExpand)
            TextButton.icon(
              onPressed: () => setState(() => _whole = false),
              icon: const Icon(Icons.unfold_less),
              label: const Text('إخفاء المزيد'),
            ),
          for (final b in shown)
            PoemVerse(
              key: ValueKey('${r.poem.name}-${b.n}'),
              bayt: b,
              named:
                  r.mention.contains(b.n) &&
                  !widget.manzumat.shownOnly(
                    r.poem,
                    v,
                    b.n,
                    r.mention,
                    widget.word,
                  ),
              faded: widget.manzumat.shownOnly(
                r.poem,
                v,
                b.n,
                r.mention,
                widget.word,
              ),
              cue: widget.word,
              after: widget.after,
              evidence: widget.manzumat.evidenceFor(
                r.poem,
                v,
                b.n,
                widget.word,
              ),
              description: v.shownDescription,
              explanation: widget.manzumat.explanation(r.poem, b.n),
              bookExplanation: r.bookExplanation[b.n] ?? '',
              reader: v.riwayaId,
              together: [for (final t in widget.together) t.riwayaId],
              poem: r.poem,
              plain: widget.plain,
              rumuz: widget.manzumat.rumuz(r.poem, b.n),
              contrary: contrary,
            ),
          // The chapter's other bayts only where none is evidence: no bayt
          // but the evidence beside it (the user, 2026-12-08).
          if (canExpand && named.isEmpty && _chapter)
            TextButton.icon(
              onPressed: () => setState(() => _whole = !_whole),
              icon: Icon(_whole ? Icons.unfold_less : Icons.unfold_more),
              label: Text(
                _whole
                    ? 'إخفاء المزيد'
                    : '${named.isEmpty ? 'إظهار المزيد' : 'عرض المزيد'} '
                          '(${r.verses.length - preview.length} بيتًا من الباب)',
              ),
            ),
        ],
      ),
    );
  }
}

/// «رواية خلف وخلاد عن حمزة»: the rawis of one imam together, the imams
/// joined by «و» («رواية قنبل عن ابن كثير ورواية رويس عن يعقوب»).
String _title(List<Variant> readers) {
  final byImam = <String, List<String>>{};
  for (final v in readers) {
    (byImam[qiraaOf(v.riwayaId).shortAr] ??= []).add(
      riwayaById(v.riwayaId).nameAr,
    );
  }
  String names(List<String> n) =>
      n.length == 1 ? n.first : '${n.take(n.length - 1).join('، ')} و${n.last}';
  return [
    for (final MapEntry(key: imam, value: rawis) in byImam.entries)
      'رواية ${names(rawis)} عن $imam',
  ].join(' و');
}

/// [rows] cut into runs of bayts one after the other in one poem.
List<List<(Poem, Bayt, CitedEvidence, List<Variant>)>> _consecutive(
  List<(Poem, Bayt, CitedEvidence, List<Variant>)> rows,
) {
  final runs = <List<(Poem, Bayt, CitedEvidence, List<Variant>)>>[];
  for (final c in rows) {
    final last = runs.lastOrNull?.last;
    if (last != null && last.$1 == c.$1 && last.$2.n + 1 == c.$2.n) {
      runs.last.add(c);
    } else {
      runs.add([c]);
    }
  }
  return runs;
}

/// The Durrah's 7 and 8, its readers as their asl: not evidence of a word,
/// never cited; the Shatibiyya's bayt alone then (the user, 2026-12-08).
/// [a] and [b], two cuts of [bayt], as one from the first's start to the
/// last's end.
CitedEvidence _mergedCuts(Bayt bayt, CitedEvidence a, CitedEvidence b) {
  if (a.whole) return a;
  if (b.whole) return b;
  final tokens = '${bayt.sadr} ${bayt.ajz}'
      .split(' ')
      .where((w) => w.isNotEmpty)
      .toList();
  final from = a.from < b.from ? a.from : b.from;
  final endA = a.from + a.words.length, endB = b.from + b.words.length;
  final to = (endA > endB ? endA : endB).clamp(from, tokens.length);
  return (
    words: tokens.sublist(from, to),
    from: from,
    own: a.own || b.own,
    whole: from == 0 && to == tokens.length,
  );
}

bool _durrahAsl(Bayt b) => b.n == 7 || b.n == 8;

/// A word the bayt's two halves share (وَقَبْلَ سَا / كِنٍ): no space between
/// them. Marked with «ـ» or «-», or one of these, not marked.
bool _wordAcrossHalves(Poem poem, Bayt bayt) =>
    bayt.sadr.trimRight().endsWith('ـ') ||
    bayt.ajz.trimLeft().startsWith('-') ||
    (poem == Poem.shatibiyya ? _shatibiyyaAcross : _durrahAcross).contains(
      bayt.n,
    );

const _shatibiyyaAcross = {
  336,
  507,
  606,
  625,
  642,
  707,
  769,
  780,
  797,
  798,
  803,
  816,
  851,
  878,
  1012,
};
const _durrahAcross = {
  13,
  33,
  51,
  61,
  70,
  72,
  85,
  87,
  101,
  108,
  131,
  133,
  156,
  191,
  196,
  208,
};

/// A bayt's words joined, a word cut in two by «ـ» or «-» (فِيـ / هِمَا) one
/// word again.
String _joined(Iterable<String> words) => words
    .join(' ')
    .replaceAll(RegExp(r'ـ\s+-?'), '')
    .replaceAll(RegExp(r'\s+-'), '');

/// Bayts in one box, the number of each but the last in a circle after it
/// (the user, 2026-12-16). Flutter gives the boxes of inline widgets on a
/// right-to-left line in their visual order, two circles on one line told
/// swapped (454 after «حَلَا», 453 after «تَلَا»): the boxes put back in the
/// order read, right to left, line by line (the user, 2026-12-29).
class _CircledBayts extends StatelessWidget {
  const _CircledBayts({
    required this.parts,
    required this.labels,
    required this.size,
    required this.style,
  });

  /// Each bayt's evidence, in order.
  final List<List<InlineSpan>> parts;

  /// The number after each bayt but the last.
  final List<int> labels;
  final double size;
  final TextStyle style;

  Widget _circle(int n) => Container(
    key: ValueKey('lamp-evidence-bayt-end:$n'),
    constraints: BoxConstraints(minWidth: size * 1.3, minHeight: size * 1.3),
    padding: const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size),
      border: Border.all(color: MushafColors.frame, width: 1.2),
    ),
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Text(
        '$n',
        style: TextStyle(
          fontSize: size * .6,
          height: 1,
          fontWeight: FontWeight.normal,
          color: MushafColors.frame,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => _RtlRichText(
    text: TextSpan(
      style: DefaultTextStyle.of(context).style.merge(style),
      children: [
        for (final (i, part) in parts.indexed) ...[
          if (i > 0) ...[
            const TextSpan(text: ' '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: _circle(labels[i - 1]),
            ),
            const TextSpan(text: ' '),
          ],
          ...part,
        ],
      ],
    ),
    textDirection: TextDirection.rtl,
    textScaler: MediaQuery.textScalerOf(context),
  );
}

/// Right-to-left text whose inline widgets take their boxes in the order
/// read: right to left on a line, the lines top to bottom.
class _RtlRichText extends RichText {
  _RtlRichText({
    required super.text,
    required super.textDirection,
    super.textScaler,
  });

  @override
  RenderParagraph createRenderObject(BuildContext context) => _RtlParagraph(
    text,
    textDirection: textDirection!,
    textScaler: textScaler,
    locale: locale ?? Localizations.maybeLocaleOf(context),
    devicePixelRatio: MediaQuery.maybeDevicePixelRatioOf(context) ?? 1,
  );
}

class _RtlParagraph extends RenderParagraph {
  _RtlParagraph(
    super.text, {
    required super.textDirection,
    super.textScaler,
    super.locale,
    super.devicePixelRatio,
  });

  @override
  void positionInlineChildren(List<ui.TextBox> boxes) {
    int byLine(ui.TextBox a, ui.TextBox b) {
      final ra = a.toRect(), rb = b.toRect();
      // One line where their heights meet.
      final sameLine = ra.top < rb.bottom && rb.top < ra.bottom;
      return sameLine ? rb.right.compareTo(ra.right) : ra.top.compareTo(rb.top);
    }

    super.positionInlineChildren([...boxes]..sort(byLine));
  }
}
