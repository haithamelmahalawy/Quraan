import 'package:flutter/material.dart';

import '../data/jam.dart';
import '../data/jam_advanced.dart';
import '../data/quran_repository.dart';
import '../data/variant_repository.dart';
import '../models/qiraat_catalog.dart';
import '../models/quran.dart';
import 'quran_word_text.dart';
import 'theme.dart';

/// «الجمع المتقدم»: the ten joined on each part of an ayah by the way of
/// «الجمع بالوقف», face after face (the user, 2026-12-17). The ayah is cut at
/// its first stop marks, or at the words the reader chooses; Qalun's first
/// face opens the part, and each face after it the one that sends the reader
/// back the least, the words he goes back to shown.
class JamAdvancedScreen extends StatefulWidget {
  const JamAdvancedScreen({
    super.key,
    required this.quran,
    required this.variants,
    required this.page,
    this.ayah = 0,
    this.riwayat,
  });

  final QuranRepository quran;
  final VariantRepository variants;
  final int page;

  /// The ayah of the page to begin with, by its place on the page.
  final int ayah;

  /// «الجمع المتقدم للروايات المختارة»: these riwayat alone, in the order of
  /// the ten; the twenty when null.
  final Set<String>? riwayat;

  @override
  State<JamAdvancedScreen> createState() => _JamAdvancedScreenState();
}

class _JamAdvancedScreenState extends State<JamAdvancedScreen> {
  late int _page = widget.page;
  late List<Ayah> _ayahs = widget.quran.page(_page);
  late int _ayah = widget.ayah.clamp(0, _ayahs.length - 1);
  late final Future<void> _loading = widget.variants.ensureLoaded([
    for (final id in jamOrder)
      if (widget.variants.isAvailable(id)) id,
  ]);

  /// The parts of the ayah: its own, or those the reader chose.
  List<JamSegment>? _custom;
  int _part = 0;
  int _face = 0;
  final _faces = <JamSegment, List<JamFace>>{};

  /// The faces of each part already read, ticked on the board.
  final _read = <JamSegment, Set<int>>{};

  /// Choosing a part: its first word tapped, then its last.
  bool _choosing = false;
  int? _chosenFrom;

  Ayah get _current => _ayahs[_ayah];

  List<JamSegment> get _parts => _custom ?? jamSegments(_current);

  JamSegment get _segment => _parts[_part.clamp(0, _parts.length - 1)];

  List<JamFace> _facesOf(JamSegment s) =>
      _faces[s] ??= jamAdvanced(s, widget.variants, riwayat: _riwayat);

  /// The riwayat joined: those chosen, or the twenty.
  List<String> get _riwayat => [
    for (final id in jamOrder)
      if (widget.riwayat?.contains(id) ?? true) id,
  ];

  bool get _atStart => _page == 1 && _ayah == 0 && _part == 0 && _face == 0;

  bool get _atEnd =>
      _page == widget.quran.pageCount &&
      _ayah == _ayahs.length - 1 &&
      _part == _parts.length - 1 &&
      _face == _facesOf(_segment).length - 1;

  void _toAyah(int ayah, {bool last = false}) {
    _ayah = ayah;
    _custom = null;
    _part = last ? _parts.length - 1 : 0;
    _face = last ? _facesOf(_segment).length - 1 : 0;
  }

  void _turnTo(int page, {bool last = false}) {
    _page = page;
    _ayahs = widget.quran.page(page);
    _faces.clear();
    _read.clear();
    _toAyah(last ? _ayahs.length - 1 : 0, last: last);
  }

  void _forward() => setState(() {
    if (_face < _facesOf(_segment).length - 1) {
      _face++;
    } else if (_part < _parts.length - 1) {
      _part++;
      _face = 0;
    } else if (_ayah < _ayahs.length - 1) {
      _toAyah(_ayah + 1);
    } else if (_page < widget.quran.pageCount) {
      _turnTo(_page + 1);
    }
  });

  void _back() => setState(() {
    if (_face > 0) {
      _face--;
    } else if (_part > 0) {
      _part--;
      _face = _facesOf(_segment).length - 1;
    } else if (_ayah > 0) {
      _toAyah(_ayah - 1, last: true);
    } else if (_page > 1) {
      _turnTo(_page - 1, last: true);
    }
  });

  /// The part from [from] to [to] chosen by the reader: it, and what is
  /// before and after it, the ayah's parts.
  void _choose(int from, int to) => setState(() {
    final a = from < to ? from : to;
    final b = from < to ? to : from;
    final last = _current.words.length - 1;
    _custom = [
      if (a > 0) JamSegment(_current, 0, a - 1),
      JamSegment(_current, a, b),
      if (b < last) JamSegment(_current, b + 1, last),
    ];
    _part = a > 0 ? 1 : 0;
    _face = 0;
    _choosing = false;
    _chosenFrom = null;
  });

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: MushafColors.page,
      appBar: AppBar(
        title: Text(
          '${widget.riwayat == null ? 'الجمع المتقدم' : 'الجمع المتقدم للروايات المختارة'}'
          ' • ص $_page',
        ),
      ),
      body: FutureBuilder(
        future: _loading,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final faces = _facesOf(_segment);
          _face = _face.clamp(0, faces.length - 1);
          final f = faces[_face];
          (_read[_segment] ??= {}).add(_face);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _partsBar(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  children: [
                    if (_choosing)
                      _chooser()
                    else ...[
                      _board(faces),
                      const SizedBox(height: 10),
                      _header(f, faces.length),
                      const SizedBox(height: 8),
                      _text(f, faces),
                      const SizedBox(height: 10),
                      _notes(f),
                      const SizedBox(height: 12),
                      _list(faces),
                    ],
                  ],
                ),
              ),
              _controls(),
            ],
          );
        },
      ),
    ),
  );

  /// The ayah, its parts, and the choosing of one.
  Widget _partsBar() {
    final ayah = _current;
    final surah = widget.quran.surah(ayah.surah);
    return Container(
      color: MushafColors.goldLight.withAlpha(60),
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '${surah.nameAr} ${ayah.number} • المقطع ${_part + 1} من '
            '${_parts.length}${_custom != null ? ' (من اختيارك)' : ''}',
            key: const ValueKey('jam-adv-where'),
            style: TextStyle(color: MushafColors.frame, fontSize: 14),
          ),
          if (_custom != null)
            TextButton(
              key: const ValueKey('jam-adv-auto'),
              onPressed: () => setState(() {
                _custom = null;
                _part = 0;
                _face = 0;
              }),
              child: const Text('التقسيم بالوقوف'),
            ),
          TextButton.icon(
            key: const ValueKey('jam-adv-choose'),
            onPressed: () => setState(() {
              _choosing = !_choosing;
              _chosenFrom = null;
            }),
            icon: Icon(_choosing ? Icons.close : Icons.content_cut, size: 18),
            label: Text(_choosing ? 'إلغاء' : 'تحديد المقطع'),
          ),
        ],
      ),
    );
  }

  /// The ayah's words to tap: the part's first, then its last.
  Widget _chooser() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        _chosenFrom == null
            ? 'اضغط أول كلمة في المقطع'
            : 'اضغط آخر كلمة في المقطع',
        style: TextStyle(
          color: MushafColors.green,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (w, word) in _current.words.indexed)
            InkWell(
              key: ValueKey('jam-adv-pick-$w'),
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                if (_chosenFrom == null) {
                  setState(() => _chosenFrom = w);
                } else {
                  _choose(_chosenFrom!, w);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: w == _chosenFrom
                      ? MushafColors.gold.withAlpha(120)
                      : MushafColors.goldLight.withAlpha(50),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: MushafColors.gold.withAlpha(150)),
                ),
                child: QuranWordText(
                  word,
                  style: TextStyle(
                    fontFamily: 'Hafs',
                    fontSize: 24,
                    height: 1.8,
                    color: MushafColors.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
  );

  /// Every riwaya's faces in the part, a tick on each once read, its own or
  /// with the one it is «مندرج» with: all ticked when the part is done.
  Widget _board(List<JamFace> faces) {
    final board = jamBoard(faces);
    final read = _read[_segment] ?? const <int>{};
    final done = read.length == faces.length;
    return Container(
      key: const ValueKey('jam-adv-board'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: done ? MushafColors.green : MushafColors.gold.withAlpha(150),
          width: done ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
            child: Row(
              children: [
                if (done) ...[
                  Icon(Icons.check_circle, color: MushafColors.green, size: 18),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    done
                        ? 'تمّ جمع أوجه المقطع كلها'
                        : 'أوجه القراء في المقطع: قُرئ ${read.length} من ${faces.length}',
                    key: const ValueKey('jam-adv-board-title'),
                    style: TextStyle(
                      color: MushafColors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final MapEntry(key: id, value: list) in board.entries)
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: MushafColors.gold.withAlpha(90)),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Row(
                children: [
                  SizedBox(
                    width: 118,
                    child: Text(
                      jamName(id),
                      style: TextStyle(
                        color: id == hafsId
                            ? MushafColors.green
                            : qiraaOf(id).color,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final (i, m) in list)
                          _faceChip(id, i, m, read.contains(i)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// A riwaya's face on the board: ticked once read; the face read now
  /// shaded; tapped, it is gone to.
  Widget _faceChip(String id, int face, JamMember m, bool read) {
    final now = face == _face;
    return InkWell(
      key: ValueKey('jam-adv-board-$id-${m.order}'),
      borderRadius: BorderRadius.circular(6),
      onTap: () => setState(() => _face = face),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: now
              ? MushafColors.gold.withAlpha(110)
              : read
              ? MushafColors.green.withAlpha(25)
              : null,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: read ? MushafColors.green : MushafColors.gold.withAlpha(120),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              read ? Icons.check_circle : Icons.radio_button_unchecked,
              key: read ? ValueKey('jam-adv-tick-$id-${m.order}') : null,
              size: 14,
              color: read ? MushafColors.green : MushafColors.frame,
            ),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                m.choices.isEmpty ? 'وجه واحد' : m.choices.join('، '),
                style: TextStyle(color: MushafColors.ink, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(JamFace f, int count) {
    final color = f.lead == hafsId ? MushafColors.green : qiraaOf(f.lead).color;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                jamName(f.lead),
                key: const ValueKey('jam-adv-lead'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            Text(
              'الوجه ${_face + 1} من $count',
              style: TextStyle(color: MushafColors.frame, fontSize: 13),
            ),
          ],
        ),
        if (f.choices.isNotEmpty)
          Text(
            f.choices.join('، '),
            key: const ValueKey('jam-adv-choices'),
            style: TextStyle(color: color, fontSize: 15),
          ),
        Text(
          f.agreeing.isEmpty
              ? 'ليس معه أحد'
              : 'واندرج معه: ${f.agreeingNamed(jamName).join('، ')}',
          key: const ValueKey('jam-adv-agreeing'),
          style: TextStyle(color: MushafColors.ink, fontSize: 14),
        ),
      ],
    );
  }

  /// The part as the face reads it; what is not read again faint, and the
  /// words it reads otherwise than Hafs coloured.
  Widget _text(JamFace f, List<JamFace> faces) {
    final again = _face == 0 ? 0 : f.restartAt;
    final color = f.lead == hafsId ? MushafColors.green : qiraaOf(f.lead).color;
    return Container(
      key: const ValueKey('jam-adv-text'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MushafColors.goldLight.withAlpha(50),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: MushafColors.gold.withAlpha(150)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (i, word) in f.words.indexed)
                QuranWordText(
                  word,
                  key: ValueKey('jam-adv-word-$i'),
                  style: TextStyle(
                    fontFamily: 'Hafs',
                    fontSize: 26,
                    height: 1.9,
                    color: i < again
                        ? MushafColors.ink.withAlpha(90)
                        : f.signs[i].isNotEmpty
                        ? color
                        : MushafColors.ink,
                  ),
                ),
            ],
          ),
          if (_face > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                again >= f.words.length
                    ? 'يعيد المقطع كما هو'
                    : 'يرجع من: «${_bare(f.words[again])}»',
                key: const ValueKey('jam-adv-restart'),
                style: TextStyle(
                  color: MushafColors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The face's readings word by word.
  Widget _notes(JamFace f) {
    final style = TextStyle(color: MushafColors.ink, fontSize: 14, height: 1.6);
    if (f.notes.isEmpty) return Text('يقرأ المقطع كحفص.', style: style);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in f.notes.entries)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${_bare(f.words[e.key])}: ',
                  style: const TextStyle(
                    fontFamily: 'Hafs',
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextSpan(text: e.value.join('، ')),
              ],
            ),
            style: style,
          ),
      ],
    );
  }

  /// All the part's faces in their order, to go to one.
  Widget _list(List<JamFace> faces) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: MushafColors.gold.withAlpha(150)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            'ترتيب الأوجه في هذا المقطع',
            style: TextStyle(
              color: MushafColors.green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        for (final (i, f) in faces.indexed)
          InkWell(
            key: ValueKey('jam-adv-face-$i'),
            onTap: () => setState(() => _face = i),
            child: Container(
              color: i == _face ? MushafColors.gold.withAlpha(70) : null,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                '${i + 1}. ${jamName(f.lead)}'
                '${f.choices.isEmpty ? '' : ' (${f.choices.join('، ')})'}'
                '${f.agreeing.isEmpty ? '' : '، ومعه ${f.agreeingNamed(jamName).join('، ')}'}',
                style: TextStyle(color: MushafColors.ink, fontSize: 13),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _controls() => SafeArea(
    top: false,
    child: Row(
      children: [
        IconButton(
          key: const ValueKey('jam-adv-back'),
          tooltip: 'الوجه السابق',
          icon: const Icon(Icons.arrow_forward),
          onPressed: _atStart || _choosing ? null : _back,
        ),
        const Spacer(),
        IconButton(
          key: const ValueKey('jam-adv-forward'),
          tooltip: 'الوجه التالي',
          icon: const Icon(Icons.arrow_back),
          onPressed: _atEnd || _choosing ? null : _forward,
        ),
      ],
    ),
  );

  /// A word without the stops' signs over it.
  static String _bare(String w) => w.replaceAll(RegExp('[ۖ-ۜ۩]'), '');
}
