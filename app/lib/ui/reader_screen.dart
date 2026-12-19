import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'dart:async';

import 'package:flutter/services.dart';

import '../data/background_json.dart';
import '../data/kharouf.dart';
import '../data/manzumat.dart';
import '../data/mutashabihat_repository.dart';
import '../data/quran_repository.dart';
import '../data/variant_repository.dart';
import '../models/quran.dart';
import '../services/ayah_player.dart';
import '../services/blink_detector.dart';
import '../services/qcf_fonts.dart';
import '../state/reader_settings.dart';
import 'ayah_sheet.dart';
import 'book_pager.dart';
import 'lamp_settings_screen.dart';
import 'jam_advanced_screen.dart';
import 'mushaf_page.dart';
import 'page_side_hint.dart';
import 'mutashabihat_sheet.dart';
import 'raised.dart';
import 'mushaf_style_sheet.dart';
import 'page_navigator.dart';
import 'riwayat_panel.dart';
import 'search_screen.dart';
import 'surah_index.dart';
import 'page_slider.dart';
import 'theme.dart';
import 'lamp.dart';
import 'word_swap.dart';
import 'variant_sheet.dart';
import '../services/pdf_export.dart';

/// «الرواة» in the top bar: lets the riwayat's panel down beneath it, or
/// sends it back up.
class _RiwayatButton extends StatelessWidget {
  const _RiwayatButton({required this.open});

  final ValueNotifier<bool> open;

  static const small = false;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: open,
    builder: (context, on, _) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        button: true,
        expanded: on,
        child: Raised(
          key: const ValueKey('riwayat-panel-toggle'),
          radius: small ? 11 : 19,
          depth: small ? 0.3 : 0.6,
          color: on ? MushafColors.goldLight : null,
          tooltip: on ? 'إخفاء الرواة' : 'إظهار الرواة',
          onTap: () => open.value = !on,
          padding: small
              ? const EdgeInsets.symmetric(horizontal: 7, vertical: 2)
              : const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          // Tapped, the panel down; again, up. Gold while it is down; its
          // icon, its name and an arrow down while the riwayat are hidden,
          // up while they show (the user, 2026-11-13).
          child: riwayatLabel(open: on, size: small ? 12 : 14),
        ),
      ),
    ),
  );
}

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.mushafs,
    required this.variants,
    required this.mutashabihat,
    required this.settings,
  });

  /// The printed mushafs; [ReaderSettings.edition] is the one shown.
  final Mushafs mushafs;
  final VariantRepository variants;
  final MutashabihatRepository mutashabihat;
  final ReaderSettings settings;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  /// Replaced when switching one / two pages: the pager counts pages or
  /// spreads, so its position must not carry over.
  var _pager = GlobalKey<BookPagerState>();
  late int _page = widget.settings.page;
  bool _loading = false;

  /// Full-screen reading: no bars, no hamesh.
  bool _fullScreen = false;
  final _headerMiddle = ValueNotifier<double?>(null);

  /// The middle of each page's header, as each page near reported it: the
  /// arrow follows the page turned to without building it again.
  final _middles = <int, double>{};

  /// Bumped whenever what the pages are drawn with changes (the settings,
  /// the riwayat loaded, the page fonts): the pager keeps the pages built
  /// until then.
  int _pagesRevision = 0;

  /// Where the surah's name of the page read is, on the screen.
  /// The riwayat's panel, opened from the top bar.
  final _riwayatOpen = ValueNotifier<bool>(false);

  /// The small icon of the side the page lies on, beside the lamp: where the
  /// hint of the open mushaf flies to.
  final _sideIcon = GlobalKey();

  /// The page area the hint flies over.
  final _hintArea = GlobalKey();

  /// While a page is zoomed in, drags pan it instead of turning pages.
  bool _zoomed = false;

  /// Double blink: turns to the next page.
  final _blink = BlinkDetector();
  StreamSubscription<EyeGesture>? _blinks;

  /// The action just done by an eye gesture, shown briefly.
  String? _gestureLabel;
  Timer? _gestureLabelTimer;
  bool _blinkFlash = false;
  bool _resumed = true;

  /// Right / left of the open mushaf, shown briefly when a page opens.
  late final _hint = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..addListener(() => setState(() {}));

  /// Pictures of the current page and the page facing it, for the hint and
  /// the small icon.
  ui.Image? _currentPicture, _facingPicture;

  /// Pages are being turned: the right / left of the mushaf is shown only
  /// once the reader stays on a page.
  bool _turning = false;
  Timer? _settle;

  bool _landscape = false;

  /// The wheels of the surahs and the pages, let down by «الفهرس» in the
  /// bottom bar, put away with it (the user, 2026-11-15, 2026-12-06).
  bool _sliderOpen = false;

  /// The ring of the looks of the mushaf open over the page (the user,
  /// 2026-11-14).
  bool _stylesOpen = false;
  bool get _twoPages => widget.settings.twoPages && !_landscape;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    if (landscape == _landscape) return;
    _landscape = landscape;
    _sliderOpen = false;
    // Landscape reads a single enlarged page in sections. Keep the saved
    // spread preference for portrait and retain the current page number.
    _pager = GlobalKey<BookPagerState>();
    _zoomed = false;
  }

  /// The mushaf shown, and the one the pager was built for.
  QuranRepository get _quran => widget.mushafs.of(widget.settings.edition);
  late MushafEdition _edition = widget.settings.edition;

  /// Pager positions: a page, or a spread of two from the mushaf's first
  /// page ((1, 2), (3, 4) in the Madinah mushaf; (2, 3) in the Shamarly).
  int _indexOf(int page) {
    final i = page - _quran.firstPage;
    return _twoPages ? i ~/ 2 : i;
  }

  int _pageAt(int index) => _quran.firstPage + (_twoPages ? 2 * index : index);

  /// Switches the mushaf, at the place read.
  void _setEdition(MushafEdition edition) {
    if (edition == widget.settings.edition) return;
    widget.settings.openEdition(
      edition,
      widget.mushafs.convert(_page, widget.settings.edition, edition),
    );
  }

  /// Once the page is drawn: picture it and its facing page for the small
  /// icon; with [fly] (the icon tapped), show where it lies in the open
  /// mushaf too. Turning pages shows only the icon.
  void _showSide({bool fly = false}) {
    if (_twoPages || !showMushafSide) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pager = _pager.currentState;
      if (pager != null) {
        final index = _indexOf(_page);
        final facing = _quran.isRightPage(_page) ? index + 1 : index - 1;
        _currentPicture?.dispose();
        _facingPicture?.dispose();
        // A small picture: the screen's full pixels cost a weak phone
        // much, after every turn.
        _currentPicture = pager.capture(index, pixelRatio: 1);
        _facingPicture = pager.capture(facing, pixelRatio: 1);
      }
      fly ? _hint.forward(from: 0) : setState(() {});
    });
    // A tap asks no frame of its own: one asked, so it answers at once, not
    // after a few more taps (the user, 2026-11-15).
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// A page was turned: hide the side of the mushaf until the reader stays.
  void _onTurn() {
    _settle?.cancel();
    _hint.reset();
    if (!_turning) setState(() => _turning = true);
    _settle = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _turning = false);
      _showSide();
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.settings.addListener(_onSettings);
    QcfFonts.instance.addListener(_onFonts);
    // The riwayat let down in the bar's place: the pages' bar put away.
    _riwayatOpen.addListener(() {
      if (_riwayatOpen.value && _sliderOpen) _toggleSlider();
      // The riwayat let down over the page's top: the bars put away.
      if (_riwayatOpen.value && _chrome) setState(() => _chrome = false);
    });
    _blinks = _blink.gestures.listen(_onGesture);
    AyahPlayer.instance.addListener(_onRecitation);
    _onSettings();
    _showSide();
    // The poems, their sharhs and the book read ahead, after the page is up,
    // so the first word opened shows its witnesses at once.
    if (!runningTests) {
      _readAhead = Timer(const Duration(seconds: 2), () {
        Manzumat.load();
        Kharouf.load();
      });
    }
  }

  Timer? _readAhead;

  /// The ayah recited when last seen.
  (int, int)? _recited;

  /// Following the recitation from ayah to ayah: the page turns with it.
  void _onRecitation() {
    final player = AyahPlayer.instance;
    final c = player.current;
    final now = c == null ? null : (c.surah, c.ayah);
    if (now == _recited) return;
    final before = _recited;
    _recited = now;
    if (c == null || before == null || !player.continuous) return;
    final page = _quran.pageOf(c.surah, c.ayah);
    if (page != _page) _goToPage(page);
  }

  @override
  void dispose() {
    _lampShowing.dispose();
    WidgetsBinding.instance.removeObserver(this);
    AyahPlayer.instance.removeListener(_onRecitation);
    widget.settings.removeListener(_onSettings);
    QcfFonts.instance.removeListener(_onFonts);
    _blinks?.cancel();
    _blink.dispose();
    _settle?.cancel();
    _pendingWord?.cancel();
    _pendingChrome?.cancel();
    _barsClosingTimer?.cancel();
    _readAhead?.cancel();
    _gestureLabelTimer?.cancel();
    _hint.dispose();
    _currentPicture?.dispose();
    _facingPicture?.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _syncCamera();
  }

  /// The camera runs only while blinking is enabled and the app is in front.
  Future<void> _syncCamera() async {
    if (widget.settings.blinkToOpen && _resumed) {
      if (_blink.isRunning) return;
      try {
        await _blink.start();
        if (mounted) setState(() {});
      } catch (_) {
        if (!mounted) return;
        widget.settings.blinkToOpen = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'تعذر تشغيل الكاميرا الأمامية. تحقق من إذن الكاميرا.',
            ),
          ),
        );
      }
    } else {
      await _blink.stop();
      if (mounted) setState(() {});
    }
  }

  /// Eye gestures: a double blink turns to the next page.
  void _onGesture(EyeGesture gesture) {
    switch (gesture) {
      case DoubleBlink():
        if (_zoomed) return;
        _pager.currentState?.turn(1);
        _announce('الصفحة التالية');
    }
  }

  void _announce(String label) {
    HapticFeedback.mediumImpact();
    _gestureLabelTimer?.cancel();
    setState(() {
      _gestureLabel = label;
      _blinkFlash = true;
    });
    _gestureLabelTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) {
        setState(() {
          _gestureLabel = null;
          _blinkFlash = false;
        });
      }
    });
  }

  void _onFonts() {
    // The page fonts draw the pages only when chosen, and a page is drawn
    // again only when its own font is ready: the fonts loaded ahead after
    // each turn (two pages on) built the pages near again, the longest
    // frame of a turn on a weak phone.
    if (!widget.settings.qcfFont || _quran.edition != MushafEdition.madani) {
      return;
    }
    final near = _fontsNearNow();
    if (near.length == _fontsNear.length && near.containsAll(_fontsNear)) {
      return;
    }
    _fontsNear = near;
    _pagesRevision++;
    if (mounted) setState(() {});
  }

  /// The pages near (the pager's built ones) whose page font is ready.
  Set<int> _fontsNear = {};
  Set<int> _fontsNearNow() => _fontsNearOf(_page);

  /// The pages the pager builds around [page] (the page and its
  /// neighbours, or their spreads) whose page font is ready; the fonts
  /// loaded further ahead do not touch them.
  Set<int> _fontsNearOf(int page) {
    final i = _indexOf(page);
    return {
      for (var j = i - 1; j <= i + 1; j++)
        for (final p in [_pageAt(j), if (_twoPages) _pageAt(j) + 1])
          if (QcfFonts.instance.isReady(p)) p,
    };
  }

  /// The printed-mushaf fonts of the pages around [page].
  void _loadFonts(int page) {
    if (!widget.settings.qcfFont || _quran.edition != MushafEdition.madani) {
      return;
    }
    // Ahead in batches: only when a page near has none yet, the next dozen
    // pages at once (each registering lays out every text again).
    final fonts = QcfFonts.instance;
    if ([for (var p = page - 2; p <= page + 3; p++) p]
        .where((p) => p >= 1 && p <= 604)
        .every(fonts.isReady)) {
      return;
    }
    fonts.ensure([for (var p = page - 4; p <= page + 12; p++) p]);
  }

  /// Loads newly selected riwayat before the pages are redrawn with them.
  Future<void> _onSettings() async {
    _pagesRevision++;
    // Another mushaf: a new pager, at the page of the place read.
    if (widget.settings.edition != _edition) {
      setState(() {
        _edition = widget.settings.edition;
        _page = widget.settings.page;
        _pager = GlobalKey<BookPagerState>();
        _zoomed = false;
      });
      _showSide();
    }
    _syncCamera();
    _loadFonts(_page);
    final missing = widget.settings.selected
        .where((id) => !widget.variants.isLoaded(id))
        .toList();
    if (missing.isNotEmpty) {
      setState(() => _loading = true);
      await widget.variants.ensureLoaded(missing);
      _pagesRevision++;
      if (mounted) setState(() => _loading = false);
    }
    if (mounted) setState(() {});
  }

  /// Qiraat differences open the readings sheet (with a way on to the
  /// mutashabihat); a word that only belongs to a mutashabih opens those.
  /// A word tapped: opened a moment later, unless a second tap makes the
  /// two a double tap (full screen), anywhere on the page, the middle of
  /// an ayah too (the user, 2026-11-13).
  Timer? _pendingWord;

  /// The tap that made a double one: its word is not opened.
  bool _swallowWord = false;

  static const _doubleTapWait = Duration(milliseconds: 250);

  /// The bars down, a touch on the page, on a word or an ayah too, only
  /// puts them away; a later one opens the word (the user, 2026-12-07).
  bool _barsClosing = false;

  void _closeBars() {
    _pendingWord?.cancel();
    _pendingWord = null;
    _pendingChrome?.cancel();
    _pendingChrome = null;
    setState(() {
      _chrome = false;
      _sliderOpen = false;
      _stylesOpen = false;
    });
    // The same touch told again by the page under the bars, its word's tap
    // held back a moment by the page's double tap: swallowed too (the user,
    // 2026-12-08: on the phone the word still opened).
    _barsClosing = true;
    _barsClosingTimer?.cancel();
    _barsClosingTimer = Timer(const Duration(milliseconds: 400), () {
      _barsClosing = false;
    });
  }

  Timer? _barsClosingTimer;

  /// True when this touch only put the bars away.
  bool _barsAway() {
    if (_barsClosing) {
      // The word's own handler told first: the bars put away by it.
      if (_chrome) _closeBars();
      return true;
    }
    if (!_chrome) return false;
    _closeBars();
    return true;
  }

  /// The lamp's panel shown: a touch anywhere on the page opens no screen,
  /// only puts the panel away (the user, 2026-12-08).
  final _lampShowing = ValueNotifier(false);

  bool _lampAway() {
    if (!_lampShowing.value) return false;
    _lampShowing.value = false;
    return true;
  }

  /// The word last touched, its ayah opened by «الاستماع والتفسير».
  (Ayah, int)? _touched;

  /// A word touched: the two bars let down or put away, as a touch where no
  /// word is; its ayah, the recitation and the tafsir, by «الاستماع
  /// والتفسير» (the user, 2026-12-09).
  void _wordTapped(Ayah ayah, int word) {
    if (_swallowWord || _lampAway()) return;
    _touched = (ayah, word);
    // «الضغط على الكلمة» on: its evidence and «التسهيل لقراءات التنزيل» as
    // before, the bars not let down (the user, 2026-12-10).
    if (widget.settings.wordTapOpens) {
      // The bars down: put away, and the word's screen opened by the same
      // touch, not a touch more, as though the switch were off (the user,
      // 2026-12-15).
      _barsAway();
      _pendingWord?.cancel();
      _pendingWord = Timer(_doubleTapWait, () {
        _pendingWord = null;
        if (mounted) _openWord(ayah, word);
      });
      return;
    }
    _emptyTapped();
  }

  /// The word's screen: its readings and their evidence; the mutashabihat
  /// of a word with none, else its ayah.
  void _openWord(Ayah ayah, int word) {
    final places = widget.settings.showMutashabihat
        ? widget.mutashabihat.placesFor(ayah.surah, ayah.number, word)
        : const <MutashabihPlace>[];
    final hasReadings = widget.variants
        .at(widget.settings.selected, ayah.surah, ayah.number, word)
        .isNotEmpty;
    if (!hasReadings && places.length > 1) {
      _openMutashabihat(places);
      return;
    }
    // A word with nothing to compare opens its ayah: tafsir, recitation.
    if (!hasReadings) {
      _openAyah(ayah, word: word);
      return;
    }
    VariantSheet.show(
      context,
      VariantSheet(
        ayah: ayah,
        word: word,
        surahName: _quran.surah(ayah.surah).nameAr,
        settings: widget.settings,
        variants: widget.variants,
        surahNames: [for (final s in _quran.surahs) s.nameAr],
        nextWords: [
          for (
            var n = ayah.number + 1;
            n <= _quran.surah(ayah.surah).ayahCount && n <= ayah.number + 3;
            n++
          )
            ..._quran.ayah(ayah.surah, n).words,
        ],
        onAyah: () {
          Navigator.of(context).pop();
          _openAyah(ayah, word: word);
        },
        onMutashabihat: places.length > 1
            ? () {
                Navigator.of(context).pop();
                _openMutashabihat(places);
              }
            : null,
      ),
    );
  }

  Future<void> _openMutashabihat(List<MutashabihPlace> places) =>
      MutashabihatSheet.show(
        context,
        places: places,
        quran: _quran,
        onGo: _goToPage,
      );

  /// A touch on the hamesh or where no word is: the bars, and the
  /// recitation from the page's first ayah then (the user, 2026-12-09).
  void _plainTapped() {
    if (_lampAway()) return;
    _touched = null;
    _emptyTapped();
  }

  /// An ayah's circle touched: the ayah after it opened, its recitation.
  void _endTapped(Ayah ayah) {
    if (_swallowWord || _lampAway() || _barsAway()) return;
    final count = _quran.surah(ayah.surah).ayahCount;
    final next = ayah.number < count
        ? _quran.ayah(ayah.surah, ayah.number + 1)
        : ayah.surah < 114
        ? _quran.ayah(ayah.surah + 1, 1)
        : ayah;
    _touched = (next, 0);
    _openAyah(next);
  }

  /// «الاستماع والتفسير»: the ayah of the word last touched on this page,
  /// else the page's first.
  void _openListening() {
    final touched = _touched;
    if (touched != null &&
        _quran.pageOf(touched.$1.surah, touched.$1.number) == _page) {
      _openAyah(touched.$1, word: touched.$2);
      return;
    }
    _openAyah(_quran.page(_page).first);
  }

  /// A touch on the page where no word is: nothing of its own; the wheels
  /// of the surahs and pages come with «الفهرس» alone (the user,
  /// 2026-11-15).
  void _emptyTapped() {
    if (_swallowWord || _barsClosing || _lampAway()) return;
    _pendingWord?.cancel();
    _pendingWord = null;
    // The bars let down or put away, unless a second touch makes it a
    // double one (the user, 2026-12-06); full screen as well (the user,
    // 2026-12-07).
    _pendingChrome?.cancel();
    _pendingChrome = Timer(_doubleTapWait, () {
      _pendingChrome = null;
      if (!mounted) return;
      setState(() {
        _chrome = !_chrome;
        if (!_chrome) {
          _stylesOpen = false;
          _sliderOpen = false;
        }
      });
    });
  }

  /// «السور والصفحات»: the two wheels, right under the pages' bar at the
  /// top, shown and put away with it (the user, 2026-11-15).
  Widget _wheels() =>
      PageNavigator(quran: _quran, page: _page, onGo: _goToPage);

  void _doubleTapped() {
    if (_lampAway()) return;
    _pendingWord?.cancel();
    _pendingWord = null;
    _pendingChrome?.cancel();
    _pendingChrome = null;
    // The second tap's own word, told after this in the same touch.
    _swallowWord = true;
    scheduleMicrotask(() => _swallowWord = false);
    _setFullScreen(!_fullScreen);
  }

  /// The ayah's screen: its recitation and tafsir.
  void _openAyah(Ayah ayah, {int word = 0}) => AyahSheet.show(
    context,
    ayah: ayah,
    quran: _quran,
    settings: widget.settings,
    word: word,
    variants: widget.variants,
  );

  void _goToPage(int page) => _pager.currentState?.jumpTo(_indexOf(page));

  /// «الانتقال إلى المصحف» in the jam': the mushaf at the page read there.
  void _backFromJam(int? page) {
    if (mounted && page != null && page != _page) _goToPage(page);
  }

  /// «تنبيه الاختلافات»: the lamp lights the words that differ from Hafs,
  /// or puts them out.
  void _toggleGlow() => widget.settings.diffAlert =
      widget.settings.diffAlert == null ? DiffAlert.glow : null;

  void _setFullScreen(bool on) {
    SystemChrome.setEnabledSystemUIMode(
      on ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    setState(() => _fullScreen = on);
  }

  @override
  Widget build(BuildContext context) {
    Widget page(int number, {required bool hamesh}) => MushafPage(
      page: number,
      quran: _quran,
      variants: widget.variants,
      mutashabihat: widget.mutashabihat,
      settings: widget.settings,
      onWordTap: _wordTapped,
      onAyahTap: (ayah) => _wordTapped(ayah, 0),
      onAyahWordTap: _wordTapped,
      // The circle of ayah 25: the recitation of 26 at once, no bars (the
      // user, 2026-12-09).
      onAyahEndTap: _endTapped,
      // The hamesh opens nothing of its own: the bars, as anywhere.
      onHameshTap: _plainTapped,
      showHamesh: hamesh,
      onZoomChanged: (z) => setState(() => _zoomed = z),
      // Zoomed in on a word, the page still turns from its side.
      onEdgeTurn: (direction) => _pager.currentState?.turn(direction),
      // Two quick taps: «ملء الشاشة» of the top panel, on or off.
      onDoubleTap: _doubleTapped,
      // The bars down, a note touched only puts them away.
      tapTaken: _barsAway,
      // The riwayat chosen, on the frame: gone between without their panel.
      onShowRiwaya: (id) => widget.settings.displayed = id,
      onPageNumberTap: () {
        if (!_barsAway()) _pickPage();
      },
      // The arrow of the riwayat over the middle of the header in sight.
      onHeaderMiddle: (x) {
        _middles[number] = x;
        if (number == _page) _headerMiddle.value = x;
      },
      // The QCF page fonts draw the Madinah pages only.
      qcf:
          widget.settings.qcfFont &&
          _quran.edition == MushafEdition.madani &&
          QcfFonts.instance.isReady(number),
    );

    final two = _twoPages;
    final book = BookPager(
      key: _pager,
      // Two-page view turns a spread at a time (see _indexOf).
      itemCount: two ? (_quran.pageCount + 1) ~/ 2 : _quran.pageCount,
      initialIndex: _indexOf(_page),
      enabled: !_zoomed,
      revision: (_pagesRevision, _fullScreen, two, _quran.edition),
      // The neighbours built again after the words' swap.
      refreshDelay: widget.settings.wordSwap == WordSwap.none
          ? const Duration(milliseconds: 350)
          : WordSwapper.duration + const Duration(milliseconds: 300),
      onPageChanged: (i) {
        final number = _pageAt(i);
        if (_middles[number] case final x?) _headerMiddle.value = x;
        // The fonts ready by the pages now near, as they are built.
        _fontsNear = _fontsNearOf(number);
        setState(() {
          _page = number;
          _zoomed = false;
        });
        widget.settings.page = number;
        _loadFonts(number);
        _onTurn();
      },
      // An opaque sheet, so a turning page never shows the one beneath.
      itemBuilder: (context, i) => ColoredBox(
        color: MushafColors.paper,
        child: two
            ? Row(
                // The right page (odd) first, as the mushaf lies open.
                textDirection: TextDirection.rtl,
                children: [
                  Expanded(child: page(_pageAt(i), hamesh: false)),
                  const _Spine(),
                  Expanded(
                    child: _pageAt(i) + 1 <= _quran.lastPage
                        ? page(_pageAt(i) + 1, hamesh: false)
                        : const SizedBox(),
                  ),
                ],
              )
            : page(_pageAt(i), hamesh: !_fullScreen),
      ),
    );
    // «الرواة» at the top, the mushaf shorter beneath it.
    final pages = RiwayatPanel(
      settings: widget.settings,
      variants: widget.variants,
      arrowAt: two ? null : _headerMiddle,
      // Its button in the top bar; with the bar folded away, and in full
      // screen, over the page's header, the lamp and the rest beside it.
      open: _riwayatOpen,
      // «الجمع للقراءات العشر»: a screen of its own, at the page read.
      onJam: () => Navigator.of(context)
          .push(
            MaterialPageRoute<int>(
              builder: (_) => JamAdvancedScreen(
                quran: _quran,
                variants: widget.variants,
                page: _page,
                settings: widget.settings,
              ),
            ),
          )
          .then(_backFromJam),
      // «جمع الروايات المختارة»: the same, the riwayat chosen alone.
      onJamSelected: (chosen) => Navigator.of(context)
          .push(
            MaterialPageRoute<int>(
              builder: (_) => JamAdvancedScreen(
                quran: _quran,
                variants: widget.variants,
                page: _page,
                settings: widget.settings,
                riwayat: chosen,
              ),
            ),
          )
          .then(_backFromJam),
      // A touch where no word is (a word's own tap is taken first).
      child: GestureDetector(
        key: const ValueKey('page-empty-tap'),
        behavior: HitTestBehavior.translucent,
        onTap: _plainTapped,
        child: _withHint(book),
      ),
    );

    final indexBar = PageSlider(
      key: const ValueKey('page-slider'),
      quran: _quran,
      page: _page,
      onGo: _goToPage,
    );
    // The bars, folded away: the page has the whole screen, the lamp alone
    // over its frame. A touch where no word is, on the hamesh or the frame,
    // lets them down from the top and up from the bottom, the bar of the
    // surahs over the bottom one; another puts them away (the user,
    // 2026-12-06).
    final topBar = _chromeBar(
      key: const ValueKey('reader-top-bar'),
      children: [
        // «الرئيسية» first in the top bar (the user, 2026-12-07).
        RaisedIcon(
          icon: Icons.home_rounded,
          tooltip: 'الصفحة الرئيسية',
          onTap: () => Navigator.of(context).popUntil((route) => route.isFirst),
        ),

        // Madinah or Shamarly, at the place read.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Raised(
            key: const ValueKey('edition-toggle'),
            radius: 19,
            depth: 0.6,
            tooltip: 'التبديل بين مصحف المدينة والشمرلي',
            onTap: () => _setEdition(
              _edition == MushafEdition.madani
                  ? MushafEdition.shamarly
                  : MushafEdition.madani,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Text(
              _edition == MushafEdition.madani ? 'المدينة' : 'الشمرلي',
              style: TextStyle(
                color: MushafColors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        _RiwayatButton(open: _riwayatOpen),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: _MutashabihatButton(settings: widget.settings),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: _PdfButton(onTap: _exportPdf),
        ),
        PopupMenuButton<MarginLayout>(
          tooltip: 'طريقة العرض',
          initialValue: widget.settings.marginLayout,
          icon: const Icon(Icons.view_sidebar_outlined),
          onSelected: (value) => widget.settings.marginLayout = value,
          itemBuilder: (_) => [
            for (final layout in MarginLayout.values)
              CheckedPopupMenuItem(
                value: layout,
                checked: widget.settings.marginLayout == layout,
                child: Text(layout.labelAr),
              ),
          ],
        ),
        RaisedIcon(
          icon: Icons.search_rounded,
          tooltip: 'بحث',
          onTap: () async {
            final page = await Navigator.of(context).push<int>(
              MaterialPageRoute(builder: (_) => SearchScreen(quran: _quran)),
            );
            if (page != null) _goToPage(page);
          },
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
      ],
    );
    final bottomBar = _chromeBar(
      key: const ValueKey('reader-bottom-bar'),
      children: [
        // «الفهرس»: the wheels of the surahs and the pages over the bar of
        // all the surahs, or put away (the user, 2026-11-15).
        Raised(
          key: const ValueKey('index-icon'),
          radius: 19,
          depth: 0.6,
          color: _sliderOpen ? MushafColors.goldLight : null,
          tooltip: _sliderOpen ? 'إخفاء الفهرس' : 'إظهار الفهرس',
          onTap: _toggleSlider,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.format_list_numbered_rtl_rounded,
                size: 17,
                color: MushafColors.green,
              ),
              const SizedBox(width: 4),
              Text(
                'الفهرس',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: MushafColors.green,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Raised(
          key: const ValueKey('page-pick'),
          color: MushafColors.green,
          radius: 19,
          depth: 0.6,
          tooltip: 'اختر صفحة',
          onTap: _pickPage,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            'ص $_page',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        // «الاستماع والتفسير»: the ayah's screen, a word touched only lets
        // the bars down now (the user, 2026-12-09).
        RaisedIcon(
          key: const ValueKey('listen-tafsir'),
          icon: Icons.play_circle_outline_rounded,
          tooltip: 'الاستماع والتفسير',
          onTap: _openListening,
        ),
        RaisedIcon(
          icon: Icons.format_list_bulleted_rounded,
          tooltip: 'فهرس السور',
          onTap: () async {
            final page = await Navigator.of(context).push<int>(
              MaterialPageRoute(builder: (_) => SurahIndex(quran: _quran)),
            );
            if (page != null) _goToPage(page);
          },
        ),
        // Full screen: the hamesh put away, the page larger; the same bars
        // let down by a touch where no word is (the user, 2026-12-07).
        RaisedIcon(
          key: ValueKey(_fullScreen ? 'exit-full-screen' : 'full-screen'),
          icon: _fullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
          tooltip: _fullScreen ? 'إنهاء ملء الشاشة' : 'ملء الشاشة',
          onTap: () => _setFullScreen(!_fullScreen),
        ),
        if (!_landscape)
          RaisedIcon(
            icon: two
                ? Icons.crop_portrait_rounded
                : Icons.auto_stories_rounded,
            tooltip: two ? 'صفحة واحدة' : 'صفحتان متقابلتان',
            onTap: () {
              setState(() {
                _pager = GlobalKey<BookPagerState>();
                _zoomed = false;
              });
              widget.settings.twoPages = !two;
            },
          ),
        // «شكل المصحف»: its frames and colours on a ring (the user,
        // 2026-11-14).
        RaisedIcon(
          key: const ValueKey('mushaf-style-button'),
          icon: Icons.palette_outlined,
          tooltip: 'شكل المصحف',
          color: _stylesOpen ? MushafColors.gold : null,
          onTap: () => setState(() {
            _stylesOpen = !_stylesOpen;
            // The ring over the page's top: the bars put away.
            if (_stylesOpen) _chrome = false;
          }),
        ),
        // «عرض الأدلة»: the lamp's evidence of the farsh alone at once, or
        // of the usul too (the user, 2026-12-10).
        RaisedIcon(
          key: const ValueKey('evidence-show'),
          icon: Icons.format_quote_rounded,
          tooltip: 'عرض الأدلة',
          onTap: _pickEvidenceShow,
        ),
        // How the changed words move: «انقلاب» always, its menu taken out of
        // the bottom bar (the user, 2026-12-08).
        // The double blink: turns the front camera on or off.
        RaisedIcon(
          icon: widget.settings.blinkToOpen
              ? Icons.remove_red_eye_rounded
              : Icons.visibility_off_outlined,
          tooltip: widget.settings.blinkToOpen
              ? 'إيقاف التقليب بالرمش مرتين'
              : 'التقليب بالرمش مرتين (الكاميرا الأمامية)',
          color: widget.settings.blinkToOpen ? MushafColors.gold : null,
          onTap: () =>
              widget.settings.blinkToOpen = !widget.settings.blinkToOpen,
        ),
        if (widget.settings.blinkToOpen && _blink.isRunning)
          _EyeIndicator(blink: _blink, flash: _blinkFlash),
        const SizedBox(width: 4),
        _side(width: 32, keyed: true),
      ],
    );
    const slide = Duration(milliseconds: 260);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: pages),
            // The looks of the mushaf on a ring over the page's top; a touch
            // outside folds it away and does nothing else (the user,
            // 2026-11-14).
            if (_stylesOpen)
              Positioned.fill(
                child: GestureDetector(
                  key: const ValueKey('mushaf-style-outside'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _stylesOpen = false),
                ),
              ),
            if (_stylesOpen)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Material(
                  color: MushafColors.paper,
                  elevation: 3,
                  child: MushafStyleRing(settings: widget.settings),
                ),
              ),
            // The bars down, a tap anywhere outside them puts them away and
            // does nothing else, its own tap first in the arena; a finger
            // drawn along still turns or scrolls the page (the user,
            // 2026-12-07: in full screen no hamesh is left to touch).
            // «تفعيل الضغط» on: a word opens its screen with the bars down
            // as well, the bars put away by the same touch (the user,
            // 2026-12-15).
            if (_chrome && !widget.settings.wordTapOpens)
              Positioned.fill(
                // The finger down with the bars open, whoever is told of the
                // touch afterwards: no word, ayah or note opens from it (the
                // user, 2026-12-08).
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (_) {
                    _barsClosingTimer?.cancel();
                    _barsClosing = true;
                  },
                  onPointerUp: (_) {
                    _barsClosingTimer?.cancel();
                    _barsClosingTimer = Timer(
                      const Duration(milliseconds: 400),
                      () => _barsClosing = false,
                    );
                  },
                  child: GestureDetector(
                    key: const ValueKey('reader-bars-outside'),
                    behavior: HitTestBehavior.translucent,
                    onTap: () {
                      if (_chrome) _closeBars();
                    },
                  ),
                ),
              ),
            // Let down from the top.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !_chrome,
                child: AnimatedSlide(
                  offset: _chrome ? Offset.zero : const Offset(0, -1.3),
                  duration: slide,
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _chrome ? 1 : 0,
                    duration: slide,
                    child: topBar,
                  ),
                ),
              ),
            ),
            // Up from the bottom: the bar of all the surahs over the bar of
            // the index, the page and the rest.
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !_chrome,
                child: AnimatedSlide(
                  offset: _chrome ? Offset.zero : const Offset(0, 1.1),
                  duration: slide,
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _chrome ? 1 : 0,
                    duration: slide,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_sliderOpen)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                            child: _wheels(),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Material(
                            color: MushafColors.page.withAlpha(248),
                            elevation: 3,
                            shadowColor: Colors.black26,
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: indexBar,
                            ),
                          ),
                        ),
                        bottomBar,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The bars let down by a touch where no word is (the user, 2026-12-06).
  bool _chrome = false;

  /// The touch where no word is waits for a second one: two make the page
  /// full screen, not the bars.
  Timer? _pendingChrome;

  /// A bar of the reader: raised, its buttons in a row that scrolls on a
  /// narrow phone.
  Widget _chromeBar({required Key key, required List<Widget> children}) =>
      Padding(
        key: key,
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
        child: Raised(
          radius: 26,
          depth: 0.8,
          color: MushafColors.page,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: SizedBox(
            height: 40,
            child: Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(mainAxisSize: MainAxisSize.min, children: children),
              ),
            ),
          ),
        ),
      );

  /// «عرض الأدلة»: the lamp's evidence of the farsh alone at once, an asl's
  /// behind «عرض الدليل»; or of the usul too (the user, 2026-12-10).
  Future<void> _pickEvidenceShow() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: MushafColors.paper,
    builder: (context) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: widget.settings,
          builder: (context, _) {
            final now = widget.settings.evidenceShow;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'عرض الأدلة في المصباح',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: MushafColors.green,
                    ),
                  ),
                ),
                for (final (show, hint) in const [
                  (
                    EvidenceShow.farsh,
                    'عرض أدلة الفرش فقط عند مرور المصباح على الكلمة',
                  ),
                  (
                    EvidenceShow.all,
                    'عرض أدلة الفرش والأصول عند مرور المصباح على الكلمة',
                  ),
                ])
                  ListTile(
                    key: ValueKey('evidence-show:${show.name}'),
                    leading: Icon(
                      show == now
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: show == now ? MushafColors.gold : null,
                    ),
                    title: Text(
                      show.labelAr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(hint),
                    onTap: () {
                      widget.settings.evidenceShow = show;
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );

  /// «تصدير PDF»: the page in sight, its surah, or the whole mushaf, as
  /// shown: the riwaya shown and the hamesh of those chosen.
  Future<void> _exportPdf() async {
    final scope = await showModalBottomSheet<PdfScope>(
      context: context,
      backgroundColor: MushafColors.paper,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'تصدير المصحف إلى PDF بالرواية المعروضة وهامش الرواة المختارين',
                  textAlign: TextAlign.center,
                ),
              ),
              for (final (scope, label, icon) in const [
                (PdfScope.page, 'الصفحة الحالية', Icons.description_outlined),
                (PdfScope.surah, 'السورة', Icons.menu_book_outlined),
                (PdfScope.mushaf, 'المصحف كاملًا', Icons.auto_stories_outlined),
              ])
                ListTile(
                  key: ValueKey('pdf-${scope.name}'),
                  leading: Icon(icon, color: MushafColors.green),
                  title: Text(label),
                  onTap: () => Navigator.of(context).pop(scope),
                ),
            ],
          ),
        ),
      ),
    );
    if (scope == null || !mounted) return;
    // How it is printed: the bayts with it or not, and whose farsh; all
    // on the page small (the user, 2026-12-19).
    var printStyle = PrintStyle.small;
    var farshShow = FarshShow.all;
    final chosen = await showModalBottomSheet<(PrintStyle, FarshShow)>(
      context: context,
      backgroundColor: MushafColors.paper,
      isScrollControlled: true,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: StatefulBuilder(
            builder: (context, setSheet) => SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('طريقة الطباعة', textAlign: TextAlign.center),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'الأدلة',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  RadioGroup<PrintStyle>(
                    groupValue: printStyle,
                    onChanged: (v) => setSheet(() => printStyle = v!),
                    child: Column(
                      children: [
                        for (final style in const [
                          PrintStyle.small,
                          PrintStyle.farsh,
                          PrintStyle.evidence,
                        ])
                          RadioListTile<PrintStyle>(
                            key: ValueKey('pdf-style-${style.name}'),
                            value: style,
                            activeColor: MushafColors.green,
                            title: Text(style.labelAr),
                          ),
                      ],
                    ),
                  ),
                  const Divider(),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'الفرش',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  RadioGroup<FarshShow>(
                    groupValue: farshShow,
                    onChanged: (v) => setSheet(() => farshShow = v!),
                    child: Column(
                      children: [
                        for (final (show, label) in const [
                          (FarshShow.all, 'عرض فرش جميع الروايات المختارة'),
                          (FarshShow.hamesh, 'عرض المخالف فقط'),
                        ])
                          RadioListTile<FarshShow>(
                            key: ValueKey('pdf-farsh-${show.name}'),
                            value: show,
                            activeColor: MushafColors.green,
                            title: Text(label),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: FilledButton(
                      key: const ValueKey('pdf-print'),
                      style: FilledButton.styleFrom(
                        backgroundColor: MushafColors.green,
                      ),
                      onPressed: () =>
                          Navigator.of(context).pop((printStyle, farshShow)),
                      child: const Text('طباعة'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    final (style, farsh) = chosen;
    await PdfExport.export(
      context,
      pages: PdfExport.pagesOf(_quran, _page, scope),
      title: PdfExport.titleOf(widget.settings, _quran, _page, scope),
      quran: _quran,
      variants: widget.variants,
      mutashabihat: widget.mutashabihat,
      settings: widget.settings,
      style: style,
      farsh: farsh,
    );
  }

  /// The small icon of the side of the mushaf the page lies on: off for
  /// now (the user, 2026-11-12), its two pictures after every turn a cost
  /// to weak phones. True brings it back.
  static const showMushafSide = true;

  /// The small icon of the side of the mushaf the page lies on.
  Widget _side({required double width, required bool keyed, double? height}) =>
      _twoPages || _turning || !showMushafSide
      ? const SizedBox()
      : Tooltip(
          message: _quran.isRightPage(_page)
              ? 'الصفحة في يمين المصحف'
              : 'الصفحة في يسار المصحف',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _showSide(fly: true),
            child: OpenMushafView(
              key: keyed ? _sideIcon : null,
              right: _quran.isRightPage(_page),
              width: width,
              height: height,
              current: _currentPicture,
              facing: _facingPicture,
            ),
          ),
        );

  /// The pages' bar let up, or put away.
  void _toggleSlider() {
    setState(() => _sliderOpen = !_sliderOpen);
    // Let down where the riwayat come down: they go up.
    if (_sliderOpen) _riwayatOpen.value = false;
  }

  /// The page area with the right / left hint flying to the top bar.
  Widget _withHint(Widget pages) => Stack(
    key: _hintArea,
    children: [
      Positioned.fill(child: pages),
      // The lamp over the page, dragged on any word as «الكشاف» was, which
      // it took the place of (the user, 2026-11-27).
      Positioned.fill(
        child: Lamp(
          settings: widget.settings,
          showing: _lampShowing,
          onTap: _toggleGlow,
          onLongPress: () => LampSettingsScreen.open(
            context,
            settings: widget.settings,
            variants: widget.variants,
            quran: _quran,
          ),
          panelFor: (ayah, word) => flashlightPanel(
            ayah: ayah,
            word: word,
            quran: _quran,
            variants: widget.variants,
            settings: widget.settings,
            // A word in the panel opens no screen (the user, 2026-12-08).
            onWordTap: (_, _) {},
          ),
        ),
      ),
      // What the last eye gesture did.
      Positioned(
        left: 0,
        right: 0,
        bottom: 24,
        child: IgnorePointer(
          child: Center(
            child: AnimatedOpacity(
              opacity: _gestureLabel == null ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: MushafColors.green.withAlpha(220),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.visibility, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      _gestureLabel ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      if (_hint.isAnimating)
        Positioned.fill(
          child: PageSideHint(
            page: _page,
            right: _quran.isRightPage(_page),
            progress: _hint.value,
            current: _currentPicture,
            facing: _facingPicture,
            // Just under the small icon beside the lamp.
            target: _hintTarget(),
          ),
        ),
    ],
  );

  /// Where the small icon of the page's side is, over the page area, as
  /// laid out last.
  Alignment _hintTarget() {
    final icon = _sideIcon.currentContext?.findRenderObject();
    final area = _hintArea.currentContext?.findRenderObject();
    if (icon is! RenderBox ||
        area is! RenderBox ||
        !icon.hasSize ||
        !area.hasSize ||
        !icon.attached ||
        !area.attached) {
      return const Alignment(0, -1.04);
    }
    final at = area.globalToLocal(
      icon.localToGlobal(icon.size.bottomCenter(Offset.zero)),
    );
    return Alignment(
      at.dx / area.size.width * 2 - 1,
      at.dy / area.size.height * 2 - 1,
    );
  }

  /// Small dialog to go to any page.
  Future<void> _pickPage() async {
    var value = _page.toDouble();
    // The page's number written, then «انتقال» (the user, 2026-12-15).
    final typed = TextEditingController();
    int? typedPage() {
      final digits = typed.text.trim().replaceAllMapped(
        RegExp('[٠-٩۰-۹]'),
        (m) =>
            '${'٠١٢٣٤٥٦٧٨٩'.contains(m[0]!) ? '٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!) : '۰۱۲۳۴۵۶۷۸۹'.indexOf(m[0]!)}',
      );
      final n = int.tryParse(digits);
      return n != null && n >= _quran.firstPage && n <= _quran.lastPage
          ? n
          : null;
    }

    final page = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) {
          final first = _quran.page(value.round()).first;
          return AlertDialog(
            title: Text(
              'صفحة ${value.round()} • سورة ${_quran.surah(first.surah).nameAr}',
              style: TextStyle(color: MushafColors.green, fontSize: 18),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Slider(
                  min: _quran.firstPage.toDouble(),
                  max: _quran.lastPage.toDouble(),
                  divisions: _quran.pageCount - 1,
                  value: value,
                  label: '${value.round()}',
                  onChanged: (v) => setDialog(() => value = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('page-number-field'),
                        controller: typed,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        textInputAction: TextInputAction.go,
                        decoration: InputDecoration(
                          labelText: 'رقم الصفحة',
                          hintText: '${_quran.firstPage} - ${_quran.lastPage}',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (_) => setDialog(() {
                          final n = typedPage();
                          if (n != null) value = n.toDouble();
                        }),
                        onSubmitted: (_) {
                          final n = typedPage();
                          if (n != null) Navigator.of(context).pop(n);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      key: const ValueKey('page-number-go'),
                      onPressed: typedPage() == null
                          ? null
                          : () => Navigator.of(context).pop(typedPage()),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('انتقال'),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(value.round()),
                child: const Text('اذهب'),
              ),
            ],
          );
        },
      ),
    );
    // After the dialog has gone, its field no longer shown.
    Future<void>.delayed(const Duration(seconds: 1), typed.dispose);
    if (page != null) _goToPage(page);
  }
}

/// The fold between two facing pages.
class _Spine extends StatelessWidget {
  const _Spine();

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          Colors.black.withAlpha(10),
          Colors.black.withAlpha(90),
          Colors.black.withAlpha(10),
        ],
      ),
    ),
  );
}

/// What the front camera sees of the eyes, live: no face (grey), eyes open
/// (green) or closed (gold); it beats at every blink and grows when a double
/// blink turns the page. So the reader sees at once whether it follows them.
class _EyeIndicator extends StatelessWidget {
  const _EyeIndicator({required this.blink, required this.flash});

  final BlinkDetector blink;

  /// A double blink was just recognised.
  final bool flash;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: blink.blinks,
      builder: (context, count, _) => ValueListenableBuilder<EyeState>(
        valueListenable: blink.eyes,
        builder: (context, eyes, _) {
          final (icon, color, tip) = switch (eyes) {
            EyeState.noFace => (
              Icons.face_retouching_off_rounded,
              MushafColors.frame,
              'لا تظهر عيناك للكاميرا الأمامية: قرّب وجهك وأضئ المكان',
            ),
            EyeState.open => (
              Icons.visibility_rounded,
              MushafColors.green,
              'الكاميرا ترى عينيك: ارمش مرتين للصفحة التالية',
            ),
            EyeState.closed => (
              Icons.visibility_off_rounded,
              MushafColors.gold,
              'عيناك مغمضتان',
            ),
          };
          return Tooltip(
            message: tip,
            child: TweenAnimationBuilder<double>(
              // Restarts at each blink: a short beat.
              key: ValueKey(count),
              tween: Tween(begin: count == 0 ? 1 : 1.35, end: 1),
              duration: const Duration(milliseconds: 250),
              builder: (context, beat, child) =>
                  Transform.scale(scale: flash ? 1.5 : beat, child: child),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(icon, size: 22, color: color),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Beside «الرواة»: the button of the mutashabihat (the lamp left it for
/// the page, the user, 2026-11-27).
/// «تصدير PDF» beside «الرواة»: a round button as the mutashabihat's.
class _PdfButton extends StatelessWidget {
  const _PdfButton({required this.onTap});

  final VoidCallback onTap;
  static const small = false;

  @override
  Widget build(BuildContext context) {
    final size = small ? 22.0 : 30.0;
    final colour = MushafColors.green;
    return Tooltip(
      triggerMode: TooltipTriggerMode.manual,
      message: 'تصدير PDF',
      child: GestureDetector(
        key: const ValueKey('pdf-export'),
        onTap: onTap,
        child: Opacity(
          opacity: .75,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colour.withAlpha(35),
              border: Border.all(color: colour.withAlpha(150)),
            ),
            child: Icon(
              Icons.picture_as_pdf_outlined,
              size: small ? 13 : 17,
              color: colour,
            ),
          ),
        ),
      ),
    );
  }
}

class _MutashabihatButton extends StatelessWidget {
  const _MutashabihatButton({required this.settings});

  final ReaderSettings settings;

  static const small = false;

  double get _size => small ? 22 : 30;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => _mutashabihat(),
  );

  Widget _mutashabihat() {
    final on = settings.showMutashabihat;
    final colour = on ? MushafColors.gold : MushafColors.green;
    return Tooltip(
      triggerMode: TooltipTriggerMode.manual,
      message: on ? 'إخفاء تظليل المتشابهات' : 'إظهار تظليل المتشابهات',
      child: GestureDetector(
        key: const ValueKey('mutashabihat-toggle'),
        onTap: () => settings.showMutashabihat = !on,
        child: Opacity(
          opacity: on ? .9 : .65,
          child: Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colour.withAlpha(on ? 70 : 35),
              border: Border.all(color: colour.withAlpha(150)),
            ),
            // Two pages alike, one over the other.
            child: Icon(
              on ? Icons.difference_rounded : Icons.difference_outlined,
              size: small ? 13 : 17,
              color: colour,
            ),
          ),
        ),
      ),
    );
  }
}
