import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/jam_advanced.dart';
import 'package:qiraat_mushaf/data/jam_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qiraat_mushaf/data/quran_repository.dart';
import 'package:qiraat_mushaf/data/variant_repository.dart';
import 'package:qiraat_mushaf/ui/jam_advanced_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late QuranRepository quran;
  late VariantRepository variants;
  setUpAll(() async {
    await (FontLoader(
      'Hafs',
    )..addFont(rootBundle.load('assets/fonts/hafs.18.ttf'))).load();
    quran = await QuranRepository.load();
    variants = await VariantRepository.discover();
    await variants.ensureLoaded(variants.available);
  });

  List<JamFace> faces(int surah, int ayah, [int part = 0]) =>
      jamAdvanced(jamSegments(quran.ayah(surah, ayah))[part], variants);

  test('an ayah cut at its stop marks, the mu\'anaqa at its first', () {
    final a = quran.ayah(2, 2);
    expect([for (final s in jamSegments(a)) (s.from, s.to)], [(0, 3), (4, 6)]);
    final b = quran.ayah(2, 4);
    expect([for (final s in jamSegments(b)) (s.from, s.to)], [(0, 11)]);
  });

  test('الفاتحة ٧ as the jam\' books read it', () {
    final f = faces(1, 7);
    expect(
      [for (final x in f) x.lead],
      ['qalun', 'qalun', 'khallad', 'qunbul', 'ruways', 'khalaf_hamzah'],
    );
    expect(f[0].choices, ['سكون ميم الجمع']);
    expect(f[1].choices, ['صلة ميم الجمع']);
    expect(f[1].agreeing, ['bazzi', 'ibn_wardan', 'ibn_jammaz']);
    expect(f[2].agreeing, ['rawh']);
    // Qalun's silah read again from «عليهم», Qunbul's sin from the start.
    expect(f[1].restartAt, 3);
    expect(f[3].restartAt, 0);
  });

  test('البقرة ٣: Qalun, his silah, Warsh, al-Susi, Abu Ja\'far', () {
    final f = faces(2, 3);
    expect(
      [for (final x in f) x.lead],
      ['qalun', 'qalun', 'warsh', 'susi', 'ibn_wardan'],
    );
    expect(f[1].agreeing, ['bazzi', 'qunbul']);
  });

  test('البقرة ٤: Qalun\'s four faces, qasr first, then Hamza, Warsh', () {
    final f = faces(2, 4);
    expect(
      [for (final x in f.take(4)) x.choices],
      [
        ['قصر المنفصل', 'سكون ميم الجمع'],
        ['قصر المنفصل', 'صلة ميم الجمع'],
        ['توسط المنفصل', 'سكون ميم الجمع'],
        ['توسط المنفصل', 'صلة ميم الجمع'],
      ],
    );
    expect(f[0].agreeing, containsAll(['duri_abuamr', 'ruways', 'rawh']));
    expect(f[2].agreeing, containsAll(['hafs', 'hisham', 'duri_kisai']));
    // Khallad's sakt is Khalaf's: read with him, then without it alone.
    final hamza = f.indexWhere((x) => x.lead == 'khalaf_hamzah');
    expect(f[hamza].agreeing, ['khallad']);
    expect(f[hamza + 1].lead, 'khallad');
    // Warsh's badal: قصر، توسط، إشباع, one after the other.
    final warsh = [
      for (final x in f)
        if (x.lead == 'warsh') x.choices.single,
    ];
    expect(warsh, ['قصر البدل', 'توسط البدل', 'إشباع البدل']);
    // Each riwaya read in some face.
    expect({for (final x in f) ...x.riwayat}.length, 20);
  });

  test('Warsh\'s fath keeps the naql: «وَهَلَ اَتَىٰكَ»', () {
    final f = faces(20, 9);
    final fath = f.firstWhere(
      (x) => x.lead == 'warsh' && x.choices.contains('الفتح'),
    );
    expect(fath.words[1], 'اَتَىٰكَ');
  });

  testWidgets('the board ticks each face read, all at the part\'s end', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: JamAdvancedScreen(
          quran: quran,
          variants: variants,
          page: 2,
          ayah: 3,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final f = faces(2, 4);
    final board = jamBoard(f);
    // Every riwaya on the board; Qalun's four faces.
    expect(board.length, 20);
    expect(board['qalun']!.length, 4);
    // The first face ticks Qalun's first and those «مندرج» with him.
    expect(find.byKey(const ValueKey('jam-adv-tick-qalun-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('jam-adv-tick-ruways-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('jam-adv-tick-qalun-1')), findsNothing);
    expect(find.byKey(const ValueKey('jam-adv-tick-warsh-0')), findsNothing);
    for (var i = 1; i < f.length; i++) {
      await tester.tap(find.byKey(const ValueKey('jam-adv-forward')));
      await tester.pumpAndSettle();
    }
    for (final MapEntry(key: id, value: list) in board.entries) {
      for (final (_, m) in list) {
        expect(
          find.byKey(ValueKey('jam-adv-tick-$id-${m.order}')),
          findsOneWidget,
          reason: '$id ${m.choices}',
        );
      }
    }
    expect(find.text('تمّ جمع أوجه المقطع كلها'), findsOneWidget);
  });

  test('the riwayat chosen alone, Warsh first when Qalun is not', () {
    final segment = jamSegments(quran.ayah(2, 4)).single;
    final f = jamAdvanced(
      segment,
      variants,
      riwayat: const ['warsh', 'hafs', 'khallad'],
    );
    expect({for (final x in f) ...x.riwayat}, {'warsh', 'hafs', 'khallad'});
    expect(f.first.lead, 'warsh');
    expect(jamBoard(f).keys, ['warsh', 'hafs', 'khallad']);
  });

  testWidgets('«الجمع المتقدم للروايات المختارة» shows those chosen alone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: JamAdvancedScreen(
          quran: quran,
          variants: variants,
          page: 2,
          ayah: 3,
          riwayat: const {'qalun', 'hafs'},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('الجمع المتقدم للروايات المختارة'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('jam-adv-board-qalun-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('jam-adv-board-warsh-0')), findsNothing);
  });

  testWidgets('the screen goes face after face, and a part is chosen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: JamAdvancedScreen(
          quran: quran,
          variants: variants,
          page: 2,
          ayah: 3,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('قالون عن نافع'), findsWidgets);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('jam-adv-choices'))).data,
      'قصر المنفصل، سكون ميم الجمع',
    );
    await tester.tap(find.byKey(const ValueKey('jam-adv-forward')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('jam-adv-choices'))).data,
      'قصر المنفصل، صلة ميم الجمع',
    );
    expect(find.byKey(const ValueKey('jam-adv-restart')), findsOneWidget);
    // The reader's own part: «بِمَآ أُنزِلَ إِلَيۡكَ».
    await tester.tap(find.byKey(const ValueKey('jam-adv-choose')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jam-adv-pick-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jam-adv-pick-4')));
    await tester.pumpAndSettle();
    expect(find.textContaining('من اختيارك'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('jam-adv-choices'))).data,
      'قصر المنفصل',
    );
  });

  // «الختمة الزاهرة» heard in the jam', its pieces put right on the device
  // (the user, 2026-12-18).
  test(
    'al-Fatiha\'s recording: each face its pieces, the reader\'s kept',
    () async {
      SharedPreferences.setMockInitialValues({});
      final page = (await JamAudioPage.load(1))!;
      expect(page.url, contains('archive.org'));
      expect(page.pieces, isNotEmpty);
      for (final a in quran.page(1)) {
        for (final s in jamSegments(a)) {
          for (final f in jamAdvanced(s, variants)) {
            expect(page.spanOf(s, f), isNotNull, reason: '${a.number}');
          }
        }
      }
      final s = jamSegments(quran.ayah(1, 7)).first;
      final f = jamAdvanced(s, variants)[2];
      expect(page.reviewed(s, f), isFalse);
      await page.fix(s, f, 3, 4);
      expect(page.piecesOf(s, f), (3, 4));
      expect(page.reviewed(s, f), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('jam_audio_1'), contains('1:7:0-8'));
      expect(await JamAudioPage.load(604), isNull);
    },
  );

  testWidgets('the review of the pieces opens under the face', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(420, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: JamAdvancedScreen(quran: quran, variants: variants, page: 1),
      ),
    );
    await tester.runAsync(() => JamAudioPage.load(1));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('jam-adv-play')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jam-adv-review')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('jam-adv-review-panel')), findsOneWidget);
    expect(find.byKey(const ValueKey('jam-adv-piece-0')), findsOneWidget);
  });
}
