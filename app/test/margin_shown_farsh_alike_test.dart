import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/kharouf.dart';
import 'package:qiraat_mushaf/data/manzumat.dart';
import 'package:qiraat_mushaf/data/mutashabihat_repository.dart';
import 'package:qiraat_mushaf/data/quran_repository.dart';
import 'package:qiraat_mushaf/data/variant_repository.dart';
import 'package:qiraat_mushaf/state/reader_settings.dart';
import 'package:qiraat_mushaf/ui/mushaf_page.dart';
import 'package:qiraat_mushaf/ui/theme.dart';

/// «عرض الفرش للكل»: «لِفِتۡيَتِهِ» (يوسف ٦٢) told for Abu 'Amr whichever of
/// his two riwayat is shown, though both read it alike (the user, 2026-12-02).
void main() {
  for (final shown in ['susi', 'duri_abuamr']) {
    testWidgets('لفتيته with $shown shown', (t) async {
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
        await variants.ensureLoaded(['susi', 'duri_abuamr']);
        await Manzumat.load();
        await Kharouf.load();
      });
      t.view.physicalSize = const Size(900, 1300);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final s =
          ReaderSettings.memory(
              selected: {'susi', 'duri_abuamr'},
              mode: DisplayMode.replace,
            )
            ..displayed = shown
            ..farshShow = FarshShow.all;
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(MushafPalette.light),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: MushafPage(
                page: 242,
                quran: mushafs.of(MushafEdition.madani),
                variants: variants,
                mutashabihat: mut,
                settings: s,
                onWordTap: (_, _) {},
                showHamesh: true,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final note = find.byKey(const ValueKey('margin-reference:12:62:1'));
      expect(note, findsOneWidget);
      expect(
        find.descendant(
          of: note.first,
          matching: find.textContaining('بحذف الألف', findRichText: true),
        ),
        findsWidgets,
      );
    });
  }
}
