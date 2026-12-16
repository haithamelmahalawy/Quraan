import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/mutashabihat_repository.dart';
import 'package:qiraat_mushaf/data/quran_repository.dart';
import 'package:qiraat_mushaf/data/variant_repository.dart';
import 'package:qiraat_mushaf/state/reader_settings.dart';
import 'package:qiraat_mushaf/ui/reader_screen.dart';
import 'package:qiraat_mushaf/ui/theme.dart';

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 20; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// «تفعيل الضغط» on: a word touched opens its screen every time, the bars
/// let down or not; off: it opens none, the bars let down or put away
/// (the user, 2026-12-15).
void main() {
  for (final on in [true, false]) {
    testWidgets('a word touched with «تفعيل الضغط» ${on ? 'on' : 'off'}', (
      t,
    ) async {
      await (FontLoader(
        'Hafs',
      )..addFont(rootBundle.load('assets/fonts/hafs.18.ttf'))).load();
      late Mushafs mushafs;
      late VariantRepository variants;
      late MutashabihatRepository mutashabihat;
      await t.runAsync(() async {
        mushafs = await Mushafs.load();
        variants = await VariantRepository.discover();
        await variants.ensureLoaded(['warsh']);
        mutashabihat = await MutashabihatRepository.load();
      });
      t.view.physicalSize = const Size(412, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final s = ReaderSettings.memory(selected: {'warsh'})
        ..page = 10
        ..wordTapOpens = on;
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(MushafPalette.light),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: ReaderScreen(
              mushafs: mushafs,
              variants: variants,
              mutashabihat: mutashabihat,
              settings: s,
            ),
          ),
        ),
      );
      await settle(t);
      bool opened() =>
          find.byType(BottomSheet).evaluate().isNotEmpty ||
          find.byType(Dialog).evaluate().isNotEmpty;
      bool barsDown() => find
          .byKey(const ValueKey('page-pick'))
          .hitTestable()
          .evaluate()
          .isNotEmpty;
      for (var i = 0; i < 4; i++) {
        // Every other time, the bars let down first by a touch where no
        // word is.
        if (i.isOdd) {
          await t.tapAt(const Offset(206, 890));
          await settle(t);
          expect(barsDown(), isTrue);
        }
        await t.tapAt(const Offset(300, 240));
        await settle(t);
        expect(opened(), on, reason: 'touch ${i + 1}');
        if (opened()) {
          await t.binding.handlePopRoute();
          await settle(t);
        }
      }
      expect(t.takeException(), isNull);
    });
  }
}
