import 'package:flutter/material.dart';

import '../data/manzumat.dart';
import 'theme.dart';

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
  });

  /// The word the verse is cited for: its evidence drawn bold and red, the
  /// rest of the verse thin and faint (the user, 2026-12-01).
  final String? cue;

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
  /// the clause it opens (the «و» before it) to the verse's end, bold and red,
  /// the rest thin and faint («وَحَيْـ / ثُماَ أُكْلُهَا ذِكْراً وَفي الْغَيْرِ ذُو
  /// حُلَا», البقرة ٢٦٥).
  static List<Widget> _halves(Bayt bayt, String? cue, TextStyle style) {
    final halves = [bayt.sadr, if (bayt.ajz.isNotEmpty) bayt.ajz];
    final words = [
      for (final (h, half) in halves.indexed)
        for (final w in half.split(' '))
          if (w.isNotEmpty) (h, w),
    ];
    final from = cue == null
        ? null
        : citedFrom([for (final (_, w) in words) w], cue);
    Widget half(int h) {
      final own = [
        for (final (i, (at, w)) in words.indexed)
          if (at == h) (i, w),
      ];
      return Text.rich(
        TextSpan(
          children: [
            for (final (n, (i, w)) in own.indexed)
              TextSpan(
                text: n == 0 ? w : ' $w',
                style: from == null
                    ? null
                    : i >= from
                    ? const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFC62828),
                      )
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
      color: MushafColors.ink,
      fontWeight: named ? FontWeight.w600 : FontWeight.normal,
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
                      ..._halves(bayt, named ? widget.cue : null, style),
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

/// The index in [words] where the evidence for [cue] begins: the clause of
/// the first word naming it, from the «و» opening it up to three words
/// before; null where the verse names it not.
@visibleForTesting
int? citedFrom(List<String> words, String cue) {
  var core = _bare(cue).replaceFirst(RegExp('^[وف](?=.{3})'), '');
  core = core.replaceFirst(RegExp('^ال(?=.{3})'), '');
  if (core.length < 3) return null;
  final bare = [for (final w in words) _bare(w)];
  final at = bare.indexWhere(
    (w) =>
        w.contains(core) ||
        core.length >= 4 && w.contains(core.substring(0, core.length - 1)),
  );
  if (at < 0) return null;
  for (var i = at; i >= 0 && i >= at - 3; i--) {
    if (i < at && bare[i].startsWith('و') && bare[i].length > 1) return i;
  }
  return at;
}
