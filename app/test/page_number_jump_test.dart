import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

/// The page's number written in «اختر صفحة», then «انتقال» (the user,
/// 2026-12-15).
void main() {
  testWidgets('a page number written and gone to', (t) async {
    await (FontLoader(
      'Hafs',
    )..addFont(rootBundle.load('assets/fonts/hafs.18.ttf'))).load();
    final out = Platform.environment['OUT'];
    // For the picture: letters and icons drawn, not boxes.
    if (out != null) {
      await t.runAsync(() async {
        await (FontLoader('Tahoma')..addFont(
              Future.value(
                ByteData.sublistView(
                  File('C:/Windows/Fonts/tahoma.ttf').readAsBytesSync(),
                ),
              ),
            ))
            .load();
        await (FontLoader('MaterialIcons')..addFont(
              Future.value(
                ByteData.sublistView(
                  File(
                    'D:/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
                  ).readAsBytesSync(),
                ),
              ),
            ))
            .load();
      });
    }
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
    final s = ReaderSettings.memory(selected: {'warsh'})..page = 10;
    await t.pumpWidget(
      MaterialApp(
        theme: out == null
            ? buildTheme(MushafPalette.light)
            : buildTheme(MushafPalette.light).copyWith(
                textTheme: buildTheme(MushafPalette.light).textTheme
                    .apply(fontFamily: 'Tahoma'),
              ),
        // The dialog over the page in the picture as well.
        builder: (context, child) =>
            RepaintBoundary(key: const ValueKey('shot'), child: child),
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
    // The bars let down by a touch where no word is.
    await t.tapAt(const Offset(206, 890));
    await settle(t);
    await t.tap(find.byKey(const ValueKey('page-pick')));
    await settle(t);
    final go = find.byKey(const ValueKey('page-number-go'));
    expect(t.widget<ButtonStyleButton>(go).onPressed, isNull);
    await t.enterText(find.byKey(const ValueKey('page-number-field')), '539');
    await settle(t);
    expect(t.widget<ButtonStyleButton>(go).onPressed, isNotNull);
    if (out != null) {
      await t.runAsync(() async {
        final b = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('shot')),
        );
        final img = await b.toImage(pixelRatio: 2);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/page_jump.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
    await t.tap(go);
    await settle(t);
    expect(s.page, 539);
    expect(t.takeException(), isNull);
  });
}
