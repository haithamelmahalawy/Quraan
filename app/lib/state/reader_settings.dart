import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quran_repository.dart';
import '../models/quran.dart';

enum DisplayMode {
  /// Clean Hafs text with numbered markers; the readings are listed in the
  /// hamesh (margin) outside the page, per qiraa.
  hamesh('الأصل حفص والخلاف في الهامش'),

  /// Hafs text; words read differently are coloured, tap for details.
  highlight('تلوين المواضع'),

  /// Hafs text with each selected reading written after the word.
  inline('إظهار القراءة بجانب الكلمة'),

  /// The page is rewritten in the (single) selected riwaya.
  replace('عرض النص بالرواية المختارة');

  const DisplayMode(this.labelAr);
  final String labelAr;
}

enum MarginLayout {
  organized('عرض تنظيمي'),
  sequential('عرض تسلسلي');

  const MarginLayout(this.labelAr);
  final String labelAr;
}

/// What the reader shows. Persisted between launches.
class ReaderSettings extends ChangeNotifier {
  ReaderSettings._(this._prefs);

  final SharedPreferences? _prefs;

  Set<String> _selected = {};
  Set<VariantKind> _kinds = VariantKind.values.toSet();
  DisplayMode _mode = DisplayMode.hamesh;
  double _fontSize = 24;
  int _page = 1;
  bool _showMutashabihat = true;
  ThemeMode _themeMode = ThemeMode.dark;
  bool _blinkToOpen = false;
  bool _twoPages = false;
  bool _qcfFont = true;

  /// Selected riwayat (Hafs is always the base text and never listed here).
  Set<String> get selected => _selected;
  Set<VariantKind> get kinds => _kinds;
  double get fontSize => _fontSize;

  /// The page read, in the mushaf open ([edition]).
  int get page => edition == MushafEdition.madani
      ? _page
      : _get('page.${edition.name}') as int? ?? 2;

  /// Highlight words shared with similar ayahs (mutashabihat).
  bool get showMutashabihat => _showMutashabihat;

  /// Choices kept without [SharedPreferences] (tests).
  final _memory = <String, Object>{};

  Object? _get(String key) => _prefs?.get(key) ?? _memory[key];

  void _set(String key, Object value) {
    _memory[key] = value;
    switch (value) {
      case int v:
        _prefs?.setInt(key, v);
      case String v:
        _prefs?.setString(key, v);
      case bool v:
        _prefs?.setBool(key, v);
      case double v:
        _prefs?.setDouble(key, v);
    }
    notifyListeners();
  }

  MarginLayout get marginLayout =>
      MarginLayout.values.asNameMap()[_get('marginLayout')] ??
      MarginLayout.organized;
  set marginLayout(MarginLayout value) => _set('marginLayout', value.name);

  /// The sheikh chosen for a riwaya (a reciter id), null for the first.
  int? reciterFor(String riwaya) => _get('reciter.$riwaya') as int?;
  void setReciter(String riwaya, int id) => _set('reciter.$riwaya', id);

  /// The tafsir book shown first (a Quranpedia book id): al-Muyassar.
  int get tafsirBook => _get('tafsir') as int? ?? 2012;
  set tafsirBook(int id) => _set('tafsir', id);

  /// The book of i'rab shown first (a Quranpedia book id): al-Da'as's.
  int get e3rabBook => _get('e3rab') as int? ?? 316;
  set e3rabBook(int id) => _set('e3rab', id);

  /// Beside the ayah: its tafsir, its i'rab, or the reasons of its readings.
  BesideAyah get besideAyah =>
      BesideAyah.values.asNameMap()[_get('beside')] ??
      (_get('showE3rab') == true ? BesideAyah.e3rab : BesideAyah.tafsir);
  set besideAyah(BesideAyah value) => _set('beside', value.name);

  /// The i'rab shown beside the ayah.
  bool get showE3rab => besideAyah == BesideAyah.e3rab;
  set showE3rab(bool value) =>
      besideAyah = value ? BesideAyah.e3rab : BesideAyah.tafsir;

  /// The riwaya whose text the mushaf shows, when not Hafs: one of the
  /// selected riwayat (chosen in the riwayat menu), or the single one in
  /// the "replace" mode. The other selected riwayat are compared with it.
  String? get displayed {
    final base = _get('base') as String?;
    // Hafs chosen.
    if (base == 'hafs') return null;
    if (base != null && _selected.contains(base)) return base;
    if (mode == DisplayMode.replace && _selected.length == 1) {
      return _selected.single;
    }
    return null;
  }

  /// The look of the mushaf picked, by its name (see `MushafStyle`): its
  /// frame and colours (the user, 2026-11-14); the white one at first (the
  /// user, 2026-12-06).
  String get mushafStyle => _get('mushafStyle') as String? ?? 'white';
  set mushafStyle(String name) => _set('mushafStyle', name);

  /// Shows the mushaf in [riwaya] (a selected riwaya), or Hafs (null).
  set displayed(String? riwaya) => _set('base', riwaya ?? 'hafs');

  /// Hafs among the riwayat compared with the one the mushaf shows: where
  /// that riwaya differs from Hafs, the hamesh gives Hafs's reading.
  /// Chosen by default in the app, among the riwayat at the top, until the
  /// reader takes him off (the user, 2026-11-14); tests' settings without it.
  bool get compareHafs => _get('compareHafs') as bool? ?? _prefs != null;
  set compareHafs(bool on) => _set('compareHafs', on);

  /// «تنبيه الاختلافات»: how the words that differ from Hafs (farsh or
  /// usul) move to catch the eye; off when null. Lit at first in the app
  /// (the user, 2026-11-15); tests' settings without it.
  DiffAlert? get diffAlert {
    final kept = _get('diffAlert') as String?;
    if (kept == null) return _prefs != null ? DiffAlert.glow : null;
    return DiffAlert.values.asNameMap()[kept];
  }

  set diffAlert(DiffAlert? style) => _set('diffAlert', style?.name ?? '');

  /// How the words that change move when another riwaya is chosen from the
  /// frame: turned over at first in the app (the user, 2026-11-25); still
  /// in tests' settings.
  // «انقلاب» on the phone whatever was chosen before, its menu gone from
  // the bottom bar (the user, 2026-12-08).
  WordSwap get wordSwap => _prefs != null
      ? WordSwap.flip
      : WordSwap.values.asNameMap()[_get('wordSwap')] ?? WordSwap.none;
  set wordSwap(WordSwap style) => _set('wordSwap', style.name);

  /// What the camera reads of a printed page: its number (the fastest), a
  /// line in its middle, or the middle of the whole page.
  ScanMode get scanMode =>
      ScanMode.values.asNameMap()[_get('scanMode')] ?? ScanMode.number;
  set scanMode(ScanMode mode) => _set('scanMode', mode.name);

  /// The usul (by their label in the guide: «صلة ميم الجمع»...) whose words
  /// the lamp leaves unlit. At first only «الوقف على الهمز» (Hamza's and
  /// Hisham's stop, on nearly every hamza) is unlit, the reader lighting it
  /// at will (the user, 2026-11-12); every other asl glows.
  Set<String> get unlitUsul => {
    for (final l in (_get('unlitUsul') as String? ?? unlitAtFirst).split('\n'))
      if (l.isNotEmpty) l,
  };

  /// The usul unlit till the reader lights them.
  static const unlitAtFirst = 'الوقف على الهمز';

  /// Lets the words of the asl [label] glow, or not.
  void setUsulLit(String label, bool lit) {
    final unlit = unlitUsul;
    lit ? unlit.remove(label) : unlit.add(label);
    _set('unlitUsul', unlit.join('\n'));
  }

  /// Every asl glowing again.
  void lightAllUsul() => _set('unlitUsul', '');

  /// None of [labels] glowing.
  void putOutUsul(Iterable<String> labels) =>
      _set('unlitUsul', {...unlitUsul, ...labels}.join('\n'));

  /// Where the lamp of «تنبيه الاختلافات» (and the mutashabihat's button
  /// with it) was dragged over the page, as fractions of its width and
  /// height; null beside the surah's name.
  Offset? get lampAt {
    final x = _get('lamp.x') as num?, y = _get('lamp.y') as num?;
    return x == null || y == null ? null : Offset(x.toDouble(), y.toDouble());
  }

  set lampAt(Offset? at) {
    if (at == null) {
      _memory
        ..remove('lamp.x')
        ..remove('lamp.y');
      _prefs?.remove('lamp.x');
      _prefs?.remove('lamp.y');
      notifyListeners();
      return;
    }
    _memory['lamp.x'] = at.dx;
    _prefs?.setDouble('lamp.x', at.dx);
    _set('lamp.y', at.dy);
  }

  /// Where «الكشاف» was left over the page, as fractions of its area; null
  /// on the frame's corner at first (the user, 2026-11-26).
  Offset? get flashlightAt {
    final x = _get('flash.x') as num?, y = _get('flash.y') as num?;
    return x == null || y == null ? null : Offset(x.toDouble(), y.toDouble());
  }

  set flashlightAt(Offset? at) {
    if (at == null) return;
    _memory['flash.x'] = at.dx;
    _prefs?.setDouble('flash.x', at.dx);
    _memory['flash.y'] = at.dy;
    _prefs?.setDouble('flash.y', at.dy);
  }

  /// What «الكشاف» tells of a word: every chosen riwaya, the shown one alone,
  /// or the hamesh's alone (the user, 2026-11-26).
  FlashMode get flashMode =>
      FlashMode.values.asNameMap()[_get('flashMode')] ?? FlashMode.all;
  set flashMode(FlashMode mode) => _set('flashMode', mode.name);

  /// The evidence the lamp shows at once: the farsh's alone, an asl's
  /// behind «عرض الدليل», or both (the user, 2026-12-10).
  EvidenceShow get evidenceShow =>
      EvidenceShow.values.asNameMap()[_get('evidenceShow')] ??
      EvidenceShow.farsh;
  set evidenceShow(EvidenceShow show) => _set('evidenceShow', show.name);

  /// Whose farsh the hamesh tells: the hamesh riwayat's alone, or every
  /// chosen riwaya's, the shown one and those reading as it too (مَٰلِكِ:
  /// عاصم والكسائي ويعقوب وخلف، ومَلِكِ: الباقون) (the user, 2026-12-01).
  FarshShow get farshShow =>
      FarshShow.values.asNameMap()[_get('farshShow')] ?? FarshShow.hamesh;
  set farshShow(FarshShow show) => _set('farshShow', show.name);

  /// The riwaya last listened to.
  String? get listenRiwaya => _get('listenRiwaya') as String?;
  set listenRiwaya(String? id) => _set('listenRiwaya', id ?? 'hafs');

  /// Dark by default; light or following the system on request.
  ThemeMode get themeMode => _themeMode;

  /// Turn to the next page with a double blink (front camera, on device).
  bool get blinkToOpen => _blinkToOpen;

  /// Hamid's copy, built with `--dart-define=HAMID=true`: a word touched
  /// opens its evidence at first (the user, 2026-12-10).
  static const hamidBuild = bool.fromEnvironment('HAMID');

  /// A word touched opens its evidence and «التسهيل لقراءات التنزيل», the
  /// bars not let down; off, it lets the bars down as a touch elsewhere
  /// (the user, 2026-12-10).
  bool get wordTapOpens => _get('wordTapOpens') as bool? ?? hamidBuild;
  set wordTapOpens(bool on) => _set('wordTapOpens', on);

  /// Two facing pages at once, as the mushaf lies open (right page odd).
  bool get twoPages => _twoPages;

  /// Draw pages with the calligraphy of the printed Madinah mushaf (QCF V2
  /// page fonts, downloaded once per page).
  bool get qcfFont => _qcfFont;

  /// The replace mode only makes sense for a single riwaya, and not when
  /// Hafs is chosen as the mushaf shown: then its readings go to the hamesh.
  DisplayMode get mode =>
      _mode == DisplayMode.replace &&
          (_selected.length != 1 || _get('base') == 'hafs')
      ? DisplayMode.hamesh
      : _mode;

  static Future<ReaderSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    // Ayahs cached by the former online qiraat; the riwayat are now offline.
    for (final key in [...prefs.getKeys().where((k) => k.startsWith('qp1:'))]) {
      await prefs.remove(key);
    }
    final s = ReaderSettings._(prefs);
    s._selected = (prefs.getStringList('selected') ?? const []).toSet();
    final kinds = prefs.getStringList('kinds');
    if (kinds != null) {
      s._kinds = kinds.map(VariantKind.fromCode).toSet();
    }
    s._mode =
        DisplayMode.values.asNameMap()[prefs.getString('mode')] ??
        DisplayMode.hamesh;
    s._fontSize = prefs.getDouble('fontSize') ?? 24;
    s._page = prefs.getInt('page') ?? 1;
    // Off at first (the user, 2026-11-15).
    s._showMutashabihat = prefs.getBool('mutashabihat') ?? false;
    s._blinkToOpen = prefs.getBool('blink') ?? false;
    s._twoPages = prefs.getBool('twoPages') ?? false;
    s._qcfFont = prefs.getBool('qcf') ?? true;
    // The white look made the first, once, for a reader still on the old
    // first look, Madinah's (the user, 2026-12-06).
    if (prefs.getBool('whiteFirst') != true) {
      if ((prefs.getString('mushafStyle') ?? 'madinah') == 'madinah') {
        prefs.setString('mushafStyle', 'white');
      }
      prefs.setBool('whiteFirst', true);
    }
    s._themeMode =
        ThemeMode.values.asNameMap()[prefs.getString('theme')] ??
        // The light mushaf at first (the user, 2026-11-15).
        ThemeMode.light;
    return s;
  }

  /// A page drawn apart, as [riwaya] reads (Hafs when null), kept in memory:
  /// the Jam''s small page.
  factory ReaderSettings.showing(String? riwaya) => ReaderSettings._(null)
    .._selected = {?riwaya}
    .._memory['base'] = riwaya ?? 'hafs';

  /// In-memory settings (tests).
  @visibleForTesting
  factory ReaderSettings.memory({
    Set<String> selected = const {},
    DisplayMode mode = DisplayMode.hamesh,
  }) => ReaderSettings._(null)
    .._selected = {...selected}
    .._mode = mode;

  /// These choices with every riwaya of [ids] chosen, kept in memory alone:
  /// what «الكشاف» tells under «العشر» (the user, 2026-11-26).
  ReaderSettings withChosen(Set<String> ids) {
    final copy = ReaderSettings._(null)
      .._selected = {...ids}
      .._mode = _mode
      .._kinds = {..._kinds};
    for (final key in _prefs?.getKeys() ?? const <String>{}) {
      final value = _prefs!.get(key);
      if (value != null) copy._memory[key] = value;
    }
    copy._memory.addAll(_memory);
    return copy;
  }

  void setSelected(Set<String> ids) {
    _selected = {...ids};
    _prefs?.setStringList('selected', _selected.toList());
    notifyListeners();
  }

  void toggleKind(VariantKind kind, bool on) {
    _kinds = {..._kinds};
    on ? _kinds.add(kind) : _kinds.remove(kind);
    _prefs?.setStringList('kinds', _kinds.map((k) => k.code).toList());
    notifyListeners();
  }

  set mode(DisplayMode value) {
    _mode = value;
    _prefs?.setString('mode', value.name);
    notifyListeners();
  }

  set fontSize(double value) {
    _fontSize = value;
    _prefs?.setDouble('fontSize', value);
    notifyListeners();
  }

  set showMutashabihat(bool value) {
    _showMutashabihat = value;
    _prefs?.setBool('mutashabihat', value);
    notifyListeners();
  }

  set qcfFont(bool value) {
    _qcfFont = value;
    _prefs?.setBool('qcf', value);
    notifyListeners();
  }

  set twoPages(bool value) {
    _twoPages = value;
    _prefs?.setBool('twoPages', value);
    notifyListeners();
  }

  set blinkToOpen(bool value) {
    _blinkToOpen = value;
    _prefs?.setBool('blink', value);
    notifyListeners();
  }

  set themeMode(ThemeMode value) {
    _themeMode = value;
    _prefs?.setString('theme', value.name);
    notifyListeners();
  }

  /// Remembers the page (of the mushaf open) without rebuilding listeners.
  set page(int value) {
    if (edition == MushafEdition.madani) {
      _page = value;
      _prefs?.setInt('page', value);
    } else {
      _memory['page.${edition.name}'] = value;
      _prefs?.setInt('page.${edition.name}', value);
    }
  }

  /// The printed mushaf whose pages are shown.
  MushafEdition get edition =>
      MushafEdition.values.asNameMap()[_get('edition')] ?? MushafEdition.madani;

  /// Opens [value] at [page] (its page holding the place read).
  void openEdition(MushafEdition value, int page) {
    _memory['edition'] = value.name;
    _prefs?.setString('edition', value.name);
    this.page = page;
    notifyListeners();
  }
}

/// What the ayah sheet shows beside the ayah.
enum BesideAyah { tafsir, e3rab, tawjih, waqf }

/// What the camera reads of a printed page to know it.
enum ScanMode {
  /// The page number, in a small circle at the bottom: digits alone.
  number('رقم الصفحة'),

  /// One line, in a strip across the middle.
  line('سطر'),

  /// The middle of the page, then the whole of it.
  page('الصفحة');

  const ScanMode(this.labelAr);
  final String labelAr;
}

/// «تنبيه الاختلافات»: the words that differ from Hafs glow, still.
enum DiffAlert {
  glow('توهج حول الكلمة');

  const DiffAlert(this.labelAr);

  final String labelAr;
}

/// How a word changed by another riwaya takes the old one's place.
enum WordSwap {
  none('بلا حركة'),
  fade('تلاشٍ تدريجي'),
  slide('تبديل من أعلى'),
  flip('انقلاب'),
  scale('تكبير وتصغير');

  const WordSwap(this.labelAr);

  final String labelAr;
}

/// Whose farsh the hamesh tells (the user, 2026-12-01).
enum FarshShow {
  hamesh('عرض الفرش للهامش فقط', 'فرش روايات الهامش دون المعروضة'),
  all('عرض الفرش للكل', 'عرض الفرش لكل الروايات المختارة');

  const FarshShow(this.labelAr, this.hintAr);

  final String labelAr;
  final String hintAr;
}

/// The evidence the lamp shows at once.
enum EvidenceShow {
  farsh('أدلة الفرش فقط'),
  all('أدلة الفرش والأصول');

  const EvidenceShow(this.labelAr);

  final String labelAr;
}

/// What «الكشاف» tells of a word.
enum FlashMode {
  all('الكل', 'أصول وفرش كل الروايات المختارة'),
  shown('المعروضة', 'أصول وفرش الرواية المعروضة وحدها'),
  hamesh('الهوامش', 'أصول وفرش روايات الهامش دون المعروضة'),
  ten('العشر', 'أصول وفرش القراء العشر كلهم، المختارين وغيرهم');

  const FlashMode(this.labelAr, this.hintAr);

  final String labelAr;
  final String hintAr;
}
