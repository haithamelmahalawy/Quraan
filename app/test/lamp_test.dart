import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/mutashabihat_repository.dart';
import 'package:qiraat_mushaf/data/quran_repository.dart';
import 'package:qiraat_mushaf/data/variant_repository.dart';
import 'package:qiraat_mushaf/state/reader_settings.dart';
import 'package:qiraat_mushaf/ui/lamp.dart';
import 'package:qiraat_mushaf/ui/mushaf_page.dart';
import 'package:qiraat_mushaf/ui/reader_screen.dart';
import 'package:qiraat_mushaf/ui/theme.dart';
import 'package:qiraat_mushaf/ui/variant_sheet.dart';

/// The lamp, dragged over a word read otherwise as «الكشاف» was, shows its
/// panel of every chosen riwaya's difference (the user, 2026-11-26, 27).
void main() {
  modes();
  ten();
  alike();
  joined();
  testWidgets('the lamp over a differing word', (t) async {
    late Mushafs mushafs;
    late VariantRepository variants;
    late MutashabihatRepository mut;
    await t.runAsync(() async {
      await (FontLoader(
        'Hafs',
      )..addFont(rootBundle.load('assets/fonts/hafs.18.ttf'))).load();
      mushafs = await Mushafs.load();
      variants = await VariantRepository.discover();
      mut = await MutashabihatRepository.load();
      await variants.ensureLoaded(['khallad', 'ibn_dhakwan']);
    });
    t.view.physicalSize = const Size(412, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = ReaderSettings.memory(selected: {'khallad', 'ibn_dhakwan'})
      ..page = 3;
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(MushafPalette.light),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: ReaderScreen(
            mushafs: mushafs,
            variants: variants,
            mutashabihat: mut,
            settings: s,
          ),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    final lamp = find.byKey(const ValueKey('glow-lamp'));
    expect(lamp, findsOneWidget);
    expect(find.byKey(const ValueKey('lamp-panel')), findsNothing);
    // «يَكۡذِبُونَ» (البقرة ١٠): Khallad and Ibn Dhakwan read it otherwise.
    final word = find.byWidgetPredicate(
      (w) =>
          w is MetaData &&
          w.metaData is WordTag &&
          (w.metaData as WordTag).ayah.number == 10 &&
          (w.metaData as WordTag).word == 11,
    );
    // The page's word first; its note in the hamesh tagged too (2026-12-15).
    expect(word, findsWidgets);
    final target = t.getCenter(word.first);
    final from = t.getCenter(lamp);
    // The lamp held is its body; the beam above it.
    final gesture = await t.startGesture(from);
    // In small steps, as a finger moves, toward where the beam's lowest light
    // (at the lens) is on the word: any part of the beam lights it (the
    // user, 2026-11-26).
    for (var i = 0; i < 120; i++) {
      final at = t.getTopLeft(lamp);
      // The light's tip, above the body held.
      final tip = at + const Offset(Lamp.width / 2, 1 - Lamp.beamHeight);
      final left = target - tip;
      if (left.distance < 1) break;
      await gesture.moveBy(
        left.distance > 12 ? left / left.distance * 12 : left,
      );
      await t.pump();
    }
    await gesture.up();
    await t.pump();
    expect(find.byKey(const ValueKey('lamp-panel')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('lamp-panel')),
        matching: find.textContaining('ابن ذكوان'),
      ),
      findsOneWidget,
    );
    // Its words made larger and smaller again (the user, 2026-12-01).
    double zoom() => MediaQuery.textScalerOf(
      t.element(find.byKey(const ValueKey('lamp-panel-words'))),
    ).scale(1);
    expect(zoom(), 1);
    await t.tap(find.byKey(const ValueKey('lamp-zoom-in')));
    await t.pump();
    expect(zoom(), 1.25);
    await t.tap(find.byKey(const ValueKey('lamp-zoom-out')));
    await t.pump();
    expect(zoom(), 1);
    // «الإبلاغ عن خطأ» on the panel's left: the reader's words asked for
    // before sending (the user, 2026-12-01).
    final report = find.byKey(const ValueKey('report-error'));
    expect(report, findsOneWidget);
    expect(
      t.getCenter(report).dx,
      lessThan(t.getCenter(find.byKey(const ValueKey('lamp-panel'))).dx),
    );
    await t.tap(report);
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('report-text')), findsOneWidget);
    expect(find.byKey(const ValueKey('report-send')), findsOneWidget);
    await t.tap(find.text('إلغاء'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('report-text')), findsNothing);
    // A touch on the panel, its words too, opens no screen; one on the page
    // outside it only puts it away (the user, 2026-12-08).
    final panelWord = find.descendant(
      of: find.byKey(const ValueKey('lamp-panel-words')),
      matching: find.byType(RichText),
    );
    await t.tap(panelWord.first, warnIfMissed: false);
    await t.tap(find.byKey(const ValueKey('lamp-panel')));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(VariantSheet), findsNothing);
    expect(find.byKey(const ValueKey('lamp-panel')), findsOneWidget);
    final panelBox = t.getRect(find.byKey(const ValueKey('lamp-panel')));
    final outside = panelBox.top > 450
        ? Offset(206, panelBox.top - 40)
        : Offset(206, panelBox.bottom + 40);
    await t.tapAt(outside);
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(VariantSheet), findsNothing);
    expect(find.byKey(const ValueKey('lamp-panel')), findsNothing);
    // Off the word, to the page's top: put away at once (the user,
    // 2026-11-26).
    final off = await t.startGesture(t.getCenter(lamp));
    for (var i = 0; i < 40; i++) {
      await off.moveBy(const Offset(0, -20));
      await t.pump();
    }
    await off.up();
    await t.pump();
    expect(find.byKey(const ValueKey('lamp-panel')), findsNothing);
    // A tap: the words that differ glow, its rays drawn; again: out.
    await t.tap(lamp);
    await t.pump();
    expect(s.diffAlert, DiffAlert.glow);
    expect(find.byKey(const ValueKey('glow-rays')), findsOneWidget);
    await t.tap(lamp);
    await t.pump();
    expect(s.diffAlert, isNull);
    // Held: its settings, the usul on the right, the ways on the left, the
    // chosen one kept (the user, 2026-11-27).
    await t.longPress(lamp);
    for (var i = 0; i < 30; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    final usul = t.getRect(find.text('الأصول'));
    final ways = t.getRect(find.text('طريقة العرض'));
    expect(usul.center.dx, greaterThan(ways.center.dx));
    expect(find.byType(SwitchListTile), findsWidgets);
    for (final mode in FlashMode.values) {
      expect(find.byKey(ValueKey('flash-mode:${mode.name}')), findsOneWidget);
    }
    await t.tap(find.byKey(const ValueKey('flash-mode:shown')));
    await t.pump();
    expect(s.flashMode, FlashMode.shown);
    expect(t.takeException(), isNull);
  });
}

/// The flashlight's modes: «يَكۡذِبُونَ» (البقرة ١٠), Hafs shown, Ibn Dhakwan's
/// farsh: nothing of the shown alone, the hamesh's with all and the hamesh
/// (the user, 2026-11-26).
void modes() {
  test('the modes filter the panel', () async {
    final mushafs = await Mushafs.load();
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['khallad', 'ibn_dhakwan']);
    final quran = mushafs.of(MushafEdition.madani);
    final s = ReaderSettings.memory(selected: {'khallad', 'ibn_dhakwan'});
    Widget? panel(FlashMode mode) {
      s.flashMode = mode;
      return flashlightPanel(
        ayah: quran.ayah(2, 10),
        word: 11,
        quran: quran,
        variants: variants,
        settings: s,
        onWordTap: (_, _) {},
      );
    }

    expect(panel(FlashMode.all), isNotNull);
    expect(panel(FlashMode.hamesh), isNotNull);
    expect(panel(FlashMode.shown), isNull);
  });
}

/// «العشر»: every riwaya of the ten, chosen or not (the user, 2026-11-26).
void ten() {
  testWidgets('«العشر» tells the readers not chosen', (t) async {
    late Mushafs mushafs;
    late VariantRepository variants;
    await t.runAsync(() async {
      await (FontLoader(
        'Hafs',
      )..addFont(rootBundle.load('assets/fonts/hafs.18.ttf'))).load();
      mushafs = await Mushafs.load();
      variants = await VariantRepository.discover();
      await variants.ensureLoaded(variants.available);
    });
    final quran = mushafs.of(MushafEdition.madani);
    final s = ReaderSettings.memory(selected: {'khallad', 'ibn_dhakwan'})
      ..flashMode = FlashMode.ten;
    final panel = flashlightPanel(
      ayah: quran.ayah(2, 10),
      word: 11,
      quran: quran,
      variants: variants,
      settings: s,
      onWordTap: (_, _) {},
    );
    expect(panel, isNotNull);
    await t.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Material(child: SingleChildScrollView(child: panel)),
        ),
      ),
    );
    // Nafi', Ibn Kathir and the others, not chosen, read «يُكَذِّبُونَ»,
    // grouped by their qari.
    expect(find.textContaining('نافع', findRichText: true), findsWidgets);
    // The chosen ones left as they were.
    expect(s.selected, {'khallad', 'ibn_dhakwan'});
    // «وَهُوَ» (البقرة ٢٩): those who read as the page too, Hafs's or al-Susi's
    // shown (the user, 2026-11-26).
    for (final shown in [null, 'susi']) {
      s.displayed = shown;
      await t.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Material(
              child: SingleChildScrollView(
                child: flashlightPanel(
                  ayah: quran.ayah(2, 29),
                  word: 15,
                  quran: quran,
                  variants: variants,
                  settings: s,
                  onWordTap: (_, _) {},
                )!,
              ),
            ),
          ),
        ),
      );
      for (final reader in ['قالون', 'ورش', 'الكسائي', 'حمزة']) {
        expect(
          find.textContaining(reader, findRichText: true),
          findsWidgets,
          reason: '$shown $reader',
        );
      }
    }
  });
}

/// «الكل» and «عرض الفرش للكل»: the chosen readers who read as the page told
/// beside those who read otherwise, «مَٰلِكِ» (الفاتحة ٤) for Hafs and al-Kisa'i
/// beside «مَلِكِ» for Warsh (the user, 2026-12-01).
void alike() {
  testWidgets('«الكل» tells the chosen who read as the page', (t) async {
    late Mushafs mushafs;
    late VariantRepository variants;
    await t.runAsync(() async {
      await (FontLoader(
        'Hafs',
      )..addFont(rootBundle.load('assets/fonts/hafs.18.ttf'))).load();
      mushafs = await Mushafs.load();
      variants = await VariantRepository.discover();
      await variants.ensureLoaded(['warsh', 'duri_kisai']);
    });
    final quran = mushafs.of(MushafEdition.madani);
    final s = ReaderSettings.memory(selected: {'warsh', 'duri_kisai'})
      ..flashMode = FlashMode.all;
    await t.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Material(
            child: SingleChildScrollView(
              child: flashlightPanel(
                ayah: quran.ayah(1, 4),
                word: 0,
                quran: quran,
                variants: variants,
                settings: s,
                onWordTap: (_, _) {},
              )!,
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('ورش', findRichText: true), findsWidgets);
    expect(find.textContaining('الكسائي', findRichText: true), findsWidgets);
    expect(find.textContaining('كقراءة حفص', findRichText: true), findsWidgets);

    // The hamesh, «عرض الفرش للكل»: al-Kisa'i's and Hafs's «مَٰلِكِ» told too.
    s.farshShow = FarshShow.all;
    final page = quran.ayah(1, 4);
    final e = withAlike(
      HameshEntry(page, 0, page.words[0], Colors.black, [
        ...variants
            .at({'warsh'}, 1, 4, 0)
            .where((v) => v.word == 0 && v.inHamesh),
      ]),
      variants,
      s,
      withHafs: true,
    );
    expect(
      e.readings.map((v) => v.riwayaId),
      containsAll(['warsh', 'duri_kisai', 'hafs']),
    );
    // With al-Kisa'i, Hafs's row «كقراءة حفص»; alone, bare (the user,
    // 2026-12-01).
    expect(
      e.readings.where((v) => v.riwayaId == 'hafs').single.description,
      'كقراءة حفص',
    );
    final alone = withAlike(
      HameshEntry(page, 0, page.words[0], Colors.black, [
        ...variants
            .at({'warsh'}, 1, 4, 0)
            .where((v) => v.word == 0 && v.inHamesh),
      ]),
      variants,
      ReaderSettings.memory(selected: {'warsh'}),
      withHafs: true,
    );
    expect(
      alone.readings.where((v) => v.riwayaId == 'hafs').single.description,
      isEmpty,
    );
  });
}

/// «وَٱلۡعَيۡنَ - وَٱلۡأَنفَ - وَٱلۡأُذُنَ بِٱلۡأُذُنِ - وَٱلسِّنَّ - وَٱلۡجُرُوحَ» (المائدة
/// ٤٥): the lamp over any of them tells the row whole, and the usul of its
/// own word alone, not the sakt of بِٱلۡأُذُنِ before وَٱلسِّنَّ (the user,
/// 2027-01-01).
void joined() {
  testWidgets('the lamp over a joined place tells the row', (t) async {
    late Mushafs mushafs;
    late VariantRepository variants;
    await t.runAsync(() async {
      await (FontLoader(
        'Hafs',
      )..addFont(rootBundle.load('assets/fonts/hafs.18.ttf'))).load();
      mushafs = await Mushafs.load();
      variants = await VariantRepository.discover();
      await variants.ensureLoaded(variants.available);
    });
    final quran = mushafs.of(MushafEdition.madani);
    final s = ReaderSettings.memory(selected: {'khallad'})
      ..flashMode = FlashMode.ten;
    for (final (word, sakt) in [
      (6, false),
      (10, true),
      (12, false),
      (14, false),
    ]) {
      final panel = flashlightPanel(
        ayah: quran.ayah(5, 45),
        word: word,
        quran: quran,
        variants: variants,
        settings: s,
        onWordTap: (_, _) {},
      );
      expect(panel, isNotNull, reason: '$word');
      await t.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Material(child: SingleChildScrollView(child: panel)),
          ),
        ),
      );
      expect(
        find.textContaining('والجروح بضم الحاء', findRichText: true),
        findsWidgets,
        reason: '$word',
      );
      expect(
        find.textContaining('السكت على لام التعريف', findRichText: true),
        sakt ? findsWidgets : findsNothing,
        reason: '$word',
      );
    }
  });
}
