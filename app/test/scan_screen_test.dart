import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/mutashabihat_repository.dart';
import 'package:qiraat_mushaf/data/quran_repository.dart';
import 'package:qiraat_mushaf/data/variant_repository.dart';
import 'package:qiraat_mushaf/state/reader_settings.dart';
import 'package:qiraat_mushaf/ui/riwayat_panel.dart';
import 'package:qiraat_mushaf/ui/scan_screen.dart';
import 'package:qiraat_mushaf/ui/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late QuranRepository quran;
  late VariantRepository variants;
  setUpAll(() async {
    quran = await QuranRepository.load();
    variants = await VariantRepository.discover();
  });

  testWidgets('the riwayat chosen as in the mushaf; the page number first', (
    t,
  ) async {
    t.view.physicalSize = const Size(430, 900);
    t.view.devicePixelRatio = 1;
    // A phone's own bar at the top, over which nothing can be touched.
    t.view.padding = const FakeViewPadding(top: 40);
    addTearDown(t.view.reset);
    final settings = ReaderSettings.memory(selected: {'qalun'});
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(MushafPalette.light),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: ScanScreen(
            quran: quran,
            variants: variants,
            mutashabihat: MutashabihatRepository.empty,
            settings: settings,
            onOpen: (_) async {},
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));
    // «الرواة» of the mushaf, not a row of chips.
    expect(find.byType(RiwayatPanel), findsOneWidget);
    expect(find.byType(FilterChip), findsNothing);
    // The paper page or its QR code, no other way to read it (the user,
    // 2026-12-29).
    expect(find.byKey(const ValueKey('scan-mode')), findsNothing);
    expect(find.text(ScanMode.number.labelAr), findsNothing);
    expect(find.text(ScanMode.line.labelAr), findsNothing);
    expect(
      find.text(
        'وجّه الكاميرا إلى صفحة المصحف الورقي أو إلى كود QR داخل الإطار وثبّتها لحظة.',
      ),
      findsOneWidget,
    );
    // «الرواة» below that bar, and opened by a touch.
    final arrow = find.byKey(const ValueKey('riwayat-panel-toggle'));
    expect(t.getRect(arrow).top, greaterThanOrEqualTo(40));
    await t.tap(arrow);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('riwayat-panel')), findsOneWidget);
    await t.tap(arrow);
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
