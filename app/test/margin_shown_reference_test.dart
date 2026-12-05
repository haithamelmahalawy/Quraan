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
import 'package:qiraat_mushaf/ui/reference_sheet.dart';
import 'package:qiraat_mushaf/ui/theme.dart';

/// Al-Susi shown, «عرض الفرش للكل»: his own farsh in the hamesh opens his
/// evidence, not Hafs's alone (the user, 2026-12-02).
void main() {
  testWidgets('the shown riwaya\'s farsh in the hamesh opens its evidence', (
    t,
  ) async {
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
    t.view.physicalSize = const Size(800, 1300);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s =
        ReaderSettings.memory(
            selected: {'susi', 'duri_abuamr'},
            mode: DisplayMode.replace,
          )
          ..displayed = 'susi'
          ..farshShow = FarshShow.all
          ..compareHafs = true;
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(MushafPalette.light),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: MushafPage(
              page: 224,
              quran: mushafs.of(MushafEdition.madani),
              variants: variants,
              mutashabihat: mut,
              settings: s,
              onWordTap: (_, _) {},
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    // «بَادِئَ» (هود ٢٧): al-Susi's «بإبدال الياء همزة».
    final note = find.byKey(const ValueKey('margin-reference:11:27:18'));
    expect(note, findsOneWidget);
    // Abu 'Amr's line of the note (al-Susi's with al-Duri's): its readers'
    // evidence alone (the user,
    // 2026-12-04).
    await t.tap(
      find
          .descendant(
            of: note,
            matching: find.textContaining('أبو عمرو', findRichText: true),
          )
          .first,
    );
    for (var i = 0; i < 10; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    final sheet = find.byType(ReadingReferences);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.textContaining('رواية السوسي')),
      findsOneWidget,
    );
  });
}
