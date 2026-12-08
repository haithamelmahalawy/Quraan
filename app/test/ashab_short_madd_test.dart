import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/mutashabihat_repository.dart';
import 'package:qiraat_mushaf/data/quran_repository.dart';
import 'package:qiraat_mushaf/data/reading_comparison.dart';
import 'package:qiraat_mushaf/data/usul_text.dart';
import 'package:qiraat_mushaf/data/variant_repository.dart';
import 'package:qiraat_mushaf/models/quran.dart';
import 'package:qiraat_mushaf/state/reader_settings.dart';
import 'package:qiraat_mushaf/ui/mushaf_lines.dart';
import 'package:qiraat_mushaf/ui/mushaf_page.dart';
import 'package:qiraat_mushaf/ui/theme.dart';
import 'package:qiraat_mushaf/ui/usul_labels.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late QuranRepository quran;
  late MutashabihatRepository mutashabihat;

  setUpAll(() async {
    quran = await QuranRepository.load();
    mutashabihat = await MutashabihatRepository.load();
    await (FontLoader(
      'Hafs',
    )..addFont(rootBundle.load('assets/fonts/hafs.18.ttf'))).load();
  });

  /// The word as the page of [id] draws it.
  Future<String?> shown(WidgetTester t, String id, int s, int a, int w) async {
    final variants = VariantRepository({id});
    await t.runAsync(() => variants.ensureLoaded([id]));
    final ayah = quran.ayah(s, a);
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(MushafPalette.light),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: MushafPage(
              page: ayah.page,
              quran: quran,
              variants: variants,
              mutashabihat: mutashabihat,
              settings: ReaderSettings.memory(selected: {id})
                ..page = ayah.page
                ..displayed = id
                ..qcfFont = false,
              onWordTap: (_, _) {},
            ),
          ),
        ),
      ),
    );
    await t.pump();
    final display = t.widget<MushafLines>(find.byType(MushafLines)).display!;
    return display(ayah, w)?.text;
  }

  for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
    testWidgets("$id: the separated madd short has no sign on the page", (
      t,
    ) async {
      addTearDown(t.view.reset);
      t.view.physicalSize = const Size(620, 1000);
      t.view.devicePixelRatio = 1;
      // «مَآ أُوتِيتُمۡ» (آل عمران ٧٣), with Hafs's madd sign.
      final words = quran.ayah(3, 73).words;
      final at = [
        for (var i = 0; i + 1 < words.length; i++)
          if (words[i].contains('ٓ') && words[i + 1].startsWith('أ')) i,
      ].first;
      final text = await shown(t, id, 3, 73, at);
      expect(text, isNot(contains('ٓ')));
    });
  }

  // A word read alike in two places told once with «معًا», in more with
  // «جميعًا»: «هَدَىٰنَا» (الأعراف ٤٣) in the usul, «ٱلۡبُيُوتَ» (البقرة ١٨٩)
  // in the hamesh (the user, 2026-11-20).
  testWidgets('a word read alike twice is told once with maan', (t) async {
    addTearDown(t.view.reset);
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    expect(togetherNote(1), '');
    expect(togetherNote(2), ' (معًا)');
    expect(togetherNote(3), ' (جميعًا)');
    Future<void> page(int page, Set<String> ids, String? shown) async {
      final variants = VariantRepository(ids);
      await t.runAsync(() => variants.ensureLoaded(ids));
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(MushafPalette.light),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: MushafPage(
                page: page,
                quran: quran,
                variants: variants,
                mutashabihat: mutashabihat,
                settings: ReaderSettings.memory(selected: ids)
                  ..page = page
                  ..displayed = shown
                  ..qcfFont = false,
                onWordTap: (_, _) {},
              ),
            ),
          ),
        ),
      );
      await t.pump();
    }

    // «لَبِثتَّ» and «بَل لَّبِثتَّ» (البقرة ٢٥٩) alike, the lam's shadda of the
    // idgham before aside; «لَبِثتُّ» alone (the user, 2026-11-20).
    await page(43, {'ibn_dhakwan'}, 'ibn_dhakwan');
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('usul-together:') &&
            (w.key! as ValueKey<String>).value.endsWith(':2:259:24:2'),
      ),
      findsOneWidget,
    );

    // Ibn Dhakwan's «شَآءَ» thrice on p42 (البقرة ٢٥٣، ٢٥٣، ٢٥٥), «جميعًا»
    // (the user, 2026-11-21).
    await page(42, {'ibn_dhakwan'}, 'ibn_dhakwan');
    expect(
      find.byKey(const ValueKey('usul-together:الإمالة:2:253:22:3')),
      findsOneWidget,
    );
    const shaa = {'ibn_dhakwan', 'khalaf_hamzah', 'khallad', 'ishaq', 'idris'};
    final loaded = VariantRepository(shaa);
    await t.runAsync(() => loaded.ensureLoaded(shaa));
    List<Variant> variants0(String id, int s, int a, int w) =>
        loaded.at([id], s, a, w).toList();
    for (final (s, a, w) in const [(18, 29, 8), (10, 49, 9)]) {
      expect(
        variants0('ibn_dhakwan', s, a, w).any((v) => v.isImala),
        isTrue,
        reason: '$s:$a:$w',
      );
    }
    for (final id in const ['khalaf_hamzah', 'khallad', 'ishaq', 'idris']) {
      expect(
        variants0(id, 10, 49, 9).any((v) => v.isImala),
        isTrue,
        reason: id,
      );
    }
    await page(155, {'khalaf_hamzah'}, 'khalaf_hamzah');
    expect(
      find.byKey(const ValueKey('usul-together:الإمالة:7:43:14:2')),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey('usul-reference:الإمالة:7:43:21:khalaf_hamzah'),
      ),
      findsNothing,
    );
    await page(29, {'khalaf_hamzah', 'shubah', 'qalun'}, null);
    final buyut = find.byKey(const ValueKey('margin-reference:2:189:12'));
    expect(buyut, findsOneWidget);
    expect(
      find.descendant(
        of: buyut,
        matching: find.textContaining('معًا', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('margin-reference:2:189:20')),
      findsNothing,
    );
    // Told together only when alike in everything: «إِبۡرَٰهَٰمَ» alone,
    // «إِبۡرَٰهَٰمُ» twice «(معًا)» right after the word; Ibn Amir's two riwayat
    // one line, the dispute of one told (البقرة ٢٥٨, the user, 2026-11-21).
    await page(43, {'hisham', 'ibn_dhakwan'}, null);
    String lineOf(String key) => t
        .widgetList<RichText>(
          find.descendant(
            of: find.byKey(ValueKey('margin-reference:$key')),
            matching: find.byType(RichText),
          ),
        )
        .map((r) => r.text.toPlainText())
        .firstWhere((l) => l.contains('ابن عامر'));
    expect(lineOf('2:258:5'), isNot(contains('معًا')));
    expect(lineOf('2:258:5'), contains('بخلف عن ابن ذكوان'));
    final line = lineOf('2:258:14');
    expect(line, startsWith('ابن عامر: '));
    expect(line.indexOf('(معًا)'), lessThan(line.indexOf('بفتح الهاء')));
    expect(
      find.byKey(const ValueKey('margin-reference:2:258:24')),
      findsNothing,
    );
    // «زَكَرِيَّآءُ» (آل عمران ٣٧) twice, «معًا».
    await page(54, {'hisham', 'ibn_dhakwan'}, null);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('margin-reference:3:37:8')),
        matching: find.textContaining('معًا', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('margin-reference:3:37:12')),
      findsNothing,
    );
  });

  test('the first of two sakins tells its letter, joined', () {
    expect(
      firstSakinNote('بضم نون التنوين وصلاً لالتقاء الساكنين'),
      'بضم التنوين وصلًا',
    );
    expect(firstSakinNote('بضم النون لالتقاء الساكنين'), 'بالضم وصلًا');
  });

  test('a word with a farsh is cited for its farsh alone', () {
    Variant row(String id, VariantKind kind, String d, {String rule = ''}) =>
        Variant(
          riwayaId: id,
          surah: 3,
          ayah: 120,
          word: 13,
          count: 1,
          text: 'x',
          kind: kind,
          description: d,
          rule: rule,
        );
    final farsh = row('qalun', VariantKind.farsh, 'بكسر الضاد وإسكان الراء');
    final silah = row('qalun', VariantKind.usul, 'بصلة ميم الجمع');
    final usulOnly = row('ibn_wardan', VariantKind.usul, 'بصلة ميم الجمع');
    final compared = row('bazzi', VariantKind.farsh, '', rule: 'comparison');
    final silahOfCompared = row('bazzi', VariantKind.usul, 'بصلة ميم الجمع');
    // Another reader's asl stays (الفاتحة ٦ «ٱلصِّرَٰطَ»: Khalaf's and
    // Khallad's ishmam beside Qunbul's sin; the user, 2026-12-08).
    expect(citedReadings([silah, farsh, usulOnly, compared, silahOfCompared]), [
      farsh,
      usulOnly,
      compared,
    ]);
    // Khalaf's idgham over the farsh's word (مِّن وِّلَٰيَتِهِم، الأنفال ٧٢): the
    // farsh's witness alone (the user, 2026-11-20).
    const idgham = Variant(
      riwayaId: 'khalaf_hamzah',
      surah: 8,
      ayah: 72,
      word: 23,
      count: 2,
      text: 'مِّن وِّلَٰيَتِهِم',
      kind: VariantKind.usul,
      description: 'بإدغام النون في الواو بلا غنة',
      rule: 'idgham_bila_ghunna',
    );
    const wilaya = Variant(
      riwayaId: 'khalaf_hamzah',
      surah: 8,
      ayah: 72,
      word: 24,
      count: 1,
      text: 'وِلَٰيَتِهِم',
      kind: VariantKind.farsh,
      description: 'بكسر الواو',
    );
    expect(citedReadings([idgham, wilaya]), [wilaya]);
  });

  test("Ibn Wardan's «مِلُ» is told in the naql, not the hamza", () {
    const v = Variant(
      riwayaId: 'ibn_wardan',
      surah: 3,
      ayah: 91,
      word: 10,
      count: 1,
      text: 'مِلُ',
      kind: VariantKind.hamza,
      description: 'بضم اللام وحذف الهمزة',
      rule: 'naql',
    );
    expect(usulOf(v), ['النقل']);
  });

  test(
    "Qalun's «أَنۢبِئَآءَ»: Hafs's word in the hamesh, the body changed",
    () async {
      final variants = VariantRepository({'qalun', 'bazzi'});
      await variants.ensureLoaded(['qalun', 'bazzi']);
      final notes = otherBodyNotes(
        variants,
        quran.ayah(3, 112),
        27,
        'qalun',
        const ['bazzi'],
        const [],
      );
      expect(notes.map((v) => v.riwayaId), ['bazzi']);
      final singular = otherBodyNotes(
        variants,
        quran.ayah(3, 84),
        18,
        'qalun',
        const ['bazzi'],
        const [],
      );
      expect(singular.map((v) => v.riwayaId), ['bazzi']);
    },
  );

  for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
    testWidgets('$id: no separated madd drawn anywhere in the mushaf', (
      t,
    ) async {
      addTearDown(t.view.reset);
      t.view.physicalSize = const Size(620, 1000);
      t.view.devicePixelRatio = 1;
      await shown(t, id, 1, 1, 0);
      final display = t.widget<MushafLines>(find.byType(MushafLines)).display!;
      final signed = RegExp('ٓ(ا[ْ۟]?)?[ۖ-ۜ]*\$');
      final bad = <String>[];
      var sites = 0;
      for (var s = 1; s <= 114; s++) {
        for (var a = 1; a <= quran.surah(s).ayahCount; a++) {
          final ayah = quran.ayah(s, a);
          for (var w = 0; w + 1 < ayah.words.length; w++) {
            if (!signed.hasMatch(ayah.words[w]) ||
                !RegExp('^[ءأإآ]').hasMatch(ayah.words[w + 1])) {
              continue;
            }
            sites++;
            final text = display(ayah, w)?.text;
            if (text != null && signed.hasMatch(text)) {
              bad.add('$s:$a:$w $text');
            }
          }
        }
      }
      expect(sites, greaterThan(2900));
      expect(bad, isEmpty);
    });
  }

  testWidgets('ha antum in the hamesh: a row for each face', (t) async {
    addTearDown(t.view.reset);
    t.view.physicalSize = const Size(620, 2600);
    t.view.devicePixelRatio = 1;
    const ids = {'qalun', 'bazzi', 'qunbul', 'ibn_wardan'};
    final variants = VariantRepository(ids);
    await t.runAsync(() => variants.ensureLoaded(ids));
    final ayah = quran.ayah(3, 66);
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(MushafPalette.light),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: MushafPage(
              page: ayah.page,
              quran: quran,
              variants: variants,
              mutashabihat: mutashabihat,
              settings: ReaderSettings.memory(selected: ids)
                ..page = ayah.page
                ..displayed = 'qalun'
                ..qcfFont = false,
              onWordTap: (_, _) {},
            ),
          ),
        ),
      ),
    );
    await t.pump();
    for (final face in [
      'إثبات الألف وهمزة مسهلة',
      'إثبات الألف وهمزة محققة بعدها',
      'حذف الألف مع تحقيق الهمزة',
    ]) {
      expect(
        find.text(face, skipOffstage: false),
        findsOneWidget,
        reason: face,
      );
    }
  });

  testWidgets(
    "Ibn Kathir's «يُؤَدِّهِۦ»: the sign of the silah, no madd over it",
    (t) async {
      addTearDown(t.view.reset);
      t.view.physicalSize = const Size(620, 1000);
      t.view.devicePixelRatio = 1;
      for (final id in ['bazzi', 'qunbul']) {
        for (final w in [7, 15]) {
          final text = await shown(t, id, 3, 75, w);
          expect(text, contains('ۦ'));
          expect(text, isNot(contains('ٓ')));
        }
      }
    },
  );

  // Khalaf al-'Ashir's «قَد جَّآءَكُمُ» (النساء ١٧٠، ١٧٤): the idgham of the
  // first word and the imala of the second, its sign under the jim, both in
  // the one row drawn (the user, 2026-11-14).
  for (final ayah in const [170, 174]) {
    testWidgets("Khalaf al-Ashir's qad ja'akum $ayah keeps the imala sign", (
      t,
    ) async {
      addTearDown(t.view.reset);
      t.view.physicalSize = const Size(620, 1000);
      t.view.devicePixelRatio = 1;
      for (final id in ['ishaq', 'idris']) {
        final text = await shown(t, id, 4, ayah, 2);
        expect(text, contains(' '), reason: id);
        final [qad, jaa] = text!.split(' ');
        expect(jaa, contains('۪'), reason: id);
        expect(jaa, contains('ّ'), reason: id);
        expect(qad, isNot(contains('۪')), reason: id);
      }
    });
  }
}
