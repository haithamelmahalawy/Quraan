import 'package:flutter/material.dart';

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
  });

  final List<Variant> readings;
  final String word;
  final int surah;
  final List<String> surahNames;
  final bool showBook;
  final List<String> after;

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
            for (final v in citedReadings(widget.readings)) ...[
              const SizedBox(height: 14),
              _ReadingReference(
                // Its own state for each reading: the chapter shown or not.
                key: ValueKey(
                  'reading-reference:${v.riwayaId}:${v.surah}:${v.ayah}:'
                  '${v.word}:${v.rule}:${v.text}',
                ),
                reading: v,
                word: widget.word,
                after: widget.after,
                reference: manzumat.referenceOf(
                  v,
                  widget.word,
                  widget.surah,
                  widget.surahNames,
                  entries: book.at(v.surah, v.ayah, v.word),
                ),
                manzumat: manzumat,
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

  static Future<(Manzumat, Kharouf)> _loadSources() async {
    final poem = Manzumat.load();
    final book = Kharouf.load();
    return (await poem, await book);
  }
}

/// A reading's evidence in the lamp's panel, under its description: the
/// words of the one bayt that are its evidence, boxed, its poem and number
/// beside, smaller than the sheet's; the bayt's explanation behind a
/// button, the panel growing with it (the user, 2026-12-01).
class ReadingEvidence extends StatefulWidget {
  const ReadingEvidence({
    super.key,
    required this.reading,
    required this.word,
    required this.surahNames,
    this.after = const [],
    this.fontSize = 13,
  });

  final Variant reading;

  /// The page's word the bayts are cited for.
  final String word;
  final List<String> surahNames;
  final List<String> after;
  final double fontSize;

  static final Future<(Manzumat, Kharouf)> _sources =
      _ReadingReferencesState._loadSources();

  @override
  State<ReadingEvidence> createState() => _ReadingEvidenceState();
}

class _ReadingEvidenceState extends State<ReadingEvidence> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: ReadingEvidence._sources,
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (data == null) return const SizedBox.shrink();
      final (manzumat, book) = data;
      final v = widget.reading;
      final r = manzumat.referenceOf(
        v,
        widget.word,
        v.surah,
        widget.surahNames,
        entries: book.at(v.surah, v.ayah, v.word),
      );
      final cited = [
        for (final b in r.asl)
          (
            Poem.durrah,
            b,
            evidenceOf(
              b,
              widget.word,
              after: widget.after,
              evidence: manzumat.evidence(Poem.durrah, b.n),
              description: v.shownDescription,
            ),
          ),
        for (final b in r.verses)
          if (r.mention.contains(b.n))
            (
              r.poem,
              b,
              evidenceOf(
                b,
                widget.word,
                after: widget.after,
                evidence: manzumat.evidence(r.poem, b.n),
                description: v.shownDescription,
              ),
            ),
      ];
      if (cited.isEmpty) return const SizedBox.shrink();
      // The one bayt with the word's own evidence, else one cut from a
      // bayt, else the first.
      final (poem, bayt, ev) =
          cited.where((c) => c.$3.own).firstOrNull ??
          cited.where((c) => !c.$3.whole).firstOrNull ??
          cited.first;
      final explanation = manzumat.explanation(poem, bayt.n);
      const red = Color(0xFFC62828);
      final size = widget.fontSize;
      return Container(
        key: ValueKey('lamp-evidence:${poem.name}:${bayt.n}'),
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '${poem.nameAr} ${bayt.n}: ',
                  style: TextStyle(
                    fontSize: size * .8,
                    color: MushafColors.frame,
                  ),
                ),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: red, width: 1.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      ev.words.join(' '),
                      style: TextStyle(
                        fontSize: size,
                        height: 1.6,
                        fontWeight: FontWeight.bold,
                        color: red,
                      ),
                    ),
                  ),
                ),
                if (explanation != null)
                  IconButton(
                    key: const ValueKey('lamp-evidence-explain'),
                    tooltip: _expanded
                        ? 'إخفاء شرح البيت ${bayt.n}'
                        : 'شرح البيت ${bayt.n}',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _expanded = !_expanded),
                    icon: Icon(
                      _expanded ? Icons.expand_less : Icons.help_outline,
                      color: MushafColors.green,
                      size: 19,
                    ),
                  ),
              ],
            ),
            if (_expanded && explanation != null) ...[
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
        ),
      );
    },
  );
}

class _ReadingReference extends StatefulWidget {
  const _ReadingReference({
    super.key,
    required this.reading,
    required this.word,
    required this.reference,
    required this.manzumat,
    this.after = const [],
  });

  final Variant reading;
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
        if (r.mention.contains(b.n)) b,
    ];
    // A farsh none of whose bayts names the reader: «من الضد».
    final contrary =
        !v.isUsul &&
        !named.any(
          (b) => evidenceNames(
            b,
            widget.word,
            v.riwayaId,
            poem: r.poem,
            rumuz: widget.manzumat.rumuz(r.poem, b.n),
            after: widget.after,
            evidence: widget.manzumat.evidenceFor(r.poem, v, b.n, widget.word),
            description: v.shownDescription,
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
        border: Border.all(color: q.color.withAlpha(120)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'رواية ${riwayaById(v.riwayaId).nameAr} عن ${q.shortAr}',
            style: TextStyle(color: q.color, fontWeight: FontWeight.bold),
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
          if (r.asl.isNotEmpty) ...[
            Text(
              '${Poem.durrah.nameAr} • ${r.asl.first.chapter}',
              style: TextStyle(
                color: MushafColors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            // The Durrah's asl (7، 8) told as such; a bayt of its own not.
            if (r.asl.first.n == 7)
              Text(
                'سكتت الدرة عن الكلمة، فيقرأ ${q.shortAr} كأصله ${q.id == 'khalaf'
                    ? 'حمزة'
                    : q.id == 'yaqub'
                    ? 'أبي عمرو'
                    : 'نافع'}:',
                key: const ValueKey('reference-asl'),
                style: TextStyle(color: MushafColors.frame, fontSize: 12),
              ),
            for (final b in r.asl)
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
              named: r.mention.contains(b.n) &&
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
              evidence: widget.manzumat.evidenceFor(r.poem, v, b.n, widget.word),
              description: v.shownDescription,
              explanation: widget.manzumat.explanation(r.poem, b.n),
              bookExplanation: r.bookExplanation[b.n] ?? '',
              reader: v.riwayaId,
              poem: r.poem,
              rumuz: widget.manzumat.rumuz(r.poem, b.n),
              contrary: contrary,
            ),
          if (canExpand && (named.isNotEmpty || _chapter))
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
