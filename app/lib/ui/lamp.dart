import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../models/quran.dart';
import '../services/error_report.dart';
import '../state/reader_settings.dart';
import 'theme.dart';

/// The place of a word on the page, carried by its widget for the lamp to
/// find under its light.
class WordTag {
  const WordTag(this.ayah, this.word);

  final Ayah ayah;
  final int word;

  @override
  bool operator ==(Object other) =>
      other is WordTag &&
      other.ayah.surah == ayah.surah &&
      other.ayah.number == ayah.number &&
      other.word == word;

  @override
  int get hashCode => Object.hash(ayah.surah, ayah.number, word);
}

/// A place on the page told by a panel of its own, not a word's: an asl in
/// the usul band, its name or its words, its evidence for all the readers
/// chosen (the user, 2026-12-09).
class PanelTag {
  const PanelTag(this.id, this.panel);

  final String id;
  final Widget? Function() panel;

  @override
  bool operator ==(Object other) => other is PanelTag && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// The lamp of «تنبيه الاختلافات» laid on the mushaf, its light pointing up,
/// dragged over the page as «الكشاف» was, which it took the place of (the
/// user, 2026-11-27): its light on a word told otherwise shows at once,
/// above the word, the page's own usul and hamesh of it, its readers grouped
/// as there. A tap lights the words that differ, or puts them out; held, it
/// opens its settings: the usul it lights and the ways it tells a word.
class Lamp extends StatefulWidget {
  const Lamp({
    super.key,
    required this.settings,
    required this.panelFor,
    required this.onTap,
    required this.onLongPress,
    this.showing,
  });

  final ReaderSettings settings;

  /// A tap: the glow of the words that differ, on or off.
  final VoidCallback onTap;

  /// Held: its settings.
  final VoidCallback onLongPress;

  /// The panel of word [word] of [ayah]; null where nothing is told of it.
  final Widget? Function(Ayah ayah, int word) panelFor;

  /// True while its panel is shown; set false from outside, it is put away.
  final ValueNotifier<bool>? showing;

  /// The lamp's body and its light above it: twice its first area, the
  /// same shape (the user, 2026-12-01), and a third more again (√(8/3)).
  static const scale = 1.633;
  static const width = 34.0 * scale;
  static const bodyHeight = 34.0 * scale;
  static const beamHeight = 22.0 * scale;
  static const height = bodyHeight + beamHeight;

  @override
  State<Lamp> createState() => _LampState();
}

class _LampState extends State<Lamp> {
  /// Its place over the area, in fractions of its width and height.
  /// At first at the page's top (the user, 2026-11-27).
  late Offset _at = widget.settings.flashlightAt ?? const Offset(.04, 0);

  /// The word under the beam's tip, its panel and its box in the area.
  Object? _tag;
  Widget? _panel;

  Widget? _panelOf(Object tag) => switch (tag) {
    WordTag(:final ayah, :final word) => widget.panelFor(ayah, word),
    PanelTag(:final panel) => panel(),
    _ => null,
  };

  /// Being dragged: the panel lets the beam through to the words beneath.
  bool _dragging = false;

  /// The panel's words made larger by a pinch or its buttons, kept from
  /// word to word (the user, 2026-12-01).
  double _zoom = 1;
  static const _minZoom = 1.0, _maxZoom = 3.0;
  final _pointers = <int, Offset>{};
  double? _pinchFrom, _zoomFrom;

  void _setZoom(double z) =>
      setState(() => _zoom = z.clamp(_minZoom, _maxZoom).toDouble());

  double? _spread() {
    if (_pointers.length < 2) return null;
    final [a, b, ...] = _pointers.values.toList();
    return (a - b).distance;
  }

  void _pinch(PointerEvent e) {
    if (e is PointerDownEvent || e is PointerMoveEvent) {
      _pointers[e.pointer] = e.localPosition;
    } else {
      _pointers.remove(e.pointer);
    }
    final spread = _spread();
    if (spread == null || spread == 0) {
      _pinchFrom = null;
      return;
    }
    if (_pinchFrom == null) {
      _pinchFrom = spread;
      _zoomFrom = _zoom;
      return;
    }
    _setZoom(_zoomFrom! * spread / _pinchFrom!);
  }

  Rect? _wordRect;

  /// The beam's tip: the top of its light, over the middle of the body.
  Offset _tip(Size area) =>
      Offset(_at.dx * area.width + Lamp.width / 2, _at.dy * area.height);

  /// The beam's light over the area: its cone's box.
  Rect _beam(Size area) {
    final tip = _tip(area);
    return Rect.fromLTWH(
      tip.dx - Lamp.width / 2,
      tip.dy,
      Lamp.width,
      Lamp.beamHeight,
    );
  }

  /// The word any part of the beam touches, its top first (the user,
  /// 2026-11-26): the whole light down to the lens, across its width as it
  /// narrows, the middle first. The beam lets the touch through to the words
  /// (it took the probe for itself, the words under it unseen).
  (Object, Rect)? _touched(RenderBox box, Size area) {
    final tip = _tip(area);
    const across = [0.0, -.15, .15, -.3, .3, -.45, .45];
    for (var dy = 0.0; dy <= Lamp.beamHeight; dy += 3) {
      // The cone from the full width at its top to .4 of it at the lens.
      final half = .5 - .3 * dy / Lamp.beamHeight;
      for (final f in across) {
        if (f.abs() > half) continue;
        final dx = f;
        final result = HitTestResult();
        WidgetsBinding.instance.hitTestInView(
          result,
          box.localToGlobal(tip + Offset(dx * Lamp.width, dy)),
          View.of(context).viewId,
        );
        for (final entry in result.path) {
          final target = entry.target;
          if (target is RenderMetaData &&
              (target.metaData is WordTag || target.metaData is PanelTag)) {
            return (
              target.metaData as Object,
              box.globalToLocal(target.localToGlobal(Offset.zero)) &
                  target.size,
            );
          }
        }
      }
    }
    return null;
  }

  /// The panel of the word touched alone: put away as soon as the beam leaves
  /// it, shown again only on a word told of in the hamesh or the usul (the
  /// user, 2026-11-26).
  void _probe(Size area) {
    final box = context.findRenderObject();
    if (box is! RenderBox) return;
    final touched = _touched(box, area);
    if (touched == null) {
      // Kept while the light is still on the word (between its letters).
      final lit = _wordRect;
      if (lit != null && _beam(area).overlaps(lit)) return;
      if (_tag != null) {
        setState(() {
          _tag = null;
          _panel = null;
          _wordRect = null;
        });
      }
      return;
    }
    final (tag, rect) = touched;
    if (tag == _tag) {
      if (rect != _wordRect) setState(() => _wordRect = rect);
      return;
    }
    final panel = _panelOf(tag);
    setState(() {
      _tag = tag;
      _wordRect = rect;
      _panel = panel;
    });
  }

  /// A mode chosen in its settings: the word lit told again by it.
  FlashMode? _mode;

  void _settingsChanged() {
    final mode = widget.settings.flashMode;
    if (mode == _mode) return;
    _mode = mode;
    final tag = _tag;
    if (tag == null || !mounted) return;
    setState(() {
      _panel = _panelOf(tag);
      if (_panel == null) {
        _tag = null;
        _wordRect = null;
      }
    });
  }

  /// Put away from outside: a touch on the page while it is shown.
  void _showingChanged() {
    if (widget.showing?.value != false || _panel == null || !mounted) return;
    setState(() {
      _tag = null;
      _panel = null;
      _wordRect = null;
    });
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    widget.showing?.value = _panel != null;
  }

  @override
  void initState() {
    super.initState();
    _mode = widget.settings.flashMode;
    widget.settings.addListener(_settingsChanged);
    widget.showing?.addListener(_showingChanged);
  }

  @override
  void dispose() {
    widget.settings.removeListener(_settingsChanged);
    widget.showing?.removeListener(_showingChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final area = constraints.biggest;
      final maxX = (area.width - Lamp.width) / area.width;
      final maxY = (area.height - Lamp.height) / area.height;
      final at = Offset(_at.dx.clamp(0.0, maxX), _at.dy.clamp(0.0, maxY));
      final lit = _panel != null;
      final rect = _wordRect;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          if (lit && rect != null)
            _panelOver(area, rect, (at.dy * area.height) + Lamp.height),
          // The light drawn, the touch through it to the words beneath.
          Positioned(
            left: at.dx * area.width,
            top: at.dy * area.height,
            child: IgnorePointer(
              child: SizedBox(
                width: Lamp.width,
                height: Lamp.height,
                child: ListenableBuilder(
                  listenable: widget.settings,
                  builder: (context, _) => CustomPaint(
                    key: widget.settings.diffAlert != null
                        ? const ValueKey('glow-rays')
                        : null,
                    painter: _Beam(
                      lit: lit,
                      glowing: widget.settings.diffAlert != null,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // The body held and dragged.
          Positioned(
            left: at.dx * area.width,
            top: at.dy * area.height + Lamp.beamHeight,
            child: GestureDetector(
              key: const ValueKey('glow-lamp'),
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (d) {
                setState(() {
                  _at = Offset(
                    ((_at.dx * area.width + d.delta.dx) / area.width).clamp(
                      0.0,
                      maxX,
                    ),
                    ((_at.dy * area.height + d.delta.dy) / area.height).clamp(
                      0.0,
                      maxY,
                    ),
                  );
                });
                _probe(area);
              },
              onPanStart: (_) => setState(() => _dragging = true),
              onPanEnd: (_) {
                setState(() => _dragging = false);
                widget.settings.flashlightAt = _at;
              },
              onPanCancel: () => setState(() => _dragging = false),
              // Held: its settings, the usul on the right, the ways on the
              // left (the user, 2026-11-27).
              onLongPress: widget.onLongPress,
              // A tap: the glow on or off, the panel put away.
              onTap: () {
                setState(() {
                  _tag = null;
                  _panel = null;
                  _wordRect = null;
                });
                widget.onTap();
              },
              child: Tooltip(
                triggerMode: TooltipTriggerMode.manual,
                message: 'المصباح: اسحبه حتى يقع ضوؤه على كلمة',
                child: const SizedBox(
                  width: Lamp.width,
                  height: Lamp.bodyHeight,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  /// The panel right above the word (under it, where the page's top leaves
  /// no room, and below the lamp then), across most of the page, the
  /// words beneath covered.
  Widget _panelOver(Size area, Rect word, double lampBottom) {
    final width = area.width * .94;
    final left = (word.center.dx - width / 2)
        .clamp(4.0, area.width - width - 4)
        .toDouble();
    // Above the word where it fits, its words seen clearly; under the lamp
    // only where it is too long for the room above (the user, 2026-12-01).
    return Positioned.fill(
      // Keyed: the lamp's body after it keeps its drag when the panel comes.
      key: const ValueKey('lamp-panel-area'),
      child: CustomSingleChildLayout(
        delegate: _PanelPlace(
          word: word,
          below: (lampBottom > word.bottom ? lampBottom : word.bottom) + 4,
          left: left,
          width: width,
        ),
        child: IgnorePointer(
          key: const ValueKey('lamp-panel'),
          ignoring: _dragging,
          // A touch on the panel kept from the page beneath: no screen of a
          // word opened through it (the user, 2026-12-08); its own buttons
          // still take theirs.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: MushafColors.paper,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: MushafColors.gold, width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // On the left: the screen taken and sent with the
                    // reader's words (the user, 2026-12-01); the words larger
                    // or smaller beside it.
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 4, top: 2),
                      child: Row(
                        children: [
                          IconButton(
                            key: const ValueKey('lamp-zoom-in'),
                            tooltip: 'تكبير الكلام',
                            visualDensity: VisualDensity.compact,
                            color: MushafColors.green,
                            onPressed: _zoom < _maxZoom
                                ? () => _setZoom(_zoom + .25)
                                : null,
                            icon: const Icon(Icons.zoom_in),
                          ),
                          IconButton(
                            key: const ValueKey('lamp-zoom-out'),
                            tooltip: 'تصغير الكلام',
                            visualDensity: VisualDensity.compact,
                            color: MushafColors.green,
                            onPressed: _zoom > _minZoom
                                ? () => _setZoom(_zoom - .25)
                                : null,
                            icon: const Icon(Icons.zoom_out),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            key: const ValueKey('report-error'),
                            style: TextButton.styleFrom(
                              foregroundColor: MushafColors.rose,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                            onPressed: () {
                              final tag = _tag;
                              ErrorReport.report(
                                context,
                                where: tag is! WordTag
                                    ? null
                                    : 'سورة ${tag.ayah.surah}، آية '
                                          '${tag.ayah.number}، الكلمة '
                                          '«${tag.ayah.words[tag.word]}»',
                              );
                            },
                            icon: const Icon(Icons.flag_outlined, size: 18),
                            label: const Text('الإبلاغ عن خطأ'),
                          ),
                        ],
                      ),
                    ),
                    // Two fingers spread or pinched: the words larger or
                    // smaller, laid out again to the panel's width.
                    Flexible(
                      child: Listener(
                        onPointerDown: _pinch,
                        onPointerMove: _pinch,
                        onPointerUp: _pinch,
                        onPointerCancel: _pinch,
                        child: MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            textScaler: TextScaler.linear(
                              MediaQuery.textScalerOf(context).scale(1) * _zoom,
                            ),
                          ),
                          child: SingleChildScrollView(
                            key: const ValueKey('lamp-panel-words'),
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            child: _panel,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The lamp: a bulb on its base below, its light widening up to the tip,
/// bright when it lights a word; its rays round the bulb while the words
/// that differ glow.
class _Beam extends CustomPainter {
  _Beam({required this.lit, required this.glowing});

  /// On a word told of.
  final bool lit;

  /// «تنبيه الاختلافات» on.
  final bool glowing;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn at its first size, made larger whole.
    canvas.scale(Lamp.scale);
    size = size / Lamp.scale;
    final w = size.width, beam = Lamp.beamHeight / Lamp.scale;
    final light = MushafColors.gold;
    final bulb = Offset(w / 2, beam + 12);
    const r = 9.0;
    // The light: from the bulb up, widening to the tip's edge.
    final cone = Path()
      ..moveTo(w * .30, beam + 4)
      ..lineTo(w * .70, beam + 4)
      ..lineTo(w, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            light.withAlpha(lit ? 150 : 110),
            light.withAlpha(lit ? 50 : 25),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, beam)),
    );
    // The tip, a thin line where the light touches the word.
    canvas.drawLine(
      Offset(w * .15, 1),
      Offset(w * .85, 1),
      Paint()
        ..color = light.withAlpha(255)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    // The body at 70%, the verse read through its light (as the
    // flashlight's, the user, 2026-11-26).
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..color = const Color.fromRGBO(0, 0, 0, .7),
    );
    final ink = MushafColors.green;
    // Its rays while the words glow, still, not flickering.
    if (glowing) {
      final ray = Paint()
        ..color = light
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (final deg in [-150, -110, -70, -30, 10, 170]) {
        final a = deg * 3.14159265 / 180;
        final d = Offset(_cos(a), _sin(a));
        canvas.drawLine(bulb + d * (r + 2), bulb + d * (r + 5), ray);
      }
    }
    final shadow = Paint()
      ..color = const Color(0x55000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    // The base: two bands under the bulb, and its tip.
    final base = RRect.fromRectAndRadius(
      Rect.fromLTWH(w / 2 - 5, bulb.dy + r - 1, 10, 8),
      const Radius.circular(2),
    );
    canvas.drawCircle(bulb + const Offset(0, 1), r, shadow);
    canvas.drawRRect(base.shift(const Offset(0, 1)), shadow);
    final edge = Paint()
      ..color = glowing ? ink : light
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(bulb, r, Paint()..color = glowing ? light : ink);
    canvas.drawCircle(bulb, r, edge);
    canvas.drawRRect(base, Paint()..color = ink);
    canvas.drawRRect(
      base,
      Paint()
        ..color = light
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      Offset(w / 2 - 5, bulb.dy + r + 3),
      Offset(w / 2 + 5, bulb.dy + r + 3),
      Paint()
        ..color = light
        ..strokeWidth = 1,
    );
    // The filament.
    canvas.drawPath(
      Path()
        ..moveTo(bulb.dx - 3, bulb.dy + 3)
        ..lineTo(bulb.dx - 3, bulb.dy - 1)
        ..lineTo(bulb.dx, bulb.dy + 1)
        ..lineTo(bulb.dx + 3, bulb.dy - 1)
        ..lineTo(bulb.dx + 3, bulb.dy + 3),
      Paint()
        ..color = glowing ? ink : (lit ? light : MushafColors.paper)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.restore();
  }

  static double _cos(double a) => math.cos(a);
  static double _sin(double a) => math.sin(a);

  @override
  bool shouldRepaint(_Beam old) => old.lit != lit || old.glowing != glowing;
}

/// The lamp's panel above the word when the room there holds it, else under
/// the lamp, else on the larger side, its height kept to that room.
class _PanelPlace extends SingleChildLayoutDelegate {
  _PanelPlace({
    required this.word,
    required this.below,
    required this.left,
    required this.width,
  });

  final Rect word;

  /// The top of the room under the lamp.
  final double below;
  final double left;
  final double width;

  double _above() => word.top - 4;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final under = constraints.maxHeight - below - 4;
    final room = math.max(_above(), under);
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: math.max(0, room),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    final above = _above();
    final under = size.height - below - 4;
    final up =
        child.height <= above || (child.height > under && above >= under);
    return Offset(left, up ? math.max(0, above - child.height) : below);
  }

  @override
  bool shouldRelayout(_PanelPlace old) =>
      old.word != word ||
      old.below != below ||
      old.left != left ||
      old.width != width;
}
