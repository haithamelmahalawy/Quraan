import 'package:flutter/material.dart';

import 'hafs_font_marks.dart';

/// Quran words in margins and reference sheets use the same font anchors
/// as the main text, without adding the main page's ink outline.
class QuranWordText extends StatelessWidget {
  const QuranWordText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
  });
  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    // A small waw over an alif, its vowel over the waw (Abu 'Amr's «وُقِّتَتۡ»
    // on Hafs's «أُقِّتَتۡ», المرسلات ١١; the user, 2026-12-07): the alif drawn,
    // the waw and its damma small above it.
    final high = text.indexOf('ࣳ');
    if (style.fontFamily == 'Hafs' && high > 0 && text[high - 1] == 'ا') {
      final size = style.fontSize ?? 14;
      var rest = text.substring(high + 1);
      final vowel = rest.isNotEmpty && 'َُِ'.contains(rest[0]) ? rest[0] : '';
      if (vowel.isNotEmpty) rest = rest.substring(1);
      return CustomPaint(
        foregroundPainter: SmallOverAlif(
          'و$vowel',
          style.copyWith(fontSize: size * .55, height: 1),
          size,
        ),
        child: QuranWordText(
          text.substring(0, high) + rest,
          style: style,
          textAlign: textAlign,
        ),
      );
    }
    if (style.fontFamily == 'Hafs' &&
        hafsDrawableKeepingLowSeen(text) != text) {
      return QuranWordText(
        hafsDrawableKeepingLowSeen(text),
        style: style,
        textAlign: textAlign,
      );
    }
    final small = style.fontFamily == 'Hafs'
        ? smallHamzaAlifParts([(text, style.color)])
        : null;
    if (small != null) {
      final size = style.fontSize ?? 14;
      return Text.rich(
        TextSpan(
          children: [
            for (final (s, _, isSmall) in small)
              TextSpan(
                text: s,
                style: isSmall
                    ? TextStyle(
                        fontSize: size * smallHamzaAlifScale,
                        height: (style.height ?? 1) / smallHamzaAlifScale,
                      )
                    : null,
              ),
          ],
        ),
        style: style,
        textDirection: TextDirection.rtl,
        textAlign: textAlign,
      );
    }
    if (style.fontFamily != 'Hafs' || !HafsFontMarks.needsAdjustment(text)) {
      return Text(
        text,
        style: style,
        textDirection: TextDirection.rtl,
        textAlign: textAlign,
      );
    }
    return HafsFontMarks(
      parts: [(text, style.color)],
      style: style,
      builder: (parts) => Text.rich(
        TextSpan(
          children: [
            for (final (s, c) in parts)
              TextSpan(
                text: s,
                style: TextStyle(color: c),
              ),
          ],
        ),
        style: style,
        textDirection: TextDirection.rtl,
        textAlign: textAlign,
      ),
    );
  }
}

/// A small letter and its vowel over a word's first alif, at its right edge
/// (Abu 'Amr's «وُقِّتَتۡ», المرسلات ١١; the user, 2026-12-07).
class SmallOverAlif extends CustomPainter {
  SmallOverAlif(this.text, this.style, this.fontSize);

  final String text;
  final TextStyle style;
  final double fontSize;

  @override
  void paint(Canvas canvas, Size size) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
    )..layout();
    // Over the alif, in the hamza's place.
    p.paint(
      canvas,
      // Raised clear of the alif's head (the user, 2026-12-07).
      Offset(size.width - p.width - fontSize * .04, -fontSize * .3),
    );
  }

  @override
  bool shouldRepaint(SmallOverAlif old) =>
      old.text != text || old.style != style || old.fontSize != fontSize;
}
