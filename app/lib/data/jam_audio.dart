import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'jam_advanced.dart';

/// «الختمة الزاهرة» (طه الفهد) heard in «الجمع المتقدم»: a page's recording
/// cut at the sheikh's pauses into pieces, and the pieces each face is read
/// in (the user, 2026-12-18). Cut and given out by tool/jam_audio/split.mjs a
/// first time; what the reader puts right kept on the device.
class JamAudioPage {
  JamAudioPage(this.page, this.url, this.pieces, this._faces, this._fixed);

  final int page;
  final String url;

  /// Each piece's start and end, in seconds.
  final List<(double, double)> pieces;

  final Map<String, (int, int)> _faces;
  final Map<String, (int, int)> _fixed;

  static String keyOf(JamSegment s, JamFace f) =>
      '${s.ayah.surah}:${s.ayah.number}:${s.from}-${s.to}|${f.key}';

  /// The first and last piece the face is read in; null when none.
  (int, int)? piecesOf(JamSegment s, JamFace f) =>
      _fixed[keyOf(s, f)] ?? _faces[keyOf(s, f)];

  /// Whether the reader has put it right, or said it is right.
  bool reviewed(JamSegment s, JamFace f) => _fixed.containsKey(keyOf(s, f));

  /// Its time in the recording.
  (Duration, Duration)? spanOf(JamSegment s, JamFace f) {
    final p = piecesOf(s, f);
    if (p == null) return null;
    return (_at(pieces[p.$1].$1), _at(pieces[p.$2].$2));
  }

  static Duration _at(double s) => Duration(milliseconds: (s * 1000).round());

  Future<void> fix(JamSegment s, JamFace f, int first, int last) async {
    _fixed[keyOf(s, f)] = (first, last);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey(page),
      jsonEncode({
        for (final e in _fixed.entries) e.key: [e.value.$1, e.value.$2],
      }),
    );
  }

  static String _prefsKey(int page) => 'jam_audio_$page';

  static final _cache = <int, JamAudioPage?>{};

  /// The page's recording, when it has one.
  static Future<JamAudioPage?> load(int page) async {
    if (_cache.containsKey(page)) return _cache[page];
    JamAudioPage? got;
    try {
      final raw = await rootBundle.loadString(
        'assets/data/jam_audio/${page.toString().padLeft(3, '0')}.json',
      );
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final faces = <String, (int, int)>{};
      for (final f in j['faces'] as List) {
        final p = f['p'] as List;
        faces['${f['s']}:${f['a']}:${f['from']}-${f['to']}|${f['k']}'] = (
          p[0] as int,
          p[1] as int,
        );
      }
      final fixed = <String, (int, int)>{};
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey(page));
      if (saved != null) {
        for (final e in (jsonDecode(saved) as Map<String, dynamic>).entries) {
          final p = e.value as List;
          fixed[e.key] = (p[0] as int, p[1] as int);
        }
      }
      got = JamAudioPage(
        page,
        j['url'] as String,
        [
          for (final p in j['pieces'] as List)
            ((p[0] as num).toDouble(), (p[1] as num).toDouble()),
        ],
        faces,
        fixed,
      );
    } catch (_) {
      got = null;
    }
    return _cache[page] = got;
  }
}
