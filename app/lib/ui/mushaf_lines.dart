import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../data/arabic.dart';
import '../data/quran_repository.dart';
import '../models/quran.dart';
import 'mushaf_decor.dart';
import 'theme.dart';
import 'partition_marker.dart';
import 'hafs_font_marks.dart';

/// Builds the widget for one word at the given font size, drawn out by
/// [kashida] tatweels where its letters join.
typedef WordBuilder = Widget Function(
  Ayah ayah,
  int word,
  double fontSize,
  int kashida,
);

/// What a Hafs word shows on the line: its text and font, or null when the
/// word is not shown (read as part of a longer replacement before it).
typedef WordDisplay = ({String text, String font})? Function(
  Ayah ayah,
  int word,
);

/// A mushaf page drawn line by line exactly as printed: every line starts and
/// ends with the same words as the Madinah mushaf and is justified edge to
/// edge. The font size is the largest at which the longest line still fits.
class MushafLines extends StatelessWidget {
  const MushafLines({
    super.key,
    required this.lines,
    required this.centered,
    required this.quran,
    required this.wordBuilder,
    this.display,
    this.marker,
    this.wordMarker,
    this.wordGap,
    this.basmala,
    this.hafsScale = 1,
    this.partitionBand,
    this.partitionRight = true,
    this.height,
    this.onTapNearest,
    this.onEndTap,
  });

  /// A tap on a line that falls on no word (the gap of a justified line,
  /// an ayah's ornament, a letter drawn past its word's box): told for the
  /// nearest word of the line, so no tap of a small screen is lost.
  final void Function(Ayah ayah, int word)? onTapNearest;

  /// An ayah's end, its circle, touched (the user, 2026-12-09).
  final void Function(Ayah ayah)? onEndTap;

  final List<MushafLine> lines;
  final bool centered;
  final QuranRepository quran;
  final WordBuilder wordBuilder;

  /// Defaults to the Hafs word in the Hafs font.
  final WordDisplay? display;

  /// The basmala's text and font; defaults to al-Fatiha's in the Hafs font.
  final ({String text, String font})? basmala;

  /// The size of a word in the Hafs font among the print's words, to the
  /// page's (its word builder draws it so).
  final double hafsScale;

  /// The width of the frame's band beside the lines: where a quarter
  /// starts, its name («ربع الحزب ٣») is written in it, at the line, on the
  /// page's outer side ([partitionRight]) as printed (the user, 2026-11-21).
  /// None when null (full screen, no bands at the sides).
  final double? partitionBand;
  final bool partitionRight;

  /// The name of the quarter that starts on [line], if one does.
  static String? partitionOn(MushafLine line) {
    if (line is! TextLine) return null;
    for (final (a, w) in line.words) {
      if (w == 0 && (a.rubStart != null || a.juzStart)) {
        return PartitionMarker.label(a)
            .replaceFirst('بداية ', '')
            .replaceAllMapped(
              RegExp('[0-9]'),
              (m) => String.fromCharCode(0x0660 + int.parse(m[0]!)),
            );
      }
    }
    return null;
  }

  Widget _partition(String label, double lineHeight) {
    final band = partitionBand!;
    return Positioned(
      top: 0,
      bottom: 0,
      width: band,
      right: partitionRight ? -band : null,
      left: partitionRight ? null : -band,
      child: Center(
        child: RotatedBox(
          quarterTurns: partitionRight ? 1 : 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              key: ValueKey('partition-label:$label'),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: MushafColors.page,
                border: Border.all(color: MushafColors.gold, width: 0.8),
                borderRadius: BorderRadius.circular(band),
              ),
              child: Text(
                label,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Hafs',
                  fontSize: band * 0.62,
                  height: 1.2,
                  color: MushafColors.green,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The ayah-end ornament; defaults to the number in the Hafs font.
  final ({String text, String font})? Function(Ayah ayah)? marker;
  final ({String text, String font})? Function(Ayah ayah, int word)? wordMarker;

  /// Extra room before a word, in ems, counted in the line's width.
  final double Function(Ayah ayah, int word)? wordGap;

  ({String text, String font}) _marker(Ayah ayah) =>
      marker?.call(ayah) ??
      (text: ' ${_ayahMarker(ayah.number)}', font: 'Hafs');

  /// The end after [word] on [line]: none where it was moved to the next
  /// line.
  ({String text, String font})? _endOn(TextLine? line, Ayah ayah, int word) =>
      line != null &&
          line.endMoved &&
          line.words.isNotEmpty &&
          identical(line.words.last.$1, ayah) &&
          line.words.last.$2 == word
      ? null
      : _end(ayah, word);

  /// The end moved to open [line], from the line before.
  ({String text, String font})? _leadingEnd(TextLine? line) {
    final ayah = line?.leadingEnd;
    return ayah == null ? null : _end(ayah, ayah.words.length - 1);
  }

  ({String text, String font})? _end(Ayah ayah, int word) => wordMarker != null
      ? wordMarker!(ayah, word)
      : word == ayah.words.length - 1
      ? _marker(ayah)
      : null;

  /// When given, the lines are spread evenly over this height (the page
  /// fills the screen, like a printed mushaf); otherwise each line is as
  /// tall as its text needs.
  final double? height;

  /// Font size and line height for [width] (and [height] when given).
  ({double fontSize, double lineHeight}) metrics(double width) {
    final fit = _fitFontSize(width);
    if (height == null || lines.isEmpty) {
      return (fontSize: fit, lineHeight: fit * 2.05);
    }
    // A line of the print each; the Shamarly surah headers take two.
    final lineHeight = height! / lines.fold(0, (n, l) => n + l.span);
    return (fontSize: math.min(fit, lineHeight / 1.45), lineHeight: lineHeight);
  }

  static const _probe = 20.0;

  ({String text, String font})? _show(Ayah ayah, int w) =>
      display == null ? (text: ayah.words[w], font: 'Hafs') : display!(ayah, w);

  @override
  Widget build(BuildContext context) {
    // The lines are measured unscaled (_measure) and their font fitted to
    // the width: drawn so too, whatever the system's text size (a larger one,
    // as on some Android phones, pushed the line's start over the frame).
    return MediaQuery.withNoTextScaling(child: _lines());
  }

  Widget _lines() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final (:fontSize, :lineHeight) = metrics(constraints.maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final line in lines)
              _withPartition(
                line,
                lineHeight,
                SizedBox(
                  height: lineHeight * line.span,
                  child: switch (line) {
                    SurahNameLine(:final surah) => SurahBanner(
                      title: 'سورة ${quran.surah(surah).nameAr}',
                      fontSize: fontSize * 0.95,
                      height: null,
                    ),
                    BasmalaLine() => Center(
                      child: InkText(
                        basmala?.text ?? quran.basmala,
                        // The print's glyphs are drawn smaller than its text's.
                        style: _style(
                          basmala == null ? fontSize : fontSize * 1.15,
                          basmala?.font ?? 'Hafs',
                        ),
                      ),
                    ),
                    TextLine(:final words, centered: final short) => _textLine(
                      words,
                      fontSize,
                      constraints.maxWidth,
                      short,
                      line,
                    ),
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  /// [child], with the name of the quarter starting on [line] in the band.
  Widget _withPartition(MushafLine line, double lineHeight, Widget child) {
    final label = partitionBand == null ? null : partitionOn(line);
    if (label == null) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [child, _partition(label, lineHeight)],
    );
  }

  Widget _textLine(
    List<(Ayah, int)> words,
    double pageSize,
    double width, [
    bool short = false,
    TextLine? line,
  ]) {
    // Every word and line shares the page's font size. The longest line
    // has already constrained that size in _fitFontSize.
    final fontSize = pageSize;
    final centered = this.centered || short;
    final kashida = centered
        ? const <int, int>{}
        : _kashida(words, fontSize, width, line);
    // The words drawn, in the order of the row's children.
    final shown = <(Ayah, int)>[];
    final children = <Widget>[
      if (_leadingEnd(line) case final end?)
        Padding(
          padding: centered
              ? EdgeInsets.symmetric(horizontal: fontSize * 0.12)
              : EdgeInsets.zero,
          child: endText(end.text.trimLeft(), _style(fontSize, end.font)),
        ),
    ];
    for (final (i, (ayah, w)) in words.indexed) {
      final item = _item(ayah, w, fontSize, kashida[i] ?? 0, line);
      if (item == null) continue;
      shown.add((ayah, w));
      children.add(
        Padding(
          padding: centered
              ? EdgeInsets.symmetric(horizontal: fontSize * 0.12)
              : EdgeInsets.only(
                  right: (wordGap?.call(ayah, w) ?? 0) * fontSize,
                ),
          child: item,
        ),
      );
    }
    Widget row = Row(
      textDirection: TextDirection.rtl,
      mainAxisAlignment: centered
          ? MainAxisAlignment.center
          : MainAxisAlignment.spaceBetween,
      children: children,
    );
    // Wider than the page's usual line: drawn a little smaller to fit,
    // as wide as it is; otherwise justified edge to edge, or centred.
    row = FittedBox(
      fit: BoxFit.scaleDown,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: width),
        child: row,
      ),
    );
    final tap = onTapNearest;
    if (tap == null || shown.isEmpty) return row;
    return _NearestTap(words: shown, onTap: tap, child: row);
  }

  /// A word or an ayah's end on a line of [pageSize], its baseline the
  /// line's one (the user, 2026-11-21: the print's glyphs and the editable
  /// font's neither higher nor lower), where the print's glyphs fall.
  static Widget onLine(Widget child, double pageSize) =>
      OnBaseline(height: pageSize, baseline: pageSize * 0.85, child: child);

  /// How many kashidas each word of a justified line takes (by its index in
  /// [words]): the room the line leaves at [fontSize] is filled by drawing
  /// out the joins of its longest words in the Hafs font, as the print
  /// does, rather than by spreading the words apart.
  Map<int, int> _kashida(
    List<(Ayah, int)> words,
    double fontSize,
    double width, [
    TextLine? line,
  ]) {
    final scale = fontSize / _probe;
    var natural = 0.0;
    var items = 0;
    final slots = <int, int>{};
    final lengths = <int, int>{};
    String? stretchFont;
    for (final (i, (ayah, w)) in words.indexed) {
      final shown = _show(ayah, w);
      if (shown != null) {
        // The editable font's words drawn larger among the print's.
        final printed = shown.font.startsWith('QCF_');
        natural +=
            _measure(shown.text, shown.font) *
            scale *
            (printed ? 1 : hafsScale);
        natural += (wordGap?.call(ayah, w) ?? 0) * fontSize;
        if (w == 0 && (ayah.rubStart != null || ayah.juzStart) && !printed) {
          natural += _measure('۞', 'Hafs') * .8 * scale;
        }
        items++;
        // Letters to draw out, not the page glyphs of the Madinah print.
        if (!shown.font.startsWith('QCF_')) {
          stretchFont ??= shown.font;
          final letters = lettersOf(shown.text);
          final n = kashidaSlots(letters).length;
          if (n > 0) {
            slots[i] = n;
            lengths[i] = letters.length;
          }
        }
      }
      if (_endOn(line, ayah, w) case final end?) {
        natural += _measure(end.text, end.font) * scale;
      }
    }
    if (_leadingEnd(line) case final end?) {
      natural += _measure(end.text, end.font) * scale;
    }
    if (slots.isEmpty) return const {};
    // Words keep at least a narrow space between them.
    natural += math.max(0, items - 1) * fontSize * 0.18;
    final tatweelWidth =
        _measure(tatweel, stretchFont ?? 'Hafs') * scale * hafsScale;
    if (tatweelWidth <= 0) return const {};
    var count = ((width * 0.985 - natural) / tatweelWidth).floor();
    if (count <= 0) return const {};
    // As the print: one or two words drawn out, the longest first, at one
    // join each; more joins only on a line with much room.
    final order = slots.keys.toList()
      ..sort((a, b) => lengths[b]!.compareTo(lengths[a]!));
    final out = <int, int>{};
    for (var joins = 1; count > 0 && joins <= 1; joins++) {
      for (final i in order) {
        if (count == 0) break;
        final int most = kashidaPerJoin * math.min(joins, slots[i]!);
        final int add = math.min(count, most - (out[i] ?? 0));
        if (add <= 0) continue;
        out[i] = (out[i] ?? 0) + add;
        count -= add;
      }
    }
    return out;
  }

  /// A word, followed by the ayah-end marker when it closes its ayah.
  Widget? _item(
    Ayah ayah,
    int w,
    double fontSize,
    int kashida, [
    TextLine? line,
  ]) {
    final shown = _show(ayah, w) != null;
    final end = _endOn(line, ayah, w);
    final closes = end != null;
    if (!shown && !closes) return null;
    final markerFont = end?.font ?? 'Hafs';
    final drawnEnd = endText(end?.text ?? '', _style(fontSize, markerFont));
    // On the print's pages, on the words' one baseline.
    final drawn = hafsScale == 1 ? drawnEnd : onLine(drawnEnd, fontSize);
    final endTap = onEndTap;
    final marker = endTap == null || !closes
        ? drawn
        : GestureDetector(
            key: ValueKey('ayah-end:${ayah.surah}:${ayah.number}'),
            behavior: HitTestBehavior.opaque,
            onTap: () => endTap(ayah),
            child: drawn,
          );
    if (!shown) return marker;
    Widget word = wordBuilder(ayah, w, fontSize, kashida);
    // The print's word carries its own ۞: told, not drawn again.
    final printed = _show(ayah, w)!.font.startsWith('QCF_');
    if (w == 0 && (ayah.rubStart != null || ayah.juzStart) && printed) {
      word = Tooltip(
        key: ValueKey('partition:${ayah.surah}:${ayah.number}'),
        message: PartitionMarker.label(ayah),
        child: word,
      );
    } else if (w == 0 && (ayah.rubStart != null || ayah.juzStart)) {
      word = Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.rtl,
        children: [
          PartitionMarker(
            key: ValueKey('partition:${ayah.surah}:${ayah.number}'),
            ayah: ayah,
            fontSize: fontSize,
          ),
          word,
        ],
      );
    }
    if (!closes) return word;
    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.rtl,
      children: [word, marker],
    );
  }

  /// Largest font size at which every text line fits in [width] with the
  /// font's own word spacing. The printed-mushaf fonts are made so that
  /// every full line then fills the width, as in the print: the words keep
  /// their natural spacing instead of being spread apart.
  double _fitFontSize(double width) {
    final widths = [
      for (final line in lines)
        if (line is TextLine) _naturalWidth(line.words, line),
    ].where((w) => w > 0).toList()..sort();
    if (widths.isEmpty) return width / 16;
    // Fitted to the page's usual line, not its longest: a line of many
    // ayah ends (فَاقِرَةٞ ٢٥ ... ٱلۡفِرَاقُ ٢٨, القيامة) is wider than the print's,
    // and fitting it spread the words of every other line apart. A line
    // still wider is drawn a little smaller ([_overOf]), by at most
    // [_mostShrunk] (the user, 2026-12-06: the font larger, the words
    // closer, as the printed page on a phone).
    final usual = widths[((widths.length - 1) * 0.5).round()];
    final widest = math.max(usual, widths.last / _mostShrunk);
    final size = _probe * width * 0.995 / widest;
    // Al-Fatiha and the start of Al-Baqarah have short, centred lines.
    return math.min(size, width / 13);
  }

  /// The most a line wider than the page's usual one is drawn smaller.
  static const _mostShrunk = 1.08;

  /// Width of [words] at the probe size with the font's own word spacing
  /// (centred lines pad every word).
  double _naturalWidth(List<(Ayah, int)> words, [TextLine? line]) {
    var w = 0.0;
    var items = 0;
    String? font;
    for (final (ayah, i) in words) {
      final shown = _show(ayah, i);
      if (shown != null) {
        w +=
            _measure(shown.text, shown.font) *
            (shown.font.startsWith('QCF_') ? 1 : hafsScale);
        w += (wordGap?.call(ayah, i) ?? 0) * _probe;
        // The print's word has its ۞ in it.
        if (i == 0 &&
            (ayah.rubStart != null || ayah.juzStart) &&
            !shown.font.startsWith('QCF_')) {
          w += _measure('۞', 'Hafs') * .8;
        }
        font ??= shown.font;
        items++;
      }
      if (_endOn(line, ayah, i) case final end?) {
        w += _measure(end.text, end.font);
      }
    }
    if (_leadingEnd(line) case final end?) {
      w += _measure(end.text, end.font);
      items++;
    }
    return w +
        (centered
            ? items * _probe * 0.25
            : math.max(0, items - 1) *
                  math.max(_measure(' ', font ?? 'Hafs'), _probe * 0.08));
  }

  static final _cache = <String, double>{};

  static double _measure(String text, String font) =>
      _cache.putIfAbsent('$font|$text', () {
        final painter = TextPainter(
          text: TextSpan(
            text: font == 'Hafs'
                ? HafsFontMarks.boundarySpacing(endMeasured(text))
                : text,
            style: _style(_probe, font),
          ),
          textDirection: TextDirection.rtl,
        )..layout();
        final width = painter.width;
        painter.dispose();
        return width;
      });

  static TextStyle _style(double size, String font) => TextStyle(
    fontFamily: font,
    fontSize: size,
    height: 1.0,
    color: MushafColors.ink,
  );
}

/// A line's taps that reach none of its words, given to the nearest one:
/// the words' own taps, deeper, win the ones on them.
class _NearestTap extends StatefulWidget {
  const _NearestTap({
    required this.words,
    required this.onTap,
    required this.child,
  });

  /// The line's words, in the order of its row's children.
  final List<(Ayah, int)> words;
  final void Function(Ayah ayah, int word) onTap;
  final Widget child;

  @override
  State<_NearestTap> createState() => _NearestTapState();
}

class _NearestTapState extends State<_NearestTap> {
  final _row = GlobalKey();

  void _tapped(TapUpDetails d) {
    // The row, within the box that draws a long line smaller.
    var flex = _row.currentContext?.findRenderObject();
    while (flex is RenderObjectWithChildMixin<RenderBox> &&
        flex is! RenderFlex) {
      flex = flex.child;
    }
    if (flex is! RenderFlex) return;
    final x = flex.globalToLocal(d.globalPosition).dx;
    var i = 0, best = -1;
    var nearest = double.infinity;
    flex.visitChildren((child) {
      final box = child as RenderBox;
      final left = (box.parentData! as FlexParentData).offset.dx;
      final right = left + box.size.width;
      final away = x < left
          ? left - x
          : x > right
          ? x - right
          : 0.0;
      if (away < nearest) {
        nearest = away;
        best = i;
      }
      i++;
    });
    if (best < 0 || best >= widget.words.length) return;
    final (ayah, word) = widget.words[best];
    widget.onTap(ayah, word);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onTapUp: _tapped,
    child: KeyedSubtree(key: _row, child: widget.child),
  );
}

String _ayahMarker(int n) => n
    .toString()
    .split('')
    .map((d) => String.fromCharCode(0x0660 + int.parse(d)))
    .join();

/// A word on its line's one baseline, [baseline] from the top of a box
/// [height] high, whatever its font and size (the user, 2026-11-21: the
/// print's glyphs and the editable font's on one line, neither higher nor
/// lower). Its own baseline is its first text's as laid out, not one guessed
/// from the font's metrics.
class OnBaseline extends SingleChildRenderObjectWidget {
  const OnBaseline({
    super.key,
    required this.height,
    required this.baseline,
    super.child,
  });

  final double height;
  final double baseline;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderOnBaseline(height, baseline);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderOnBaseline renderObject,
  ) => renderObject
    ..height = height
    ..baseline = baseline;
}

class RenderOnBaseline extends RenderShiftedBox {
  RenderOnBaseline(this._height, this._baseline) : super(null);

  double _height;
  set height(double v) {
    if (v == _height) return;
    _height = v;
    markNeedsLayout();
  }

  double _baseline;
  set baseline(double v) {
    if (v == _baseline) return;
    _baseline = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(Size(0, _height));
      return;
    }
    child.layout(
      BoxConstraints(maxWidth: constraints.maxWidth),
      parentUsesSize: true,
    );
    final own =
        child.getDistanceToBaseline(TextBaseline.alphabetic, onlyReal: true) ??
        child.size.height * 2 / 3;
    (child.parentData! as BoxParentData).offset = Offset(0, _baseline - own);
    size = constraints.constrain(Size(child.size.width, _height));
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => _baseline;

  @override
  double computeMinIntrinsicWidth(double height) =>
      child?.getMinIntrinsicWidth(double.infinity) ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      child?.getMaxIntrinsicWidth(double.infinity) ?? 0;

  @override
  double computeMinIntrinsicHeight(double width) => _height;

  @override
  double computeMaxIntrinsicHeight(double width) => _height;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final w =
        child
            ?.getDryLayout(BoxConstraints(maxWidth: constraints.maxWidth))
            .width ??
        0;
    return constraints.constrain(Size(w, _height));
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // The letters drawn above or below the box are the word's too.
    final child = this.child;
    if (child == null) return false;
    final offset = (child.parentData! as BoxParentData).offset;
    final hit = result.addWithPaintOffset(
      offset: offset,
      position: position,
      hitTest: (r, p) => child.hitTest(r, position: p),
    );
    if (hit) result.add(BoxHitTestEntry(this, position));
    return hit;
  }
}

/// The highest ayah number the Hafs font draws in one circle; beyond it, the
/// Basri count's ٢٨٧ of al-Baqarah, it splits the digits into two circles.
const _widestEndLigature = 286;

/// The number of an ayah's end [text] the font cannot draw in one circle.
String? _unligatedEnd(String text) {
  final digits = text.trim();
  if (!RegExp(r'^[٠-٩]+$').hasMatch(digits)) return null;
  final n = int.parse(
    String.fromCharCodes(digits.runes.map((c) => c - 0x0660 + 0x30)),
  );
  return n > _widestEndLigature ? digits : null;
}

/// [text] as measured: an empty circle for a number drawn in one by hand.
String endMeasured(String text) => _unligatedEnd(text) == null ? text : ' ۝';

/// An ayah's end, its number in one circle (٢٨٧ in one, not ٢٨ and ٧) (the
/// user, 2026-11-27).
Widget endText(String text, TextStyle style, {double firmness = 0.35}) {
  final digits = _unligatedEnd(text);
  if (digits == null) return InkText(text, style: style, firmness: firmness);
  final size = style.fontSize ?? 14;
  return Stack(
    alignment: Alignment.center,
    children: [
      InkText(' ۝', style: style, firmness: firmness),
      Padding(
        padding: EdgeInsetsDirectional.only(start: size * .25),
        child: Text(
          digits,
          textDirection: TextDirection.rtl,
          // Bare digits, not the font's circles that its ligatures make of them.
          style: style.copyWith(
            fontSize: size * .36,
            height: 1,
            fontFeatures: const [FontFeature.disable('rlig')],
          ),
        ),
      ),
    ],
  );
}
