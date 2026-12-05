import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// A sheikh of the committee that reviewed the mushaf: his name, a line
/// under it, a short word of him and his whole biography, and his picture.
class Reviewer {
  const Reviewer({
    required this.name,
    this.title = '',
    this.summary = '',
    this.bio = '',
    this.photo,
  });

  factory Reviewer.fromJson(Map<String, dynamic> j) => Reviewer(
    name: j['name'] as String,
    title: (j['title'] as String?) ?? '',
    summary: (j['summary'] as String?) ?? '',
    bio: (j['bio'] as String?) ?? '',
    photo: j['photo'] as String?,
  );

  final String name;
  final String title;
  final String summary;
  final String bio;

  /// The picture's asset path, none while it is not given.
  final String? photo;

  static Future<List<Reviewer>> load([AssetBundle? bundle]) async {
    try {
      final raw = await (bundle ?? rootBundle).loadString(
        'assets/data/committee.json',
      );
      return [
        for (final j in (jsonDecode(raw) as Map)['reviewers'] as List)
          Reviewer.fromJson(j as Map<String, dynamic>),
      ];
    } catch (_) {
      return const [];
    }
  }
}

/// «لجنة مراجعة المصحف»: the sheikhs' pictures on a ring turning slowly; the
/// one at its top told above it, a word of him and «المزيد»; a touch on him
/// or on «المزيد» opens his whole biography (the user, 2026-12-05).
class CommitteeScreen extends StatefulWidget {
  const CommitteeScreen({super.key, this.reviewers});

  /// Given (the tests); else read from assets/data/committee.json.
  final List<Reviewer>? reviewers;

  @override
  State<CommitteeScreen> createState() => _CommitteeScreenState();
}

class _CommitteeScreenState extends State<CommitteeScreen>
    with SingleTickerProviderStateMixin {
  List<Reviewer>? _reviewers;

  /// The ring's turn, in turns of a whole circle.
  late final AnimationController _turn = AnimationController(
    vsync: this,
    // A whole turn in a minute: slow enough to read each one.
    duration: const Duration(seconds: 60),
  );

  @override
  void initState() {
    super.initState();
    final given = widget.reviewers;
    if (given != null) {
      _reviewers = given;
      _start();
    } else {
      Reviewer.load().then((r) {
        if (!mounted) return;
        setState(() => _reviewers = r);
        _start();
      });
    }
  }

  void _start() {
    if ((_reviewers?.length ?? 0) > 1) _turn.repeat();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  /// The sheikh nearest the ring's top at turn [t].
  int _atTop(double t, int n) {
    // Sheikh i stands at angle 2πi/n turned by 2πt; at the top when the sum
    // is a whole turn.
    final k = (-t * n).round() % n;
    return k < 0 ? k + n : k;
  }

  void _open(Reviewer r) => Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => ReviewerScreen(reviewer: r)));

  // A drag turns the ring by hand; it goes on turning after.
  void _drag(DragUpdateDetails d, double radius, Offset centre) {
    final p = d.localPosition - centre;
    final before = p - d.delta;
    final a = math.atan2(p.dy, p.dx) - math.atan2(before.dy, before.dx);
    _turn.value = (_turn.value + a / (2 * math.pi)) % 1;
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: MushafColors.paper,
      appBar: AppBar(
        backgroundColor: MushafColors.paper,
        title: const Text('لجنة مراجعة المصحف'),
      ),
      body: switch (_reviewers) {
        null => const Center(child: CircularProgressIndicator()),
        [] => Center(
          child: Text(
            'تُضاف أسماء المشايخ المراجعين قريبًا',
            style: TextStyle(color: MushafColors.frame, fontSize: 16),
          ),
        ),
        final list => LayoutBuilder(
          builder: (context, box) {
            final side = math.min(box.maxWidth, box.maxHeight * 0.62);
            final photo = (side / (list.length < 6 ? 4 : 5.2)).clamp(
              56.0,
              110.0,
            );
            final radius = side / 2 - photo / 2 - 12;
            final centre = Offset(side / 2, side / 2);
            return AnimatedBuilder(
              animation: _turn,
              builder: (context, _) {
                final t = _turn.value;
                final top = _atTop(t, list.length);
                return Column(
                  children: [
                    _Told(
                      key: ValueKey('committee-told-$top'),
                      reviewer: list[top],
                      onMore: () => _open(list[top]),
                    ),
                    Expanded(
                      child: Center(
                        child: GestureDetector(
                          onPanStart: (_) => _turn.stop(),
                          onPanUpdate: (d) => _drag(d, radius, centre),
                          onPanEnd: (_) => _start(),
                          child: SizedBox.square(
                            dimension: side,
                            child: Stack(
                              children: [
                                // The ring itself.
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _RingPainter(radius),
                                  ),
                                ),
                                for (var i = 0; i < list.length; i++)
                                  _placed(list, i, t, top, radius, photo, side),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      },
    ),
  );

  Widget _placed(
    List<Reviewer> list,
    int i,
    double t,
    int top,
    double radius,
    double photo,
    double side,
  ) {
    // From the top, clockwise.
    final a = 2 * math.pi * (i / list.length + t) - math.pi / 2;
    final focused = i == top;
    final size = focused ? photo * 1.25 : photo;
    final x = side / 2 + radius * math.cos(a) - size / 2;
    final y = side / 2 + radius * math.sin(a) - size / 2;
    return Positioned(
      left: x,
      top: y,
      width: size,
      height: size,
      child: GestureDetector(
        key: ValueKey('committee-sheikh-$i'),
        onTap: () => _open(list[i]),
        child: _Portrait(reviewer: list[i], focused: focused),
      ),
    );
  }
}

/// The sheikh at the ring's top: his name, his line, a word of him, and
/// «المزيد».
class _Told extends StatelessWidget {
  const _Told({super.key, required this.reviewer, required this.onMore});

  final Reviewer reviewer;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MushafColors.green.withAlpha(18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MushafColors.gold.withAlpha(140)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            reviewer.name,
            style: TextStyle(
              color: MushafColors.green,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          if (reviewer.title.isNotEmpty)
            Text(
              reviewer.title,
              style: TextStyle(color: MushafColors.frame, fontSize: 13),
            ),
          if (reviewer.summary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              reviewer.summary,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: MushafColors.ink, fontSize: 14),
            ),
          ],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              key: const ValueKey('committee-more'),
              onPressed: onMore,
              child: const Text('المزيد'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A sheikh's picture in its circle; his initial while it is not given.
class _Portrait extends StatelessWidget {
  const _Portrait({required this.reviewer, this.focused = false});

  final Reviewer reviewer;
  final bool focused;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: MushafColors.green.withAlpha(40),
      border: Border.all(
        color: focused ? MushafColors.gold : Colors.white,
        width: focused ? 4 : 2,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withAlpha(focused ? 90 : 50),
          blurRadius: focused ? 14 : 6,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: ClipOval(
      child: reviewer.photo == null
          ? Center(
              child: Text(
                reviewer.name
                    .replaceFirst(RegExp(r'^(الشيخ|د\.|الدكتور)\s*'), '')
                    .characters
                    .first,
                style: TextStyle(
                  color: MushafColors.green,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          // The face in the circle: a portrait's upper part.
          : Image.asset(
              reviewer.photo!,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.6),
            ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawCircle(
    size.center(Offset.zero),
    radius,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = MushafColors.gold.withAlpha(150),
  );

  @override
  bool shouldRepaint(_RingPainter old) => old.radius != radius;
}

/// A sheikh's whole biography.
class ReviewerScreen extends StatelessWidget {
  const ReviewerScreen({super.key, required this.reviewer});

  final Reviewer reviewer;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: MushafColors.paper,
      appBar: AppBar(
        backgroundColor: MushafColors.paper,
        title: const Text('السيرة الذاتية'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Center(
            child: SizedBox.square(
              dimension: 150,
              child: _Portrait(reviewer: reviewer, focused: true),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            reviewer.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: MushafColors.green,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          if (reviewer.title.isNotEmpty)
            Text(
              reviewer.title,
              textAlign: TextAlign.center,
              style: TextStyle(color: MushafColors.frame, fontSize: 14),
            ),
          const SizedBox(height: 16),
          // Its paragraphs; a short line of its own a heading over the
          // points («•») under it.
          for (final line
              in (reviewer.bio.isNotEmpty ? reviewer.bio : reviewer.summary)
                  .split('\n'))
            if (line.trim().isEmpty)
              const SizedBox(height: 10)
            else if (!line.startsWith('•') && line.length < 50)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  line,
                  style: TextStyle(
                    color: MushafColors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              )
            else
              Text(
                line,
                style: TextStyle(
                  color: MushafColors.ink,
                  fontSize: 15.5,
                  height: 1.8,
                ),
              ),
        ],
      ),
    ),
  );
}
