import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/kharouf.dart';
import 'package:qiraat_mushaf/data/manzumat.dart';
import 'package:qiraat_mushaf/data/quran_repository.dart';
import 'package:qiraat_mushaf/models/quran.dart';
import 'package:qiraat_mushaf/ui/reference_sheet.dart';
import 'package:qiraat_mushaf/ui/poem_verse.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Manzumat poems;
  late List<String> surahs;
  setUpAll(() async {
    poems = await Manzumat.load();
    await Kharouf.load();
    surahs = [for (final s in (await QuranRepository.load()).surahs) s.nameAr];
  });

  Bayt bayt(int n) => poems.verses(Poem.shatibiyya).firstWhere((b) => b.n == n);
  Variant reading({
    int ayah = 9,
    int word = 4,
    String rule = '',
    String text = 'وما يخادعون',
    VariantKind kind = VariantKind.farsh,
    String riwaya = 'warsh',
  }) => Variant(
    riwayaId: riwaya,
    surah: 2,
    ayah: ayah,
    word: word,
    count: 1,
    text: text,
    kind: kind,
    rule: rule,
  );

  Future<void> show(
    WidgetTester tester,
    Variant v,
    String word, {
    String? hafs,
    int surah = 2,
  }) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: PrimaryScrollController(
              controller: scroll,
              child: ReferenceSheet(
                readings: [v],
                word: word,
                hafs: hafs,
                surah: surah,
                surahNames: surahs,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pumpAndSettle();
  }

  // Tapped in the hamesh with Qalun shown: its «تُوقِدُونَ» on the page,
  // the evidence found by Hafs's «يُوقِدُونَ», boxed under «الدليل» as from
  // the mushaf, not the whole bayt red (the user, 2026-12-03).
  testWidgets("the shown riwaya's word boxed by Hafs's", (tester) async {
    await show(
      tester,
      Variant(
        riwayaId: 'qalun',
        surah: 13,
        ayah: 17,
        word: 12,
        count: 1,
        text: 'تُوقِدُونَ',
        kind: VariantKind.farsh,
        description: 'بالتاء',
      ),
      'تُوقِدُونَ',
      hafs: 'يُوقِدُونَ',
      surah: 13,
    );
    // «يُوقِدُونَ صُحْبَةٌ» names not Qalun: he reads «من الضد» (2026-12-08).
    expect(find.text('الدليل (من الضد)'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('book proof first; remaining chapter opens and collapses', (
    tester,
  ) async {
    await show(tester, reading(), 'وما يخدعون');
    expect(find.text(bayt(445).sadr), findsOneWidget);
    expect(find.text(bayt(446).sadr), findsNothing);
    expect(
      find.text('الدليل المقتبس في التسهيل لقراءات التنزيل'),
      findsOneWidget,
    );
    await tester.tap(find.textContaining('عرض المزيد ('));
    await tester.pumpAndSettle();
    expect(find.text(bayt(446).sadr), findsOneWidget);
    await tester.ensureVisible(find.text('إخفاء المزيد').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('إخفاء المزيد').first);
    await tester.pumpAndSettle();
    expect(find.text(bayt(446).sadr), findsNothing);
    expect(find.text(bayt(445).sadr), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('each bayt explanation toggles independently by icon or verse', (
    tester,
  ) async {
    await show(
      tester,
      reading(
        ayah: 4,
        word: 9,
        rule: 'badal',
        text: '',
        kind: VariantKind.usul,
      ),
      'بالآخرة',
    );
    // «الوافي» explains 171-175 together (the user, 2026-12-08): the one
    // text under each bayt opened, each opened and shut alone.
    final a = poems.explanation(Poem.shatibiyya, 171)!;
    expect(a.group, containsAll([171, 172]));
    Finder under(int n) => find.descendant(
      of: find.byKey(ValueKey('shatibiyya-$n')),
      matching: find.text(a.text),
    );
    expect(find.text(a.text), findsNothing);
    await tester.ensureVisible(find.byTooltip('شرح البيت 172'));
    await tester.tap(find.byTooltip('شرح البيت 172'));
    await tester.pumpAndSettle();
    expect(under(172), findsOneWidget);
    expect(under(171), findsNothing);
    await tester.ensureVisible(find.byTooltip('شرح البيت 171'));
    await tester.tap(find.byTooltip('شرح البيت 171'));
    await tester.pumpAndSettle();
    expect(under(171), findsOneWidget);
    await tester.ensureVisible(find.text(bayt(171).sadr));
    await tester.tap(find.text(bayt(171).sadr));
    await tester.pumpAndSettle();
    expect(under(171), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'unmatched evidence previews five bayts then expands and collapses',
    (tester) async {
      for (final (riwaya, poem) in [
        ('warsh', Poem.shatibiyya),
        // Ya'qub's: Khalaf al-'Ashir's and Abu Ja'far's, the Durrah silent,
        // have its two that leave them to their asl.
        ('ruways', Poem.durrah),
      ]) {
        final v = reading(
          ayah: 1,
          word: 0,
          text: 'كلمةغيرموجودة',
          riwaya: riwaya,
        );
        await show(tester, v, 'كلمةغيرموجودة');
        final expected = poems.referenceOf(v, 'كلمةغيرموجودة', 2, surahs);
        expect(expected.mention, isEmpty);
        // No witness: told so, the chapter's bayts behind a button.
        expect(find.byType(PoemVerse), findsNothing);
        expect(
          find.byKey(const ValueKey('reference-no-witness')),
          findsOneWidget,
        );
        final open = find.byKey(const ValueKey('reference-show-chapter'));
        await tester.ensureVisible(open);
        await tester.tap(open);
        await tester.pumpAndSettle();
        final preview = expected.verses.take(5).toList();
        expect(
          tester
              .widgetList<PoemVerse>(find.byType(PoemVerse))
              .map((v) => v.bayt.n),
          preview.map((b) => b.n),
        );
        if (expected.verses.length > 5) {
          expect(find.text('أول 5 أبيات من الباب'), findsOneWidget);
          expect(
            find.byKey(ValueKey('${poem.name}-${expected.verses[5].n}')),
            findsNothing,
          );
          final more = find.textContaining('إظهار المزيد (');
          await tester.ensureVisible(more);
          await tester.tap(more);
          await tester.pumpAndSettle();
          expect(find.text('أبيات الباب كاملة'), findsOneWidget);
          expect(
            tester
                .widgetList<PoemVerse>(find.byType(PoemVerse))
                .map((v) => v.bayt.n),
            expected.verses.map((b) => b.n),
          );
          final less = find.text('إخفاء المزيد').first;
          await tester.ensureVisible(less);
          await tester.tap(less);
          await tester.pumpAndSettle();
          expect(
            tester.widgetList<PoemVerse>(find.byType(PoemVerse)),
            hasLength(5),
          );
        } else {
          expect(find.text('أبيات الباب كاملة'), findsOneWidget);
          expect(find.textContaining('إظهار المزيد ('), findsNothing);
        }
      }
      // Abu Ja'far's, found in neither: the Durrah's asl, «لِثَانٍ أَبُو عَمْرٍو
      // وَالاَوَّلِ نَافِعٌ» and «فَإِنْ خَالَفُوا أَذْكُرْ وَإِلاَّ فَأُهْمِلَا».
      final abuJafar = reading(
        ayah: 1,
        word: 0,
        text: 'كلمةغيرموجودة',
        riwaya: 'ibn_wardan',
      );
      final asl = poems.referenceOf(abuJafar, 'كلمةغيرموجودة', 2, surahs);
      expect(asl.poem, Poem.durrah);
      expect(asl.mention, {7, 8});
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('proof and open explanation survive phone rotation', (
    tester,
  ) async {
    await show(tester, reading(), 'وما يخدعون');
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('شرح البيت 445'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('شرح البيت 445'));
    await tester.pumpAndSettle();
    final explanation = poems.explanation(Poem.shatibiyya, 445)!.text;
    expect(find.text(explanation), findsOneWidget);
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(find.text(explanation), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
