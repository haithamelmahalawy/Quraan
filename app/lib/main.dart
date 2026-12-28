import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/mutashabihat_repository.dart';
import 'data/page_link.dart';
import 'data/quran_repository.dart';
import 'data/variant_repository.dart';
import 'state/reader_settings.dart';
import 'services/audio_library.dart';
import 'services/ayah_player.dart';
import 'ui/ayah_sheet.dart';
import 'ui/home_screen.dart';
import 'services/error_report.dart';
import 'ui/intro_screen.dart';
import 'ui/reader_screen.dart';
import 'ui/recitation_player.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  final (mushafs, variants, mutashabihat, settings, _) = await (
    Mushafs.load(),
    VariantRepository.discover(),
    MutashabihatRepository.load(),
    ReaderSettings.load(),
    AudioLibrary.instance.init(),
  ).wait;
  // A recitation kept on the device plays from it, with no connection.
  AyahPlayer.instance.clipUri = AudioLibrary.instance.clipUri;
  runApp(
    QiraatApp(
      mushafs: mushafs,
      variants: variants,
      mutashabihat: mutashabihat,
      settings: settings,
      intro: true,
    ),
  );
}

class QiraatApp extends StatefulWidget {
  const QiraatApp({
    super.key,
    required this.mushafs,
    required this.variants,
    required this.mutashabihat,
    required this.settings,
    this.player,
    this.intro = false,
  });

  final Mushafs mushafs;
  final VariantRepository variants;
  final MutashabihatRepository mutashabihat;
  final ReaderSettings settings;
  final AyahPlayer? player;

  /// The opening first, «يَٰيَحۡيَىٰ خُذِ ٱلۡكِتَٰبَ بِقُوَّةٖۖ», then the start page.
  final bool intro;

  @override
  State<QiraatApp> createState() => _QiraatAppState();
}

class _QiraatAppState extends State<QiraatApp> {
  final _navigator = GlobalKey<NavigatorState>();
  bool _openingPlayer = false;
  AyahPlayer get _player => widget.player ?? AyahPlayer.instance;

  Future<void> _openRecitation() async {
    final current = _player.current;
    final context = _navigator.currentState?.overlay?.context;
    if (current == null || context == null || _openingPlayer) return;
    _openingPlayer = true;
    try {
      final quran = widget.mushafs.of(widget.settings.edition);
      await AyahSheet.show(
        context,
        ayah: quran.ayah(current.surah, current.ayah),
        word: _player.currentWord,
        quran: quran,
        variants: widget.variants,
        settings: widget.settings,
        player: _player,
      );
    } finally {
      _openingPlayer = false;
    }
  }

  /// The printed page's code (the user, 2026-12-28): the app opened by it, or
  /// open when it is scanned.
  static const _links = MethodChannel('qiraat/link');

  @override
  void initState() {
    super.initState();
    _links.setMethodCallHandler((call) async {
      if (call.method == 'open') _openLink(call.arguments as String?);
    });
    _links.invokeMethod<String>('initial').then(_openLink, onError: (_) {});
  }

  /// «khudh://p/3?r=hafs,warsh»: page 3 of the Madinah mushaf, the readers
  /// printed chosen, shown as Hafs, its farsh and usul with it.
  void _openLink(String? link) {
    final page = PageLink.parse(link);
    if (page == null) return;
    final readers = page.readers
        .where(widget.variants.available.contains)
        .toSet();
    final settings = widget.settings;
    if (readers.isNotEmpty) settings.setSelected(readers);
    settings.displayed = null;
    settings.openEdition(MushafEdition.madani, page.page);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigator.currentState?.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => _home()),
        (_) => false,
      );
      _navigator.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => ReaderScreen(
            mushafs: widget.mushafs,
            variants: widget.variants,
            mutashabihat: widget.mutashabihat,
            settings: settings,
          ),
        ),
      );
    });
  }

  Widget _home() => HomeScreen(
    mushafs: widget.mushafs,
    variants: widget.variants,
    mutashabihat: widget.mutashabihat,
    settings: widget.settings,
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) => MaterialApp(
        navigatorKey: _navigator,
        title: 'مصحف القراءات العشر',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(
          MushafStyle.named(widget.settings.mushafStyle)
              .on(MushafPalette.light),
        ),
        darkTheme: buildTheme(MushafPalette.dark),
        themeMode: widget.settings.themeMode,
        // The mushaf colours follow the theme and the look picked; the tree
        // is rebuilt when they change so every page, frame and sheet
        // repaints with them.
        builder: (context, child) {
          final brightness = Theme.of(context).brightness;
          final style = MushafStyle.named(widget.settings.mushafStyle);
          MushafColors.use(brightness, style);
          // The whole screen, taken for «الإبلاغ عن خطأ».
          return RepaintBoundary(
            key: ErrorReport.screenKey,
            child: KeyedSubtree(
              // By the brightness alone: a new look repaints the reader
              // through its settings, its screens kept.
              key: ValueKey(brightness),
              child: RecitationPlayerHost(
                player: _player,
                quran: widget.mushafs.of(widget.settings.edition),
                onOpen: _openRecitation,
                child: child!,
              ),
            ),
          );
        },
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: widget.intro
            ? IntroScreen(
                next: (_) => _home(),
                mushafs: widget.mushafs,
                variants: widget.variants,
                mutashabihat: widget.mutashabihat,
                settings: widget.settings,
              )
            : _home(),
      ),
    );
  }
}
