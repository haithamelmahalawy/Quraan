import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Madinah-mushaf style page border: a band of motifs between rules, with
/// motif corners, as in the printed mushaf; its motif and colours of the
/// look picked ([MushafStyle]) (the user, 2026-11-14).
class OrnamentFrame extends StatelessWidget {
  const OrnamentFrame({
    super.key,
    required this.child,
    this.sides = true,
    this.style,
    this.opening = false,
  });

  /// The opening pages (al-Fatiha, the first of al-Baqara): the text in a
  /// window within an illuminated border, as the printed mushafs open,
  /// drawn after the look (the user, 2026-11-14).
  final bool opening;

  final Widget child;

  /// The bands at the right and left too; without them (full screen) the
  /// text has the whole width, between the bands above and below.
  final bool sides;

  /// The look drawn; the one in use when null (a preview gives its own).
  final MushafStyle? style;

  /// Distance from the right or left edge to the content.
  static double sideInset(bool sides, [bool opening = false]) => !sides
      ? 6
      : opening
      ? openingSide
      : (printThin != null ? thinInset : inset);

  /// Distance from the top or bottom to the content.
  static double insetOf(bool opening) =>
      opening ? openingTop : (printThin != null ? thinInset : inset);

  /// The opening pages' room for their illuminated border.
  static const openingTop = 46.0, openingSide = 40.0;

  /// Width of the patterned band.
  static const band = 14.0;

  /// Distance from the outside of the frame to its content, on every side.
  static const inset = band + 6;

  /// The print's thin dark frame, one of [thinFrames]; none for the look's
  /// own (the user, 2027-01-02, to choose).
  static int? printThin;

  /// The thin frame's distance to its content.
  static const thinInset = 11.0;

  @override
  Widget build(BuildContext context) {
    final own = style;
    final look = own ?? MushafColors.style;
    // A preview of another look: its own page and frame, in the light.
    final apart = own != null && !MushafColors.isDark;
    final thin = printThin;
    if (thin != null && !opening && sides) {
      return CustomPaint(
        painter: _ThinFramePainter(thinFrames[thin], MushafColors.page),
        // Only the thin lines' room: the words grow to fill the page (the
        // user, 2027-01-02).
        child: Padding(padding: const EdgeInsets.all(thinInset), child: child),
      );
    }
    return CustomPaint(
      painter: _FramePainter(
        sides,
        opening,
        look,
        apart ? look.page : MushafColors.page,
        apart
            ? look.frameOn(MushafPalette.light)
            : look.frameOn(
                MushafColors.isDark ? MushafPalette.dark : MushafPalette.light,
              ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: insetOf(opening),
          horizontal: sideInset(sides, opening),
        ),
        child: child,
      ),
    );
  }
}

/// A small four-petal rosette, the motif of the border and banners.
void _rosette(Canvas canvas, Offset c, double r, Color petal, Color heart) {
  final p = Paint()..color = petal;
  for (var k = 0; k < 4; k++) {
    final a = k * math.pi / 2 + math.pi / 4;
    canvas.drawCircle(
      c + Offset(math.cos(a), math.sin(a)) * r * 0.55,
      r * 0.42,
      p,
    );
  }
  canvas.drawCircle(c, r * 0.3, Paint()..color = heart);
}

/// One motif of [shape] at [c], [r] its half size, in [main] around a
/// [heart].
void frameMotif(
  Canvas canvas,
  FrameMotif shape,
  Offset c,
  double r,
  Color main,
  Color heart,
) {
  final fill = Paint()..color = main;
  void turned(double angle, void Function() draw) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    draw();
    canvas.restore();
  }

  switch (shape) {
    case FrameMotif.rosette:
      _rosette(canvas, c, r, main, heart);
    case FrameMotif.star:
      // The eight-pointed star: two squares, one turned.
      for (final angle in [0.0, math.pi / 4]) {
        turned(
          angle,
          () => canvas.drawRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: r * 1.3,
              height: r * 1.3,
            ),
            fill,
          ),
        );
      }
      canvas.drawCircle(c, r * 0.28, Paint()..color = heart);
    case FrameMotif.diamond:
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r * 0.75, c.dy)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r * 0.75, c.dy)
          ..close(),
        fill,
      );
      canvas.drawCircle(c, r * 0.22, Paint()..color = heart);
    case FrameMotif.ring:
      canvas.drawCircle(
        c,
        r * 0.72,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.34
          ..color = main,
      );
      canvas.drawCircle(c, r * 0.22, Paint()..color = heart);
    case FrameMotif.flower:
      // Six petals around a heart.
      for (var k = 0; k < 6; k++) {
        final a = k * math.pi / 3;
        canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * r * 0.52,
          r * 0.34,
          fill,
        );
      }
      canvas.drawCircle(c, r * 0.3, Paint()..color = heart);
    case FrameMotif.dots:
      canvas.drawCircle(c, r * 0.38, fill);
      for (final dx in [-r * 0.85, r * 0.85]) {
        canvas.drawCircle(c + Offset(dx, 0), r * 0.16, fill);
      }
    case FrameMotif.leaf:
      // Two leaves, back to back, and a bud between them.
      for (final angle in [math.pi / 4, -math.pi * 3 / 4]) {
        turned(
          angle,
          () => canvas.drawOval(
            Rect.fromLTWH(r * 0.05, -r * 0.28, r * 0.95, r * 0.56),
            fill,
          ),
        );
      }
      canvas.drawCircle(c, r * 0.24, Paint()..color = heart);
    case FrameMotif.square:
      turned(
        math.pi / 4,
        () => canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: r * 1.2, height: r * 1.2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.26
            ..color = main,
        ),
      );
      canvas.drawRect(
        Rect.fromCenter(center: c, width: r * 0.5, height: r * 0.5),
        Paint()..color = heart,
      );
    case FrameMotif.chevron:
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.3
        ..strokeCap = StrokeCap.round
        ..color = main;
      for (final dy in [-r * 0.32, r * 0.32]) {
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.75, c.dy + dy - r * 0.3)
            ..lineTo(c.dx, c.dy + dy + r * 0.3)
            ..lineTo(c.dx + r * 0.75, c.dy + dy - r * 0.3),
          stroke,
        );
      }
    case FrameMotif.knot:
      // Two rings interlaced.
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.22
        ..color = main;
      for (final dx in [-r * 0.32, r * 0.32]) {
        canvas.drawCircle(c + Offset(dx, 0), r * 0.55, stroke);
      }
      canvas.drawCircle(c, r * 0.18, Paint()..color = heart);
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.sides, this.opening, this.style, this.page, this.colors);

  final bool sides;
  final bool opening;
  final MushafStyle style;
  final Color page;
  final ({Color band, Color motif, Color accent}) colors;

  void _at(Canvas canvas, Offset c, double r) => frameMotif(
    canvas,
    style.motifShape,
    c,
    r,
    colors.motif.withAlpha(style.motifShape == FrameMotif.rosette ? 200 : 235),
    colors.accent,
  );

  @override
  void paint(Canvas canvas, Size size) {
    const band = OrnamentFrame.band;
    final outer = Offset.zero & size;
    final inner = sides
        ? outer.deflate(band)
        : Rect.fromLTRB(0, band, size.width, size.height - band);
    final motif = colors.motif, gold = colors.accent;

    canvas.drawRect(outer, Paint()..color = colors.band);
    canvas.drawRect(inner, Paint()..color = page);
    if (!sides) return _bandsOnly(canvas, size, inner);

    // Motifs along each side, small dots between them.
    void along(Offset from, Offset to) {
      final length = (to - from).distance;
      final count = math.max(1, (length / (band * 1.25)).floor());
      final step = (to - from) / count.toDouble();
      for (var i = 0; i < count; i++) {
        _at(canvas, from + step * (i + 0.5), band * 0.42);
        if (i > 0) {
          canvas.drawCircle(
            from + step * i.toDouble(),
            1.3,
            Paint()..color = gold,
          );
        }
      }
    }

    const h = band / 2;
    along(const Offset(band, h), Offset(size.width - band, h));
    along(
      Offset(band, size.height - h),
      Offset(size.width - band, size.height - h),
    );
    along(const Offset(h, band), Offset(h, size.height - band));
    along(
      Offset(size.width - h, band),
      Offset(size.width - h, size.height - band),
    );

    // Corner squares.
    for (final c in [
      const Offset(h, h),
      Offset(size.width - h, h),
      Offset(h, size.height - h),
      Offset(size.width - h, size.height - h),
    ]) {
      canvas.drawRect(
        Rect.fromCenter(center: c, width: band, height: band),
        Paint()..color = motif,
      );
      frameMotif(canvas, style.motifShape, c, band * 0.4, colors.band, gold);
    }

    // Rules: the motif's colour outside; gold then the motif's inside.
    final line = Paint()..style = PaintingStyle.stroke;
    canvas.drawRect(
      outer.deflate(0.6),
      line
        ..color = motif
        ..strokeWidth = 1.2,
    );
    canvas.drawRect(
      inner,
      line
        ..color = gold
        ..strokeWidth = 1.4,
    );
    canvas.drawRect(
      inner.deflate(2.5),
      line
        ..color = motif
        ..strokeWidth = 0.8,
    );
    if (opening) _openingField(canvas, inner);
  }

  /// The opening pages: between the frame and the text, a field of the
  /// look's motif in its band's colour, and the text in a window of the
  /// page's colour, its shape the look's own; a crest above and below it, a
  /// medallion in each corner (the user, 2026-11-14).
  void _openingField(Canvas canvas, Rect inner) {
    final field = inner.deflate(3);
    canvas.drawRect(field, Paint()..color = colors.band);
    // The lattice: the motif, small, staggered.
    canvas.save();
    canvas.clipRect(field);
    const step = 13.0;
    var row = 0;
    for (var y = field.top + step / 2; y < field.bottom; y += step, row++) {
      for (
        var x = field.left + (row.isOdd ? step : step / 2);
        x < field.right;
        x += step
      ) {
        frameMotif(
          canvas,
          style.motifShape,
          Offset(x, y),
          5.4,
          colors.motif.withAlpha(215),
          colors.accent,
        );
      }
    }
    canvas.restore();
    // The window: as far in as the text, less a margin.
    final window = Rect.fromLTRB(
      inner.left - OrnamentFrame.band + OrnamentFrame.openingSide - 9,
      inner.top - OrnamentFrame.band + OrnamentFrame.openingTop - 9,
      inner.right + OrnamentFrame.band - OrnamentFrame.openingSide + 9,
      inner.bottom + OrnamentFrame.band - OrnamentFrame.openingTop + 9,
    );
    final shape = switch (style.index % 3) {
      // Rounded, a half-circle swelling above and below.
      0 =>
        Path()
          ..addRRect(RRect.fromRectAndRadius(window, const Radius.circular(16)))
          ..addOval(Rect.fromCircle(center: window.topCenter, radius: 9))
          ..addOval(Rect.fromCircle(center: window.bottomCenter, radius: 9)),
      // An arch above, pointed, the foot rounded.
      1 =>
        Path()
          ..moveTo(window.left, window.top + 26)
          ..quadraticBezierTo(
            window.left,
            window.top,
            window.center.dx - 34,
            window.top,
          )
          ..quadraticBezierTo(
            window.center.dx - 6,
            window.top,
            window.center.dx,
            window.top - 16,
          )
          ..quadraticBezierTo(
            window.center.dx + 6,
            window.top,
            window.center.dx + 34,
            window.top,
          )
          ..quadraticBezierTo(
            window.right,
            window.top,
            window.right,
            window.top + 26,
          )
          ..lineTo(window.right, window.bottom - 14)
          ..quadraticBezierTo(
            window.right,
            window.bottom,
            window.right - 14,
            window.bottom,
          )
          ..lineTo(window.left + 14, window.bottom)
          ..quadraticBezierTo(
            window.left,
            window.bottom,
            window.left,
            window.bottom - 14,
          )
          ..close(),
      // Broad rounded corners, a swelling at each side.
      _ =>
        Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              window,
              Radius.circular(math.min(window.width, window.height) * .16),
            ),
          )
          ..addOval(Rect.fromCircle(center: window.centerLeft, radius: 18))
          ..addOval(Rect.fromCircle(center: window.centerRight, radius: 18)),
    };
    canvas.drawPath(shape, Paint()..color = page);
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = colors.accent,
    );
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = colors.motif,
    );
    // The crests, on the window above and below; small and out on the
    // field, off the first and last lines (هُمُ ٱلۡمُفۡلِحُونَ, the user,
    // 2026-12-18); smaller still, the swelling with them (the user,
    // 2026-12-19: «تصغير دائرتين الزخرفه»).
    const crest = 5.0;
    for (final c in [
      Offset(window.center.dx, window.top - 3),
      Offset(window.center.dx, window.bottom + 3),
    ]) {
      canvas.drawCircle(c, crest, Paint()..color = colors.band);
      canvas.drawCircle(
        c,
        crest,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = colors.accent,
      );
      frameMotif(
        canvas,
        style.motifShape,
        c,
        crest * .72,
        colors.motif,
        colors.accent,
      );
    }
    // The corners' medallions.
    for (final c in [
      field.topLeft + const Offset(15, 15),
      field.topRight + const Offset(-15, 15),
      field.bottomLeft + const Offset(15, -15),
      field.bottomRight + const Offset(-15, -15),
    ]) {
      canvas.drawCircle(c, 12, Paint()..color = colors.accent);
      frameMotif(canvas, style.motifShape, c, 10, colors.band, colors.motif);
    }
  }

  /// Full screen: the bands above and below the text only.
  void _bandsOnly(Canvas canvas, Size size, Rect inner) {
    const band = OrnamentFrame.band, h = band / 2;
    final count = math.max(1, (size.width / (band * 1.25)).floor());
    final step = size.width / count;
    for (final y in [h, size.height - h]) {
      for (var i = 0; i < count; i++) {
        _at(canvas, Offset(step * (i + 0.5), y), band * 0.42);
        if (i > 0) {
          canvas.drawCircle(
            Offset(step * i, y),
            1.3,
            Paint()..color = colors.accent,
          );
        }
      }
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = colors.accent;
    for (final y in [inner.top, inner.bottom]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.sides != sides ||
      old.opening != opening ||
      old.style != style ||
      old.page != page ||
      old.colors != colors;
}

/// Surah title banner as printed: a rose lattice panel with rosettes and a
/// central cartouche holding the name.
class SurahBanner extends StatelessWidget {
  const SurahBanner({
    super.key,
    required this.title,
    this.fontSize = 21,
    this.height = 46,
  });

  final String title;
  final double fontSize;

  /// Banner height; null to fill the parent (a mushaf line).
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: height == null ? 2 : 6),
      height: height,
      child: CustomPaint(
        painter: _BannerPainter(MushafColors.frameColors),
        child: Center(
          child: Text(
            title,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'Hafs',
              fontSize: fontSize,
              height: 1.1,
              color: MushafColors.frameInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerPainter extends CustomPainter {
  _BannerPainter(this.frame);

  /// The frame's colours, of the look in use.
  final ({Color band, Color motif, Color accent}) frame;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rose = frame.motif, gold = frame.accent;
    // Drawn for a 46 high banner: every line and gap grows or shrinks with
    // the height, so on a short mushaf line the name stays clear of them.
    final u = size.height / 46;

    // Panel with a fine diagonal lattice.
    canvas.drawRect(rect, Paint()..color = frame.band);
    canvas.save();
    canvas.clipRect(rect);
    final lattice = Paint()
      ..color = rose.withAlpha(70)
      ..strokeWidth = 0.8 * u;
    final step = size.height / 3;
    for (var x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        lattice,
      );
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        lattice,
      );
    }
    canvas.restore();

    // Rosettes on both sides of the cartouche.
    final r = size.height * 0.26;
    for (final x in [0.08, 0.17, 0.83, 0.92]) {
      _rosette(canvas, Offset(size.width * x, size.height / 2), r, rose, gold);
    }

    // The cartouche: a frame with pointed ends for the name.
    final w = size.width * 0.52, hh = size.height - 8 * u;
    final c = rect.center;
    Path cartouche(double grow) {
      final left = c.dx - w / 2 - grow, right = c.dx + w / 2 + grow;
      final top = c.dy - hh / 2 - grow, bottom = c.dy + hh / 2 + grow;
      final tip = hh / 2 + grow;
      return Path()
        ..moveTo(left + tip, top)
        ..lineTo(right - tip, top)
        ..quadraticBezierTo(right - tip * 0.2, top, right, c.dy)
        ..quadraticBezierTo(right - tip * 0.2, bottom, right - tip, bottom)
        ..lineTo(left + tip, bottom)
        ..quadraticBezierTo(left + tip * 0.2, bottom, left, c.dy)
        ..quadraticBezierTo(left + tip * 0.2, top, left + tip, top)
        ..close();
    }

    canvas.drawPath(cartouche(3 * u), Paint()..color = gold);
    canvas.drawPath(cartouche(0), Paint()..color = MushafColors.page);
    final stroke = Paint()..style = PaintingStyle.stroke;
    canvas.drawPath(
      cartouche(0),
      stroke
        ..color = rose
        ..strokeWidth = 1.2 * u,
    );
    canvas.drawPath(
      cartouche(3 * u),
      stroke
        ..color = rose
        ..strokeWidth = 0.8 * u,
    );
    canvas.drawRect(
      rect.deflate(0.6 * u),
      stroke
        ..color = rose
        ..strokeWidth = 1.2 * u,
    );
    canvas.drawRect(
      rect.deflate(2.5 * u),
      stroke
        ..color = gold
        ..strokeWidth = 0.8 * u,
    );
  }

  @override
  bool shouldRepaint(_BannerPainter old) => old.frame != frame;
}

/// A thin dark frame for the print: its colour, its gold, its band's width,
/// its corner's kind.
typedef ThinFrame = ({Color band, Color gold, double width, int corner});

/// The thin frame printed: the fifth, two navy lines (the user, 2027-01-02).
const printFrame = 4;

/// The printed dividers' light blue (the user, 2027-01-02).
const printRuleColor = Color(0xFF9FCBE6);

const thinFrames = <ThinFrame>[
  (band: Color(0xFF1B2A44), gold: Color(0xFFC9A54E), width: 4, corner: 0),
  (band: Color(0xFF0F4633), gold: Color(0xFFCFAE5A), width: 4, corner: 1),
  (band: Color(0xFF5A1A2A), gold: Color(0xFFD2AD60), width: 4, corner: 2),
  (band: Color(0xFF26272B), gold: Color(0xFFC2A15A), width: 3, corner: 3),
  (band: Color(0xFF1B2A44), gold: Color(0xFFC9A54E), width: 2, corner: 4),
  (band: Color(0xFF3E2A1C), gold: Color(0xFFD4AE5E), width: 5, corner: 5),
];

class _ThinFramePainter extends CustomPainter {
  _ThinFramePainter(this.s, this.page);

  final ThinFrame s;
  final Color page;

  @override
  void paint(Canvas c, Size size) {
    final r = (Offset.zero & size).deflate(2);
    c.drawRect(Offset.zero & size, Paint()..color = page);
    final stroke = Paint()..style = PaintingStyle.stroke;
    final fill = Paint();
    if (s.corner == 4) {
      c.drawRect(
        r,
        stroke
          ..color = s.band
          ..strokeWidth = 2,
      );
      c.drawRect(
        r.deflate(3),
        stroke
          ..color = s.gold
          ..strokeWidth = 0.8,
      );
      c.drawRect(
        r.deflate(5),
        stroke
          ..color = s.band
          ..strokeWidth = 1,
      );
    } else {
      c.drawRect(
        r.deflate(s.width / 2),
        stroke
          ..color = s.band
          ..strokeWidth = s.width,
      );
      c.drawRect(
        r.deflate(s.width + 1.2),
        stroke
          ..color = s.gold
          ..strokeWidth = 0.7,
      );
      if (s.corner != 3) {
        c.drawRect(
          r.deflate(s.width + 3),
          stroke
            ..color = s.band
            ..strokeWidth = 0.5,
        );
      }
    }
    if (s.corner == 5) {
      for (final (from, to) in [
        (r.topLeft, r.topRight),
        (r.bottomLeft, r.bottomRight),
        (r.topLeft, r.bottomLeft),
        (r.topRight, r.bottomRight),
      ]) {
        final n = ((to - from).distance / 9).floor();
        final inward = Offset(
          from.dx == to.dx ? (from.dx == r.left ? 1 : -1) : 0,
          from.dy == to.dy ? (from.dy == r.top ? 1 : -1) : 0,
        );
        for (var i = 1; i < n; i++) {
          c.drawCircle(
            from + (to - from) * (i / n) + inward * (s.width / 2),
            0.9,
            fill..color = s.gold,
          );
        }
      }
    }
    for (final p in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      final inward = Offset(p.dx == r.left ? 1 : -1, p.dy == r.top ? 1 : -1);
      final o = p + inward * (s.width / 2 + 0.5);
      switch (s.corner) {
        case 0:
          c.drawPath(
            Path()
              ..moveTo(o.dx, o.dy - 5)
              ..lineTo(o.dx + 5, o.dy)
              ..lineTo(o.dx, o.dy + 5)
              ..lineTo(o.dx - 5, o.dy)
              ..close(),
            fill..color = s.gold,
          );
          c.drawCircle(o, 1.6, fill..color = s.band);
        case 1:
          for (var k = 0; k < 4; k++) {
            final a = k * math.pi / 2 + math.pi / 4;
            c.drawCircle(
              o + Offset(math.cos(a), math.sin(a)) * 2.6,
              2.1,
              fill..color = s.gold,
            );
          }
          c.drawCircle(o, 1.4, fill..color = s.band);
        case 2:
          final q = p + inward * (s.width + 3);
          c.drawArc(
            Rect.fromCircle(center: q, radius: 7),
            math.atan2(inward.dy, inward.dx) - math.pi / 4,
            math.pi / 2,
            false,
            stroke
              ..color = s.gold
              ..strokeWidth = 1,
          );
          c.drawCircle(q, 1.8, fill..color = s.gold);
        case 3:
          c.drawRect(
            Rect.fromCenter(center: o, width: 8, height: 8),
            fill..color = s.band,
          );
          c.drawRect(
            Rect.fromCenter(center: o, width: 3, height: 3),
            fill..color = s.gold,
          );
        case 4:
          for (final a in [0.0, math.pi / 4]) {
            c.save();
            c.translate(o.dx, o.dy);
            c.rotate(a);
            c.drawRect(
              Rect.fromCenter(center: Offset.zero, width: 7, height: 7),
              fill..color = s.gold,
            );
            c.restore();
          }
          c.drawCircle(o, 1.5, fill..color = s.band);
        case 5:
          c.drawCircle(o, 2.4, fill..color = s.gold);
      }
    }
  }

  @override
  bool shouldRepaint(_ThinFramePainter old) => old.s != s || old.page != page;
}
