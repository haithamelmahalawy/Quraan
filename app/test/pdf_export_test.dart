import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/mutashabihat_repository.dart';
import 'package:qiraat_mushaf/data/quran_repository.dart';
import 'package:qiraat_mushaf/data/variant_repository.dart';
import 'package:qiraat_mushaf/services/pdf_export.dart';
import 'package:qiraat_mushaf/state/reader_settings.dart';
import 'package:qiraat_mushaf/ui/mushaf_lines.dart';
import 'package:qiraat_mushaf/ui/mushaf_page.dart';
import 'package:qiraat_mushaf/ui/pdf_view_screen.dart';
import 'package:qiraat_mushaf/ui/reader_screen.dart';
import 'package:qiraat_mushaf/ui/theme.dart';

/// «تصدير PDF» beside «الرواة»: the page in sight, its surah or the whole
/// mushaf, as shown (the user, 2026-12-02).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the pages of each scope', () async {
    final quran = (await Mushafs.load()).of(MushafEdition.madani);
    expect(PdfExport.pagesOf(quran, 50, PdfScope.page), [50]);
    // Al 'Imran: from page 50 to 76.
    final imran = PdfExport.pagesOf(quran, 55, PdfScope.surah);
    expect(imran.first, 50);
    expect(imran.last, 76);
    expect(PdfExport.pagesOf(quran, 3, PdfScope.mushaf), hasLength(604));
  });

  testWidgets('its button beside «الرواة», its three choices', (t) async {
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
      await variants.ensureLoaded(['warsh']);
    });
    t.view.physicalSize = const Size(412, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = ReaderSettings.memory(selected: {'warsh'})..page = 3;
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
    // In the bar let down by a touch on the frame, where no word is (the
    // user, 2026-12-06).
    final frame = t.getRect(find.byKey(const ValueKey('mushaf-ornament-3')));
    await t.tapAt(Offset(frame.left + 6, frame.center.dy));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.tap(find.byKey(const ValueKey('pdf-export')).hitTestable().first);
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    for (final scope in ['page', 'surah', 'mushaf']) {
      expect(find.byKey(ValueKey('pdf-$scope')), findsOneWidget);
    }
  });

  testWidgets('a page with its hamesh and usul, taken into a PDF', (t) async {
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
      await variants.ensureLoaded(['warsh']);
    });
    t.view.physicalSize = const Size(412, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    final s = ReaderSettings.memory(selected: {'warsh'})..qcfFont = false;
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(MushafPalette.light),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Material(
            child: MushafPage(
              page: 5,
              quran: mushafs.of(MushafEdition.madani),
              variants: variants,
              mutashabihat: mut,
              settings: s,
              onWordTap: (_, _) {},
              captureKey: key,
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    // The page and the usul below it, taller than the screen.
    expect(boundary.size.height, greaterThan(720));
    final dir = Directory.systemTemp.createTempSync('pdf_export');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/page.pdf');
    // A picture as the phone takes it (toImage hangs in the test's engine).
    const w = 60, h = 90;
    final rgba = Uint8List(w * h * 4);
    for (var i = 0; i < rgba.length; i += 4) {
      rgba[i] = 240;
      rgba[i + 1] = 230;
      rgba[i + 2] = 200;
      rgba[i + 3] = 255;
    }
    final jpeg = jpegOf(rgba, w, h);
    await t.runAsync(() async {
      final pdf = JpegPdf(file);
      await pdf.open();
      await pdf.addPage(jpeg, w, h);
      await pdf.addPage(jpeg, w, h);
      await pdf.close();
    });
    final bytes = file.readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(8)), '%PDF-1.4');
    final text = String.fromCharCodes(bytes.where((b) => b < 128));
    expect(text, contains('/Count 2'));
    expect(text, contains('/Filter /DCTDecode'));
    expect(text.trimRight(), endsWith('%%EOF'));
    final out = Platform.environment['PDF_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });

  testWidgets('the PDF shown in the app, its share and save icons', (t) async {
    final dir = Directory.systemTemp.createTempSync('pdf_view');
    // Still open on Windows until the screen's file is closed: left then.
    addTearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } on FileSystemException {
        // Kept in the system's temp.
      }
    });
    final file = File('${dir.path}/مصحف.pdf');
    const w = 30, h = 50;
    final rgba = Uint8List(w * h * 4)..fillRange(0, w * h * 4, 200);
    final jpeg = jpegOf(rgba, w, h);
    late JpegPdf pdf;
    await t.runAsync(() async {
      pdf = JpegPdf(file);
      await pdf.open();
      await pdf.addPage(jpeg, w, h);
      await pdf.addPage(jpeg, w, h);
      await pdf.close();
    });
    // Each page's JPEG found again in the file.
    final bytes = file.readAsBytesSync();
    expect(pdf.pictures, hasLength(2));
    for (final (start, length) in pdf.pictures) {
      expect(bytes.sublist(start, start + length), jpeg);
    }
    final calls = <String>[];
    final shared = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('qiraat/report'),
      (c) async {
        calls.add(c.method);
        if (c.method == 'share') shared.add((c.arguments as Map)['package']);
        return switch (c.method) {
          'saveDownload' => 'Download/مصحف القراءات/مصحف.pdf',
          // Mail before WhatsApp on the device, WhatsApp first in the sheet.
          'shareTargets' => [
            {
              'package': 'com.google.android.gm',
              'activity': 'g.Send',
              'label': 'Gmail',
            },
            {
              'package': 'org.telegram.messenger',
              'activity': 't.Send',
              'label': 'Telegram',
            },
            {
              'package': 'com.whatsapp',
              'activity': 'w.Send',
              'label': 'WhatsApp',
            },
          ],
          _ => true,
        };
      },
    );
    await t.pumpWidget(
      MaterialApp(
        home: PdfViewScreen(file: file, title: 'مصحف', pictures: pdf.pictures),
      ),
    );
    for (var i = 0; i < 40 && find.byType(Image).evaluate().isEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump();
    }
    // The first page in sight, the rest built as scrolled to.
    expect(find.byType(Image), findsWidgets);
    // The app's own sheet: WhatsApp, Telegram, then mail, and «المزيد».
    await t.tap(find.byKey(const ValueKey('pdf-view-share')));
    await t.pumpAndSettle();
    final labels = [
      for (final e in t.widgetList<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('pdf-share-sheet')),
          matching: find.byType(Text),
        ),
      ))
        e.data,
    ];
    expect(labels, ['WhatsApp', 'Telegram', 'Gmail', 'المزيد']);
    await t.tap(find.text('WhatsApp'));
    await t.pumpAndSettle();
    expect(shared, ['com.whatsapp']);
    await t.tap(find.byKey(const ValueKey('pdf-view-share')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('pdf-share-more')));
    await t.pumpAndSettle();
    expect(shared, ['com.whatsapp', null]);
    await t.tap(find.byKey(const ValueKey('pdf-view-save')));
    await t.pump();
    await t.pump();
    expect(calls, [
      'shareTargets',
      'share',
      'shareTargets',
      'share',
      'saveDownload',
    ]);
    // None listed (iOS): the system's sheet at once, no sheet of the app's.
    calls.clear();
    shared.clear();
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('qiraat/report'),
      (c) async {
        calls.add(c.method);
        if (c.method == 'shareTargets') throw MissingPluginException();
        return true;
      },
    );
    await t.tap(find.byKey(const ValueKey('pdf-view-share')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('pdf-share-sheet')), findsNothing);
    expect(calls, ['shareTargets', 'share']);
    expect(find.textContaining('Download/مصحف القراءات'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
  });

  // Its three ways of printing (the user, 2026-12-18): the page smaller, its
  // usul and farsh in the third beside it; the evidence of each under it.
  for (final style in [PrintStyle.small, PrintStyle.evidence]) {
    testWidgets('printed ${style.name}', (t) async {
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
        await variants.ensureLoaded(['warsh', 'duri_kisai']);
      });
      t.view.physicalSize = const Size(412, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final key = GlobalKey();
      final s = ReaderSettings.memory(selected: {'warsh', 'duri_kisai'})
        ..qcfFont = false;
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(MushafPalette.light),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Material(
              child: MushafPage(
                page: 5,
                quran: mushafs.of(MushafEdition.madani),
                variants: variants,
                mutashabihat: mut,
                settings: s,
                onWordTap: (_, _) {},
                captureKey: key,
                printStyle: style,
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // The page and its notes, the evidence shrunk with them.
      expect(boundary.size.height, greaterThan(400));
      if (style == PrintStyle.small) {
        final page = t.getRect(find.byKey(const ValueKey('sequential-reader')));
        final print = t.getRect(find.byType(MushafLines).first);
        // The page three fifths of the width, the notes the rest.
        expect(print.width, lessThan(page.width * 0.62));
        // Shorter too, on A4: room under it for the usul side by side.
        expect(print.height, lessThan(720 * 0.6));
      } else {
        expect(
          find.byKey(const ValueKey('print-farsh-evidence')),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith(
                  'print-usul-evidence:',
                ),
          ),
          findsWidgets,
        );
      }
    });
  }

  // Al-Baqara with all the readers' evidence ran past the GPU's largest
  // picture and came out zoomed: each A4 sheet taken apart, in its place
  // (the user, 2026-12-18).
  testWidgets('a long page taken sheet by sheet', (t) async {
    const width = 100.0;
    final sheet = width * printSheetRatio;
    final key = GlobalKey();
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SingleChildScrollView(
            child: RepaintBoundary(
              key: key,
              child: SizedBox(
                width: width,
                height: sheet * 3.5,
                child: Column(
                  children: [
                    for (final c in [Colors.red, Colors.green, Colors.blue])
                      Container(height: sheet, color: c),
                    Expanded(child: Container(color: Colors.black)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final sheets = (await t.runAsync(() => sheetsOf(boundary, pixelRatio: 2)))!;
    expect(sheets, hasLength(4));
    for (final (bytes, w, h) in sheets) {
      expect(w, 200);
      expect(h, (200 * printSheetRatio).round());
      expect(bytes.length, w * h * 4);
    }
    // The middle of each sheet: its own stripe, not a zoomed corner.
    int red(int n) {
      final (bytes, w, h) = sheets[n];
      return bytes[((h ~/ 4) * w + w ~/ 2) * 4];
    }

    expect(red(0), greaterThan(200));
    expect(red(1), lessThan(100));
    // The half sheet at the end: black, then the paper.
    final (last, w, h) = sheets[3];
    expect(last[((h ~/ 4) * w) * 4], lessThan(30));
    expect(last[((h - 2) * w) * 4], (MushafColors.printPaper.r * 255).round());
  });
}
