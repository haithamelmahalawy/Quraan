import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/arabic.dart';
import 'package:qiraat_mushaf/data/manzumat.dart';
import 'package:qiraat_mushaf/data/kharouf.dart';
import 'package:qiraat_mushaf/data/quran_repository.dart';
import 'package:qiraat_mushaf/data/variant_repository.dart';
import 'package:qiraat_mushaf/models/quran.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Manzumat manzumat;
  late List<String> surahs;
  late Kharouf book;
  setUpAll(() async {
    manzumat = await Manzumat.load();
    book = await Kharouf.load();
    surahs = [for (final s in (await QuranRepository.load()).surahs) s.nameAr];
  });

  Reference ref(
    String riwaya,
    int surah,
    String hafs, {
    String text = '',
    String description = '',
    String rule = '',
    VariantKind kind = VariantKind.farsh,
  }) => manzumat.referenceOf(
    Variant(
      riwayaId: riwaya,
      surah: surah,
      ayah: 1,
      word: 0,
      count: 1,
      text: text,
      kind: kind,
      description: description,
      rule: rule,
    ),
    hafs,
    surah,
    surahs,
  );

  test("Abu 'Amr's رسلنا and سبلنا with the quiet letter cite 616", () {
    for (final id in ['duri_abuamr', 'susi']) {
      for (final (hafs, text) in [
        ('رُسُلُنَا', 'رُسۡلُنَا'),
        ('بِرُسُلِنَا', 'بِرُسۡلِنَا'),
        ('سُبُلَنَاۚ', 'سُبۡلَنَاۚ'),
      ]) {
        expect(
          ref(id, 6, hafs, text: text, description: 'بإسكان السين').mention,
          {616},
          reason: '$id $hafs',
        );
      }
    }
  });

  test("Warsh's ذوات الياء by khulf cite 314, the stilled lam 361", () {
    expect(
      ref(
        'warsh',
        2,
        'بِٱلۡهُدَىٰ',
        text: 'بِالْهُد۪ىٰ',
        description: 'بالتقليل بخلف',
        kind: VariantKind.usul,
      ).mention,
      {314},
    );
    expect(
      ref(
        'warsh',
        2,
        'يُوصَلَ',
        description: 'بتغليظ اللام وصلًا، وله وقفًا الوجهان التغليظ والترقيق',
        rule: 'taghliz',
        kind: VariantKind.usul,
      ).mention,
      {359, 360, 361},
    );
  });

  test('«زَكَرِيَّآءُ» with its hamza cites its own bayt, not Nafi'
      's', () {
    for (final id in ['duri_abuamr', 'susi', 'shubah', 'ibn_dhakwan']) {
      final r = ref(
        id,
        3,
        'زَكَرِيَّا',
        text: 'زَكَرِيَّآءُ',
        description: 'بزيادة الهمزة والمد',
        rule: 'hamza_zaida',
        kind: VariantKind.hamza,
      );
      expect(r.mention, {553}, reason: id);
    }
  });

  test("Abu Ja'far's sakt of the opening letters cites the Durrah", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = ref(
        id,
        2,
        'الٓمٓ',
        description: 'بالسكت على الحروف المقطعة',
        rule: 'fawatih',
        kind: VariantKind.usul,
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {62}, reason: id);
      expect(r.chapter, contains('الْبَقَرَةِ'), reason: id);
    }
  });

  test("al-Bazzi's «لَا تَّفَرَّقُواْ» cites the head of the rule too", () {
    final v = Variant(
      riwayaId: 'bazzi',
      surah: 3,
      ayah: 103,
      word: 5,
      count: 1,
      text: 'تَّفَرَّقُواْ',
      kind: VariantKind.usul,
      description: 'بتشديد التاء وصلاً مع المد المشبع قبلها',
      rule: 'bazzi_ta',
    );
    final r = manzumat.referenceOf(v, 'تَفَرَّقُواْ', 3, surahs);
    expect(r.poem, Poem.shatibiyya);
    // «وَفي آلِ عِمْرَانٍ لَهُ لَا تَفَرَّقُوا» with the head of the rule, «وَفي
    // الْوَصْلِ لِلْبَزِّيِّ شَدِّدْ تَيَمَّمُوا» (the user, 2026-12-31).
    expect(r.mention, {526, 527});
  });

  test("Ibn Kathir's «ءَا۬ن» cites «يُشَفَّعُ أَنْ يُؤْتَى»", () {
    for (final id in ['bazzi', 'qunbul']) {
      final v = Variant(
        riwayaId: id,
        surah: 3,
        ayah: 73,
        word: 11,
        count: 1,
        text: 'ءَا۬ن',
        kind: VariantKind.hamza,
        description: 'بهمزتين مع تسهيل الثانية',
        rule: 'ha_antum',
      );
      final r = manzumat.referenceOf(v, 'أَن', 3, surahs);
      expect(r.mention, {188}, reason: id);
    }
  });

  test("Khalaf's «تَحۡسِبَنَّ» (الأنفال ٥٩) cites «وَيَحْسَبْ أُدْ وَخَاطَبَ فَاعْتَلَا»", () {
    for (final (id, poem, bayt) in [
      ('ishaq', Poem.durrah, 119),
      ('idris', Poem.durrah, 119),
      ('rawh', Poem.shatibiyya, 720),
      ('ruways', Poem.shatibiyya, 720),
    ]) {
      final v = Variant(
        riwayaId: id,
        surah: 8,
        ayah: 59,
        word: 1,
        count: 1,
        text: 'تَحۡسِبَنَّ',
        kind: VariantKind.farsh,
        description: 'بالتاء وكسر السين',
      );
      final r = manzumat.referenceOf(v, 'يَحۡسَبَنَّ', 8, surahs);
      expect(r.poem, poem, reason: id);
      expect(r.mention, {bayt}, reason: id);
    }
  });

  test("Abu Ja'far's «ٱثۡنَآ عۡشَرَ» cites the two bayts it spans", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 9,
        ayah: 36,
        word: 5,
        count: 2,
        text: 'ٱثۡنَآ عۡشَرَ',
        kind: VariantKind.farsh,
        description: 'بإسكان العين ومد الألف مدًّا لازمًا',
      );
      final r = manzumat.referenceOf(v, 'ٱثۡنَا عَشَرَ', 9, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {122, 123}, reason: id);
    }
  });

  test(
    "Abu Ja'far's «أُذُنٞ» cites «وَالاذْنُ» with the bayt that rules it",
    () {
      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final v = Variant(
          riwayaId: id,
          surah: 9,
          ayah: 61,
          word: 6,
          count: 1,
          text: 'أُذُنٞۚ',
          kind: VariantKind.farsh,
          description: 'بضم الذال',
          rule: 'comparison',
        );
        final r = manzumat.referenceOf(
          v,
          'أُذُنٞۚ',
          9,
          surahs,
          entries: book.at(9, 61, 6),
        );
        expect(r.poem, Poem.durrah, reason: id);
        expect(r.mention, {74, 75}, reason: id);
      }
    },
  );

  test("Abu Ja'far's «يَضُرُّكُمۡ» cites its farsh, not its silah", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 3,
        ayah: 120,
        word: 13,
        count: 1,
        text: 'يَضُرُّكُمُۥ',
        kind: VariantKind.usul,
        description: 'بصلة ميم الجمع',
      );
      final r = manzumat.referenceOf(v, 'يَضُرُّكُمۡ', 3, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {88}, reason: id);
    }
  });

  test("al-Bazzi's «تَمَنَّوۡنَ» and «تَفَكَّهُونَ» cite their two faces", () {
    for (final (s, a, w, hafs) in [
      (3, 143, 2, 'تَمَنَّوۡنَ'),
      (56, 65, 5, 'تَفَكَّهُونَ'),
    ]) {
      final v = Variant(
        riwayaId: 'bazzi',
        surah: s,
        ayah: a,
        word: w,
        count: 1,
        text: '',
        kind: VariantKind.usul,
        description: 'بوجهين: بتخفيف التاء، وهو المقدم والأرجح؛ وبتشديدها مع المد المشبع',
        rule: 'bazzi_ta',
      );
      final r = manzumat.referenceOf(v, hafs, s, surahs);
      expect(r.poem, Poem.shatibiyya);
      expect(r.mention, {526, 535}, reason: '$s:$a');
    }
  });

  test("«قَٰتَلَ» cites «وَقَاتَلَ بَعْدَهُ يُمَدُّ»", () {
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      final v = Variant(
        riwayaId: id,
        surah: 3,
        ayah: 146,
        word: 3,
        count: 1,
        text: 'قُتِلَ',
        kind: VariantKind.farsh,
        description: 'بضم القاف وحذف الألف وكسر التاء',
      );
      final r = manzumat.referenceOf(v, 'قَٰتَلَ', 3, surahs);
      expect(r.mention, {571}, reason: id);
    }
  });

  test(
    "Abu Ja'far's «يَحۡزُنكَ» cites its couplet, «يَحۡزَنُونَ» does not",
    () {
      Reference of(String hafs, int s, int a, int w, String text) =>
          manzumat.referenceOf(
            Variant(
              riwayaId: 'ibn_wardan',
              surah: s,
              ayah: a,
              word: w,
              count: 1,
              text: text,
              kind: VariantKind.farsh,
            ),
            hafs,
            s,
            surahs,
          );
      expect(of('يَحۡزُنكَ', 3, 176, 1, '').mention, {91});
      expect(of('لَيَحۡزُنُنِيٓ', 12, 13, 2, 'لَيَحۡزُنُنِيَ').mention, {91});
      expect(of('يَحۡزُنُهُمُ', 21, 103, 1, 'يُحۡزِنُهُمُ').mention, {91});
      expect(of('يَحۡزَنُونَ', 2, 38, 13, '').mention, isNot(contains(91)));
    },
  );

  test("Ibn Kathir's «وَقُتِّلُواْ» cites «بِمَا قُتِلُوا التَّشْدِيدُ»", () {
    for (final id in ['bazzi', 'qunbul']) {
      final v = Variant(
        riwayaId: id,
        surah: 3,
        ayah: 195,
        word: 25,
        count: 1,
        text: 'وَقُتِّلُواْ',
        kind: VariantKind.farsh,
        description: 'بتشديد التاء',
      );
      final r = manzumat.referenceOf(v, 'وَقُتِلُواْ', 3, surahs);
      expect(r.mention, {576, 577, 585}, reason: id);
    }
  });

  test("«وَأُحِلَّ» cites «وَضَمٌّ وَكَسْرٌ فِي أَحَلَّ»", () {
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      final v = Variant(
        riwayaId: id,
        surah: 4,
        ayah: 24,
        word: 10,
        count: 1,
        text: 'وَأَحَلَّ',
        kind: VariantKind.farsh,
        description: 'بفتح الهمزة والحاء',
      );
      final r = manzumat.referenceOf(v, 'وَأُحِلَّ', 4, surahs);
      expect(r.mention, {597}, reason: id);
    }
  });

  test("Ibn Kathir's «ٱلۡقُرَانَ» cites «وَنَقْلُ قُرَانٍ» in any sura", () {
    for (final id in ['bazzi', 'qunbul']) {
      for (final (s, a, w, hafs, text) in [
        (2, 185, 5, 'ٱلۡقُرۡءَانُ', 'ٱلۡقُرَانُ'),
        (4, 82, 3, 'ٱلۡقُرۡءَانَۚ', 'ٱلۡقُرَانَۚ'),
        (17, 88, 12, 'قُرۡءَانٗا', 'قُرَانٗا'),
      ]) {
        final v = Variant(
          riwayaId: id,
          surah: s,
          ayah: a,
          word: w,
          count: 1,
          text: text,
          kind: VariantKind.hamza,
          description: 'بنقل حركة الهمزة إلى الراء الساكنة قبلها وحذف الهمزة',
        );
        final r = manzumat.referenceOf(v, hafs, s, surahs);
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, {502}, reason: '$id $s:$a');
      }
    }
  });

  test("«مُؤۡمِنٗا» of النساء cites «وَأُخْرَى مُؤْمِنًا فَتْحُهُ بَلَا»", () {
    for (final (id, text, d) in [
      ('ibn_wardan', 'مُومَنٗا', 'بإبدال الهمزة واوًا وفتح الميم'),
      ('ibn_jammaz', 'مُومِنٗا', 'بإبدال الهمزة واوًا وكسر الميم'),
    ]) {
      final v = Variant(
        riwayaId: id,
        surah: 4,
        ayah: 94,
        word: 16,
        count: 1,
        text: text,
        kind: VariantKind.hamza,
        description: d,
        rule: 'ibdal_single',
      );
      final r = manzumat.referenceOf(v, 'مُؤۡمِنٗا', 4, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {96}, reason: id);
    }
  });

  test('«هَٰٓأَنتُمۡ» of Qalun and Ibn Kathir cites its couplet, all four', () {
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      for (final (s, a) in [(3, 66), (3, 119), (4, 109), (47, 38)]) {
        final v = Variant(
          riwayaId: id,
          surah: s,
          ayah: a,
          word: 0,
          count: 1,
          text: 'هَٰأَنتُمُۥ',
          kind: VariantKind.hamza,
          description: 'بإثبات الألف وهمزة محققة بعدها',
          rule: 'ha_antum',
        );
        final r = manzumat.referenceOf(v, 'هَٰٓأَنتُمۡ', s, surahs);
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, {559}, reason: '$id $s:$a');
      }
    }
  });

  test("Abu Ja'far's ha sakin cites its couplet, not the hamza's", () {
    for (final (s, a, w, text, d) in [
      (3, 75, 7, 'يُوَدِّهۡ', 'بإبدال الهمزة واوًا وإسكان الهاء'),
      (3, 145, 14, 'نُوتِهۡ', 'بإبدال الهمزة واوًا وإسكان الهاء'),
      (4, 115, 16, 'وَنُصۡلِهۡ', 'بإسكان الهاء'),
    ]) {
      final v = Variant(
        riwayaId: 'ibn_wardan',
        surah: s,
        ayah: a,
        word: w,
        count: 1,
        text: text,
        kind: VariantKind.hamza,
        description: d,
      );
      final r = manzumat.referenceOf(v, text, s, surahs);
      expect(r.poem, Poem.durrah, reason: '$s:$a');
      expect(r.mention, {18}, reason: '$s:$a');
    }
  });

  test("Abu Ja'far's «أَمَانِي» cites «خِفُّ الْأَمَانِيَ»", () {
    for (final (s, a, w, hafs, text) in [
      (2, 111, 11, 'أَمَانِيُّهُمۡۗ', 'أَمَانِيهِمُۥ'),
      (4, 123, 1, 'بِأَمَانِيِّكُمۡ', 'بِأَمَانِيكُمُۥ'),
      (4, 123, 3, 'أَمَانِيِّ', 'أَمَانِي'),
    ]) {
      final v = Variant(
        riwayaId: 'ibn_jammaz',
        surah: s,
        ayah: a,
        word: w,
        count: 1,
        text: text,
        kind: VariantKind.farsh,
        description: 'بإسكان الياء',
      );
      final r = manzumat.referenceOf(v, hafs, s, surahs);
      expect(r.poem, Poem.durrah, reason: '$s:$a');
      expect(r.mention, {66, 67}, reason: '$s:$a');
    }
  });

  test('the first of two sakins cites its couplet, in any sura', () {
    Reference of(String id, String text, String rule) => manzumat.referenceOf(
      Variant(
        riwayaId: id,
        surah: 5,
        ayah: 3,
        word: 50,
        count: 1,
        text: text,
        kind: VariantKind.usul,
        description: 'بضم النون لالتقاء الساكنين',
        rule: rule,
      ),
      'فَمَنِ',
      5,
      surahs,
    );
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      final r = of(id, 'فَمَنُ', 'first_sakin');
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {495, 496, 497}, reason: id);
    }
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = of(id, 'فَمَنُ', 'first_sakin');
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {72}, reason: id);
      expect(of(id, 'ٱضۡطِرَّ', '').mention, {72, 73}, reason: id);
      expect(of(id, 'نَضۡطَرُّهُمُۥ', '').mention, isNot(contains(72)));
    }
  });

  test("Abu Ja'far's «مِنِ اجۡلِ» cites «مِنِ اجْلِ اكْسِرْ انْقُلْ أُدْ»", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 5,
        ayah: 32,
        word: 0,
        count: 2,
        text: 'مِنِ اجۡلِ',
        kind: VariantKind.farsh,
        description: 'بكسر الهمزة ونقل حركتها إلى الساكن قبلها (النون)، وإذا بدأ بها يبدأ بهمزة قطع مكسورة (إِجۡلِ)',
      );
      final r = manzumat.referenceOf(v, 'مِنۡ أَجۡلِ', 5, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {100}, reason: id);
    }
  });

  test('the reviewed verses stand before what the book quotes', () {
    Reference of(
      String id,
      int s,
      int a,
      int w,
      String hafs,
      String text,
      VariantKind kind,
      String d, [
      String rule = '',
    ]) => manzumat.referenceOf(
      Variant(
        riwayaId: id,
        surah: s,
        ayah: a,
        word: w,
        count: 1,
        text: text,
        kind: kind,
        description: d,
        rule: rule,
      ),
      hafs,
      s,
      surahs,
      entries: book.at(s, a, w),
    );
    const f = VariantKind.farsh, h = VariantKind.hamza, u = VariantKind.usul;
    for (final (r, want) in [
      (
        of('qalun', 5, 45, 10, 'وَٱلۡأُذُنَ', 'وَالْأُذْنَ', f, 'بإسكان الذال'),
        617,
      ),
      (
        of('qalun', 5, 45, 11, 'بِٱلۡأُذُنِ', 'بِالْأُذْنِ', f, 'بإسكان الذال'),
        617,
      ),
      (of('qalun', 9, 61, 6, 'أُذُنٞۚ', 'أُذْنٞۖ', f, 'بإسكان الذال'), 617),
      (of('warsh', 69, 12, 4, 'أُذُنٞ', 'أُذْنٞ', f, 'بإسكان الذال'), 617),
      (
        of(
          'bazzi',
          4,
          82,
          3,
          'ٱلۡقُرۡءَانَۚ',
          'ٱلۡقُرَانَۚ',
          h,
          'بنقل حركة الهمزة إلى الراء الساكنة قبلها وحذف الهمزة',
        ),
        502,
      ),
      (
        of(
          'qunbul',
          2,
          185,
          5,
          'ٱلۡقُرۡءَانُ',
          'ٱلۡقُرَانُ',
          h,
          'بنقل حركة الهمزة إلى الراء الساكنة قبلها وحذف الهمزة',
        ),
        502,
      ),
      (
        of(
          'qalun',
          3,
          146,
          3,
          'قَٰتَلَ',
          'قُتِلَۖ',
          f,
          'بضم القاف وحذف الألف وكسر التاء',
        ),
        571,
      ),
      (
        of(
          'bazzi',
          3,
          146,
          3,
          'قَٰتَلَ',
          'قُتِلَ',
          f,
          'بضم القاف وحذف الألف وكسر التاء',
        ),
        571,
      ),
      (
        of(
          'qalun',
          3,
          66,
          0,
          'هَٰٓأَنتُمۡ',
          'هَٰا۬نتُمُۥ',
          h,
          'بإثبات الألف وتسهيل الهمزة',
          'ha_antum',
        ),
        559,
      ),
      (
        of(
          'qunbul',
          4,
          109,
          0,
          'هَٰٓأَنتُمۡ',
          'هَأَنتُمُۥ',
          h,
          'بحذف الألف مع تحقيق الهمزة',
          'ha_antum',
        ),
        559,
      ),
      (
        of(
          'bazzi',
          3,
          73,
          11,
          'أَن',
          'ءَا۬ن',
          h,
          'بهمزتين مع تسهيل الثانية',
          'ha_antum',
        ),
        188,
      ),
      (
        of(
          'bazzi',
          3,
          195,
          25,
          'وَقُتِلُواْ',
          'وَقُتِّلُواْ',
          f,
          'بتشديد التاء',
        ),
        576,
      ),
      (
        of(
          'qalun',
          5,
          3,
          50,
          'فَمَنِ',
          'فَمَنُ',
          u,
          'بضم النون لالتقاء الساكنين',
          'first_sakin',
        ),
        495,
      ),
      (
        of(
          'ibn_wardan',
          5,
          3,
          50,
          'فَمَنِ',
          'فَمَنُ',
          u,
          'بضم النون لالتقاء الساكنين',
          'first_sakin',
        ),
        72,
      ),
      (of('ibn_wardan', 5, 3, 51, 'ٱضۡطُرَّ', 'ٱضۡطِرَّ', f, 'بكسر الطاء'), 73),
      (
        of(
          'ibn_wardan',
          3,
          66,
          0,
          'هَٰٓأَنتُمۡ',
          'هَٰا۬نتُمُۥ',
          h,
          'بإثبات الألف وتسهيل الهمزة',
          'ha_antum',
        ),
        34,
      ),
      (
        of(
          'ibn_wardan',
          3,
          75,
          7,
          'يُؤَدِّهِۦٓ',
          'يُوَدِّهۡ',
          h,
          'بإبدال الهمزة واوًا وإسكان الهاء',
          'ibdal_single',
        ),
        18,
      ),
      (
        of(
          'ibn_wardan',
          4,
          123,
          1,
          'بِأَمَانِيِّكُمۡ',
          'بِأَمَانِيكُمُۥ',
          f,
          'بإسكان الياء',
        ),
        66,
      ),
      (of('ibn_wardan', 3, 176, 1, 'يَحۡزُنكَ', '', f, ''), 91),
      (
        of(
          'ibn_wardan',
          3,
          146,
          0,
          'وَكَأَيِّن',
          'وَكَآئِ۬ن',
          f,
          'بألف بعد الكاف',
        ),
        34,
      ),
      (
        of(
          'ibn_wardan',
          5,
          32,
          0,
          'مِنۡ أَجۡلِ',
          'مِنِ اجۡلِ',
          f,
          'بكسر الهمزة ونقل حركتها إلى الساكن قبلها (النون)، وإذا بدأ بها يبدأ بهمزة قطع مكسورة (إِجۡلِ)',
          '',
        ),
        100,
      ),
      (
        of(
          'ibn_wardan',
          4,
          94,
          16,
          'مُؤۡمِنٗا',
          'مُومَنٗا',
          h,
          'بإبدال الهمزة واوًا وفتح الميم',
          'ibdal_single',
        ),
        96,
      ),
      (
        of(
          'ibn_wardan',
          3,
          91,
          10,
          'مِّلۡءُ',
          'مِلُ',
          h,
          'بضم اللام وحذف الهمزة',
          'naql',
        ),
        36,
      ),
      (
        of(
          'ibn_wardan',
          3,
          120,
          13,
          'يَضُرُّكُمۡ',
          'يَضُرُّكُمُۥ',
          u,
          'بصلة ميم الجمع',
        ),
        88,
      ),
    ]) {
      expect(r.mention, contains(want), reason: '$want ${r.chapter}');
    }
  });

  test('«ٱسۡتُحِقَّ» cites «وَضَمَّ اسْتُحِقَّ» for every reader', () {
    for (final id in [
      'qalun',
      'bazzi',
      'warsh',
      'ibn_wardan',
      'ruways',
      'idris',
    ]) {
      final v = Variant(
        riwayaId: id,
        surah: 5,
        ayah: 107,
        word: 11,
        count: 1,
        text: 'ٱسۡتُحِقَّ',
        kind: VariantKind.farsh,
        description: 'بضم التاء وكسر الحاء',
      );
      final r = manzumat.referenceOf(
        v,
        'ٱسۡتَحَقَّ',
        5,
        surahs,
        entries: book.at(5, 107, 11),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {627}, reason: id);
    }
  });

  test('«طَٰٓئِرَۢا» cites its couplet in each poem', () {
    Reference of(String id, int s, int a, int w, String hafs) =>
        manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: 'طَٰٓئِرَۢا',
            kind: VariantKind.farsh,
            description: 'بألف بعد الطاء وبعدها همزة مكسورة',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
    for (final id in ['qalun', 'warsh']) {
      expect(of(id, 3, 49, 20, 'طَيۡرَۢا').mention, {558}, reason: id);
      expect(of(id, 5, 110, 36, 'طَيۡرَۢا').mention, {558}, reason: id);
    }
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      expect(of(id, 3, 49, 16, 'ٱلطَّيۡرِ').mention, {87}, reason: id);
      expect(of(id, 3, 49, 20, 'طَيۡرَۢا').mention, {87}, reason: id);
      expect(of(id, 5, 110, 31, 'ٱلطَّيۡرِ').mention, {87}, reason: id);
      expect(of(id, 5, 110, 36, 'طَيۡرَۢا').mention, {87}, reason: id);
    }
  });

  test("Ibn Kathir's «يُنزِلَ» cites «وَيُنْزِلُ خَفِّفْهُ»", () {
    Reference of(int s, int a, int w, String text, String hafs) =>
        manzumat.referenceOf(
          Variant(
            riwayaId: 'bazzi',
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            description: 'بإسكان النون وتخفيف الزاي',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
    expect(of(5, 112, 10, 'يُنزِلَ', 'يُنَزِّلَ').mention, {468});
    expect(of(2, 90, 11, 'يُنزِلَ', 'يُنَزِّلَ').mention, {468});
    // Its own line, which the book quotes too.
    expect(of(6, 37, 13, 'يُنزِلَ', 'يُنَزِّلَ').mention, contains(469));
  });

  test('the ya before a hamza with a damma cites its couplet in each poem', () {
    Reference of(String id, int s, int a, int w) => manzumat.referenceOf(
      Variant(
        riwayaId: id,
        surah: s,
        ayah: a,
        word: w,
        count: 1,
        text: 'فَإِنِّيَ',
        kind: VariantKind.usul,
        description: 'بفتح الياء',
        rule: 'ya_idafa',
      ),
      'فَإِنِّيٓ',
      s,
      surahs,
      entries: book.at(s, a, w),
    );
    expect(of('qalun', 5, 115, 9).mention, {405, 406});
    expect(of('qalun', 3, 36, 17).mention, {405, 406});
    expect(of('ibn_wardan', 5, 115, 9).mention, {52});
    expect(of('ibn_jammaz', 39, 11, 1).mention, {52});
  });

  test("Abu Ja'far's «يَسۡتَهۡزُونَ» cites «وَيَحْذِفُ مُسْتَهْزُونَ»", () {
    Reference of(int s, int a, int w, String text, String hafs, String d) =>
        manzumat.referenceOf(
          Variant(
            riwayaId: 'ibn_wardan',
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: text,
            kind: VariantKind.hamza,
            description: d,
            rule: 'hamza_hadhf',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
    const d = 'بضم الزاي وحذف الهمزة';
    expect(of(6, 5, 11, 'يَسۡتَهۡزُونَ', 'يَسۡتَهۡزِءُونَ', d).mention, {32});
    expect(of(2, 14, 15, 'مُسۡتَهۡزُونَ', 'مُسۡتَهۡزِءُونَ', d).mention, {32});
    expect(
      of(
        21,
        41,
        12,
        'يَسۡتَهۡزُونَ',
        'يَسۡتَهۡزِءُونَ',
        'بضم الزاء وحذف الهمزة',
      ).mention,
      {32},
    );
    expect(
      of(
        15,
        95,
        2,
        'ٱلۡمُسۡتَهۡزِينَ',
        'ٱلۡمُسۡتَهۡزِءِينَ',
        'بحذف الهمزة بعد الزاي',
      ).mention,
      {32, 33},
    );
  });

  test('«إِنَّهُۥ مَنۡ عَمِلَ» cites «وَإِنَّ بِفَتْحٍ عَمَّ نَصْرًا»', () {
    for (final (id, w) in [('bazzi', 13), ('qunbul', 24), ('qalun', 24)]) {
      final v = Variant(
        riwayaId: id,
        surah: 6,
        ayah: 54,
        word: w,
        count: 1,
        text: 'إِنَّهُۥ',
        kind: VariantKind.farsh,
        description: 'بكسر الهمزة',
      );
      final r = manzumat.referenceOf(
        v,
        'أَنَّهُۥ',
        6,
        surahs,
        entries: book.at(6, 54, w),
      );
      expect(r.mention, {641}, reason: '$id $w');
    }
  });

  test("Abu Ja'far's «فَإِنَّهُۥ» cites «وَحُزْ فَتْحَ إِنَّهْ»", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 6,
        ayah: 54,
        word: 24,
        count: 1,
        text: 'فَإِنَّهُۥ',
        kind: VariantKind.farsh,
        description: 'بكسر الهمزة',
      );
      final r = manzumat.referenceOf(
        v,
        'فَأَنَّهُۥ',
        6,
        surahs,
        entries: book.at(6, 54, 24),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {106}, reason: id);
    }
  });

  test("Qalun's «وَمَحْيَايْ» cites «وَمَحْيَايَ وَالإِسْكَانُ»", () {
    final v = Variant(
      riwayaId: 'qalun',
      surah: 6,
      ayah: 162,
      word: 4,
      count: 1,
      text: 'وَمَحْيَايْ',
      kind: VariantKind.farsh,
      description: 'بإسكان الياء مع المد المشبع',
    );
    final r = manzumat.referenceOf(
      v,
      'وَمَحۡيَايَ',
      6,
      surahs,
      entries: book.at(6, 162, 4),
    );
    expect(r.poem, Poem.shatibiyya);
    expect(r.mention, {680});
  });

  test("Abu Ja'far's «كَهَيَّةِ» cites «وَجُزْءًا ادْغِمْ كَهَيْئَهْ»", () {
    for (final (s, a, w) in const [(3, 49, 15), (5, 110, 30)]) {
      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final v = Variant(
          riwayaId: id,
          surah: s,
          ayah: a,
          word: w,
          count: 1,
          text: 'كَهَيَّةِ',
          kind: VariantKind.hamza,
          description: 'بإبدال الهمزة ياءً وإدغام الياء فيها',
          rule: 'ibdal_single',
        );
        final r = manzumat.referenceOf(
          v,
          'كَهَيۡـَٔةِ',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.durrah, reason: '$id $s:$a');
        expect(r.mention, {33}, reason: '$id $s:$a');
      }
    }
  });

  test("Abu Ja'far's «وَمَحْيَايْ» cites «وَغَيْرَ مَحْيَايَ»", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 6,
        ayah: 162,
        word: 4,
        count: 1,
        text: 'وَمَحْيَايْ',
        kind: VariantKind.farsh,
        description: 'بإسكان الياء مع المد المشبع',
      );
      final r = manzumat.referenceOf(
        v,
        'وَمَحۡيَايَ',
        6,
        surahs,
        entries: book.at(6, 162, 4),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {53}, reason: id);
    }
  });

  test('«وَأَنَا» of الأنعام ١٦٣ cites «وَمَدُّ أَنَا فِي الْوَصْلِ»', () {
    for (final id in ['qalun', 'ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 6,
        ayah: 163,
        word: 5,
        count: 1,
        text: 'وَأَنَا',
        kind: VariantKind.usul,
        description: 'بإثبات الألف وصلاً',
        rule: 'ana_madd',
      );
      final r = manzumat.referenceOf(
        v,
        'وَأَنَا۠',
        6,
        surahs,
        entries: book.at(6, 163, 5),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {521}, reason: id);
    }
  });

  test('«أُكْلُهُۥ» and «حِصَادِهِۦ» of الأنعام ١٤١ cite their verses', () {
    for (final (id, w, hafs, text, how, cited) in const [
      ('qalun', 10, 'أُكُلُهُۥ', 'أُكْلُهُۥ', 'بإسكان الكاف', {524}),
      ('bazzi', 10, 'أُكُلُهُۥ', 'أُكۡلُهُۥ', 'بإسكان الكاف', {524}),
      ('qunbul', 10, 'أُكُلُهُۥ', 'أُكۡلُهُۥ', 'بإسكان الكاف', {524}),
      ('qalun', 24, 'حَصَادِهِۦ', 'حِصَادِهِۦ', 'بكسر الحاء', {675, 676}),
      ('bazzi', 24, 'حَصَادِهِۦ', 'حِصَادِهِۦ', 'بكسر الحاء', {675, 676}),
      ('ibn_wardan', 24, 'حَصَادِهِۦ', 'حِصَادِهِۦ', 'بكسر الحاء', {675, 676}),
      ('ibn_jammaz', 24, 'حَصَادِهِۦ', 'حِصَادِهِۦ', 'بكسر الحاء', {675, 676}),
    ]) {
      final v = Variant(
        riwayaId: id,
        surah: 6,
        ayah: 141,
        word: w,
        count: 1,
        text: text,
        kind: VariantKind.farsh,
        description: how,
      );
      final r = manzumat.referenceOf(
        v,
        hafs,
        6,
        surahs,
        entries: book.at(6, 141, w),
      );
      expect(r.poem, Poem.shatibiyya, reason: '$id $w');
      expect(r.mention, cited, reason: '$id $w');
    }
  });

  test('«وَخَرَّقُواْ» cites «خَرَّقُوا ثِقْلُهُ انْجَلَا»', () {
    for (final id in ['qalun', 'ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 6,
        ayah: 100,
        word: 5,
        count: 1,
        text: 'وَخَرَّقُواْ',
        kind: VariantKind.farsh,
        description: 'بتشديد الراء',
      );
      final r = manzumat.referenceOf(
        v,
        'وَخَرَّقُواْ',
        6,
        surahs,
        entries: book.at(6, 100, 5),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {656}, reason: id);
    }
  });

  test("«لَسِحۡرٞ» (يونس ٢), Abu Ja'far's as Qalun's: «سَاحِرٌ ظُبَى»", () {
    for (final id in ['qalun', 'warsh', 'ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 10,
        ayah: 2,
        word: 24,
        count: 1,
        text: 'لَسِحۡرٞ',
        kind: VariantKind.farsh,
        description: 'بكسر السين وحذف الألف وإسكان الحاء',
      );
      final r = manzumat.referenceOf(
        v,
        'لَسَٰحِرٞ',
        10,
        surahs,
        entries: book.at(10, 2, 24),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {742}, reason: id);
    }
  });

  test(
    "«تَذَّكَّرُونَ» cites «وَتَذَّكَّرُونَ الْكُلُّ خَفَّ عَلَى شَذَا», Abu "
    "Ja'far's with the Durrah's asl; Qunbul's «ضِئَآءٗ» «وَحَيْثُ ضِيَاءً»",
    () {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final v = Variant(
          riwayaId: id,
          surah: 10,
          ayah: 3,
          word: 28,
          count: 1,
          text: 'تَذَّكَّرُونَ',
          kind: VariantKind.farsh,
          description: 'بتشديد الذال',
        );
        final r = manzumat.referenceOf(
          v,
          'تَذَكَّرُونَ',
          10,
          surahs,
          entries: book.at(10, 3, 28),
        );
        // Abu Ja'far's from the Durrah alone: as Nafi', it silent.
        // Abu Ja'far's: the Durrah silent, its asl's two bayts before it.
        expect(r.poem, Poem.shatibiyya, reason: id);
        expect(r.mention, {677}, reason: id);
        expect(
          [for (final b in r.asl) b.n],
          id.startsWith('ibn_') ? [7, 8] : isEmpty,
          reason: id,
        );
      }
      for (final (s, a, w) in [(10, 5, 4), (21, 48, 5), (28, 71, 16)]) {
        final v = Variant(
          riwayaId: 'qunbul',
          surah: s,
          ayah: a,
          word: w,
          count: 1,
          text: 'ضِئَآءٗ',
          kind: VariantKind.farsh,
          description: 'بإبدال الياء همزة مفتوحة',
        );
        final r = manzumat.referenceOf(
          v,
          'ضِيَآءٗ',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.mention, {742}, reason: '$s:$a');
      }
    },
  );

  test(
    "Ibn Kathir's «وَلَا۟ أَدۡرَىٰكُمُۥ» cites «وَقَصْرُ وَلاَ هَادٍ بِخُلْفٍ "
    "زَكَا»",
    () {
      for (final id in ['bazzi', 'qunbul']) {
        final v = Variant(
          riwayaId: id,
          surah: 10,
          ayah: 16,
          word: 7,
          count: 2,
          text: 'وَلَا۟ أَدۡرَىٰكُمُۥ',
          kind: VariantKind.farsh,
          description: 'بقصر اللام أي بحذف المد بعدها',
        );
        final r = manzumat.referenceOf(
          v,
          'وَلَآ',
          10,
          surahs,
          entries: book.at(10, 16, 7),
        );
        expect(r.poem, Poem.shatibiyya, reason: id);
        expect(r.mention, {744}, reason: id);
      }
    },
  );

  test("Abu Ja'far's «تَجۡمَعُونَ» cites «يَجْمَعُوا طَلَى» and «إِذًا»", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 10,
        ayah: 58,
        word: 9,
        count: 1,
        text: 'تَجۡمَعُونَ',
        kind: VariantKind.farsh,
        description: 'بالتاء',
      );
      final r = manzumat.referenceOf(
        v,
        'يَجۡمَعُونَ',
        10,
        surahs,
        entries: book.at(10, 58, 9),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {129, 130}, reason: id);
    }
  });

  test("Abu Ja'far's «ءَآلسِّحۡرُ» cites «اسْئَلَا» and «ءَأَلسِّحْرُ أَمْ أَخْبِرْ»; "
      "Khalaf's «فَسَلِ» «وَسَلْ مَعْ فَسَلْ فَشَا»", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 10,
        ayah: 81,
        word: 7,
        count: 1,
        text: 'ءَآلسِّحۡرُ',
        kind: VariantKind.hamza,
        rule: 'hamza_wasl',
        description: 'بوجهين',
      );
      final r = manzumat.referenceOf(
        v,
        'ٱلسِّحۡرُۖ',
        10,
        surahs,
        entries: book.at(10, 81, 7),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {130, 131}, reason: id);
    }
    for (final id in ['ishaq', 'idris']) {
      for (final (s, a, w) in [(10, 94, 7), (4, 32, 17), (43, 45, 0)]) {
        final v = Variant(
          riwayaId: id,
          surah: s,
          ayah: a,
          word: w,
          count: 1,
          text: 'فَسَلِ',
          kind: VariantKind.farsh,
          description: 'بفتح السين وحذف الهمزة',
        );
        final r = manzumat.referenceOf(
          v,
          'فَسۡـَٔلِ',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.durrah, reason: '$id $s:$a');
        expect(r.mention, {37}, reason: '$id $s:$a');
      }
    }
  });

  test(
    "Hud: Abu Ja'far's «يُضَعَّفُ» and «أَنِّي لَكُمۡ» from the Durrah; "
    "«مُجۡرَىٰهَا» «يَٰبُنَيِّ» and «ٱرۡكَب مَّعَنَا» from the Shatibiyya",
    () {
      Reference ref(
        String id,
        int a,
        int w,
        String text,
        String hafs, {
        String description = '',
        String rule = '',
        bool usul = false,
      }) {
        final v = Variant(
          riwayaId: id,
          surah: 11,
          ayah: a,
          word: w,
          count: 1,
          text: text,
          kind: usul ? VariantKind.usul : VariantKind.farsh,
          description: description,
          rule: rule,
        );
        return manzumat.referenceOf(
          v,
          hafs,
          11,
          surahs,
          entries: book.at(11, a, w),
        );
      }

      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final da = ref(
          id,
          20,
          14,
          'يُضَعَّفُ',
          'يُضَٰعَفُ',
          description: 'بحذف الألف وتشديد العين',
        );
        expect(da.poem, Poem.durrah, reason: id);
        expect(da.mention, {81}, reason: id);
        final anni = ref(
          id,
          25,
          5,
          'أَنِّي',
          'إِنِّي',
          description: 'بفتح الهمزة',
        );
        expect(anni.poem, Poem.durrah, reason: id);
        expect(anni.mention, {131}, reason: id);
        final irkab = ref(
          id,
          42,
          13,
          'ٱرۡكَبۡ مَعَنَا',
          'ٱرۡكَب',
          description: 'بالإظهار',
        );
        expect(irkab.poem, Poem.durrah, reason: id);
        expect(irkab.mention, {41}, reason: id);
      }
      for (final id in ['qalun', 'bazzi', 'qunbul']) {
        // As Hafs in Taha: the bayt of those who read them otherwise.
        final waadna = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 20,
            ayah: 80,
            word: 6,
            count: 1,
            text: 'وَوَٰعَدۡنَٰكُمۡ',
            kind: VariantKind.farsh,
            description: 'بالألف',
          ),
          'وَوَٰعَدۡنَٰكُمۡ',
          20,
          surahs,
          entries: book.at(20, 80, 6),
        );
        expect(waadna.mention, {453, 879}, reason: id);
        final anjayna = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 20,
            ayah: 80,
            word: 3,
            count: 1,
            text: 'أَنجَيۡنَٰكُم',
            kind: VariantKind.farsh,
            description: 'بالنون',
          ),
          'أَنجَيۡنَٰكُم',
          20,
          surahs,
          entries: book.at(20, 80, 3),
        );
        expect(anjayna.mention, {879}, reason: id);
        final razaqna = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 20,
            ayah: 81,
            word: 4,
            count: 1,
            text: 'رَزَقۡنَٰكُمۡ',
            kind: VariantKind.farsh,
            description: 'بالنون',
          ),
          'رَزَقۡنَٰكُمۡ',
          20,
          surahs,
          entries: book.at(20, 81, 4),
        );
        expect(razaqna.mention, {879}, reason: id);
        final majraha = ref(
          id,
          41,
          5,
          'مُجۡرَىٰهَا',
          'مَجۡر۪ىٰهَا',
          description: 'بضم الميم وفتح الراء وعدم إمالتها',
        );
        expect(majraha.poem, Poem.shatibiyya, reason: id);
        expect(majraha.mention, {757}, reason: id);
        final bunayya = ref(
          id,
          42,
          12,
          'يَٰبُنَيِّ',
          'يَٰبُنَيَّ',
          description: 'بكسر الياء',
        );
        expect(bunayya.poem, Poem.shatibiyya, reason: id);
        expect(bunayya.mention, {757}, reason: id);
        final irkab = ref(
          id,
          42,
          13,
          'ٱرۡكَب مَّعَنَا',
          'ٱرۡكَب',
          description: 'بإدغام الباء في الميم',
          rule: 'idgham_saghir',
          usul: true,
        );
        expect(irkab.poem, Poem.shatibiyya, reason: id);
        expect(irkab.mention, {284}, reason: id);
        final salat = ref(
          id,
          87,
          2,
          'أَصَلَوَٰتُكَ',
          'أَصَلَوٰتُكَ',
          description: 'بالجمع',
        );
        expect(salat.poem, Poem.shatibiyya, reason: id);
        expect(salat.mention, {733, 734}, reason: id);
        if (id != 'qalun') {
          final nasha = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 12,
              ayah: 56,
              word: 8,
              count: 1,
              text: 'نَشَآءُۚ',
              kind: VariantKind.farsh,
              description: 'بالنون',
            ),
            'يَشَآءُۚ',
            12,
            surahs,
            entries: book.at(12, 56, 8),
          );
          expect(nasha.poem, Poem.shatibiyya, reason: id);
          expect(nasha.mention, {780}, reason: id);
          final ansani = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 18,
              ayah: 63,
              word: 10,
              count: 1,
              text: 'أَنسَىٰنِيهِۦ',
              kind: VariantKind.farsh,
              description: 'بكسر الهاء',
            ),
            'أَنسَىٰنِيهُ',
            18,
            surahs,
            entries: book.at(18, 63, 10),
          );
          expect(ansani.poem, Poem.shatibiyya, reason: id);
          expect(ansani.mention, {844}, reason: id);
          final yudkhal = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 19,
              ayah: 60,
              word: 7,
              count: 1,
              text: 'يُدۡخَلُونَ',
              kind: VariantKind.farsh,
              description: 'بضم الياء وفتح الخاء',
            ),
            'يَدۡخُلُونَ',
            19,
            surahs,
            entries: book.at(19, 60, 7),
          );
          expect(yudkhal.mention, {606, 607}, reason: id);
          final sayudkhal = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 40,
              ayah: 60,
              word: 10,
              count: 1,
              text: 'سَيُدۡخَلُونَ',
              kind: VariantKind.farsh,
              description: 'بضم الياء وفتح الخاء',
            ),
            'سَيَدۡخُلُونَ',
            40,
            surahs,
            entries: book.at(40, 60, 10),
          );
          expect(sayudkhal.mention, {606}, reason: id);
          final yuqatilun = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 22,
              ayah: 39,
              word: 2,
              count: 1,
              text: 'يُقَٰتِلُونَ',
              kind: VariantKind.farsh,
              description: 'بكسر التاء',
            ),
            'يُقَٰتَلُونَ',
            22,
            surahs,
            entries: book.at(22, 39, 2),
          );
          expect(yuqatilun.mention, {899}, reason: id);
          for (final (s, a, w) in [(23, 55, 0), (2, 273, 11), (104, 3, 0)]) {
            final r = manzumat.referenceOf(
              Variant(
                riwayaId: id,
                surah: s,
                ayah: a,
                word: w,
                count: 1,
                text: 'يَحۡسِبُ',
                kind: VariantKind.farsh,
                description: 'بكسر السين',
              ),
              'يَحۡسَبُ',
              s,
              surahs,
              entries: book.at(s, a, w),
            );
            expect(r.mention, {538}, reason: '$id $s:$a');
          }
          for (final (s, a, w, own) in [
            (3, 178, 1, {579}),
            (3, 188, 13, {583, 584}),
            (8, 59, 1, {720}),
          ]) {
            final r = manzumat.referenceOf(
              Variant(
                riwayaId: id,
                surah: s,
                ayah: a,
                word: w,
                count: 1,
                text: 'يَحۡسِبَنَّ',
                kind: VariantKind.farsh,
                description: 'بكسر السين',
              ),
              'يَحۡسَبَنَّ',
              s,
              surahs,
              entries: book.at(s, a, w),
            );
            expect(r.mention, {538, ...own}, reason: '$id $s:$a');
          }
          for (final (s, a) in [(7, 111), (26, 36)]) {
            final r = manzumat.referenceOf(
              Variant(
                riwayaId: id,
                surah: s,
                ayah: a,
                word: 1,
                count: 1,
                text: 'أَرۡجِـٔۡهُۥ',
                kind: VariantKind.farsh,
                description: 'الهمز',
              ),
              'أَرۡجِهۡ',
              s,
              surahs,
              entries: book.at(s, a, 1),
            );
            expect(r.mention, {166, 167}, reason: '$id $s:$a');
          }
          final rih = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 25,
              ayah: 48,
              word: 3,
              count: 1,
              text: 'ٱلرِّيحَ',
              kind: VariantKind.farsh,
              description: 'بإسكان الياء وحذف الألف',
            ),
            'ٱلرِّيَٰحَ',
            25,
            surahs,
            entries: book.at(25, 48, 3),
          );
          expect(rih.mention, {490, 491, 492}, reason: id);
          final juyub = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 24,
              ayah: 31,
              word: 17,
              count: 1,
              text: 'جِيُوبِهِنَّۖ',
              kind: VariantKind.farsh,
              description: 'بكسر الجيم',
            ),
            'جُيُوبِهِنَّۖ',
            24,
            surahs,
            entries: book.at(24, 31, 17),
          );
          expect(juyub.mention, {628, 629}, reason: id);
          for (final (s, a, w) in [(2, 189, 12), (24, 27, 5), (24, 29, 5)]) {
            final r = manzumat.referenceOf(
              Variant(
                riwayaId: id,
                surah: s,
                ayah: a,
                word: w,
                count: 1,
                text: 'بِيُوتَ',
                kind: VariantKind.farsh,
                description: 'بكسر الباء',
              ),
              'بُيُوتَ',
              s,
              surahs,
              entries: book.at(s, a, w),
            );
            expect(r.mention, {503}, reason: '$id $s:$a');
          }
          final qulKam = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 23,
              ayah: 112,
              word: 0,
              count: 1,
              text: 'قُلۡ',
              kind: VariantKind.farsh,
              description: 'بضم القاف وحذف الألف وإسكان اللام',
            ),
            'قَٰلَ',
            23,
            surahs,
            entries: book.at(23, 112, 0),
          );
          expect(qulKam.mention, {911}, reason: id);
          if (id == 'bazzi') {
            final hayhat = manzumat.referenceOf(
              Variant(
                riwayaId: id,
                surah: 23,
                ayah: 36,
                word: 0,
                count: 1,
                text: '',
                kind: VariantKind.usul,
                description: 'بالوقف بالهاء',
                rule: 'rasm_stop',
              ),
              'هَيۡهَاتَ',
              23,
              surahs,
              entries: book.at(23, 36, 0),
            );
            expect(hayhat.mention, {379});
          }
          for (final (s, a, w) in [(17, 23, 18), (21, 67, 0), (46, 17, 3)]) {
            final uff = manzumat.referenceOf(
              Variant(
                riwayaId: id,
                surah: s,
                ayah: a,
                word: w,
                count: 1,
                text: 'أُفَّ',
                kind: VariantKind.farsh,
                description: 'بفتح الفاء دون تنوين',
              ),
              'أُفّٖ',
              s,
              surahs,
              entries: book.at(s, a, w),
            );
            expect(uff.poem, Poem.shatibiyya, reason: '$id $s:$a');
            expect(uff.mention, {818}, reason: '$id $s:$a');
          }
          for (final (s, a, w) in [(19, 2, 4), (19, 7, 0), (3, 37, 9)]) {
            final z = manzumat.referenceOf(
              Variant(
                riwayaId: id,
                surah: s,
                ayah: a,
                word: w,
                count: 1,
                text: 'زَكَرِيَّآءَ',
                kind: VariantKind.hamza,
                description: 'بزيادة الهمزة',
              ),
              'زَكَرِيَّا',
              s,
              surahs,
              entries: book.at(s, a, w),
            );
            expect(z.poem, Poem.shatibiyya, reason: '$id $s:$a');
            expect(z.mention, {553}, reason: '$id $s:$a');
          }
          for (final (a, w, text, n) in [
            (87, 12, 'نُّكۡرٗا', 618),
            (93, 4, 'ٱلسَّدَّيۡنِ', 851),
            (94, 18, 'سَدّٗا', 851),
            (98, 10, 'دَكًّا', 697),
          ]) {
            final r = manzumat.referenceOf(
              Variant(
                riwayaId: id,
                surah: 18,
                ayah: a,
                word: w,
                count: 1,
                text: text,
                kind: VariantKind.farsh,
              ),
              text,
              18,
              surahs,
              entries: book.at(18, a, w),
            );
            expect(r.mention, {n}, reason: '$id $a');
          }
          for (final (a, w, text, hafs, n) in [
            (70, 4, 'تَسۡـَٔلۡنِي', 'تَسۡـَٔلۡنِي', 760),
            (74, 15, 'نُّكۡرٗا', 'نُّكۡرٗا', 618),
          ]) {
            final r = manzumat.referenceOf(
              Variant(
                riwayaId: id,
                surah: 18,
                ayah: a,
                word: w,
                count: 1,
                text: text,
                kind: VariantKind.farsh,
              ),
              hafs,
              18,
              surahs,
              entries: book.at(18, a, w),
            );
            expect(r.mention, {n}, reason: '$id $a');
          }
          final rubama = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 15,
              ayah: 2,
              word: 0,
              count: 1,
              text: 'رُّبَّمَا',
              kind: VariantKind.farsh,
              description: 'بتشديد الباء',
            ),
            'رُّبَمَا',
            15,
            surahs,
            entries: book.at(15, 2, 0),
          );
          expect(rubama.poem, Poem.shatibiyya, reason: id);
          expect(rubama.mention, {802}, reason: id);
          final kaain = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 12,
              ayah: 105,
              word: 0,
              count: 1,
              // As the riwaya's file writes it: the alif, then its madd.
              // As the riwaya's file writes it: the alif, then its madd.
              text: 'وَكَآئِن',
              kind: VariantKind.farsh,
              description: 'بإثبات الألف وكسر الهمزة وحذف الياء والمد',
            ),
            'وَكَأَيِّن',
            12,
            surahs,
            entries: book.at(12, 105, 0),
          );
          expect(kaain.poem, Poem.shatibiyya, reason: id);
          expect(kaain.mention, {570}, reason: id);
          if (id == 'bazzi') {
            for (final (s, a, w) in [(12, 80, 1), (12, 87, 7), (13, 31, 19)]) {
              final yas = manzumat.referenceOf(
                Variant(
                  riwayaId: id,
                  surah: s,
                  ayah: a,
                  word: w,
                  count: 1,
                  text: 'ٱسۡتَٰيَسُواْ',
                  kind: VariantKind.hamza,
                  rule: 'hamza_hadhf',
                  description: 'بخلف',
                ),
                'ٱسۡتَيۡـَٔسُواْ',
                s,
                surahs,
                entries: book.at(s, a, w),
              );
              expect(yas.poem, Poem.shatibiyya, reason: '$s:$a');
              expect(yas.mention, {782}, reason: '$s:$a');
            }
          }
          for (final (s, a, w, hafs) in [
            (12, 82, 0, 'وَسۡـَٔلِ'),
            (4, 32, 17, 'وَسۡـَٔلُواْ'),
          ]) {
            final sal = manzumat.referenceOf(
              Variant(
                riwayaId: id,
                surah: s,
                ayah: a,
                word: w,
                count: 1,
                text: 'وَسَلِ',
                kind: VariantKind.hamza,
                description: 'بنقل حركة الهمزة إلى السين وحذف الهمزة',
              ),
              hafs,
              s,
              surahs,
              entries: book.at(s, a, w),
            );
            expect(sal.poem, Poem.shatibiyya, reason: '$id $s:$a');
            expect(sal.mention, {598}, reason: '$id $s:$a');
          }
        }
      }
      // Abu Ja'far's «سَعِدُواْ» (هود ١٠٨), the Durrah silent: its asl's two,
      // then Nafi''s bayt, «وَفِي سَعِدُوا فَاضْمُمْ صِحَابًا».
      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final sa = ref(
          id,
          108,
          2,
          'سَعِدُواْ',
          'سُعِدُواْ',
          description: 'بفتح السين',
        );
        expect(sa.poem, Poem.shatibiyya, reason: id);
        expect(sa.mention, {766}, reason: id);
        expect([for (final b in sa.asl) b.n], [7, 8], reason: id);
        final inna = ref(
          id,
          111,
          0,
          'وَإِنَّ',
          'وَإِنَّ',
          description: 'بتشديد النون',
        );
        expect(inna.poem, Poem.durrah, reason: id);
        expect(inna.mention, {133}, reason: id);
        final zulaf = ref(
          id,
          114,
          4,
          'وَزُلُفٗا',
          'وَزُلَفٗا',
          description: 'بضم اللام',
        );
        expect(zulaf.poem, Poem.durrah, reason: id);
        expect(zulaf.mention, {134}, reason: id);
        final innaka = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 12,
            ayah: 90,
            word: 1,
            count: 1,
            text: 'إِنَّكَ',
            kind: VariantKind.hamza,
            description: 'بكسر الهمزة وحذف الهمزة',
          ),
          'أَءِنَّكَ',
          12,
          surahs,
          entries: book.at(12, 90, 1),
        );
        expect(innaka.poem, Poem.durrah, reason: id);
        expect(innaka.mention, {24}, reason: id);
        final ahab = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 19,
            ayah: 19,
            word: 5,
            count: 1,
            text: 'لِأَهَبَ',
            kind: VariantKind.farsh,
            description: 'بالهمزة',
          ),
          'لِأَهَبَ',
          19,
          surahs,
          entries: book.at(19, 19, 5),
        );
        expect(ahab.poem, Poem.durrah, reason: id);
        expect(ahab.mention, {153}, reason: id);
        final riy = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 19,
            ayah: 74,
            word: 8,
            count: 1,
            text: 'وَرِيًّا',
            kind: VariantKind.hamza,
            description:
                'بإبدال الهمزة ياءً ساكنة وإدغامها في الياء التي تليها',
          ),
          'وَرِءۡيٗا',
          19,
          surahs,
          entries: book.at(19, 74, 8),
        );
        expect(riy.poem, Poem.durrah, reason: id);
        expect(riy.mention, {28}, reason: id);
        final yashat = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 20,
            ayah: 61,
            word: 9,
            count: 1,
            text: 'فَيَسۡحَتَكُمُۥ',
            kind: VariantKind.farsh,
            description: 'بفتح الياء والحاء',
          ),
          'فَيُسۡحِتَكُم',
          20,
          surahs,
          entries: book.at(20, 61, 9),
        );
        expect(yashat.poem, Poem.durrah, reason: id);
        expect(yashat.mention, {158}, reason: id);
        final tuhsin = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 21,
            ayah: 80,
            word: 4,
            count: 1,
            text: 'لِتُحۡصِنَكُم',
            kind: VariantKind.farsh,
            description: 'بالتاء',
          ),
          'لِتُحۡصِنَكُم',
          21,
          surahs,
          entries: book.at(21, 80, 4),
        );
        expect(tuhsin.poem, Poem.durrah, reason: id);
        expect(tuhsin.mention, {162}, reason: id);
        for (final (s, a) in [(7, 111), (26, 36)]) {
          final r = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: s,
              ayah: a,
              word: 1,
              count: 1,
              text: 'أَرۡجِهِ',
              kind: VariantKind.farsh,
              description: 'بكسر الهاء دون صلة',
            ),
            'أَرۡجِهۡ',
            s,
            surahs,
            entries: book.at(s, a, 1),
          );
          expect(r.poem, Poem.durrah, reason: '$id $s:$a');
          expect(r.mention, {20}, reason: '$id $s:$a');
        }
        for (final (s, a, w) in [(25, 69, 0), (2, 245, 7), (57, 18, 7)]) {
          final r = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: s,
              ayah: a,
              word: w,
              count: 1,
              text: 'يُضَعَّفۡ',
              kind: VariantKind.farsh,
              description: 'بحذف الألف وتشديد العين',
            ),
            'يُضَٰعَفۡ',
            s,
            surahs,
            entries: book.at(s, a, w),
          );
          expect(r.poem, Poem.durrah, reason: '$id $s:$a');
          expect(r.mention, {81}, reason: '$id $s:$a');
        }
        for (final (s, a, w) in [(23, 55, 0), (18, 104, 7), (104, 3, 0)]) {
          final r = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: s,
              ayah: a,
              word: w,
              count: 1,
              text: 'يَحۡسَبُ',
              kind: VariantKind.farsh,
              description: 'بفتح السين',
            ),
            'يَحۡسَبُ',
            s,
            surahs,
            entries: book.at(s, a, w),
          );
          expect(r.poem, Poem.durrah, reason: '$id $s:$a');
          expect(r.mention, {83}, reason: '$id $s:$a');
        }
        for (final (s, a, w) in [(2, 189, 12), (24, 27, 5), (24, 29, 5)]) {
          final r = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: s,
              ayah: a,
              word: w,
              count: 1,
              text: 'بُيُوتَ',
              kind: VariantKind.farsh,
              description: 'بضم الباء',
            ),
            'بُيُوتَ',
            s,
            surahs,
            entries: book.at(s, a, w),
          );
          expect(r.poem, Poem.durrah, reason: '$id $s:$a');
          expect(r.mention, {77}, reason: '$id $s:$a');
        }
        for (final (s, a, w, own) in [
          (3, 178, 1, <int>{}),
          (3, 188, 1, <int>{}),
          (8, 59, 1, {119}),
          (24, 57, 1, {171}),
        ]) {
          final r = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: s,
              ayah: a,
              word: w,
              count: 1,
              text: 'يَحۡسَبَنَّ',
              kind: VariantKind.farsh,
              description: 'بفتح السين',
            ),
            'يَحۡسَبَنَّ',
            s,
            surahs,
            entries: book.at(s, a, w),
          );
          expect(r.poem, Poem.durrah, reason: '$id $s:$a');
          expect(r.mention, {83, ...own}, reason: '$id $s:$a');
        }
        for (final (s, a, w, text, hafs) in [
          (21, 112, 1, 'رَبُّ', 'رَبِّ'),
          (22, 5, 63, 'وَرَبَـَٔتۡ', 'وَرَبَتۡ'),
          (41, 39, 11, 'وَرَبَـَٔتۡ', 'وَرَبَتۡ'),
        ]) {
          final r = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: s,
              ayah: a,
              word: w,
              count: 1,
              text: text,
              kind: VariantKind.farsh,
              description: 'بضم الباء وصلاً',
            ),
            hafs,
            s,
            surahs,
            entries: book.at(s, a, w),
          );
          expect(r.poem, Poem.durrah, reason: '$id $s:$a');
          expect(r.mention, {164}, reason: '$id $s:$a');
        }
        final waadnaAj = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 20,
            ayah: 80,
            word: 6,
            count: 1,
            text: 'وَوَعَدۡنَٰكُمُۥ',
            kind: VariantKind.farsh,
            description: 'بحذف الألف',
          ),
          'وَوَٰعَدۡنَٰكُمۡ',
          20,
          surahs,
          entries: book.at(20, 80, 6),
        );
        expect(waadnaAj.mention, {66}, reason: id);
        final najzi = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 16,
            ayah: 96,
            word: 7,
            count: 1,
            text: 'وَلَنَجۡزِيَنَّ',
            kind: VariantKind.farsh,
            description: 'بالنون',
          ),
          'وَلَنَجۡزِيَنَّ',
          16,
          surahs,
          entries: book.at(16, 96, 7),
        );
        expect(najzi.poem, Poem.durrah, reason: id);
        expect(najzi.mention, {143}, reason: id);
        final yukhraj = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 17,
            ayah: 13,
            word: 6,
            count: 1,
            text: 'وَيُخۡرَجُ',
            kind: VariantKind.farsh,
            description: 'بياء مضمومة وفتح الراء',
          ),
          'وَنُخۡرِجُ',
          17,
          surahs,
          entries: book.at(17, 13, 6),
        );
        expect(yukhraj.poem, Poem.durrah, reason: id);
        expect(yukhraj.mention, {143, 144}, reason: id);
        final khata = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 17,
            ayah: 31,
            word: 11,
            count: 1,
            text: 'خَطَأً',
            kind: VariantKind.farsh,
            description: 'بفتح الخاء والطاء وبعدهما همزة منونة بالفتح',
          ),
          'خِطۡـٔٗا',
          17,
          surahs,
          entries: book.at(17, 31, 11),
        );
        expect(khata.poem, Poem.durrah, reason: id);
        expect(khata.mention, {145}, reason: id);
        // «وَنَآءَ»: the Shatibiyya's «نَآى أَخِّرْ مَعاً هَمْزَهُ مَلَا», the Durrah's
        // «نَاءَ أُدْ مَعًا» over it.
        for (final (s, a) in [(17, 83), (41, 51)]) {
          final naa = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: s,
              ayah: a,
              word: 5,
              count: 1,
              text: 'وَنَآءَ',
              kind: VariantKind.farsh,
              description: 'بألف بعد النون مع المد المتصل',
            ),
            'وَنَـَٔا',
            s,
            surahs,
            entries: book.at(s, a, 5),
          );
          expect(naa.poem, Poem.shatibiyya, reason: '$id $s');
          expect(naa.mention, {826}, reason: '$id $s');
          expect([for (final b in naa.asl) b.n], [147], reason: '$id $s');
        }
        final allah = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 14,
            ayah: 2,
            word: 0,
            count: 1,
            text: 'ٱللَّهُ',
            kind: VariantKind.farsh,
            description: 'برفع الهاء',
          ),
          'ٱللَّهِ',
          14,
          surahs,
          entries: book.at(14, 2, 0),
        );
        expect(allah.poem, Poem.durrah, reason: id);
        expect(allah.mention, {138}, reason: id);
        final nunji = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 12,
            ayah: 110,
            word: 10,
            count: 1,
            text: 'فَنُـۨجِي',
            kind: VariantKind.farsh,
            description: 'بزيادة النون وتخفيف الجيم وإسكان الياء',
          ),
          'فَنُجِّيَ',
          12,
          surahs,
          entries: book.at(12, 110, 10),
        );
        // The Durrah's «نُجِّيَ حَامِدٌ» is Ya'qub's: its asl's two, then Nafi''s.
        expect(nunji.poem, Poem.shatibiyya, reason: id);
        expect(nunji.mention, isNotEmpty, reason: id);
        expect([for (final b in nunji.asl) b.n], [7, 8], reason: id);
        final ukul = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 13,
            ayah: 4,
            word: 20,
            count: 1,
            text: 'ٱلۡأُكُلِۚ',
            kind: VariantKind.farsh,
            description: 'بضم الكاف',
          ),
          'ٱلۡأُكُلِۚ',
          13,
          surahs,
          entries: book.at(13, 4, 20),
        );
        expect(ukul.poem, Poem.durrah, reason: id);
        expect(ukul.mention, {74, 75}, reason: id);
        final ruub = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 18,
            ayah: 18,
            word: 21,
            count: 1,
            text: 'رُعُبٗا',
            kind: VariantKind.farsh,
            description: 'بضم العين',
          ),
          'رُعۡبٗا',
          18,
          surahs,
          entries: book.at(18, 18, 21),
        );
        expect(ruub.poem, Poem.durrah, reason: id);
        expect(ruub.mention, {74, 75}, reason: id);
        final usr = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 18,
            ayah: 73,
            word: 9,
            count: 1,
            text: 'عُسُرٗا',
            kind: VariantKind.farsh,
            description: 'بضم السين',
          ),
          'عُسۡرٗا',
          18,
          surahs,
          entries: book.at(18, 73, 9),
        );
        expect(usr.poem, Poem.durrah, reason: id);
        expect(usr.mention, {74}, reason: id);
        final yusr = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 18,
            ayah: 88,
            word: 12,
            count: 1,
            text: 'يُسُرٗا',
            kind: VariantKind.farsh,
            description: 'بضم السين',
          ),
          'يُسۡرٗا',
          18,
          surahs,
          entries: book.at(18, 88, 12),
        );
        expect(yusr.mention, {74}, reason: id);
        final ruhm = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 18,
            ayah: 81,
            word: 8,
            count: 1,
            text: 'رُحُمٗا',
            kind: VariantKind.farsh,
            description: 'بضم الحاء',
          ),
          'رُحۡمٗا',
          18,
          surahs,
          entries: book.at(18, 81, 8),
        );
        expect(ruhm.poem, Poem.durrah, reason: id);
        expect(ruhm.mention, {74, 75}, reason: id);
        for (final (a, w) in [(34, 2), (42, 1)]) {
          final thamar = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: 18,
              ayah: a,
              word: w,
              count: 1,
              text: 'بِثَمَرِهِۦ',
              kind: VariantKind.farsh,
              description: 'بفتح الثاء والميم',
            ),
            'بِثَمَرِهِۦ',
            18,
            surahs,
            entries: book.at(18, a, w),
          );
          expect(thamar.poem, Poem.durrah, reason: '$id $a');
          expect(thamar.mention, {148}, reason: '$id $a');
        }
        final yarji = ref(
          id,
          123,
          5,
          'يَرۡجِعُ',
          'يُرۡجَعُ',
          description: 'بفتح الياء وكسر الجيم',
        );
        expect(yarji.poem, Poem.durrah, reason: id);
        expect(yarji.mention, {63, 64}, reason: id);
        final ashar = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 12,
            ayah: 4,
            word: 8,
            count: 1,
            text: 'عۡشَرَ',
            kind: VariantKind.farsh,
            description: 'بإسكان العين',
          ),
          'عَشَرَ',
          12,
          surahs,
          entries: book.at(12, 4, 8),
        );
        expect(ashar.poem, Poem.durrah, reason: id);
        expect(ashar.mention, {122, 123}, reason: id);
        final abata = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 12,
            ayah: 4,
            word: 4,
            count: 1,
            text: 'يَٰأَبَتَ',
            kind: VariantKind.farsh,
            description: 'فتح التاء',
          ),
          'يَٰٓأَبَتِ',
          12,
          surahs,
          entries: book.at(12, 4, 4),
        );
        expect(abata.poem, Poem.durrah, reason: id);
        expect(abata.mention, {136}, reason: id);
      }
      for (final id in ['qalun', 'bazzi', 'qunbul']) {
        for (final (w, text, how) in [
          (0, 'وَإِن', 'بإسكان النون مخففة'),
          (2, 'لَّمَا', 'بتخفيف الميم'),
        ]) {
          final r = ref(id, 111, w, text, '', description: how);
          expect(r.poem, Poem.shatibiyya, reason: '$id $w');
          expect(r.mention, {766, 767}, reason: '$id $w');
        }
      }
    },
  );

  test(
    "the second «نُنَجِّ» (يونس ١٠٣) cites «الْخِفُّ نُنْجِ رِضىً عَلَا» and "
    "«وَذَاكَ هُوَ الثَّانِي», Abu Ja'far's too",
    () {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final v = Variant(
          riwayaId: id,
          surah: 10,
          ayah: 103,
          word: 8,
          count: 1,
          text: 'نُنَجِّ',
          kind: VariantKind.farsh,
          description: 'بفتح النون وتشديد الجيم',
        );
        final r = manzumat.referenceOf(
          v,
          'نُنجِ',
          10,
          surahs,
          entries: book.at(10, 103, 8),
        );
        expect(r.poem, Poem.shatibiyya, reason: id);
        expect(r.mention, {753, 754}, reason: id);
      }
    },
  );

  test("Abu Ja'far's «يَنشُرُكُمُۥ» cites «وَيَنْشُرُكُمْ أُدْ»", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 10,
        ayah: 22,
        word: 2,
        count: 1,
        text: 'يَنشُرُكُمُۥ',
        kind: VariantKind.farsh,
        description: 'بفتح الياء وبعدها نون ساكنة ثم شين مضمومة',
      );
      final r = manzumat.referenceOf(
        v,
        'يُسَيِّرُكُمۡ',
        10,
        surahs,
        entries: book.at(10, 22, 2),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {128}, reason: id);
    }
  });

  test("Ibn Kathir's «فَمُسۡتَقِرّٞ» cites «وَاكْسِرْ بِمُسْتَقَرْ»", () {
    for (final id in ['bazzi', 'qunbul']) {
      final v = Variant(
        riwayaId: id,
        surah: 6,
        ayah: 98,
        word: 6,
        count: 1,
        text: 'فَمُسۡتَقِرّٞ',
        kind: VariantKind.farsh,
        description: 'بكسر القاف',
      );
      final r = manzumat.referenceOf(
        v,
        'فَمُسۡتَقَرّٞ',
        6,
        surahs,
        entries: book.at(6, 98, 6),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {656}, reason: id);
    }
  });

  test("Abu 'Amr's «مُرۡجَـُٔونَ» cites 734 from «تُرْجِئُ هَمْزُهُ»", () {
    for (final id in ['duri_abuamr', 'susi']) {
      final v = Variant(
        riwayaId: id,
        surah: 9,
        ayah: 106,
        word: 1,
        count: 1,
        text: 'مُرۡجَـُٔونَ',
        kind: VariantKind.hamza,
        description: 'بالهمز',
      );
      final r = manzumat.referenceOf(
        v,
        'مُرۡجَوۡنَ',
        9,
        surahs,
        entries: book.at(9, 106, 1),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {734}, reason: id);
      final cited = manzumat.citedPart(
        Poem.shatibiyya,
        id,
        manzumat.verses(Poem.shatibiyya).firstWhere((b) => b.n == 734),
        surah: 9,
        ayah: 106,
      );
      expect(cited.sadr, 'تُرْجِئُ هَمْزُهُ');
    }
  });

  test("Ibn Kathir's «ٱلرِّيحَ» cites 490 and 491, as in الروم", () {
    for (final id in ['bazzi', 'qunbul']) {
      for (final (s, a, w) in [(7, 57, 3), (27, 63, 8), (35, 9, 3)]) {
        final v = Variant(
          riwayaId: id,
          surah: s,
          ayah: a,
          word: w,
          count: 1,
          text: 'ٱلرِّيحَ',
          kind: VariantKind.farsh,
          description: 'بإسكان الياء وحذف الألف',
        );
        final r = manzumat.referenceOf(
          v,
          'ٱلرِّيَٰحَ',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, {490, 491}, reason: '$id $s:$a');
      }
    }
  });

  test("Abu Ja'far's «بَصۡطَةٗ» of الأعراف cites Durrah 81", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 7,
        ayah: 69,
        word: 21,
        count: 1,
        text: 'بَصۡطَةٗ',
        kind: VariantKind.farsh,
        description: 'بالصاد',
      );
      final r = manzumat.referenceOf(
        v,
        'بَصۜۡطَةٗۖ',
        7,
        surahs,
        entries: book.at(7, 69, 21),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {81}, reason: id);
    }
  });

  test("Abu Ja'far's «عَلَىٰٓ» of الأعراف ١٠٥ cites Durrah 115 and 116", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = Variant(
        riwayaId: id,
        surah: 7,
        ayah: 105,
        word: 1,
        count: 1,
        text: 'عَلَىٰٓ',
        kind: VariantKind.farsh,
        rule: 'comparison',
      );
      final r = manzumat.referenceOf(
        v,
        'عَلَىٰٓ',
        7,
        surahs,
        entries: book.at(7, 105, 1),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {115, 116}, reason: id);
    }
  });

  test('«ءَآمَنتُم» of Ashab al-Silah cites Shatibiyya 189-191', () {
    for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
      for (final (s, a, w) in [(7, 123, 2), (20, 71, 1), (26, 49, 1)]) {
        final v = Variant(
          riwayaId: id,
          surah: s,
          ayah: a,
          word: w,
          count: 1,
          text: 'ءَا۬ ٰم',
          kind: VariantKind.hamza,
          rule: 'tasheel_word',
        );
        final r = manzumat.referenceOf(
          v,
          'ءَامَنتُم',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, {189, 190, 191}, reason: '$id $s:$a');
      }
    }
  });

  test("the Durrah's bayts have al-Zubaydi's sharh, its letters put back", () {
    final told = [
      for (final b in manzumat.verses(Poem.durrah))
        if (manzumat.explanation(Poem.durrah, b.n) != null) b.n,
    ];
    expect(told.length, greaterThan(200));
    final e = manzumat.explanation(Poem.durrah, 10)!;
    expect(e.source, contains('الزبيدي'));
    expect(e.text, contains('الاستعاذة'));
    // «أَلَا ... وَقُلْ عَلَى لَهُ» (115-116) told together.
    expect(manzumat.explanation(Poem.durrah, 115), isNotNull);
    final all = {
      for (final b in manzumat.verses(Poem.durrah))
        manzumat.explanation(Poem.durrah, b.n)?.text ?? '',
    }.join(' ');
    // The font's letters: «عمى» for «على»، «ىذا» for «هذا»، «كتابو» for «كتابه».
    for (final wrong in ['عمى', 'ىذا', 'اليمز', 'كتابو', 'ازلت']) {
      // A word of its own: «أعمى»، «العمى» are words.
      expect(
        all,
        isNot(matches(RegExp('(^|[^ء-ي])$wrong([^ء-ي]|\$)'))),
        reason: wrong,
      );
    }
    // The Shatibiyya's, al-Qadi's «الوافي» (the user, 2026-12-08).
    expect(
      manzumat.explanation(Poem.shatibiyya, 1)!.source,
      contains('الوافي'),
    );
  });

  test('yuqattiluna and wa\'adna of الأعراف cite their verses', () {
    Reference of(String id, int s, int a, int w, String text, String hafs) =>
        manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            rule: 'comparison',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final k = of(id, 7, 161, 17, 'خَطِيٓـَٰٔتُكُمُۥ', 'خَطِيٓـَٰٔتِكُمۡۚ');
      expect(k.poem, Poem.durrah);
      expect(k.mention, {116, 117}, reason: id);
      // «يَبۡطُشُونَ»: the ta with the damma, wherever it comes.
      for (final (s, a, w) in [(7, 195, 7), (28, 19, 4), (44, 16, 1)]) {
        final r = of(id, s, a, w, 'يَبۡطُشُونَ', 'يَبۡطِشُونَ');
        expect(r.poem, Poem.durrah, reason: '$id $s:$a');
        expect(r.mention, {117}, reason: '$id $s:$a');
      }
      // «لَا يَتَّبِعُوكُمۡ»: doubled, as Hafs's.
      final y = of(id, 7, 193, 5, 'يَتَّبِعُوكُمُۥ', 'يَتَّبِعُوكُمۡۚ');
      expect(y.poem, Poem.durrah);
      expect(y.mention, {115}, reason: id);
      // «أَنَا۠ إِلَّا»: short before the broken hamza.
      for (final (s, a, w) in [(7, 188, 22), (26, 115, 1), (46, 9, 20)]) {
        final r = of(id, s, a, w, 'أَنَا۠', 'أَنَا۠');
        expect(r.poem, Poem.durrah, reason: '$id $s:$a');
        expect(r.mention, {118}, reason: '$id $s:$a');
      }
      // «بِيسٍ» (الأعراف ١٦٥): the Durrah tells it not, he reads as Nafi'.
      final b = of(id, 7, 165, 14, 'بِيسٍ', 'بَـِٔيسِۭ');
      expect(b.poem, Poem.shatibiyya, reason: id);
      expect(b.mention, {704}, reason: id);
      final s = of(id, 7, 163, 0, 'وَسۡأَلۡهُمُۥ', 'وَسۡـَٔلۡهُمۡ');
      expect(s.poem, Poem.durrah);
      expect(s.mention, {37}, reason: id);
      final q = of(id, 7, 141, 8, 'يُقَتِّلُونَ', 'يُقَتِّلُونَ');
      expect(q.poem, Poem.durrah);
      expect(q.mention, {115}, reason: id);
      for (final (s, a, w) in [(2, 51, 1), (7, 142, 0), (20, 80, 6)]) {
        final r = of(id, s, a, w, 'وَعَدۡنَا', 'وَٰعَدۡنَا');
        expect(r.poem, Poem.durrah);
        expect(r.mention, {66}, reason: '$id $s:$a');
      }
    }
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      // «طَٰٓئِفٞ»: «وَقُلْ طَائِفٌ طَيْفٌ رِضًى حَقُّهُ».
      final t = of(id, 7, 201, 5, 'طَيۡفٞ', 'طَٰٓئِفٞ');
      expect(t.poem, Poem.shatibiyya, reason: id);
      expect(t.mention, {712}, reason: id);
      for (final (s, a, w) in [(2, 51, 1), (7, 142, 0), (20, 80, 6)]) {
        final r = of(id, s, a, w, 'وَٰعَدۡنَا', 'وَٰعَدۡنَا');
        expect(r.poem, Poem.shatibiyya);
        // In Taha with the bayt of «وَاعَدْتُكُمْ» too.
        expect(r.mention, s == 20 ? {453, 879} : {453}, reason: '$id $s:$a');
      }
    }
  });

  test("Abu Ja'far's «يُنَجِّيكُم» cites «بِثَانٍ أَتَى»", () {
    for (final a in [63, 64]) {
      final v = Variant(
        riwayaId: 'ibn_jammaz',
        surah: 6,
        ayah: a,
        word: 2,
        count: 1,
        text: 'يُنَجِّيكُمُۥ',
        kind: VariantKind.usul,
        description: 'بصلة ميم الجمع',
      );
      final r = manzumat.referenceOf(
        v,
        'يُنَجِّيكُم',
        6,
        surahs,
        entries: book.at(6, a, 2),
      );
      expect(r.poem, Poem.durrah, reason: '$a');
      expect(r.mention, contains(107), reason: '$a');
    }
  });

  test("Abu Ja'far's «يُظۡلَمُونَ» cites «وَلَا يُظْلَمُوا أُدْ»", () {
    final v = Variant(
      riwayaId: 'ibn_wardan',
      surah: 4,
      ayah: 77,
      word: 45,
      count: 1,
      text: 'يُظۡلَمُونَ',
      kind: VariantKind.farsh,
      description: 'بالياء',
    );
    final r = manzumat.referenceOf(v, 'تُظۡلَمُونَ', 4, surahs);
    expect(r.poem, Poem.durrah);
    expect(r.mention, {96});
  });

  test("Abu Ja'far's «وَكَآئِ۬ن» cites «كَائِنْ»", () {
    final v = Variant(
      riwayaId: 'ibn_wardan',
      surah: 3,
      ayah: 146,
      word: 0,
      count: 1,
      text: 'وَكَآئِ۬ن',
      kind: VariantKind.farsh,
      description: 'بألف بعد الكاف وبعدها همزة مكسورة مسهلة ثم نون ساكنة',
    );
    final r = manzumat.referenceOf(v, 'وَكَأَيِّن', 3, surahs);
    expect(r.poem, Poem.durrah);
    expect(r.mention, {34});
  });

  test("Ibn Wardan's «مِلُ» cites «وَأَبْدِلْ أَمَّ مِلْءُ بِهِ انْقُلَا»", () {
    final r = ref(
      'ibn_wardan',
      3,
      'مِّلۡءُ',
      text: 'مِلُ',
      description: 'بضم اللام وحذف الهمزة',
      rule: 'naql',
      kind: VariantKind.hamza,
    );
    expect(r.poem, Poem.durrah);
    expect(r.mention, {36});
  });

  test("Abu Ja'far's «هَٰٓأَنتُمۡ» cites the Durrah", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = ref(
        id,
        3,
        'هَٰا۬نتُمُۥ',
        description: 'بإثبات الألف وتسهيل الهمزة',
        rule: 'ha_antum',
        kind: VariantKind.hamza,
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {33, 34}, reason: id);
    }
  });

  test(
    "Qalun's two faces of «ٱلتَّوۡرَىٰةَ» cite «وَبِالْخُلْفِ بَلَّلَا»",
    () {
      for (final surah in [3, 5, 62]) {
        final r = ref(
          'qalun',
          surah,
          'ٱلتَّوۡرَىٰةَ',
          description: 'بالتقليل بخلف، والراجح التقليل',
          rule: 'fath_taqlil',
          kind: VariantKind.usul,
        );
        expect(r.poem, Poem.shatibiyya);
        expect(r.mention, {546}, reason: '$surah');
      }
    },
  );

  test('«سراط» with the sin cites its own verse in every place', () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['qunbul', 'ruways', 'qalun', 'khallad']);
    // «وَعَنْدَ سِرَاطٍ وَالسِّرَاطَ لِ قُنْبُلَا»; «وَبِالسِّيْنِ طِبْ».
    for (final (id, verses) in [
      ('qunbul', {108}),
      ('ruways', {10, 11}),
    ]) {
      final sirat = [
        for (final v in variants.allOf(id))
          if (!v.isUsul &&
              v.text.replaceAll(RegExp('[ً-ٰ]'), '').contains('صۜرط'))
            v,
      ];
      expect(sirat.length, greaterThan(40), reason: id);
      for (final v in sirat) {
        final r = manzumat.referenceOf(
          v,
          quran.ayah(v.surah, v.ayah).words[v.word],
          v.surah,
          surahs,
          entries: book.at(v.surah, v.ayah, v.word),
        );
        expect(r.mention, verses, reason: '$id ${v.surah}:${v.ayah}');
      }
    }
    // «وَمَالِكِ يَوْمِ الدِّينِ رَاوِيهِ نَاَصِرٌ», without Hamzah's ishmam.
    for (final id in ['qunbul', 'qalun', 'khallad']) {
      final v = variants.at([id], 1, 4, 0).first;
      final r = manzumat.referenceOf(
        v,
        'مَٰلِكِ',
        1,
        surahs,
        entries: book.at(1, 4, 0),
      );
      expect(r.mention, {108}, reason: id);
    }
  });

  test("Abu Ja'far's «مستهزءون» and its bab are one hamza rule", () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ibn_wardan', 'ibn_jammaz']);
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final bab = [
        for (final v in variants.allOf(id))
          if (RegExp('تَهۡزِءُونَ|تَهۡزِءُوا')
              .hasMatch(quran.ayah(v.surah, v.ayah).words[v.word]))
            v,
      ];
      expect(bab.length, greaterThan(15), reason: id);
      for (final v in bab) {
        expect(v.kind, VariantKind.hamza, reason: '$id ${v.surah}:${v.ayah}');
        expect(v.description, contains('حذف الهمزة'));
        final r = manzumat.referenceOf(
          v,
          quran.ayah(v.surah, v.ayah).words[v.word],
          v.surah,
          surahs,
          entries: book.at(v.surah, v.ayah, v.word),
        );
        // «وَيَحْذِفُ مُسْتَهْزُونَ وَالْبَابَ مَعْ تَطَوْا يَطَوْا مُتَّكًا».
        expect(r.mention, contains(32), reason: '$id ${v.surah}:${v.ayah}');
      }
      // «أنبُوني» of the book (البقرة ٣١), in the same bab.
      final anbi = variants
          .at([id], 2, 31, 9)
          .where((v) => v.kind == VariantKind.hamza)
          .single;
      expect(anbi.text, 'أَنۢبُونِي');
      expect(manzumat.referenceOf(anbi, 'أَنۢبِـُٔونِي', 2, surahs).mention, {
        32,
      });
    }
    // «مُنْشُونَ خُلْفٌ بَدَا»: Ibn Wardan's two faces, Ibn Jammaz as Hafs.
    final munshi = variants
        .at(['ibn_wardan'], 56, 72, 5)
        .where((v) => v.rule != 'note')
        .single;
    expect(munshi.usulWays, hasLength(2));
    expect(munshi.usulWays.first, contains('المقدّم'));
    expect(variants.at(['ibn_jammaz'], 56, 72, 5), isEmpty);
  });

  test(
    'Nafi\'s hamza of «النبيء» a farsh, without it in «الصابئين» usul',
    () async {
      final quran = await QuranRepository.load();
      final variants = await VariantRepository.discover();
      await variants.ensureLoaded([
        'qalun',
        'warsh',
        'ibn_wardan',
        'ibn_jammaz',
      ]);
      for (final id in ['qalun', 'warsh']) {
        final nabiyyin = variants
            .at([id], 2, 61, 51)
            .where((v) => !v.isUsul)
            .single;
        // A farsh only (the user, 2026-12-24).
        expect(nabiyyin.inHamesh, isTrue, reason: id);
        expect(
          nabiyyin.description,
          'بإثبات الهمزة مع المد المتصل',
          reason: id,
        );
        // Its small ya after the hamza, apart from it.
        expect(nabiyyin.text, matches(RegExp('ـ[ِٕ]+ـۧ')), reason: id);
        expect(
          manzumat
              .referenceOf(nabiyyin, quran.ayah(2, 61).words[51], 2, surahs)
              .mention,
          {458},
        );
      }
      for (final id in ['qalun', 'warsh', 'ibn_wardan', 'ibn_jammaz']) {
        for (final (s, a, w) in [(2, 62, 6), (5, 69, 5), (22, 17, 5)]) {
          final rows = variants.at([id], s, a, w).toList();
          final v = rows.single;
          // «وَالصَّٰبُونَ» (المائدة ٦٩) a farsh (the user, 2027-01-01).
          expect(v.rule, s == 5 ? '' : 'hamza_hadhf', reason: '$id $s:$a');
          // The dagger alif, as Hafs's rasm; vowelled.
          expect(v.text, contains('صَّٰب'), reason: '$id $s:$a');
          expect(
            manzumat
                .referenceOf(v, quran.ayah(s, a).words[w], s, surahs)
                .mention,
            {460},
            reason: '$id $s:$a',
          );
        }
      }
    },
  );

  test('«هزؤا، كفؤا» with the hamza, one usul for six', () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    const ids = [
      'qalun',
      'bazzi',
      'qunbul',
      'ibn_wardan',
      'ibn_jammaz',
      'warsh',
    ];
    await variants.ensureLoaded(ids);
    var places = 0;
    for (var p = quran.firstPage; p < quran.firstPage + quran.pageCount; p++) {
      for (final a in quran.page(p)) {
        for (final (w, word) in a.words.indexed) {
          if (!RegExp('^(هُزُو|كُفُو)[ًٗ]ا').hasMatch(word)) continue;
          places++;
          for (final id in ids) {
            final rows = variants
                .at([id], a.surah, a.number, w)
                .where(
                  (v) =>
                      v.description.contains('همز') && v.rule != 'naql_source',
                );
            final v = rows.single;
            expect((v.word, v.count), (w, 1));
            // «هُزُؤًا» and «كُفُؤًا» a farsh «بالهمز» (the user,
            // 2026-12-02).
            expect(v.rule, '', reason: '$id ${a.surah}:${a.number}');
            expect(v.description, 'بالهمز');
            expect(v.inHamesh, isTrue);
            // Abu Ja'far's «كُفُؤًا» told in the Durrah: «وَكُفْؤًا سُكُونُ الْفَاءِ».
            if (a.surah == 112 && id.startsWith('ibn_')) {
              expect(manzumat.referenceOf(v, word, a.surah, surahs).mention, {
                234,
              });
              continue;
            }
            expect(manzumat.referenceOf(v, word, a.surah, surahs).mention, {
              460,
              461,
            }, reason: '$id ${a.surah}:${a.number}');
          }
        }
      }
    }
    expect(places, 12);
  });

  test("«الآن»: Ibn Wardan's naql, Qalun and Ibn Jammaz as Hafs", () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['qalun', 'ibn_wardan', 'ibn_jammaz']);
    for (final (s, a, w) in [
      (2, 71, 17),
      (2, 187, 23),
      (4, 18, 13),
      (8, 66, 0),
      (12, 51, 19),
      (72, 9, 8),
    ]) {
      final naql = variants.at(['ibn_wardan'], s, a, w).single;
      expect(naql.rule, 'naql', reason: '$s:$a');
      expect((naql.word, naql.count), (w, 1));
      expect(
        naql.description,
        // البقرة ٧١ told by its chapter alone: no waw in the word to drop.
        s == 2 && a == 71
            ? ''
            : 'بالنقل وصلًا ووقفًا، ويجوز الابتداء لهما بهمزة الوصل أو بحذفها',
      );
      expect(naql.inHamesh, isFalse);
      // «وَلاَ نَقْلَ إِلاَّ الآنَ مَعْ يُوْنُسٍ بَدَا».
      expect(manzumat.referenceOf(naql, naql.text, s, surahs).mention, {36});
      for (final id in ['qalun', 'ibn_jammaz']) {
        expect(variants.at([id], s, a, w), isEmpty, reason: '$id $s:$a');
      }
    }
  });

  test("Abu Ja'far's «هو وهي» cite «هُوْ وَهِيْ يُمِلَّ هْوَ»", () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ibn_wardan']);
    for (final (s, a, w) in [
      (2, 29, 15),
      (2, 74, 6),
      (3, 62, 2),
      (28, 61, 12),
    ]) {
      final v = variants
          .at(['ibn_wardan'], s, a, w)
          .where((v) => v.description.contains('إسكان الهاء'))
          .single;
      final r = manzumat.referenceOf(
        v,
        v.text,
        s,
        surahs,
        entries: book.at(s, a, w),
      );
      expect(r.mention, {64, 65}, reason: '$s:$a');
    }
  });

  test(
    '«خطيئاته» in the plural, one text for Nafi\' and Abu Ja\'far',
    () async {
      final variants = await VariantRepository.discover();
      await variants.ensureLoaded([
        'qalun',
        'ibn_wardan',
        'ibn_jammaz',
        'warsh',
      ]);
      final qalun = variants
          .at(['qalun'], 2, 81, 6)
          .where((v) => v.inHamesh)
          .single;
      // Its alif the dagger one, as the rasm.
      expect(qalun.text, contains('ٰ'));
      for (final id in ['ibn_wardan', 'ibn_jammaz', 'warsh']) {
        final v = variants.at([id], 2, 81, 6).where((v) => v.inHamesh).single;
        expect(v.text, qalun.text, reason: id);
        expect(v.description, 'بإثبات الألف', reason: id);
      }
      // «تَظَّٰهَرُونَ» too, as Qalun's.
      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final v = variants.at([id], 2, 85, 10).single;
        expect(v.text, matches(RegExp('ظ[َّ]+ٰ')), reason: id);
        expect(v.description, 'بتشديد الظاء', reason: id);
      }
    },
  );

  test("al-Bazzi's «فَلِمَهۡ» and the four with it: two faces", () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['bazzi']);
    final rows = variants.allOf('bazzi').where((v) => v.rule == 'ha_sakt');
    expect(rows, hasLength(25));
    final lima = rows.where((v) => v.surah == 2 && v.ayah == 91).single;
    expect(lima.stopOnly, isTrue);
    expect(lima.stopText, startsWith('فَلِ'));
    expect(lima.stopText, endsWith('هۡ'));
    expect(lima.usulWays, [
      'الوقف بدون هاء السكت، وهو المقدم',
      'الوقف بهاء السكت',
    ]);
    for (final v in rows) {
      // «وَفِيمَهْ وَمِمَّهْ قِفْ وَعَمَّهْ لِمَهْ بِمَهْ بِخُلْفٍ عَنِ الْبَزِّيِّ».
      expect(manzumat.referenceOf(v, v.stopText, v.surah, surahs).mention, {
        386,
      }, reason: '${v.surah}:${v.ayah}');
    }
  });

  test('«ننسأها» of Ibn Kathir, and «وأوصى» one note', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded([
      'bazzi',
      'qunbul',
      'qalun',
      'ibn_wardan',
      'ibn_jammaz',
    ]);
    for (final id in ['bazzi', 'qunbul']) {
      final v = variants.at([id], 2, 106, 5).single;
      expect(v.description, 'بفتح النون الأولى والسين وزيادة الهمزة بعد السين');
      final r = manzumat.referenceOf(
        v,
        'نُنسِهَا',
        2,
        surahs,
        entries: book.at(2, 106, 5),
      );
      expect(r.mention, {475}, reason: id);
    }
    // «ءَأَنتُمۡ» (البقرة ١٤٠): Abu Ja'far's as Qalun's, on its word alone.
    final antum = variants.at(['qalun'], 2, 140, 13).single;
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = variants.at([id], 2, 140, 13).single;
      expect(v.text, antum.text, reason: id);
      expect(v.description, antum.description, reason: id);
      expect(v.count, 1, reason: id);
      expect(variants.at([id], 2, 140, 12), isEmpty, reason: id);
      expect(variants.at([id], 2, 140, 14), isEmpty, reason: id);
    }
    final qalun = variants.at(['qalun'], 2, 132, 0).single;
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final v = variants.at([id], 2, 132, 0).single;
      expect(v.text, qalun.text, reason: id);
      expect(v.description, qalun.description, reason: id);
    }
  });

  test("Abu Ja'far's ikhfa cites «وَبِخَا وَغَيْنِ الاِخْفَا»", () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ibn_wardan', 'ibn_jammaz']);
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final rows = variants.allOf(id).where((v) => v.rule == 'ikhfa');
      expect(rows.length, greaterThan(200), reason: id);
      for (final v in rows) {
        final r = manzumat.referenceOf(v, v.text, v.surah, surahs);
        expect(r.mention, {42}, reason: '$id ${v.surah}:${v.ayah}');
      }
    }
  });

  test('«اتخذتم، أخذتم» merged cite «فَازَ اتَخَذْتُمْ أَخَذْتُمْ»', () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    const ids = [
      'shubah', 'qalun', 'ibn_wardan', 'ibn_jammaz', 'warsh', 'hisham', //
      'ibn_dhakwan',
    ];
    await variants.ensureLoaded([...ids, 'rawh']);
    for (final id in ids) {
      final rows = [
        for (final v in variants.allOf(id))
          if (v.description == 'بإدغام الذال في التاء' &&
              quran.ayah(v.surah, v.ayah).words[v.word].contains('خَذۡت'))
            v,
      ];
      expect(rows, hasLength(18), reason: id);
      for (final v in rows) {
        final hafs = quran.ayah(v.surah, v.ayah).words[v.word];
        // From the page (Hafs's word) and from the usul (the word as read).
        for (final word in [hafs, if (v.text.isNotEmpty) v.text]) {
          final r = manzumat.referenceOf(
            v,
            word,
            v.surah,
            surahs,
            entries: book.at(v.surah, v.ayah, v.word),
          );
          expect(r.poem, Poem.shatibiyya, reason: '$id ${v.surah}:${v.ayah}');
          expect(r.mention, {283}, reason: '$id ${v.surah}:${v.ayah}');
        }
      }
    }
    // Rawh by the Durrah's «أَخَذْتُ طُلُ»: Ruways alone shows it.
    final rawh = variants
        .at(['rawh'], 2, 51, 6)
        .where((v) => v.rule == 'idgham_saghir')
        .single;
    expect(manzumat.referenceOf(rawh, rawh.text, 2, surahs).mention, {40});
  });

  test(
    "Abu Ja'far's «إسرائيل» cites «أَرَيْتَ وَإِسْرَائِيْلَ كَائِنْ»",
    () async {
      final variants = await VariantRepository.discover();
      await variants.ensureLoaded(['ibn_wardan', 'ibn_jammaz']);
      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final rows = [
          for (final v in variants.allOf(id))
            if (v.text.contains('سۡرَٰٓءِ۬يل')) v,
        ];
        expect(rows, hasLength(43), reason: id);
        for (final v in rows) {
          // From the page (Hafs's word) and from the usul (its own text).
          for (final word in ['إِسۡرَٰٓءِيلَ', v.text]) {
            final r = manzumat.referenceOf(
              v,
              word,
              v.surah,
              surahs,
              entries: book.at(v.surah, v.ayah, v.word),
            );
            expect(r.mention, {34}, reason: '$id ${v.surah}:${v.ayah}');
          }
        }
      }
    },
  );

  test("Qunbul's second hamza changed: its letter and one length", () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['qunbul']);
    const tasheel = 'تسهيل الهمزة الثانية بين بين';
    for (final (s, a, w, ibdal) in [
      (2, 31, 12, 'ياءً مدية مع المد المشبع (٦ حركات)'),
      (32, 5, 4, 'ياءً مدية مع القصر (حركتان)'),
      // The kasra of wasl: as هَٰٓؤُلَآءِ إِن.
      (33, 32, 6, 'ياءً مدية مع المد المشبع (٦ حركات)'),
      (11, 40, 3, 'ألفًا مع المد المشبع (٦ حركات)'),
      (4, 43, 27, 'ألفًا مع القصر (حركتان)'),
      // Before the alif of «ءَالَ»: the qasr alone.
      (15, 61, 2, 'ألفًا مع القصر (حركتان)'),
      (54, 41, 2, 'ألفًا مع القصر (حركتان)'),
      (46, 32, 14, 'واوًا مدية مع القصر (حركتان)'),
    ]) {
      final v = variants
          .at(['qunbul'], s, a, w)
          .where((v) => v.rule == 'tasheel_pair')
          .single;
      expect(v.usulWays, [
        tasheel,
        'إبدال الهمزة الثانية $ibdal',
      ], reason: '$s:$a');
    }
  });

  test("Abu Ja'far's «أنبئهم، ونبئهم» keep the hamza", () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ibn_wardan', 'ibn_jammaz']);
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      for (final (s, a, w) in [(2, 33, 2), (15, 51, 0), (54, 28, 0)]) {
        expect(
          variants.at([id], s, a, w).where((v) => v.kind == VariantKind.hamza),
          isEmpty,
          reason: '$id $s:$a',
        );
      }
      // The rule stays elsewhere: «يُؤۡمِنُونَ» with a waw.
      expect(
        variants.allOf(id).where((v) => v.rule == 'ibdal_single').length,
        greaterThan(1000),
      );
    }
  });

  test('only Hamzah and Hisham read a hamza change on stopping alone', () {
    // «يستهزُون»: Abu Ja'far in wasl and waqf, Hamzah on stopping; «وبيس»:
    // Warsh and al-Susi always.
    for (final (s, a, w, always) in [
      (6, 5, 11, 'ibn_wardan'),
      (6, 10, 12, 'ibn_jammaz'),
      (3, 12, 7, 'warsh'),
      (3, 12, 7, 'susi'),
    ]) {
      final readings = [for (final e in book.at(s, a, w)) ...e.readings];
      final own = readings.where((r) => r.riwayat.contains(always));
      expect(own, isNotEmpty, reason: '$s:$a');
      expect(own.every((r) => !r.stopOnly), isTrue, reason: '$s:$a');
      expect(
        readings.where((r) => r.riwayat.contains('khallad') && r.stopOnly),
        isNotEmpty,
        reason: '$s:$a',
      );
    }
  });

  test('an isri quotes bayt 765 of the book for Warsh', () {
    const v = Variant(
      riwayaId: 'warsh',
      surah: 20,
      ayah: 77,
      word: 4,
      count: 2,
      text: 'أَنِ اِ۪سْرِ',
      kind: VariantKind.farsh,
      description:
          'بوصل الهمزة، ويلزم منه كسر النون وصلاً، والابتداء بهمزة مكسورة',
      rule: '',
    );
    final r = manzumat.referenceOf(
      v,
      'أَنۡ أَسۡرِ',
      20,
      surahs,
      entries: book.at(20, 77, 4),
    );
    expect(r.fromBook, isTrue);
    expect(r.mention, {765});
  });

  test('fa-sri and an isri quote bayt 765, the bab of dhikran bayt 346', () {
    for (final (surah, ayah, word) in [
      (11, 81, 8),
      (15, 65, 0),
      (44, 23, 0),
      (26, 52, 3),
    ]) {
      final v = Variant(
        riwayaId: 'warsh',
        surah: surah,
        ayah: ayah,
        word: word,
        count: 1,
        text: 'فَاسْرِ',
        kind: VariantKind.farsh,
        description: 'بوصل الهمزة',
        rule: '',
      );
      final r = manzumat.referenceOf(
        v,
        'فَأَسۡرِ',
        surah,
        surahs,
        entries: book.at(surah, ayah, word),
      );
      expect(r.mention, {765}, reason: '$surah:$ayah');
    }
    final ra = ref(
      'warsh',
      20,
      'ذِكۡرٗا',
      description: 'بوجهين: تفخيم الراء وترقيقها',
      rule: 'tarqiq',
      kind: VariantKind.usul,
    );
    expect(ra.mention, {346});
  });

  test(
    'every araayta of the question of Warsh quotes bayt 638',
    () async {
      final quran = await QuranRepository.load();
      final variants = await VariantRepository.discover();
      await variants.ensureLoaded(['warsh']);
      final question = RegExp('^أَ(فَ)?رَءَيۡت');
      var seen = 0;
      for (final surah in quran.surahs) {
        for (var a = 1; a <= surah.ayahCount; a++) {
          for (final (w, word) in quran.ayah(surah.number, a).words.indexed) {
            if (!question.hasMatch(word)) continue;
            seen++;
            // «أَرَءَيۡتَ» a farsh, its two faces in its wording; «أَفَرَءَيۡتَ» usul
            // (the user, 2027-01-01).
            final farsh = variants
                .at(['warsh'], surah.number, a, w)
                .singleWhere(
                  (v) => v.rule == 'tasheel_word' || v.rule == 'reviewed_farsh',
                );
            if (farsh.rule == 'reviewed_farsh') {
              expect(farsh.isUsul, isFalse);
              expect(
                farsh.description,
                contains('تسهيل الهمزة الثانية، والثاني إبدالها ألفًا'),
              );
            } else {
              expect(farsh.isUsul, isTrue);
              expect(farsh.usulWays, hasLength(2));
              expect(
                farsh.description,
                contains('تسهيل الهمزة الثانية، أو إبدالها ألفًا'),
              );
            }
            final r = manzumat.referenceOf(
              farsh,
              word,
              surah.number,
              surahs,
              entries: book.at(surah.number, a, w),
            );
            expect(r.mention, contains(638), reason: '${surah.number}:$a');
          }
        }
      }
      expect(seen, 34);
    },
  );

  test('yuha of al-Anbiya quotes bayt 783 for Warsh', () {
    for (final (ayah, word) in [(7, 5), (25, 7)]) {
      final v = Variant(
        riwayaId: 'warsh',
        surah: 21,
        ayah: ayah,
        word: word,
        count: 1,
        text: 'يُوح۪ىٰٓ',
        kind: VariantKind.farsh,
        description: 'بالياء وتقليل الحاء وإبدال الياء ألفًا مقصورة مع المد',
        rule: '',
      );
      expect(v.isUsul, isFalse);
      final r = manzumat.referenceOf(
        v,
        'نُوحِيٓ',
        21,
        surahs,
        entries: book.at(21, ayah, word),
      );
      expect(r.mention, contains(783), reason: '21:$ayah');
    }
  });

  test('wa-ana and fa-ana before hamza quote bayt 521 for Warsh', () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['warsh']);
    for (final (surah, ayah, word) in [
      (6, 163, 5),
      (7, 143, 38),
      (40, 42, 10),
      (43, 81, 5),
      (60, 1, 35),
    ]) {
      final v = variants
          .at(['warsh'], surah, ayah, word)
          .singleWhere((r) => r.description == 'بإثبات الألف وصلاً');
      final r = manzumat.referenceOf(
        v,
        quran.ayah(surah, ayah).words[word],
        surah,
        surahs,
        entries: book.at(surah, ayah, word),
      );
      expect(r.mention, {521}, reason: '$surah:$ayah');
    }
  });

  test('ana before hamza points to bayt 521 in Baqarah with book priority', () {
    for (final id in ['warsh', 'qalun']) {
      final v = Variant(
        riwayaId: id,
        surah: 2,
        ayah: 258,
        word: 20,
        count: 1,
        text: 'أَنَآ',
        kind: VariantKind.usul,
        description: 'بالمد',
      );
      final direct = manzumat.referenceOf(v, 'أَنَا۠', 2, surahs);
      expect(direct.mention, {521});
      expect(direct.chapter, 'سُوْرَةُ الْبَقَرَةِ');
      final cited = manzumat.referenceOf(
        v,
        'أَنَا۠',
        2,
        surahs,
        entries: book.at(2, 258, 20),
      );
      expect(cited.mention, {521});
      expect(cited.fromBook, isTrue);
      expect(
        cited.verses.singleWhere((b) => b.n == 521).sadr,
        contains('وَمَدُّ'),
      );
    }
  });

  test('the whole of both poems', () {
    expect(manzumat.verses(Poem.shatibiyya), hasLength(1173));
    expect(manzumat.verses(Poem.durrah).length, greaterThanOrEqualTo(240));
  });

  test('a farsh: the chapter of its surah, the verse naming the word', () {
    final r = ref('warsh', 2, 'يَخۡدَعُونَ', text: 'يُخَٰدِعُونَ');
    expect((r.poem, r.chapter), (Poem.shatibiyya, 'سُوْرَةُ الْبَقَرَةِ'));
    expect(r.mention, contains(445));
    expect(
      ref('hisham', 2, 'يَكۡذِبُونَ', text: 'يُكَذِّبُونَ').mention,
      contains(446),
    );
    // مَلِكِ (1:4): the Shatibiyya for the seven, the Durrah for Abu Ja'far.
    expect(ref('hisham', 1, 'مَٰلِكِ', text: 'مَلِكِ').mention, contains(108));
    final durrah = ref('ibn_wardan', 1, 'مَٰلِكِ', text: 'مَلِكِ');
    expect(durrah.poem, Poem.durrah);
    expect(durrah.mention, contains(10));
  });

  test('the usul: the chapter of the rule', () {
    String chapter(
      String riwaya, {
      String description = '',
      String rule = '',
    }) => ref(
      riwaya,
      2,
      'ءَامَنُواْ',
      description: description,
      rule: rule,
      kind: VariantKind.usul,
    ).chapter;
    expect(skeleton(chapter('warsh', rule: 'badal')), contains('لمد'));
    expect(
      skeleton(chapter('warsh', rule: 'ya_zaida')),
      contains(skeleton('الزوائد')),
    );
    expect(skeleton(chapter('warsh', rule: 'tarqiq')), contains('لرت'));
    expect(skeleton(chapter('warsh', rule: 'taghliz')), contains('للمت'));
    expect(skeleton(chapter('khalaf_hamzah', rule: 'sakt')), contains('نقل'));
    expect(
      skeleton(chapter('duri_kisai', description: 'بالإمالة')),
      contains('لمله'),
    );
  });

  test(
    'Ibn Dhakwan\'s imala of شاء and زاد cites «وَجَاءَ ابْنُ ذَكْوَانٍ»',
    () {
      Set<int> mention(String hafs) => ref(
        'ibn_dhakwan',
        2,
        hafs,
        description: 'بالإمالة',
        kind: VariantKind.usul,
      ).mention;
      expect(mention('شَآءَ'), {319});
      expect(mention('جَآءَهُمۡ'), {319});
      expect(mention('وَزَادَهُۥ'), {319, 320});
      expect(mention('عِمۡرَٰنَ'), {332, 333});
      expect(mention('ٱلۡإِكۡرَامِ'), {332, 333});
      expect(mention('حِمَارِكَ'), {332, 333});
    },
  );

  test(
    'Ibn Dhakwan\'s imala of التوراة cites «وَإِضْجَاعُكَ التَّوْرَاةَ»',
    () {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: 'ibn_dhakwan',
          surah: 3,
          ayah: 3,
          word: 9,
          count: 1,
          text: 'ٱلتَّوۡر۪ىٰةَ',
          kind: VariantKind.usul,
          description: 'بالإمالة',
        ),
        'ٱلتَّوۡرَىٰةَ',
        3,
        surahs,
      );
      expect(r.mention, {546});
    },
  );

  test(
    'Ibn Amir قتلوا with the shadda cites «بِمَا قُتِلُوا التَّشْدِيدُ لَبَّى»',
    () {
      Set<int> mention(String id, int surah, int ayah, int word, String text) =>
          manzumat
              .referenceOf(
                Variant(
                  riwayaId: id,
                  surah: surah,
                  ayah: ayah,
                  word: word,
                  count: 1,
                  text: text,
                  kind: VariantKind.farsh,
                  description: 'بتشديد التاء',
                ),
                'قُتِلُواْ',
                surah,
                surahs,
              )
              .mention;
      expect(mention('hisham', 3, 168, 7, 'قُتِّلُواْ'), {576});
      expect(mention('ibn_dhakwan', 3, 169, 3, 'قُتِّلُواْ'), {576});
      expect(mention('hisham', 3, 195, 25, 'وَقُتِّلُواْ'), {576, 577, 585});
      expect(mention('ibn_dhakwan', 22, 58, 6, 'قُتِّلُواْ'), {576});
    },
  );

  test('Ibn Amir وسيصلون cites «يَصْلَوْنَ ضُمَّ كَمْ صَفَا»', () {
    for (final id in ['hisham', 'ibn_dhakwan']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 4,
          ayah: 10,
          word: 11,
          count: 1,
          text: 'وَسَيُصۡلَوۡنَ',
          kind: VariantKind.farsh,
          description: 'بضم الياء',
        ),
        'وَسَيَصۡلَوۡنَ',
        4,
        surahs,
      );
      expect(r.mention, {588});
    }
  });

  test('al-Hajj and al-Naba are not taken for al-Hijr and al-Anbiya', () {
    String chapter(int surah) => manzumat
        .referenceOf(
          Variant(
            riwayaId: 'hisham',
            surah: surah,
            ayah: 1,
            word: 0,
            count: 1,
            text: '',
            kind: VariantKind.farsh,
          ),
          '',
          surah,
          surahs,
        )
        .chapter;
    expect(skeleton(chapter(22)), contains('لحج'));
    expect(skeleton(chapter(22)), isNot(contains('لحجر')));
    expect(skeleton(chapter(15)), contains('لحجر'));
    expect(skeleton(chapter(78)), contains('لنب'));
    expect(skeleton(chapter(21)), contains('لنبي'));
  });

  test('Hisham stopping on the hamza cites its own chapter', () {
    final r = manzumat.referenceOf(
      Variant(
        riwayaId: 'hisham',
        surah: 52,
        ayah: 24,
        word: 5,
        count: 1,
        text: '',
        kind: VariantKind.usul,
        description: 'وقفًا: إبدالها واوًا ساكنة، أو تسهيلها بالروم',
        rule: 'hisham_waqf',
        stopOnly: true,
      ),
      'لُؤۡلُؤٞ',
      52,
      surahs,
    );
    expect(skeleton(r.chapter), contains('وقف'));
    expect(r.mention, contains(236));
    expect(r.mention, isNot(contains(223)));
  });

  test('Ibn Dhakwan عيون، شيوخ، جيوب cite «يَكْسِرَانِ عُيُوناً»', () {
    for (final (surah, ayah, text, hafs, verses) in [
      (26, 57, 'وَعِيُونٖ', 'وَعُيُونٖ', {628}),
      (36, 34, 'ٱلۡعِيُونِ', 'ٱلۡعُيُونِ', {628}),
      (40, 67, 'شِيُوخٗا', 'شُيُوخٗا', {628}),
      (24, 31, 'جِيُوبِهِنَّ', 'جُيُوبِهِنَّۖ', {628, 629}),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: 'ibn_dhakwan',
          surah: surah,
          ayah: ayah,
          word: 0,
          count: 1,
          text: text,
          kind: VariantKind.farsh,
          description: 'بكسر العين',
        ),
        hafs,
        surah,
        surahs,
      );
      expect(r.mention, verses, reason: '$surah:$ayah');
      expect(skeleton(r.chapter), contains('لمده'));
    }
  });

  test('Ibn Dhakwan رأى cites the farsh of al-An\'am', () {
    for (final (text, stop, verses) in [
      ('ر۪ء۪اهَا', false, {646, 647}),
      ('ر۪ء۪ا', false, {646, 647}),
      ('ر۪ء۪ا', true, {648, 649}),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: 'ibn_dhakwan',
          surah: 27,
          ayah: 10,
          word: 3,
          count: 1,
          text: text,
          kind: VariantKind.usul,
          description: 'بإمالة الراء والهمزة',
          stopOnly: stop,
        ),
        'رَءَاهَا',
        27,
        surahs,
      );
      expect(r.mention, verses, reason: '$text $stop');
    }
  });

  test('Ibn Amir يا أبت and فزع يومئذ cite their verses', () {
    for (final id in ['hisham', 'ibn_dhakwan']) {
      for (final (surah, ayah, text, hafs, verse, chapter) in [
        (19, 42, 'يَٰٓأَبَتَ', 'يَٰٓأَبَتِ', 772, 'يوسف'),
        (28, 26, 'يَٰٓأَبَتَ', 'يَٰٓأَبَتِ', 772, 'يوسف'),
        (27, 89, 'فَزَعِ يَوۡمِئِذٍ', 'فَزَعٖ يَوۡمَئِذٍ', 761, 'هود'),
        (30, 54, 'ضُعۡفٗا', 'ضَعۡفٗا', 722, 'الأنفال'),
        (35, 9, 'مَّيۡتٖ', 'مَّيِّتٖ', 550, 'عمران'),
        (36, 68, 'نَنۡكُسۡهُ', 'نُنَكِّسۡهُ', 991, 'يس'),
        (37, 17, 'أَوۡ ءَابَآؤُنَا', 'أَوَءَابَآؤُنَا', 996, 'الصافات'),
        (37, 102, 'يَٰبُنَيِّ', 'يَٰبُنَيَّ', 757, 'هود'),
        (39, 7, 'يَرۡضَهۡ', 'يَرۡضَهُ', 164, 'الكناية'),
        (40, 26, 'وَأَن', 'أَوۡ أَن', 1010, 'المؤمن'),
        (44, 47, 'فَٱعۡتُلُوهُ', 'فَٱعۡتِلُوهُ', 1030, 'الدخان'),
        (40, 26, 'يَظۡهَرَ', 'يُظۡهِرَ', 1011, 'المؤمن'),
        if (id == 'ibn_dhakwan')
          (41, 51, 'وَنَآءَ', 'وَنَـَٔا', 826, 'الإسراء'),
        (48, 10, 'فَسَنُؤۡتِيهِ', 'فَسَيُؤۡتِيهِ', 1041, 'محمد'),
        (58, 21, 'وَرُسُلِىَ', 'وَرُسُلِيٓ', 402, 'ياءات الإضافة'),
        if (id == 'ibn_dhakwan')
          (98, 6, 'ٱلۡبَرِيٓـَٔةِ', 'ٱلۡبَرِيَّةِ', 1116, 'العلق'),
        (77, 6, 'نُذُرًا', 'نُذۡرًا', 618, 'المائدة'),
        if (id == 'hisham') ...[
          (76, 4, 'سَلَٰسِلًا', 'سَلَٰسِلَاْ', 1093, 'القيامة'),
          (76, 16, 'قَوَارِيرَا', 'قَوَارِيرَاْ', 1095, 'القيامة'),
        ],
        (75, 20, 'يُحِبُّونَ', 'تُحِبُّونَ', 1092, 'القيامة'),
        (75, 21, 'وَيَذَرُونَ', 'وَتَذَرُونَ', 1092, 'القيامة'),
        (73, 6, 'وِطَآءً', 'وَطۡـٔٗا', 1088, 'سورة ن'),
        (73, 9, 'رَبِّ', 'رَّبُّ', 1088, 'سورة ن'),
        (64, 17, 'يُضَعِّفۡهُ', 'يُضَٰعِفۡهُ', 516, 'البقرة'),
        (57, 11, 'فَيُضَعِّفَهُۥ', 'فَيُضَٰعِفَهُۥ', 516, 'البقرة'),
        (2, 245, 'فَيُضَعِّفَهُۥ', 'فَيُضَٰعِفَهُۥ', 516, 'البقرة'),
        (4, 40, 'يُضَعِّفۡهَا', 'يُضَٰعِفۡهَا', 516, 'البقرة'),
        (25, 69, 'يُضَعَّفُ', 'يُضَٰعَفۡ', 516, 'البقرة'),
        if (id == 'hisham')
          (52, 37, 'ٱلۡمُصَۜيۡطِرُونَ', 'ٱلۡمُصَۣيۡطِرُونَ', 1048, 'محمد'),
        (7, 172, 'ذُرِّيَّٰتِهِمۡ', 'ذُرِّيَّتَهُمۡ', 706, 'الأعراف'),
        (36, 41, 'ذُرِّيَّٰتِهِمۡ', 'ذُرِّيَّتَهُمۡ', 707, 'الأعراف'),
        (52, 21, 'ذُرِّيَّٰتُهُم', 'ذُرِّيَّتُهُم', 707, 'الأعراف'),
        (52, 21, 'ذُرِّيَّٰتِهِمۡ', 'ذُرِّيَّتَهُمۡ', 706, 'الأعراف'),
        if (id == 'ibn_dhakwan') ...[
          (48, 29, 'شَطَـَٔهُۥ', 'شَطۡـَٔهُۥ', 1043, 'محمد'),
          (48, 29, 'فَأَزَرَهُۥ', 'فَـَٔازَرَهُۥ', 1043, 'محمد'),
        ],
        if (id == 'ibn_dhakwan')
          (46, 19, 'وَلِنُوَفِّيَهُمْ', 'وَلِيُوَفِّيَهُمۡ', 1035, 'الأحقاف'),
        if (id == 'hisham')
          (46, 17, 'أَتَعِدَآنِّيٓ', 'أَتَعِدَانِنِيٓ', 1035, 'الأحقاف'),
        (31, 13, 'يَٰبُنَيِّ', 'يَٰبُنَيَّ', 757, 'هود'),
        (56, 48, 'أَوۡ ءَابَآؤُنَا', 'أَوَءَابَآؤُنَا', 996, 'الصافات'),
        (3, 27, 'ٱلۡمَيۡتِ', 'ٱلۡمَيِّتِ', 550, 'عمران'),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: surah,
            ayah: ayah,
            word: 0,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            description: text.contains('يۡت') ? 'بإسكان الياء مخففة' : '',
          ),
          hafs,
          surah,
          surahs,
        );
        expect(r.mention, contains(verse), reason: '$id $surah:$ayah');
        expect(skeleton(r.chapter), contains(skeleton(chapter)));
      }
    }
  });

  test('Ibn Amir ندخله، نعذبه، نكفر cite «وَنُدْخِلْهُ نُونٌ»', () {
    for (final id in ['hisham', 'ibn_dhakwan']) {
      for (final (surah, ayah, text, hafs) in [
        (4, 13, 'نُدْخِلۡهُ', 'يُدۡخِلۡهُ'),
        (4, 14, 'نُدْخِلۡهُ', 'يُدۡخِلۡهُ'),
        (48, 17, 'نُدْخِلْهُ', 'يُدۡخِلۡهُ'),
        (48, 17, 'نُعَذِّبْهُ', 'يُعَذِّبۡهُ'),
        (64, 9, 'نُكَفِّرْ', 'يُكَفِّرۡ'),
        (64, 9, 'وَنُدْخِلْهُ', 'وَيُدۡخِلۡهُ'),
        (65, 11, 'نُدۡخِلۡهُ', 'يُدۡخِلۡهُ'),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: surah,
            ayah: ayah,
            word: 0,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            description: 'بالنون',
          ),
          hafs,
          surah,
          surahs,
        );
        expect(r.mention, {592}, reason: '$id $surah:$ayah $text');
        expect(skeleton(r.chapter), contains(skeleton('النساء')));
      }
    }
  });

  test('Ibn Amir without Hafs\'s sakt cites «وَالْبَاقُونَ لاَ سَكْتَ»', () {
    for (final id in ['hisham', 'ibn_dhakwan']) {
      for (final (surah, ayah, text, hafs, kind, rule, verse) in [
        (18, 1, 'عِوَجٗا', 'عِوَجَاۜ', VariantKind.farsh, '', 830),
        (36, 52, 'مَّرۡقَدِنَا', 'مَّرۡقَدِنَاۜ', VariantKind.farsh, '', 831),
        (
          75,
          27,
          'مَن رَّاقٖ',
          'مَنۡۜ رَاقٖ',
          VariantKind.usul,
          'idgham_saghir',
          831,
        ),
        (
          83,
          14,
          'بَل رَّانَ',
          'بَلۡۜ رَانَ',
          VariantKind.usul,
          'idgham_saghir',
          831,
        ),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: surah,
            ayah: ayah,
            word: 0,
            count: 1,
            text: text,
            kind: kind,
            rule: rule,
            description: 'بإدغام',
          ),
          hafs,
          surah,
          surahs,
        );
        expect(r.mention, {verse}, reason: '$id $surah:$ayah');
        expect(skeleton(r.chapter), contains(skeleton('الكهف')));
      }
    }
  });

  test("«فَنَبَذتُّهَا» merged cites «وَنَبَذْتُهاَ شَوَاهِدُ حَمَّادٍ»", () {
    for (final id in ['susi', 'khallad', 'duri_kisai', 'ishaq']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 20,
          ayah: 96,
          word: 11,
          count: 1,
          text: 'فَنَبَذتُّهَا',
          kind: VariantKind.usul,
          rule: 'idgham_saghir',
          description: 'بإدغام الذال في التاء',
        ),
        'فَنَبَذۡتُهَا',
        20,
        surahs,
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {279}, reason: id);
    }
  });

  test('«رَءَا» and «رَءَاكَ» leaned cite «وَحَرْفَيْ رَأَى كُلاًّ»', () {
    for (final (id, hafs, text, d, verses) in [
      ('khallad', 'رَءَاكَ', 'رَ۪ءَ۪اكَ', 'بإمالة الراء والهمزة', {646, 647}),
      (
        'duri_kisai',
        'رَءَاهُ',
        'رَ۪ءَ۪اهُ',
        'بإمالة الراء والهمزة',
        {646, 647},
      ),
      ('susi', 'رَءَا', 'رَءَ۪ا', 'بالإمالة', {646, 647}),
      (
        'khalaf_hamzah',
        'رَءَا',
        'رَ۪ءَا',
        'بإمالة الراء فقط وصلًا',
        {648, 649},
      ),
      ('shubah', 'رَءَا', 'رٜءَا', 'بالإمالة', {648, 649}),
    ]) {
      final r = ref(
        id,
        16,
        hafs,
        text: text,
        kind: VariantKind.usul,
        description: d,
      );
      expect(r.mention, verses, reason: '$id $text');
    }
  });
  test('«طسٓمٓ»: its ta leaned cites 738, its nun shown 281، 283', () {
    for (final (id, surah, rule, d, verses) in [
      ('khallad', 26, '', 'بإمالة الطاء', {738}),
      ('shubah', 27, '', 'بالإمالة', {738}),
      ('ishaq', 28, '', 'بإمالة الطاء', {738}),
      (
        'khalaf_hamzah',
        28,
        'idgham_saghir',
        'بإظهار النون من «سين» عند الميم',
        {281, 283},
      ),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: surah,
          ayah: 1,
          word: 0,
          count: 1,
          text: '',
          kind: VariantKind.usul,
          rule: rule,
          description: d,
        ),
        'طسٓمٓ',
        surah,
        surahs,
      );
      expect(r.mention, verses, reason: '$id $surah');
    }
  });

  test('«فِيهِ مُهَانًا» without the silah cites 158، 159', () {
    for (final id in ['qalun', 'susi', 'khallad', 'ibn_wardan', 'ishaq']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 25,
          ayah: 69,
          word: 6,
          count: 1,
          text: 'فِيهِ',
          kind: VariantKind.usul,
          rule: 'ha_silah',
          description: 'دون صلة',
        ),
        'فِيهِۦ',
        25,
        surahs,
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {158, 159}, reason: id);
    }
  });

  test('«قُلۡ كَمۡ، قُلۡ إِن» (المؤمنون) cite «وَفي قَالَ كَمْ قُلْ»', () {
    for (final (id, ayah) in [
      ('bazzi', 112),
      ('qunbul', 112),
      ('khallad', 112),
      ('khalaf_hamzah', 114),
      ('duri_kisai', 114),
      ('abul_harith', 112),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 23,
          ayah: ayah,
          word: 0,
          count: 1,
          text: 'قُلۡ',
          kind: VariantKind.farsh,
          description: 'بضم القاف وحذف الألف وإسكان اللام',
        ),
        'قَٰلَ',
        23,
        surahs,
      );
      expect(r.mention, {911}, reason: '$id $ayah');
    }
  });
  test("Hamza's «عَلَيۡهُمۡ، إِلَيۡهُمۡ، لَدَيۡهُمۡ» cite «عَلَيْهِمْ إِلَيْهِمْ حَمْزَةٌ»", () {
    for (final id in ['khalaf_hamzah', 'khallad']) {
      for (final (hafs, text, verses) in [
        ('عَلَيۡهِمۡ', 'عَلَيۡهُمۡ', {110}),
        ('إِلَيۡهِمۡ', 'إِلَيۡهُمۡ', {110}),
        ('لَدَيۡهِمۡ', 'لَدَيۡهُمۡ', {110}),
        ('عَلَيۡهِمُ', 'عَلَيۡهُمُ', {110, 113, 114}),
      ]) {
        final r = ref(
          id,
          2,
          hafs,
          text: text,
          rule: 'ha_damir',
          kind: VariantKind.usul,
          description: 'بضم هاء الضمير بعد الياء الساكنة',
        );
        expect(r.mention, verses, reason: '$id $text');
      }
    }
  });

  test("Hamza's «نَبۡشُرُكَ» cites «لِحَمْزَةَ مَعْ كَافٍ مَعَ الْحِجْرِ»", () {
    for (final id in ['khalaf_hamzah', 'khallad']) {
      for (final (surah, ayah, text) in [
        (9, 21, 'يَبۡشُرُهُمۡ'),
        (15, 53, 'نَبۡشُرُكَ'),
        (19, 7, 'نَبۡشُرُكَ'),
        (19, 97, 'لِتَبۡشُرَ'),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: surah,
            ayah: ayah,
            word: 0,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            description: 'بفتح النون وإسكان الباء وتخفيف الشين وضم الشين',
          ),
          text.replaceAll('بۡشُ', 'بَشِّ'),
          surah,
          surahs,
        );
        expect(r.mention, {555, 556}, reason: '$id $surah:$ayah');
      }
    }
  });

  test(
    '«كٓهيعٓصٓ ذِكۡرُ» merged cites «وَحِرْمِيُّ نَصْرٍ صَادَ مَرْيَمَ»',
    () {
      for (final id in ['susi', 'hisham', 'khallad', 'duri_kisai', 'ishaq']) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 19,
            ayah: 2,
            word: 0,
            count: 1,
            text: 'ذِّكۡرُ',
            kind: VariantKind.usul,
            rule: 'idgham_saghir',
            description: 'بإدغام الصاد في الذال',
          ),
          'ذِكۡرُ',
          19,
          surahs,
        );
        expect(r.poem, Poem.shatibiyya, reason: id);
        expect(r.mention, {281, 282}, reason: id);
      }
    },
  );

  test('Hafs\'s four sakts left cite «وَسَكْتَةُ حَفْصٍ» for every reader', () {
    for (final id in [
      'qalun',
      'warsh',
      'bazzi',
      'susi',
      'shubah',
      'khallad',
      'duri_kisai',
      'ibn_wardan',
      'rawh',
      'ruways',
      'ishaq',
    ]) {
      for (final (surah, ayah, word, text, hafs) in [
        (18, 1, 10, 'عِوَجٗا', 'عِوَجَاۜ'),
        (36, 52, 5, 'مَّرۡقَدِنَاۗ هَٰذَا', 'مَّرۡقَدِنَاۜۗ هَٰذَا'),
        (75, 27, 1, 'مَن رَّاقٖ', 'مَنۡۜ رَاقٖ'),
        (83, 14, 1, 'بَل رَّانَ', 'بَلۡۜ رَانَ'),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: surah,
            ayah: ayah,
            word: word,
            count: text.split(' ').length,
            text: text,
            kind: VariantKind.usul,
            rule: 'no_sakt',
            description: 'بالوصل دون سكت',
          ),
          hafs,
          surah,
          surahs,
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $surah:$ayah');
        expect(r.mention, {830, 831}, reason: '$id $surah:$ayah');
      }
    }
  });

  test('Ibn Amir «مُوصَدَةٌ» cites «وَمُؤْصَدَةٌ فَاهْمِزْ»', () {
    for (final id in ['hisham', 'ibn_dhakwan']) {
      for (final (surah, ayah) in [(90, 20), (104, 8)]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: surah,
            ayah: ayah,
            word: 2,
            count: 1,
            text: 'مُوصَدَةٌ',
            kind: VariantKind.hamza,
            description: 'إبدال الهمزة واوًا ساكنة',
          ),
          'مُّؤۡصَدَةُۢ',
          surah,
          surahs,
        );
        expect(r.mention, {1114}, reason: '$id $surah:$ayah');
      }
    }
  });

  test(
    'Ruways «ٱللَّهُ» when starting (14:2) cites «وَطِبْ رَفْعَ أَللهِ»',
    () {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: 'ruways',
          surah: 14,
          ayah: 2,
          word: 0,
          count: 1,
          text: '',
          kind: VariantKind.farsh,
          description: 'بالرفع «ٱللَّهُ» ابتداءً، وبالخفض وصلاً كحفص',
        ),
        'ٱللَّهِ',
        14,
        surahs,
      );
      expect(r.mention, {138});
    },
  );

  test('Yaqub الرهب (28:32) cites the Shatibiyya, the Durrah being silent', () {
    for (final id in ['ruways', 'rawh']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 28,
          ayah: 32,
          word: 13,
          count: 1,
          text: 'الرَّهَبِ',
          kind: VariantKind.farsh,
          description: 'بفتح الراء والهاء',
        ),
        'ٱلرَّهۡبِ',
        28,
        surahs,
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {947}, reason: id);
    }
  });

  test('Yaqub stopping on the kaf of ويكأن (28:82) cites the Durrah', () {
    for (final id in ['ruways', 'rawh']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 28,
          ayah: 82,
          word: 6,
          count: 1,
          text: '',
          kind: VariantKind.usul,
          description: 'بالوقف على الكاف',
          rule: 'rasm_stop',
        ),
        'وَيۡكَأَنَّ',
        28,
        surahs,
      );
      expect(r.mention, {51}, reason: id);
    }
  });

  test('Yaqub الظنون and her sisters cite the Shatibiyya (Abu Amr)', () {
    for (final (a, w) in [(10, 15), (66, 10), (67, 7)]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: 'rawh',
          surah: 33,
          ayah: a,
          word: w,
          count: 1,
          text: 'ٱلظُّنُونَ',
          kind: VariantKind.farsh,
          description: 'بحذف الألف وصلاً ووقفًا',
        ),
        'ٱلظُّنُونَا۠',
        33,
        surahs,
      );
      expect(r.poem, Poem.shatibiyya, reason: '33:$a');
      expect(r.mention, {969}, reason: '33:$a');
    }
  });

  test('Yaqub يصدقني (28:34) cites «وَيُصَدِّقْ فِه»', () {
    for (final id in ['ruways', 'rawh']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 28,
          ayah: 34,
          word: 9,
          count: 1,
          text: 'يُصَدِّقۡنِي',
          kind: VariantKind.farsh,
          description: 'بإسكان القاف',
        ),
        'يُصَدِّقُنِيٓۖ',
        28,
        surahs,
      );
      expect(r.mention, {176}, reason: id);
    }
  });

  test('Ibn Amir قل رب, لؤلؤ and سواء cite their verses', () {
    for (final id in ['hisham', 'ibn_dhakwan']) {
      for (final (surah, ayah, text, hafs, verse) in [
        (21, 4, 'قُل رَّبِّي', 'قَالَ رَبِّي', 887),
        (21, 112, 'قُل رَّبِّ', 'قَٰلَ رَبِّ', 887),
        (22, 23, 'وَلُؤۡلُؤٖاْ', 'وَلُؤۡلُؤٗاۖ', 895),
        (35, 33, 'وَلُؤۡلُؤٖ', 'وَلُؤۡلُؤٗاۖ', 895),
        (22, 25, 'سَوَآءٌ', 'سَوَآءً', 895),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: surah,
            ayah: ayah,
            word: 0,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
          ),
          hafs,
          surah,
          surahs,
        );
        expect(r.mention, {verse}, reason: '$id $surah:$ayah');
      }
    }
  });

  test('Ibn Amir أشدد وأشركه cite «وَشَامٍ قَطْعُ أَشْدُدْ»', () {
    for (final id in ['hisham', 'ibn_dhakwan']) {
      for (final (ayah, text, hafs, description) in [
        (31, 'أَشۡدُدۡ', 'ٱشۡدُدۡ', 'بهمزة قطع مفتوحة'),
        (32, 'وَأُشۡرِكۡهُ', 'وَأَشۡرِكۡهُ', 'بضم الهمزة'),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 20,
            ayah: ayah,
            word: 0,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            description: description,
          ),
          hafs,
          20,
          surahs,
        );
        expect(r.mention, {873}, reason: '$id $text');
      }
    }
  });

  test('Ibn Amir وأحل cites «وَضَمٌّ وَكَسْرٌ فِي أَحَلَّ صِحَابُهُ»', () {
    for (final id in ['hisham', 'ibn_dhakwan']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 4,
          ayah: 24,
          word: 10,
          count: 1,
          text: 'وَأَحَلَّ',
          kind: VariantKind.farsh,
          description: 'بفتح الهمزة والحاء',
        ),
        'وَأُحِلَّ',
        4,
        surahs,
      );
      expect(r.mention, {597});
    }
  });

  test('Ibn Amir فتيلا انظر cites «وَضَمُّكَ أُولَى السَّاكِنَيْنِ»', () {
    Set<int> mention(String id, int ayah, int word, String hafs) => manzumat
        .referenceOf(
          Variant(
            riwayaId: id,
            surah: 4,
            ayah: ayah,
            word: word,
            count: 1,
            text: '',
            kind: VariantKind.farsh,
            description: 'بضم نون التنوين لالتقاء الساكنين',
          ),
          hafs,
          4,
          surahs,
        )
        .mention;
    expect(mention('hisham', 49, 13, 'فَتِيلًا'), {495, 496});
    expect(mention('hisham', 50, 0, 'ٱنظُرۡ'), {495, 496});
    expect(mention('ibn_dhakwan', 49, 13, 'فَتِيلًا'), {495, 497, 498});
    // «قَدِ اسْتُهْزِئَ» is named in the verse, with damma for both.
    for (final id in ['hisham', 'ibn_dhakwan']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 6,
          ayah: 10,
          word: 0,
          count: 1,
          text: 'وَلَقَدُ',
          kind: VariantKind.farsh,
          description: 'بضم الدال لالتقاء الساكنين',
        ),
        'وَلَقَدِ',
        6,
        surahs,
      );
      expect(r.mention, {495, 496}, reason: id);
    }
  });

  test(
    'Ibn Amir هزؤا cites «وَهُزْؤاً وَكُفْؤاً في السَّوَاكِنِ فُصِّلَا»',
    () {
      for (final (surah, ayah, word) in [
        (2, 67, 12),
        (5, 57, 8),
        (45, 35, 5),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: 'hisham',
            surah: surah,
            ayah: ayah,
            word: word,
            count: 1,
            text: 'هُزُؤٗا',
            kind: VariantKind.farsh,
            description: 'بإبدال الواو همزة',
          ),
          'هُزُوٗا',
          surah,
          surahs,
        );
        expect(r.mention, {460, 461}, reason: '$surah:$ayah');
      }
    },
  );

  test('Hisham أئنكم: two ways and «وَقَبْلَ الْكَسْرِ خُلْفٌ لَهُ»', () {
    Set<int> mention(int surah, int ayah, List<String> ways) => manzumat
        .referenceOf(
          Variant(
            riwayaId: 'hisham',
            surah: surah,
            ayah: ayah,
            word: 0,
            count: 1,
            text: 'أَٰئِنَّكُمۡ',
            kind: VariantKind.usul,
            description: ways.join('؛ '),
            rule: 'tasheel_word',
            usulText: 'أَئِنَّكُمۡ',
            usulWays: ways,
          ),
          'أَئِنَّكُمۡ',
          surah,
          surahs,
        )
        .mention;
    expect(
      mention(6, 19, [
        'تحقيق الهمزة الثانية مع الإدخال',
        'تحقيق الهمزة الثانية دون إدخال',
      ]),
      {196},
    );
    expect(mention(26, 41, ['تحقيق الهمزة الثانية مع الإدخال']), {
      196,
      197,
      198,
    });
  });

  test('Ibn Amir يس والقرآن cites «وَيَاسِيْنَ أَظْهِرْ»', () {
    for (final id in ['hisham', 'ibn_dhakwan']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 36,
          ayah: 1,
          word: 0,
          count: 1,
          text: '',
          kind: VariantKind.usul,
          description: 'بإدغام النون من «يسٓ» في واو «وَٱلۡقُرۡءَانِ» بغنة',
          rule: 'idgham_saghir',
        ),
        'يسٓ',
        36,
        surahs,
      );
      expect(r.mention, {281}, reason: id);
    }
  });

  test(
    'ishmam cites «وَقِيلَ وَغِيضَ» or «وَحِيلَ… وَسِيءَ» in every surah',
    () {
      Set<int> mention(String id, int surah, int ayah, String hafs, String d) =>
          manzumat
              .referenceOf(
                Variant(
                  riwayaId: id,
                  surah: surah,
                  ayah: ayah,
                  word: 0,
                  count: 1,
                  text: '',
                  kind: VariantKind.usul,
                  description: d,
                  rule: 'ishmam',
                ),
                hafs,
                surah,
                surahs,
              )
              .mention;
      const qaf = 'بإشمام كسرة القاف ضمًّا', sin = 'بإشمام كسرة السين ضمًّا';
      expect(mention('hisham', 2, 11, 'قِيلَ', qaf), {447});
      expect(mention('hisham', 4, 61, 'قِيلَ', qaf), {447});
      expect(mention('hisham', 11, 44, 'وَغِيضَ', 'بإشمام كسرة الغين ضمًّا'), {
        447,
      });
      expect(mention('ibn_dhakwan', 39, 71, 'وَسِيقَ', sin), {448});
      expect(mention('ibn_dhakwan', 11, 77, 'سِيٓءَ', sin), {448});
    },
  );

  test('Ibn Amir أخذتم cites «فَازَ اتَخَذْتُمْ أَخَذْتُمْ»', () {
    for (final (id, s, a, text) in [
      ('hisham', 2, 51, 'ٱتَّخَذتُّمُ'),
      ('ibn_dhakwan', 3, 81, 'وَأَخَذتُّمۡ'),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: s,
          ayah: a,
          word: 0,
          count: 1,
          text: text,
          kind: VariantKind.usul,
          description: 'بإدغام الذال في التاء',
          rule: 'idgham_saghir',
        ),
        text,
        s,
        surahs,
      );
      expect(r.mention, {283}, reason: id);
    }
  });

  test('Ibn Amir لي and معي cite «مَا كَانَ لِيْ اثْنَيْنِ مَعْ مَعِيْ»', () {
    for (final (s, a, text) in [
      (14, 22, 'لِى'),
      (38, 23, 'وَلِى'),
      (7, 105, 'مَعِى'),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: 'hisham',
          surah: s,
          ayah: a,
          word: 0,
          count: 1,
          text: text,
          kind: VariantKind.farsh,
          description: 'بإسكان الياء',
        ),
        text,
        s,
        surahs,
      );
      expect(r.mention, {417}, reason: '$s:$a');
    }
  });

  test('every جاء and شاء of Ibn Dhakwan, on its own word, cites bayt 319', () {
    final quran = jsonDecode(File('assets/data/quran.json').readAsStringSync());
    final words = {
      for (final a in quran['ayahs'] as List)
        '${a[0]}:${a[1]}': (a[4] as String).split(' '),
    };
    final data = jsonDecode(
      File('assets/data/qiraat/ibn_dhakwan.json').readAsStringSync(),
    );
    var checked = 0;
    for (final v in data['variants'] as List) {
      final hafs = words['${v[0]}:${v[1]}']![v[2] as int];
      final bare = hafs.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '');
      if (!RegExp('^[وفل]?[شج][اآ]ء').hasMatch(bare)) continue;
      final reading = Variant(
        riwayaId: 'ibn_dhakwan',
        surah: v[0] as int,
        ayah: v[1] as int,
        word: v[2] as int,
        count: v[3] as int,
        text: v[4] as String,
        kind: VariantKind.fromCode(v[5] as String),
        description: v[6] as String,
      );
      if (!reading.isImala) continue;
      expect(reading.count, 1, reason: '${v[0]}:${v[1]}:${v[2]}');
      expect(
        manzumat.referenceOf(reading, hafs, reading.surah, surahs).mention,
        {319},
        reason: '${v[0]}:${v[1]}:${v[2]} $hafs',
      );
      checked++;
    }
    expect(checked, greaterThan(200));
  });

  test('Hisham\'s أؤنبئكم cites «وَفي آلِ عِمْرَانَ رَووْا لِهِشَامِهِمْ»', () {
    final r = manzumat.referenceOf(
      Variant(
        riwayaId: 'hisham',
        surah: 3,
        ayah: 15,
        word: 1,
        count: 1,
        text: 'أَٰؤُنَبِّئُكُم',
        kind: VariantKind.usul,
        description:
            'بوجهين: تحقيق الهمزة الثانية مع الإدخال؛ أو تحقيقها دون إدخال',
        rule: 'tasheel_word',
        usulText: 'أَؤُنَبِّئُكُم',
      ),
      'أَؤُنَبِّئُكُم',
      3,
      surahs,
    );
    expect(r.mention, {200, 201});
  });

  Variant reading({
    String rule = 'naql',
    int ayah = 4,
    int word = 9,
    VariantKind kind = VariantKind.usul,
  }) => Variant(
    riwayaId: 'warsh',
    surah: 2,
    ayah: ayah,
    word: word,
    count: 1,
    text: '',
    kind: kind,
    rule: rule,
  );

  test('book citations take priority and stay within the selected rule', () {
    final v = reading();
    final r = manzumat.referenceOf(
      v,
      'بالآخرة',
      2,
      surahs,
      entries: book.at(2, 4, 9),
    );
    expect(r.fromBook, isTrue);
    expect(r.mention, {226});
    expect(r.bookExplanation[226], contains('بنقل حركة الهمزة'));
    // The same note quotes madd al-badal and Hamzah's sakt as well.
    // They belong to the other rules, rather than this naql selection.
    final badal = manzumat.referenceOf(
      reading(rule: 'badal'),
      'بالآخرة',
      2,
      surahs,
      entries: book.at(2, 4, 9),
    );
    expect(badal.mention, {171, 172});
    expect(badal.fromBook, isTrue);
  });

  test('quotations spanning bayts retain both and exclude the other poem', () {
    expect(
      manzumat.quotedVerses(
        Poem.shatibiyya,
        'وما بعد همز ثابت أو مغير، فقصر وقد يروى لورش مطولا، '
        'ووسطه قوم كآمن هؤلاء، ءآلهة آتى للإيمان مثلا',
      ),
      {171, 172},
    );
    expect(manzumat.quotedVerses(Poem.shatibiyya, 'يخدعون اعلم حجى'), isEmpty);
    expect(manzumat.quotedVerses(Poem.durrah, 'يخدعون اعلم حجى'), contains(62));
    expect(manzumat.quotedVerses(Poem.shatibiyya, 'الله'), isEmpty);
  });

  test(
    'two-word hamza rules select that chapter rather than one-word hamzas',
    () {
      for (final rule in ['tasheel_pair', 'ibdal_waw', 'ibdal_ya']) {
        final r = ref(
          'warsh',
          2,
          'السفهاء ألا',
          rule: rule,
          kind: VariantKind.usul,
        );
        expect(skeleton(r.chapter), contains(skeleton('كلمتين')));
        expect(r.mention, isNotEmpty);
        expect(r.mention.every((n) => n >= 202 && n <= 213), isTrue);
      }
      expect(
        ref(
          'warsh',
          2,
          'ءأنذرتهم',
          rule: 'tasheel_word',
          kind: VariantKind.usul,
        ).mention,
        {183, 184},
      );
    },
  );

  test('unknown words and common prose are never a whole-chapter proof', () {
    expect(ref('warsh', 2, 'كلمةغيرموجودة').mention, isEmpty);
    expect(ref('warsh', 2, 'الله الذين').mention, isEmpty);
  });

  test(
    'every Shatibiyya bayt has sourced commentary, including shared passages',
    () {
      for (final b in manzumat.verses(Poem.shatibiyya)) {
        final e = manzumat.explanation(Poem.shatibiyya, b.n);
        expect(e, isNotNull, reason: 'Bayt ${b.n}');
        expect(e!.text.length, greaterThan(20));
        expect(e.source, contains('الوافي'));
        expect(e.url, startsWith('https://'));
        expect(e.group, contains(b.n));
      }
      expect(
        manzumat.explanation(Poem.shatibiyya, 183)!.text,
        isNot(manzumat.explanation(Poem.shatibiyya, 226)!.text),
      );
      // The Durrah's bayts have a sharh of their own, not al-Qadi's.
      expect(
        manzumat.explanation(Poem.durrah, 183)?.source,
        isNot(contains('الوافي')),
      );
    },
  );
  test('«فاسر» and «أن اسر» cite «وَفَاسْرِ أَنِ اسْرِ الْوَصْلُ» (765)', () {
    for (final (s, a, w, hafs) in [
      (11, 81, 8, 'فَأَسۡرِ'),
      (15, 65, 0, 'فَأَسۡرِ'),
      (44, 23, 0, 'فَأَسۡرِ'),
      (20, 77, 4, 'أَنۡ أَسۡرِ'),
      (26, 52, 3, 'أَنۡ أَسۡرِ'),
    ]) {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final pair = w != 0 && w != 8;
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: pair ? 2 : 1,
            text: pair ? 'أَنِ ٱسۡرِ' : 'فَٱسۡرِ',
            kind: VariantKind.values.last,
            description: pair
                ? 'بكسر النون وإبدال همزة القطع بهمزة وصل'
                : 'بتخفيف الهمزة - إبدال همزة القطع بهمزة وصل',
            rule: pair ? 'ibdal_single' : '',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, {765}, reason: '$id $s:$a');
        expect(
          r.asl.map((b) => b.n),
          id.startsWith('ibn_') ? [7, 8] : isEmpty,
          reason: '$id $s:$a',
        );
      }
    }
  });
  test('«فَرِهِينَ» cites «فَارِهِيْـ / ـنَ ذَاعَ» (927)', () {
    for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 26,
          ayah: 149,
          word: 4,
          count: 1,
          text: 'فَرِهِينَ',
          kind: VariantKind.farsh,
          description: 'بحذف الألف',
        ),
        'فَٰرِهِينَ',
        26,
        surahs,
        entries: book.at(26, 149, 4),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {927}, reason: id);
      expect(
        r.asl.map((b) => b.n),
        id.startsWith('ibn_') ? [7, 8] : isEmpty,
        reason: id,
      );
    }
  });
  test('«يتبعهم» cites the Shatibiyya 711, the Durrah 115', () {
    for (final (a, w, hafs, light) in [
      (193, 5, 'يَتَّبِعُوكُمۡۚ', 'يَتۡبَعُوكُمُۥ'),
      (224, 1, 'يَتَّبِعُهُمُ', 'يَتۡبَعُهُمُ'),
    ]) {
      final s = a == 193 ? 7 : 26;
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: id == 'qalun' ? light : hafs,
            kind: VariantKind.farsh,
            description: id == 'qalun' ? 'بإسكان التاء مخففة وفتح الباء' : '',
            rule: id == 'qalun' ? '' : 'comparison',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        final aj = id.startsWith('ibn_');
        expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: '$id $s');
        expect(r.mention, aj ? {115} : {711}, reason: '$id $s');
      }
    }
  });
  test("Abu Ja'far's «الميت» shaddaed cites the Durrah 71 and 72", () {
    for (final (s, a, w, hafs) in [
      (3, 27, 11, 'ٱلۡمَيِّتِ'),
      (6, 95, 10, 'ٱلۡمَيِّتِۚ'),
      (10, 31, 16, 'ٱلۡمَيِّتَ'),
      (30, 19, 3, 'ٱلۡمَيِّتِ'),
      (30, 19, 5, 'ٱلۡمَيِّتَ'),
    ]) {
      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: hafs,
            kind: VariantKind.farsh,
            description: '',
            rule: 'comparison',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.durrah, reason: '$id $s:$a');
        expect(r.mention, {71, 72}, reason: '$id $s:$a');
      }
    }
  });
  test('«لنذيقهم» cites the Shatibiyya 958, the Durrah 179', () {
    const hafs = 'لِيُذِيقَهُم';
    for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
      final q = id == 'qunbul';
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 30,
          ayah: 41,
          word: 9,
          count: 1,
          text: q ? 'لِنُذِيقَهُمُۥ' : hafs,
          kind: VariantKind.farsh,
          description: q ? 'بالنون' : '',
          rule: q ? '' : 'comparison',
        ),
        hafs,
        30,
        surahs,
        entries: book.at(30, 41, 9),
      );
      final aj = id.startsWith('ibn_');
      expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: id);
      expect(r.mention, aj ? {179} : {958}, reason: id);
    }
  });
  test('«كسفا» cites the Shatibiyya 827 and 828', () {
    for (final (s, a, w) in [
      (17, 92, 6),
      (26, 187, 2),
      (30, 48, 12),
      (34, 9, 19),
    ]) {
      for (final id in ['qalun', 'bazzi', 'qunbul']) {
        final light = s != 30 && (s != 17 || id != 'qalun');
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: light ? 'كِسۡفٗا' : 'كِسَفٗا',
            kind: VariantKind.farsh,
            description: light ? 'بإسكان السين' : '',
            rule: light ? '' : 'comparison',
          ),
          'كِسَفٗا',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $s');
        expect(r.mention, {827, 828}, reason: '$id $s');
      }
    }
  });
  test('«تسمع الصم» cites the Shatibiyya 888 and 889', () {
    for (final (s, a, w, hafs, text) in [
      (27, 80, 5, 'تُسۡمِعُ', 'يَسۡمَعُ'),
      (27, 80, 6, 'ٱلصُّمَّ', 'ٱلصُّمُّ'),
      (30, 52, 5, 'تُسۡمِعُ', 'يَسۡمَعُ'),
      (30, 52, 6, 'ٱلصُّمَّ', 'ٱلصُّمُّ'),
    ]) {
      for (final id in ['qalun', 'bazzi', 'qunbul']) {
        final ik = id != 'qalun';
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: ik ? text : hafs,
            kind: VariantKind.farsh,
            description: ik ? 'بضم الميم' : '',
            rule: ik ? '' : 'comparison',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a:$w');
        expect(r.mention, {888, 889}, reason: '$id $s:$a:$w');
      }
    }
  });
  test("«ضُعۡف» of الروم cites 722 and 723, Abu Ja'far's with his asl", () {
    for (final (w, text) in [(4, 'ضُعۡفٖ'), (9, 'ضُعۡفٖ'), (16, 'ضُعۡفٗا')]) {
      for (final id in ['qalun', 'bazzi', 'ibn_wardan', 'ibn_jammaz']) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 30,
            ayah: 54,
            word: w,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            description: 'بضم الضاد',
            rule: '',
          ),
          text.replaceFirst('ضُ', 'ضَ'),
          30,
          surahs,
          entries: book.at(30, 54, w),
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $w');

        expect(r.mention, {722, 723}, reason: '$id $w');
        expect(
          r.asl.map((b) => b.n),
          id.startsWith('ibn_') ? [7, 8] : isEmpty,
          reason: '$id $w',
        );
      }
    }
  });
  test("Abu Ja'far's «ويتخذها» cites the Durrah 180", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 31,
          ayah: 6,
          word: 12,
          count: 1,
          text: 'وَيَتَّخِذُهَا',
          kind: VariantKind.farsh,
          description: 'بضم الذال',
          rule: '',
        ),
        'وَيَتَّخِذَهَا',
        31,
        surahs,
        entries: book.at(31, 6, 12),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {180}, reason: id);
    }
  });
  test('«أذن» cites the Shatibiyya 617 (the user, 2026-12-06), the Durrah 74 and 75', () {
    for (final (s, a, w, hafs, quiet) in [
      (5, 45, 10, 'وَٱلۡأُذُنَ', 'وَالۡأُذۡنَ'),
      (9, 61, 8, 'أُذُنُ', 'أُذۡنُ'),
      (31, 7, 11, 'أُذُنَيۡهِ', 'أُذۡنَيۡهِ'),
      (69, 12, 4, 'أُذُنٞ', 'أُذۡنٞ'),
    ]) {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final q = id == 'qalun';
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: q ? quiet : hafs,
            kind: VariantKind.farsh,
            description: q ? 'بإسكان الذال' : '',
            rule: q ? '' : 'comparison',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        final aj = id.startsWith('ibn_');
        expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: '$id $s');
        // المائدة ٤٥ with its fellows, one evidence: «فِي الضَّمِّ الاِسْكَانُ
        // حُصِّلَا» to «رِضى نَفَرٍ مَلَا»، the Durrah 101 (the user,
        // 2026-12-31).
        final maidah = s == 5;
        expect(
          r.mention,
          maidah ? (aj ? {101} : {616, 617, 619}) : (aj ? {74, 75} : {617}),
          reason: '$id $s',
        );
      }
    }
  });
  test("Abu Ja'far's «نعمه» cites the Durrah 180", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 31,
          ayah: 20,
          word: 14,
          count: 1,
          text: 'نِعَمَهُۥ',
          kind: VariantKind.farsh,
          description: '',
          rule: 'comparison',
        ),
        'نِعَمَهُۥ',
        31,
        surahs,
        entries: book.at(31, 20, 14),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {180}, reason: id);
    }
  });
  test('«اللائي» cites the Shatibiyya 965 and 966, the Durrah 33 and 34', () {
    for (final id in [
      'qalun',
      'bazzi',
      'qunbul',
      'duri_abuamr',
      'susi',
      'hisham',
      'shubah',
      'ibn_wardan',
      'ibn_jammaz',
      'ruways',
      'rawh',
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 33,
          ayah: 4,
          word: 11,
          count: 1,
          text: 'ٱلَّــٰٓيِٕ',
          kind: VariantKind.hamza,
          description: 'بتحقيق الهمزة مع حذف الياء',
          rule: 'hamza_mutatarrif',
        ),
        'ٱلَّٰٓـِٔي',
        33,
        surahs,
        entries: book.at(33, 4, 11),
      );
      final durrah = const {
        'ibn_wardan',
        'ibn_jammaz',
        'ruways',
        'rawh',
      }.contains(id);
      expect(r.poem, durrah ? Poem.durrah : Poem.shatibiyya, reason: id);
      expect(r.mention, durrah ? {33, 34} : {965, 966}, reason: id);
    }
  });
  test("«إسوة» cites the Shatibiyya 971, Abu Ja'far's with his asl", () {
    for (final (s, a, w) in [(33, 21, 6), (60, 4, 3), (60, 6, 4)]) {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: 'إِسۡوَةٌ',
            kind: VariantKind.farsh,
            description: 'بكسر الهمزة',
            rule: '',
          ),
          'أُسۡوَةٌ',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $s');
        expect(r.mention, {971}, reason: '$id $s');
        expect(
          r.asl.map((b) => b.n),
          id.startsWith('ibn_') ? [7, 8] : isEmpty,
          reason: '$id $s',
        );
      }
    }
  });
  test('«ترجئ» cites the Shatibiyya 734', () {
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      final ik = id != 'qalun';
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 33,
          ayah: 51,
          word: 0,
          count: 1,
          text: ik ? 'تُرۡجِئُ' : 'تُرۡجِي',
          kind: VariantKind.farsh,
          description: ik ? 'بإبدال الياء همزة مضمومة' : '',
          rule: ik ? '' : 'comparison',
        ),
        'تُرۡجِي',
        33,
        surahs,
        entries: book.at(33, 51, 0),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {734}, reason: id);
    }
  });
  test("Abu Ja'far's «معاجزين» cites the Durrah 165", () {
    for (final (s, a) in [(22, 51), (34, 5), (34, 38)]) {
      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: 4,
            count: 1,
            text: 'مُعَٰجِزِينَ',
            kind: VariantKind.farsh,
            description: '',
            rule: 'comparison',
          ),
          'مُعَٰجِزِينَ',
          s,
          surahs,
          entries: book.at(s, a, 4),
        );
        expect(r.poem, Poem.durrah, reason: '$id $s:$a');
        expect(r.mention, {165}, reason: '$id $s:$a');
      }
    }
  });
  test("Abu Ja'far's «منسأته» cites the Durrah 184", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 34,
          ayah: 14,
          word: 12,
          count: 1,
          text: 'مِنسَاتَهُۥۖ',
          kind: VariantKind.hamza,
          description: 'بإبدال الهمزة ألفًا',
          rule: 'ibdal_single',
        ),
        'مِنسَأَتَهُۥۖ',
        34,
        surahs,
        entries: book.at(34, 14, 12),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {184}, reason: id);
    }
  });
  test("Abu Ja'far's «تذهب نفسك» cites the Durrah 187 and 188", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 35,
          ayah: 8,
          word: 16,
          count: 2,
          text: 'تُذۡهِبۡ نَفۡسَكَ',
          kind: VariantKind.farsh,
          description: 'بضم التاء وكسر الهاء وفتح السين',
          rule: '',
        ),
        'تَذۡهَبۡ نَفۡسُكَ',
        35,
        surahs,
        entries: book.at(35, 8, 16),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {187, 188}, reason: id);
      expect(
        r.verses.firstWhere((b) => b.n == 188).sadr,
        isNot(contains('أبوجعفر')),
      );
    }
  });
  test('«ميت» of فاطر cites the Shatibiyya 550, the Durrah 71 and 72', () {
    for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
      final ik = id == 'bazzi' || id == 'qunbul';
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 35,
          ayah: 9,
          word: 9,
          count: 1,
          text: ik ? 'مَّيۡتٖ' : 'مَّيِّتٖ',
          kind: VariantKind.farsh,
          description: ik ? 'بإسكان الياء مخففة' : '',
          rule: ik ? '' : 'comparison',
        ),
        'مَّيِّتٖ',
        35,
        surahs,
        entries: book.at(35, 9, 9),
      );
      final aj = id.startsWith('ibn_');
      expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: id);
      expect(r.mention, aj ? {71, 72} : {550}, reason: id);
    }
  });
  test('«بينت» of فاطر cites the Shatibiyya 985', () {
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      final q = id == 'qalun';
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 35,
          ayah: 40,
          word: 23,
          count: 1,
          text: q ? 'بَيِّنَٰتٖ' : '',
          kind: q ? VariantKind.farsh : VariantKind.usul,
          description: q ? 'بإثبات الألف' : 'بالوقف بالهاء',
          rule: q ? '' : 'rasm_stop',
        ),
        'بَيِّنَتٖ',
        35,
        surahs,
        entries: book.at(35, 40, 23),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {985}, reason: id);
    }
  });
  test('«يس والقرءان» cites the Shatibiyya 281', () {
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 36,
          ayah: 1,
          word: 0,
          count: 1,
          text: '',
          kind: VariantKind.usul,
          description: 'بإظهار النون',
          rule: 'fawatih',
          usulWays: const ['الإظهار'],
        ),
        'يسٓ',
        36,
        surahs,
        entries: book.at(36, 1, 0),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {281}, reason: id);
    }
  });
  test("Abu Ja'far's «ننكسه» cites the Durrah 192", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 36,
          ayah: 68,
          word: 2,
          count: 1,
          text: 'نَنكُسۡهُ',
          kind: VariantKind.farsh,
          description: 'بفتح النون وإسكان النون وتخفيف الكاف وضم الكاف',
          rule: '',
        ),
        'نُنَكِّسۡهُ',
        36,
        surahs,
        entries: book.at(36, 68, 2),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {192}, reason: id);
    }
  });
  test("Abu Ja'far's «أو ءاباؤنا» cites the Durrah 193", () {
    for (final s in [37, 56]) {
      final a = s == 37 ? 17 : 48;
      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: 0,
            count: 1,
            text: 'أَوۡ ءَابَآؤُنَا',
            kind: VariantKind.farsh,
            description: 'بإسكان الواو',
            rule: '',
          ),
          'أَوَءَابَآؤُنَا',
          s,
          surahs,
          entries: book.at(s, a, 0),
        );
        expect(r.poem, Poem.durrah, reason: '$id $s');
        expect(r.mention, {193}, reason: '$id $s');
      }
    }
  });
  test("Abu Ja'far's «الله ربكم ورب» cites the Durrah 194 and 195", () {
    for (final (w, text, hafs) in [
      (0, 'ٱللَّهُ', 'ٱللَّهَ'),
      (1, 'رَبُّكُمُۥ', 'رَبَّكُمۡ'),
      (2, 'وَرَبُّ', 'وَرَبَّ'),
    ]) {
      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 37,
            ayah: 126,
            word: w,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            description: w == 0 ? 'بضم الهاء' : 'بضم الباء',
            rule: '',
          ),
          hafs,
          37,
          surahs,
          entries: book.at(37, 126, w),
        );
        expect(r.poem, Poem.durrah, reason: '$id $w');
        expect(r.mention, {194, 195}, reason: '$id $w');
      }
    }
  });
  test("Abu Ja'far's «اصطفى» cites the Durrah 195", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 37,
          ayah: 153,
          word: 0,
          count: 1,
          text: 'ٱصۡطَفَى',
          kind: VariantKind.farsh,
          description: 'بهمزة وصل تسقط وصلاً، ويُبدأ بها مكسورة',
          rule: '',
        ),
        'أَصۡطَفَى',
        37,
        surahs,
        entries: book.at(37, 153, 0),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {195}, reason: id);
    }
  });
  test('«بخالصة» cites the Shatibiyya 1001', () {
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      final q = id == 'qalun';
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 38,
          ayah: 46,
          word: 2,
          count: 1,
          text: q ? 'بِخَالِصَةِ' : 'بِخَالِصَةٖ',
          kind: VariantKind.farsh,
          description: q ? 'بكسر التاء دون تنوين' : '',
          rule: q ? '' : 'comparison',
        ),
        'بِخَالِصَةٖ',
        38,
        surahs,
        entries: book.at(38, 46, 2),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {1001}, reason: id);
    }
  });
  test("Abu Ja'far's «توعدون» of ص cites the Durrah 197", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 38,
          ayah: 53,
          word: 2,
          count: 1,
          text: 'تُوعَدُونَ',
          kind: VariantKind.farsh,
          description: '',
          rule: 'comparison',
        ),
        'تُوعَدُونَ',
        38,
        surahs,
        entries: book.at(38, 53, 2),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {197}, reason: id);
    }
  });
  test("Abu Ja'far's «يدعون» of غافر cites the Durrah 198", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 40,
          ayah: 20,
          word: 4,
          count: 1,
          text: 'يَدۡعُونَ',
          kind: VariantKind.farsh,
          description: '',
          rule: 'comparison',
        ),
        'يَدۡعُونَ',
        40,
        surahs,
        entries: book.at(40, 20, 4),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {198}, reason: id);
    }
  });
  test("Abu Ja'far's «وأن يظهر الفساد» of غافر cites the Durrah 198, 199", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      for (final (word, count, text, kind, rule, bayt) in [
        (11, 3, 'دِينَكُمُۥ وَأَن', VariantKind.farsh, '', 198),
        (14, 1, 'يُظۡهِرَ', VariantKind.farsh, 'comparison', 199),
        (17, 1, 'ٱلۡفَسَادَ', VariantKind.farsh, 'comparison', 199),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 40,
            ayah: 26,
            word: word,
            count: count,
            text: text,
            kind: kind,
            description: '',
            rule: rule,
          ),
          text,
          40,
          surahs,
          entries: book.at(40, 26, word),
        );
        expect(r.poem, Poem.durrah, reason: '$id $word');
        expect(r.mention, {bayt}, reason: '$id $word');
      }
    }
  });
  test('«وصد» of غافر cites the Shatibiyya 795 and the Durrah 137', () {
    for (final (id, poem, bayt) in [
      ('qalun', Poem.shatibiyya, 795),
      ('bazzi', Poem.shatibiyya, 795),
      ('qunbul', Poem.shatibiyya, 795),
      ('ibn_wardan', Poem.durrah, 137),
      ('ibn_jammaz', Poem.durrah, 137),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 40,
          ayah: 37,
          word: 14,
          count: 1,
          text: 'وَصَدَّ',
          kind: VariantKind.farsh,
          description: 'بفتح الصاد',
          rule: '',
        ),
        'وَصُدَّ',
        40,
        surahs,
        entries: book.at(40, 37, 14),
      );
      expect(r.poem, poem, reason: id);
      expect(r.mention, {bayt}, reason: id);
    }
  });
  test("Abu Ja'far's «يدخلون» of غافر cites the Durrah 97", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 40,
          ayah: 40,
          word: 17,
          count: 1,
          text: 'يُدۡخَلُونَ',
          kind: VariantKind.farsh,
          description: 'بضم الياء وفتح الخاء',
          rule: '',
        ),
        'يَدۡخُلُونَ',
        40,
        surahs,
        entries: book.at(40, 40, 17),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {97}, reason: id);
    }
  });
  test('«ادخلوا» and «يتذكرون» of غافر cite the Shatibiyya 1012, 1013', () {
    for (final id in ['bazzi', 'qunbul']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 40,
          ayah: 46,
          word: 8,
          count: 1,
          text: 'ٱدۡخُلُواْ',
          kind: VariantKind.farsh,
          description: 'بهمزة وصل وضم الخاء، وفي الابتداء بضم الهمزة',
          rule: '',
        ),
        'أَدۡخِلُوٓاْ',
        40,
        surahs,
        entries: book.at(40, 46, 8),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {1012, 1013}, reason: id);
    }
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 40,
          ayah: 58,
          word: 12,
          count: 1,
          text: 'يَتَذَكَّرُونَ',
          kind: VariantKind.farsh,
          description: 'بزيادة الياء وحذف التاء',
          rule: '',
        ),
        'تَتَذَكَّرُونَ',
        40,
        surahs,
        entries: book.at(40, 58, 12),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {1013}, reason: id);
    }
  });
  test('غافر and فصلت: «سيدخلون», «شيوخا», «وهي», «ثمرت»', () {
    for (final (id, s, a, w, text, rule, poem, bayts) in [
      ('ibn_wardan', 40, 60, 10, 'سَيُدۡخَلُونَ', '', Poem.durrah, {199}),
      ('ibn_wardan', 43, 57, 8, 'يَصُدُّونَ', '', Poem.durrah, {203}),
      ('ibn_jammaz', 43, 57, 8, 'يَصُدُّونَ', '', Poem.durrah, {203}),
      (
        'ibn_wardan',
        43,
        85,
        12,
        'تُرۡجَعُونَ',
        'comparison',
        Poem.durrah,
        {204},
      ),
      (
        'ibn_jammaz',
        43,
        85,
        12,
        'تُرۡجَعُونَ',
        'comparison',
        Poem.durrah,
        {204},
      ),
      ('ibn_wardan', 47, 22, 1, 'عَسَيۡتُمُۥ', 'comparison', Poem.durrah, {82}),
      (
        'ibn_jammaz',
        2,
        246,
        23,
        'عَسَيۡتُمُۥ',
        'comparison',
        Poem.durrah,
        {82},
      ),
      ('ibn_wardan', 51, 3, 1, 'يُسُرٗا', '', Poem.durrah, {74}),
      ('ibn_wardan', 65, 7, 23, 'عُسُرٖ يُسُرٗا', '', Poem.durrah, {74}),
      ('ibn_wardan', 66, 5, 5, 'يُبَدِّلَهُ', '', Poem.durrah, {151}),
      ('ibn_wardan', 68, 32, 3, 'يُبَدِّلَنَا', '', Poem.durrah, {151}),
      (
        'ibn_wardan',
        69,
        41,
        6,
        'تُؤۡمِنُونَ',
        'comparison',
        Poem.durrah,
        {220},
      ),
      ('ibn_wardan', 69, 42, 5, 'تَذَّكَّرُونَ', '', Poem.durrah, {220}),
      (
        'ibn_wardan',
        71,
        21,
        10,
        'وَوَلَدُهُۥٓ',
        'comparison',
        Poem.durrah,
        {156},
      ),
      ('ibn_wardan', 72, 20, 0, 'قُلۡ', 'comparison', Poem.durrah, {221, 222}),
      (
        'ibn_wardan',
        74,
        5,
        0,
        'وَٱلرُّجۡزَ',
        'comparison',
        Poem.durrah,
        {222, 223},
      ),
      ('ibn_wardan', 76, 4, 3, 'سَلَٰسِلٗا', '', Poem.durrah, {223, 224}),
      ('ibn_wardan', 77, 6, 2, 'نُذُرًا', '', Poem.durrah, {74, 76}),
      ('ibn_wardan', 79, 45, 2, 'مُنذِرٌ', '', Poem.durrah, {228}),
      (
        'ibn_wardan',
        82,
        9,
        2,
        'تُكَذِّبُونَ',
        'comparison',
        Poem.durrah,
        {229},
      ),
      ('ibn_wardan', 84, 12, 0, 'وَيَصۡلَىٰ', 'comparison', Poem.durrah, {230}),
      (
        'ibn_wardan',
        85,
        22,
        2,
        'مَّحۡفُوظِۭ',
        'comparison',
        Poem.durrah,
        {230},
      ),
      ('ibn_wardan', 106, 1, 0, 'لِإْيلَٰفِ', '', Poem.durrah, {234}),
      ('ibn_wardan', 106, 2, 0, 'إِلَٰفِهِمُۥ', '', Poem.durrah, {234}),
      ('ibn_wardan', 112, 4, 3, 'كُفُؤًا', 'hamza_zaida', Poem.durrah, {234}),
      ('qalun', 77, 6, 2, 'نُذُرًا', '', Poem.shatibiyya, {616, 618}),
      (
        'qalun',
        75,
        27,
        1,
        'مَن رَّاقٖ',
        'no_sakt',
        Poem.shatibiyya,
        {830, 831},
      ),
      (
        'bazzi',
        83,
        14,
        1,
        'بَل رَّانَ',
        'no_sakt',
        Poem.shatibiyya,
        {830, 831},
      ),
      ('ibn_wardan', 69, 28, 3, 'مَالِيَهۡ', 'no_sakt', Poem.durrah, {48, 49}),
      ('ruways', 69, 28, 3, 'مَالِيَه۠ۜ', 'no_sakt', Poem.durrah, {48, 49}),
      ('qalun', 69, 28, 3, 'مَالِيَهۡ', 'no_sakt', Poem.shatibiyya, {1079}),
      ('khallad', 69, 28, 3, 'مَالِيَه۠ۜ', 'no_sakt', Poem.shatibiyya, {1079}),
      ('ibn_wardan', 67, 27, 3, 'س۬يٓـَٔتۡ', '', Poem.durrah, {62, 63}),
      (
        'ibn_wardan',
        53,
        47,
        2,
        'ٱلنَّشۡأَةَ',
        'comparison',
        Poem.durrah,
        {177},
      ),
      ('ibn_wardan', 55, 35, 5, 'وَنُحَاسٞ', 'comparison', Poem.durrah, {213}),
      ('ibn_wardan', 58, 7, 12, 'تَكُونُ', '', Poem.durrah, {216}),
      ('ibn_wardan', 63, 4, 9, 'خُشُبٞ', 'comparison', Poem.durrah, {74, 76}),
      ('ishaq', 63, 4, 9, 'خُشُبٞ', 'comparison', Poem.durrah, {74, 76}),
      ('duri_kisai', 67, 29, 7, 'فَسَيَعۡلَمُونَ', '', Poem.shatibiyya, {1077}),
      ('duri_kisai', 78, 35, 5, 'كِذَٰبٗا', '', Poem.shatibiyya, {1099}),
      ('ruways', 81, 24, 4, 'بِظَنِينٖ', '', Poem.durrah, {229}),
      ('ishaq', 90, 13, 0, 'فَكُّ', 'comparison', Poem.durrah, {232}),
      ('rawh', 90, 14, 1, 'إِطۡعَٰمٞ', 'comparison', Poem.durrah, {232}),
      ('ishaq', 81, 24, 4, 'بِضَنِينٖ', 'comparison', Poem.durrah, {229}),
      ('ishaq', 71, 21, 10, 'وَوُلۡدُهُۥ', '', Poem.durrah, {156}),
      ('ishaq', 73, 9, 0, 'رَّبِّ', '', Poem.durrah, {222}),
      ('ishaq', 74, 5, 0, 'وَٱلرِّجۡزَ', '', Poem.durrah, {222, 223}),
      ('idris', 74, 5, 0, 'وَٱلرِّجۡزَ', '', Poem.durrah, {222, 223}),
      ('rawh', 73, 9, 0, 'رَّبِّ', '', Poem.durrah, {222}),
      ('idris', 71, 21, 10, 'وَوُلۡدُهُۥ', '', Poem.durrah, {156}),
      ('ishaq', 72, 20, 0, 'قَٰلَ', '', Poem.durrah, {221, 222}),
      ('idris', 72, 20, 0, 'قَٰلَ', '', Poem.durrah, {221, 222}),
      (
        'abul_harith',
        67,
        29,
        7,
        'فَسَيَعۡلَمُونَ',
        '',
        Poem.shatibiyya,
        {1077},
      ),
      ('idris', 63, 4, 9, 'خُشُبٞ', 'comparison', Poem.durrah, {74, 76}),
      ('rawh', 63, 4, 9, 'خُشُبٞ', 'comparison', Poem.durrah, {74, 76}),
      ('ruways', 63, 4, 9, 'خُشُبٞ', 'comparison', Poem.durrah, {74, 76}),
      ('ibn_jammaz', 40, 67, 19, 'شُيُوخٗاۚ', 'comparison', Poem.durrah, {102}),
      ('qalun', 41, 11, 4, 'وَهۡيَ', '', Poem.shatibiyya, {449}),
      ('bazzi', 41, 47, 7, 'ثَمَرَتٖ', '', Poem.shatibiyya, {1016, 1017}),
      ('qunbul', 41, 47, 7, 'ثَمَرَتٖ', '', Poem.shatibiyya, {1016, 1017}),
      ('bazzi', 43, 33, 11, 'سَقۡفٗا', '', Poem.shatibiyya, {1023}),
      ('qunbul', 43, 33, 11, 'سَقۡفٗا', '', Poem.shatibiyya, {1023}),
      ('bazzi', 43, 53, 3, 'أَسَٰوِرَةٞ', '', Poem.shatibiyya, {1024}),
      ('qalun', 45, 11, 10, 'أَلِيمٍۖ', '', Poem.shatibiyya, {975, 976}),
      (
        'bazzi',
        45,
        11,
        10,
        'أَلِيمٌ',
        'comparison',
        Poem.shatibiyya,
        {975, 976},
      ),
      (
        'qunbul',
        34,
        5,
        10,
        'أَلِيمٞ',
        'comparison',
        Poem.shatibiyya,
        {975, 976},
      ),
      ('qalun', 45, 14, 9, 'لِيَجۡزِيَ', 'comparison', Poem.shatibiyya, {1032}),
      ('bazzi', 45, 14, 9, 'لِيَجۡزِيَ', 'comparison', Poem.shatibiyya, {1032}),
      ('qalun', 46, 19, 4, 'وَلِنُوَفِّيَهُمُۥ', '', Poem.shatibiyya, {1035}),
      (
        'bazzi',
        46,
        19,
        4,
        'وَلِيُوَفِّيَهُمُۥ',
        'comparison',
        Poem.shatibiyya,
        {1035},
      ),
      ('qalun', 48, 10, 22, 'فَسَنُؤۡتِيهِ', '', Poem.shatibiyya, {1041}),
      ('qunbul', 48, 10, 22, 'فَسَنُؤۡتِيهِۦ', '', Poem.shatibiyya, {1041}),
      ('qalun', 48, 17, 16, 'نُدۡخِلۡهُ', '', Poem.shatibiyya, {592}),
      ('qalun', 48, 17, 24, 'نُعَذِّبۡهُ', '', Poem.shatibiyya, {592}),
      (
        'bazzi',
        48,
        17,
        16,
        'يُدۡخِلۡهُۥ',
        'comparison',
        Poem.shatibiyya,
        {592},
      ),
      ('bazzi', 48, 29, 33, 'شَطَـَٔهُۥ', '', Poem.shatibiyya, {1043}),
      ('qunbul', 48, 29, 33, 'شَطَـَٔهُۥ', '', Poem.shatibiyya, {1043}),
      ('qalun', 52, 21, 7, 'ذُرِّيَّٰتِهِمُۥ', '', Poem.shatibiyya, {706, 707}),
      ('bazzi', 53, 20, 0, 'وَمَنَوٰٓءَةَ', '', Poem.shatibiyya, {1050}),
      ('qunbul', 53, 47, 2, 'ٱلنَّشَآءَةَ', '', Poem.shatibiyya, {952}),
      (
        'qalun',
        53,
        50,
        3,
        'اَ۬لُّاؤۡلَىٰ',
        '',
        Poem.shatibiyya,
        {230, 231, 232, 233},
      ),
      ('bazzi', 54, 6, 7, 'نُّكۡرٍ', '', Poem.shatibiyya, {616, 619}),
      // «وَرَفْعَ نُحَاسٌ جَرَّ حَقٌّ» alone (the user, 2026-12-07).
      ('bazzi', 55, 35, 5, 'وَنُحَاسٖ', '', Poem.shatibiyya, {1055}),
      ('qalun', 58, 10, 4, 'لِيُحۡزِنَ', '', Poem.shatibiyya, {578}),
      ('bazzi', 58, 10, 4, 'لِيَحۡزُنَ', 'comparison', Poem.shatibiyya, {578}),
      ('hafs', 59, 2, 33, 'بُيُوتَهُم', 'comparison', Poem.shatibiyya, {503}),
      ('qalun', 64, 9, 12, 'نُّكَفِّرۡ', '', Poem.shatibiyya, {592}),
      ('qalun', 64, 9, 15, 'وَنُدۡخِلۡهُ', '', Poem.shatibiyya, {592}),
      (
        'qalun',
        65,
        8,
        13,
        'نُّكُرٗا',
        'comparison',
        Poem.shatibiyya,
        {616, 618},
      ),
      ('qalun', 65, 11, 20, 'نُدۡخِلۡهُ', '', Poem.shatibiyya, {592}),
      ('bazzi', 66, 4, 14, 'وَجَبۡرِيلُ', '', Poem.shatibiyya, {471, 472}),
      ('qalun', 55, 35, 5, 'وَنُحَاسٞ', 'comparison', Poem.shatibiyya, {1055}),
      (
        'bazzi',
        52,
        21,
        7,
        'ذُرِّيَّتَهُمُۥ',
        'comparison',
        Poem.shatibiyya,
        {706, 707},
      ),
      ('qalun', 43, 53, 3, 'أَسَٰوِرَةٞ', '', Poem.shatibiyya, {1024}),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: s,
          ayah: a,
          word: w,
          count: 1,
          text: text,
          kind: VariantKind.farsh,
          description: '',
          rule: rule,
        ),
        text,
        s,
        surahs,
        entries: book.at(s, a, w),
      );
      expect(r.poem, poem, reason: '$id $s:$a');
      expect(r.mention, bayts, reason: '$id $s:$a');
    }
  });
  test("Ibn Kathir's «أَسَٰوِرَةٞ» cites 1024, not the naql of «وَسَلْ»", () {
    for (final id in ['bazzi', 'qunbul', 'qalun']) {
      const text = 'أَسَٰوِرَةٞ';
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 43,
          ayah: 53,
          word: 3,
          count: 1,
          text: text,
          kind: VariantKind.farsh,
          description: 'بفتح السين وإثبات الألف',
        ),
        text,
        43,
        surahs,
        entries: book.at(43, 53, 3),
      );
      expect(r.mention, {1024}, reason: id);
    }
  });
  test("Abu Ja'far's «ونأى» of فصلت cites the Shatibiyya 826", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      expect(
        manzumat
            .referenceOf(
              Variant(
                riwayaId: id == 'ibn_wardan' ? 'qalun' : 'bazzi',
                surah: 41,
                ayah: 51,
                word: 5,
                count: 1,
                text: 'وَنَـَٔا',
                kind: VariantKind.farsh,
                description: '',
                rule: 'comparison',
              ),
              'وَنَـَٔا',
              41,
              surahs,
              entries: book.at(41, 51, 5),
            )
            .mention,
        {826},
      );
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 41,
          ayah: 51,
          word: 5,
          count: 1,
          text: 'وَنَآءَ',
          kind: VariantKind.farsh,
          description: 'بألف بعد النون مع المد المتصل',
          rule: '',
        ),
        'وَنَـَٔا',
        41,
        surahs,
        entries: book.at(41, 51, 5),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {826}, reason: id);
    }
  });
  test("Abu Ja'far's «تكاد» of الشورى cites the Durrah 156", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 42,
          ayah: 5,
          word: 0,
          count: 1,
          text: 'تَكَادُ',
          kind: VariantKind.farsh,
          description: '',
          rule: 'comparison',
        ),
        'تَكَادُ',
        42,
        surahs,
        entries: book.at(42, 5, 0),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {156}, reason: id);
    }
  });
  test('«يبشر» of الشورى cites the Shatibiyya 555, 556 and the Durrah 201', () {
    for (final (id, text, rule, poem, bayts) in [
      ('qalun', 'يُبَشِّرُ', 'comparison', Poem.shatibiyya, {555, 556}),
      ('bazzi', 'يَبۡشُرُ', '', Poem.shatibiyya, {555, 556}),
      ('qunbul', 'يَبۡشُرُ', '', Poem.shatibiyya, {555, 556}),
      ('ibn_wardan', 'يُبَشِّرُ', 'comparison', Poem.durrah, {201}),
      ('ibn_jammaz', 'يُبَشِّرُ', 'comparison', Poem.durrah, {201}),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 42,
          ayah: 23,
          word: 2,
          count: 1,
          text: text,
          kind: VariantKind.farsh,
          description: '',
          rule: rule,
        ),
        'يُبَشِّرُ',
        42,
        surahs,
        entries: book.at(42, 23, 2),
      );
      expect(r.poem, poem, reason: id);
      expect(r.mention, bayts, reason: id);
    }
  });
  test('«يفعلون» of الشورى cites the Shatibiyya 1018', () {
    for (final id in ['qalun', 'bazzi', 'qunbul']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 42,
          ayah: 25,
          word: 11,
          count: 1,
          text: 'يَفۡعَلُونَ',
          kind: VariantKind.farsh,
          description: 'بالياء',
          rule: '',
        ),
        'تَفۡعَلُونَ',
        42,
        surahs,
        entries: book.at(42, 25, 11),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {1018}, reason: id);
    }
  });
  test('«الرياح» of الشورى cites the Shatibiyya 490 to 492', () {
    for (final (id, text) in [('qalun', 'ٱلرِّيَٰحَ'), ('bazzi', 'ٱلرِّيحَ')]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 42,
          ayah: 33,
          word: 3,
          count: 1,
          text: text,
          kind: VariantKind.farsh,
          description: '',
          rule: id == 'bazzi' ? 'comparison' : '',
        ),
        'ٱلرِّيحَ',
        42,
        surahs,
        entries: book.at(42, 33, 3),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {490, 491, 492}, reason: id);
    }
  });
  test("Abu Ja'far's «إنما أنا نذير» cites the Durrah 197", () {
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 38,
          ayah: 70,
          word: 4,
          count: 1,
          text: 'إِنَّمَا',
          kind: VariantKind.farsh,
          description: 'بكسر همزة (إِنَّمَا)',
          rule: '',
        ),
        'أَنَّمَآ',
        38,
        surahs,
        entries: book.at(38, 70, 4),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {197}, reason: id);
    }
  });
  test('«أمن» of الزمر cites the Shatibiyya 1005, the Durrah 197', () {
    for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
      final aj = id.startsWith('ibn_');
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 39,
          ayah: 9,
          word: 0,
          count: 1,
          text: aj ? 'أَمَّنۡ' : 'أَمَنۡ',
          kind: VariantKind.farsh,
          description: aj ? '' : 'بتخفيف الميم',
          rule: aj ? 'comparison' : '',
        ),
        'أَمَّنۡ',
        39,
        surahs,
        entries: book.at(39, 9, 0),
      );
      expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: id);
      expect(r.mention, aj ? {197} : {1005}, reason: id);
    }
  });
  test("Abu Ja'far's «لكن الذين» cites the Durrah 93", () {
    for (final s in [3, 39]) {
      final a = s == 3 ? 198 : 20;
      for (final id in ['ibn_wardan', 'ibn_jammaz']) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: 0,
            count: 1,
            text: 'لَٰكِنَّ',
            kind: VariantKind.farsh,
            description: 'بتشديد النون وفتحها',
            rule: '',
          ),
          'لَٰكِنِ',
          s,
          surahs,
          entries: book.at(s, a, 0),
        );
        expect(r.poem, Poem.durrah, reason: '$id $s');
        expect(r.mention, {93}, reason: '$id $s');
      }
    }
  });
  test("Ibn Kathir's stop on «هاد» and its like cites the Shatibiyya 794", () {
    for (final (s, a, w, stop) in [
      (39, 23, 33, 'هَادِۦ'),
      (13, 11, 34, 'وَالِۦ'),
      (13, 34, 13, 'وَاقِۦ'),
      (16, 96, 6, 'بَاقِۦ'),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: 'bazzi',
          surah: s,
          ayah: a,
          word: w,
          count: 1,
          text: '',
          kind: VariantKind.usul,
          description: 'بالوقف بالياء',
          rule: 'rasm_stop',
          stopOnly: true,
          stopText: stop,
        ),
        'هَادٍ',
        s,
        surahs,
        entries: book.at(s, a, w),
      );
      expect(r.poem, Poem.shatibiyya, reason: '$s:$a');
      expect(r.mention, {794}, reason: '$s:$a');
    }
  });
  test('«بشهاب» and «سبأ» cite the Shatibiyya 932 and 933, the Durrah 174', () {
    for (final (s, a, w, hafs, text, bayt) in [
      (27, 7, 12, 'بِشِهَابٖ', 'بِشِهَابِ', 932),
      (27, 22, 11, 'سَبَإِۭ', 'سَبَأۡ', 933),
      (34, 15, 2, 'لِسَبَإٖ', 'لِسَبَأۡ', 933),
    ]) {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            description: 'بإسكان الهمزة',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        final aj = id.startsWith('ibn_');
        expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, aj ? {174} : {bayt}, reason: '$id $s:$a');
      }
    }
  });
  test('«ألا يا اسجدوا» cites the Shatibiyya 934 and 935, the Durrah 174', () {
    for (final id in [
      'duri_kisai',
      'abul_harith',
      'ibn_wardan',
      'ibn_jammaz',
      'ruways',
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 27,
          ayah: 25,
          word: 0,
          count: 2,
          text: 'أَلَا يَٰٱسۡجُدُواْ',
          kind: VariantKind.farsh,
          description: 'بتخفيف اللام ثم ياء نداء ثم فعل أمر',
        ),
        'أَلَّاۤ',
        27,
        surahs,
        entries: book.at(27, 25, 0),
      );
      final kisai = id.endsWith('kisai') || id == 'abul_harith';
      expect(r.poem, kisai ? Poem.shatibiyya : Poem.durrah, reason: id);
      expect(r.mention, kisai ? {934, 935} : {174}, reason: id);
    }
  });
  test('«سأقيها» and «سؤقه» cite «مَعَ السُّوقِ سَاقَيهاَ» (938)', () {
    for (final (s, a, w, hafs, text) in [
      (27, 44, 10, 'سَاقَيۡهَاۚ', 'سَأۡقَيۡهَاۚ'),
      (48, 29, 38, 'سُوقِهِۦ', 'سُؤۡقِهِۦ'),
    ]) {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final qunbul = id == 'qunbul';
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: qunbul ? text : hafs,
            kind: qunbul ? VariantKind.values.last : VariantKind.farsh,
            description: qunbul ? 'بالهمز' : '',
            rule: qunbul ? '' : 'comparison',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, {938}, reason: '$id $s:$a');
      }
    }
  });
  test('«إنا دمرناهم» of Abu Ja\x27far cites Nafi\x27s 940, after the Durrah\x27s two', () {
    for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 27,
          ayah: 51,
          word: 5,
          count: 1,
          text: 'إِنَّا',
          kind: VariantKind.farsh,
          description: 'بكسر الهمزة',
        ),
        'أَنَّا',
        27,
        surahs,
        entries: book.at(27, 51, 5),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {940}, reason: id);
      expect(
        r.asl.map((b) => b.n),
        id.startsWith('ibn_') ? [7, 8] : isEmpty,
        reason: id,
      );
    }
  });
  test(
    '«تذكرون» of النمل cites the Shatibiyya 941 and 677, the Durrah 175',
    () {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 27,
            ayah: 62,
            word: 15,
            count: 1,
            text: 'تَذَّكَّرُونَ',
            kind: VariantKind.farsh,
            description: 'بتشديد الذال',
          ),
          'تَذَكَّرُونَ',
          27,
          surahs,
          entries: book.at(27, 62, 15),
        );
        final aj = id.startsWith('ibn_');
        expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: id);
        expect(r.mention, aj ? {175} : {941, 677}, reason: id);
      }
    },
  );
  test('the nun of «هاتين، فذانك» and their like cites 593', () {
    for (final (s, a, w, hafs, text) in [
      (28, 27, 7, 'هَٰتَيۡنِ', 'هَٰتَيۡٓنِّ'),
      (28, 32, 14, 'فَذَٰنِكَ', 'فَذَٰٓنِّكَ'),
      (41, 29, 5, 'ٱلَّذَيۡنِ', 'ٱلَّذَيۡٓنِّ'),
      (4, 16, 0, 'وَٱلَّذَانِ', 'وَٱلَّذَآنِّ'),
    ]) {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final ik = id == 'bazzi' || id == 'qunbul';
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: ik ? text : hafs,
            kind: VariantKind.farsh,
            description: ik ? 'بتشديد النون' : '',
            rule: ik ? '' : 'comparison',
          ),
          hafs,
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, {593}, reason: '$id $s:$a');
        expect(
          r.asl.map((b) => b.n),
          id.startsWith('ibn_') ? [7, 8] : isEmpty,
          reason: '$id $s:$a',
        );
      }
    }
  });
  test('«لأهله امكثوا» cites the Shatibiyya 871, the Durrah 21', () {
    for (final (s, a, w) in [(20, 10, 4), (28, 29, 12)]) {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: 'لِأَهۡلِهِ',
            kind: VariantKind.farsh,
            rule: 'comparison',
          ),
          'لِأَهۡلِهِ',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        final aj = id.startsWith('ibn_');
        expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: '$id $s');
        expect(r.mention, aj ? {21} : {871}, reason: '$id $s');
      }
    }
  });
  test('«يرجعون» of القصص cites the Shatibiyya 949, the Durrah 63 and 64', () {
    for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
      final qalun = id == 'qalun';
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 28,
          ayah: 39,
          word: 11,
          count: 1,
          text: qalun ? 'يَرۡجِعُونَ' : 'يُرۡجَعُونَ',
          kind: VariantKind.farsh,
          description: qalun ? 'بفتح الياء وكسر الجيم' : '',
          rule: qalun ? '' : 'comparison',
        ),
        'يُرۡجَعُونَ',
        28,
        surahs,
        entries: book.at(28, 39, 11),
      );
      final aj = id.startsWith('ibn_');
      expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: id);
      expect(r.mention, aj ? {63, 64} : {949}, reason: id);
    }
  });
  test('«لخسف» cites the Shatibiyya 950, the Durrah 177', () {
    for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 28,
          ayah: 82,
          word: 20,
          count: 1,
          text: 'لَخُسِفَ',
          kind: VariantKind.farsh,
          description: 'بضم الخاء وكسر السين',
        ),
        'لَخَسَفَ',
        28,
        surahs,
        entries: book.at(28, 82, 20),
      );
      final aj = id.startsWith('ibn_');
      expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: id);
      expect(r.mention, aj ? {177} : {950}, reason: id);
    }
  });
  test(
    '«سيء، سيئت» cite «وَسِيءَ وَسِيئَتْ كَانَ رَاوِيهِ أَنْبَلَا» (448)',
    () {
      for (final (s, a, w) in [(11, 77, 4), (29, 33, 5), (67, 27, 3)]) {
        for (final id in [
          'qalun',
          'bazzi',
          'qunbul',
          'ibn_wardan',
          'ibn_jammaz',
        ]) {
          final r = manzumat.referenceOf(
            Variant(
              riwayaId: id,
              surah: s,
              ayah: a,
              word: w,
              count: 1,
              text: 'س۬يٓءَ',
              kind: VariantKind.farsh,
              description: 'بإشمام كسرة السين ضمًّا',
            ),
            'سِيٓءَ',
            s,
            surahs,
            entries: book.at(s, a, w),
          );
          // Abu Ja'far's in the Durrah: «وَاشْمِمًا طِلَا / بِقِيْلَ وَمَا مَعْهُ».
          final aj = id.startsWith('ibn_');
          expect(
            r.poem,
            aj ? Poem.durrah : Poem.shatibiyya,
            reason: '$id $s:$a',
          );
          expect(r.mention, aj ? {62, 63} : {448}, reason: '$id $s:$a');
        }
      }
    },
  );
  test('«منجوك» cites the Shatibiyya 806, the Durrah 106 and 107', () {
    for (final id in ['qalun', 'bazzi', 'qunbul', 'ibn_wardan', 'ibn_jammaz']) {
      final ik = id == 'bazzi' || id == 'qunbul';
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 29,
          ayah: 33,
          word: 16,
          count: 1,
          text: ik ? 'مُنجُوكَ' : 'مُنَجُّوكَ',
          kind: VariantKind.farsh,
          description: ik ? 'بإسكان النون وتخفيف الجيم' : '',
          rule: ik ? '' : 'comparison',
        ),
        'مُنَجُّوكَ',
        29,
        surahs,
        entries: book.at(29, 33, 16),
      );
      final aj = id.startsWith('ibn_');
      expect(r.poem, aj ? Poem.durrah : Poem.shatibiyya, reason: id);
      expect(r.mention, aj ? {106, 107} : {806}, reason: id);
    }
  });
  test(
    '«ءايت» of العنكبوت cites «آيَةٌ مِنْ رَبِّهِ صُحْبَةٌ دَلَا» (954)',
    () {
      for (final id in [
        'qalun',
        'bazzi',
        'qunbul',
        'ibn_wardan',
        'ibn_jammaz',
      ]) {
        final ik = id == 'bazzi' || id == 'qunbul';
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: 29,
            ayah: 50,
            word: 4,
            count: 1,
            text: ik ? 'ءَايَتٞ' : 'ءَايَٰتٞ',
            kind: VariantKind.farsh,
            description: ik ? 'بحذف الألف' : '',
            rule: ik ? '' : 'comparison',
          ),
          'ءَايَٰتٞ',
          29,
          surahs,
          entries: book.at(29, 50, 4),
        );
        expect(r.poem, Poem.shatibiyya, reason: id);
        expect(r.mention, {954}, reason: id);
      }
    },
  );

  // Khalaf al-'Ashir's, the Durrah's bayt of the word (the user, 2026-11-14).
  test("Khalaf al-Ashir's yuzlamun and ni'imma cite their Durrah bayts", () {
    Reference at(String id, int s, int a, int w, String hafs, String text) =>
        manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            description: 'بالياء',
          ),
          hafs,
          s,
          surahs,
        );
    for (final id in ['ishaq', 'idris']) {
      final yuzlamun = at(id, 4, 77, 46, 'تُظۡلَمُونَ', 'يُظۡلَمُونَ');
      expect(yuzlamun.poem, Poem.durrah, reason: id);
      expect(yuzlamun.mention, {96}, reason: id);
      for (final (s, a, w) in const [(2, 271, 3), (4, 58, 17)]) {
        final nimma = at(id, s, a, w, 'نِعِمَّا', 'نَعِمَّا');
        expect(nimma.mention, {82, 83}, reason: '$id $s:$a');
      }
    }
  });

  // Hamza's and al-Kisa'i's «فَتَثَبَّتُواْ», its three places: the
  // Shatibiyya's 603-604 (the user, 2026-11-14).
  test('Hamza and al-Kisai cite fatathabbatu from the Shatibiyya', () {
    for (final id in [
      'khalaf_hamzah',
      'khallad',
      'abul_harith',
      'duri_kisai',
      // Khalaf al-'Ashir's too, the Durrah silent (the user, 2026-11-14).
      'ishaq',
      'idris',
    ]) {
      for (final (s, a, w) in const [(4, 94, 8), (4, 94, 32), (49, 6, 7)]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: 'فَتَثَبَّتُواْ',
            kind: VariantKind.farsh,
            description:
                'بفاء ثم تاء ثم ثاء ثم باء مفتوحة مشددة ثم تاء مضمومة ثم واو',
          ),
          'فَتَبَيَّنُواْ',
          s,
          surahs,
        );
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, {603, 604}, reason: '$id $s:$a');
      }
    }
  });

  // Hamza's and al-Kisa'i's «نُؤۡتِيهِمۡ» (النساء ١٥٢): «وَيَا سَوْفَ نُؤْتِيهِمْ
  // عَزِيزٌ» (the user, 2026-11-14).
  test('Hamza and al-Kisai cite nu-tihim from the Shatibiyya', () {
    for (final id in [
      'khalaf_hamzah',
      'khallad',
      'abul_harith',
      'duri_kisai',
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 4,
          ayah: 152,
          word: 11,
          count: 1,
          text: 'نُؤۡتِيهِمۡ',
          kind: VariantKind.farsh,
          description: 'بالنون',
        ),
        'يُؤۡتِيهِمۡ',
        4,
        surahs,
      );
      expect(r.mention, {611}, reason: id);
    }
  });

  // The user's bayts for al-Ashab (2026-11-14).
  test('al-Ashab cite the bayts of the ha before a quiescent and the like', () {
    Reference at(
      String id,
      int s,
      int a,
      int w,
      String hafs,
      String text, {
      String rule = '',
      VariantKind kind = VariantKind.farsh,
    }) => manzumat.referenceOf(
      Variant(
        riwayaId: id,
        surah: s,
        ayah: a,
        word: w,
        count: 1,
        text: text,
        kind: kind,
        description: 'بضم الهاء إتباعًا للميم قبل الساكن',
        rule: rule,
      ),
      hafs,
      s,
      surahs,
    );
    for (final id in ['khalaf_hamzah', 'abul_harith', 'duri_kisai']) {
      for (final (s, a, w, hafs, text) in const [
        (4, 155, 6, 'وَقَتۡلِهِمُ', 'وَقَتۡلِهُمُ'),
        (4, 161, 0, 'وَأَخۡذِهِمُ', 'وَأَخۡذِهُمُ'),
      ]) {
        expect(
          at(
            id,
            s,
            a,
            w,
            hafs,
            text,
            rule: 'ha_damir',
            kind: VariantKind.usul,
          ).mention,
          {113, 114},
          reason: '$id $s:$a',
        );
      }
    }
    expect(
      at('khalaf_hamzah', 4, 162, 23, 'سَنُؤۡتِيهِمۡ', 'سَيُؤۡتِيهِمۡ').mention,
      {611},
    );
    expect(at('ishaq', 4, 162, 23, 'سَنُؤۡتِيهِمۡ', 'سَيُؤۡتِيهِمۡ').mention, {
      11,
      12,
    });
    expect(
      at('abul_harith', 4, 155, 7, 'ٱلۡأَنۢبِيَآءَ', 'ٱلۡأَنۢبِيَآءَ').mention,
      {458},
    );
    expect(at('ishaq', 4, 155, 7, 'ٱلۡأَنۢبِيَآءَ', 'ٱلۡأَنۢبِيَآءَ').mention, {
      35,
    });
  });

  // Khalaf al-'Ashir's, the Durrah silent («أَحۡصَنَّ» النساء ٢٥): his asl's
  // bayt in the Shatibiyya, Hamza's, with the Durrah's two that leave each to
  // his asl, as Abu Ja'far's (the user, 2026-11-14).
  test("Khalaf al-Ashir's, the Durrah silent, cites Hamza's bayt", () {
    for (final id in ['ishaq', 'idris']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 4,
          ayah: 25,
          word: 35,
          count: 1,
          text: 'أَحۡصَنَّ',
          kind: VariantKind.farsh,
          description: 'بفتح الهمزة وفتح الصاد',
        ),
        'أُحۡصِنَّ',
        4,
        surahs,
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect({for (final b in r.asl) b.n}, {7, 8}, reason: id);
      // A word the Durrah tells keeps its own bayt.
      final told = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 4,
          ayah: 77,
          word: 46,
          count: 1,
          text: 'يُظۡلَمُونَ',
          kind: VariantKind.farsh,
          description: 'بالياء',
        ),
        'تُظۡلَمُونَ',
        4,
        surahs,
      );
      expect(told.poem, Poem.durrah, reason: id);
      expect(told.mention, {96}, reason: id);
    }
  });

  // «التقاء الساكنين» in all its places, «فَمَنِ ٱضۡطُرَّ» among them: the
  // Shatibiyya's «وَضَمُّكَ أَولَى السَّاكِنَيْنِ» and its examples, the
  // Durrah's «وَأَوَّلَ السَّاكِنَيْنِ اضْمُمْ ...» (the user, 2026-11-14).
  test('the first of two quiescents cites its bayts in both poems', () {
    for (final (id, expected) in const [
      ('qalun', {495, 496, 497}),
      ('hisham', {495, 496, 497}),
      ('duri_kisai', {495, 496, 497}),
      ('ibn_wardan', {72}),
      ('ishaq', {72}),
    ]) {
      for (final (s, a, w, hafs, text, how) in const [
        (2, 173, 13, 'فَمَنِ', 'فَمَنُ', 'بضم النون وصلًا لالتقاء الساكنين'),
        (4, 49, 13, 'فَتِيلًا', '', 'بضم التنوين وصلًا لالتقاء الساكنين'),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: text,
            kind: VariantKind.usul,
            description: how,
            rule: 'first_sakin',
          ),
          hafs,
          s,
          surahs,
        );
        expect(r.mention, expected, reason: '$id $s:$a');
      }
    }
  });

  // «هُزُوٗا» and «كُفُوًا» wherever they come: the Shatibiyya's 460-461 (the
  // user, 2026-11-14).
  test('huzuwan and kufuwan cite their two bayts', () {
    for (final (id, s, a, w, hafs, text) in const [
      ('khalaf_hamzah', 2, 67, 12, 'هُزُوٗاۖ', 'هُزۡؤٗاۖ'),
      ('duri_kisai', 2, 67, 12, 'هُزُوٗاۖ', 'هُزُؤٗاۖ'),
      ('khalaf_hamzah', 112, 4, 3, 'كُفُوًا', 'كُفۡؤًا'),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: s,
          ayah: a,
          word: w,
          count: 1,
          text: text,
          kind: VariantKind.farsh,
          description: 'بالهمز',
        ),
        hafs,
        s,
        surahs,
      );
      expect(r.mention, {460, 461}, reason: '$id $s:$a');
    }
  });

  // «وَهۡوَ، فَهۡيَ» its ha quiet, all the mushaf: the Shatibiyya's 449, the
  // Durrah's 64-65 (the user, 2026-11-14).
  test('wahwa and fahya cite their bayts in both poems', () {
    for (final (id, expected) in const [
      ('duri_kisai', {449}),
      ('qalun', {449}),
      ('ibn_wardan', {64, 65}),
    ]) {
      for (final (s, a, w, hafs, text) in const [
        (2, 29, 15, 'وَهُوَ', 'وَهۡوَ'),
        (5, 120, 6, 'وَهُوَ', 'وَهۡوَ'),
        (22, 45, 5, 'فَهِيَ', 'فَهۡيَ'),
        (16, 63, 11, 'فَهُوَ', 'فَهۡوَ'),
      ]) {
        final r = manzumat.referenceOf(
          Variant(
            riwayaId: id,
            surah: s,
            ayah: a,
            word: w,
            count: 1,
            text: text,
            kind: VariantKind.farsh,
            description: 'بإسكان الهاء',
          ),
          hafs,
          s,
          surahs,
        );
        expect(r.mention, expected, reason: '$id $s:$a');
      }
    }
  });

  // Abu Ja'far's «يُكَذِّبُونَكَ» (الأنعام ٣٣) as Hafs: «وَتَحْتُ اشْدُدْ ... حُزْ إِذْ
  // وَيُكْذِبُ» (الدرة ١٠٥), the tashdid; only Nafi' and al-Kisa'i read it light
  // (the user, 2026-11-28).
  test("Abu Ja'far reads yukadhdhibunaka as Hafs, no farsh", () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ibn_wardan', 'ibn_jammaz', 'qalun']);
    for (final id in ['ibn_wardan', 'ibn_jammaz']) {
      expect(
        variants.at([id], 6, 33, 8).where((v) => v.word == 8 && !v.isUsul),
        isEmpty,
        reason: id,
      );
    }
    expect(
      variants
          .at(['qalun'], 6, 33, 8)
          .where((v) => v.word == 8)
          .single
          .description,
      'بإسكان الكاف وتخفيف الذال',
    );
  });

  // «إِنَّهُۥ ... فَإِنَّهُۥ» (الأنعام ٥٤): the Durrah's 106 «وَحُزْ فَتْحَ إِنَّهْ مَعْ
  // فَإِنَّهْ» (the user, 2026-11-14).
  test("the Durrah's 106 for innahu and fa-innahu", () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ishaq', 'ibn_wardan']);
    for (final (id, w) in [('ishaq', 13), ('ishaq', 24), ('ibn_wardan', 24)]) {
      final v = variants
          .at([id], 6, 54, w)
          .where((v) => v.word == w && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, 'أَنَّهُۥ', 6, surahs);
      expect(r.poem, Poem.durrah, reason: '$id $w');
      expect(r.mention, {106}, reason: '$id $w');
    }
  });

  // Khalaf al-'Ashir's «يَقۡضِ» (الأنعام ٥٧): not the Durrah's zawaid (56) the
  // book quotes, but Hamza's 642-643 with the Durrah's 7-8 (the user,
  // 2026-11-14).
  test(
    "Khalaf's yaqdi cites his asl's Shatibiyya with the Durrah's 7-8",
    () async {
      final variants = await VariantRepository.discover();
      await variants.ensureLoaded(['ishaq', 'khalaf_hamzah']);
      final khalaf = variants
          .at(['ishaq'], 6, 57, 17)
          .where((v) => v.word == 17 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(khalaf, 'يَقُصُّ', 6, surahs);
      expect(r.poem, Poem.shatibiyya);
      expect(r.mention, {642, 643});
      expect(r.asl.map((b) => b.n), [7, 8]);
      final hamza = variants
          .at(['khalaf_hamzah'], 6, 57, 17)
          .where((v) => v.word == 17 && !v.isUsul)
          .single;
      expect(manzumat.referenceOf(hamza, 'يَقُصُّ', 6, surahs).mention, {
        642,
        643,
      });
    },
  );

  // The ha of silence in the usul as Ya'qub's, each with its bayt: 522، 652،
  // Hamza's 1079; the Durrah's 48-49 (the user, 2026-11-14).
  test('the ha of silence cites its bayt', () async {
    final variants = await VariantRepository.discover();
    const ids = ['khalaf_hamzah', 'duri_kisai', 'ishaq', 'ruways'];
    await variants.ensureLoaded(ids);
    Reference ref(String id, int s, int a, int w) => manzumat.referenceOf(
      variants
          .at([id], s, a, w)
          .where(
            (v) =>
                v.word == w &&
                (v.rule == 'ha_sakt' || v.rule == 'reviewed_farsh'),
          )
          .single,
      '',
      s,
      surahs,
    );
    expect(ref('khalaf_hamzah', 2, 259, 41).mention, {522});
    expect(ref('duri_kisai', 6, 90, 5).mention, {652, 653});
    expect(ref('khalaf_hamzah', 69, 29, 2).mention, {1079});
    expect(ref('ishaq', 6, 90, 5).mention, {49});
    expect(ref('ruways', 101, 10, 3).mention, {48, 49});
    // Khalaf al-'Ashir keeps it in «مَالِيَهۡ» (Durrah 49 «وَأَثْبِتْ فُزْ»).
    expect(
      variants.at(['ishaq'], 69, 28, 3).where((v) => v.rule == 'ha_sakt'),
      isEmpty,
    );
  });

  // «وَأَنَّ هَٰذَا صِرَٰطِي» (الأنعام ١٥٣): the Durrah's 111 «... وَخِفُّ وَأَنْ
  // حِفْظٌ» (the user, 2026-11-14).
  test("the Durrah's 111 for wa-an hadha sirati", () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ruways', 'rawh', 'ishaq', 'idris']);
    for (final id in ['ruways', 'rawh', 'ishaq', 'idris']) {
      final v = variants
          .at([id], 6, 153, 0)
          .where((v) => v.word == 0 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, 'وَأَنَّ', 6, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {111}, reason: id);
    }
  });

  // The ishmam of a quiescent sad before a dal (يَصۡدِفُونَ): the Shatibiyya's
  // 603, the Durrah's 95 (the user, 2026-11-14).
  test('the ishmam of the sad cites 603 and the Durrah 95', () async {
    final variants = await VariantRepository.discover();
    const ids = ['khalaf_hamzah', 'duri_kisai', 'ishaq', 'ruways'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 6, 46, 22)
          .where((v) => v.word == 22 && v.rule == 'ishmam_sad')
          .single;
      final r = manzumat.referenceOf(v, 'يَصۡدِفُونَ', 6, surahs);
      // Khalaf al-'Ashir by his asl, the Durrah's «طِبْ» Ruways's (the user,
      // 2026-11-25).
      final durrah = id == 'ruways';
      expect(r.poem, durrah ? Poem.durrah : Poem.shatibiyya, reason: id);
      expect(r.mention, durrah ? {95} : {603}, reason: id);
    }
  });

  // «تُخۡرَجُونَ» (الأعراف ٢٥): the Durrah's 113 «هُنَا تُخْرَجُوا سَمَّى حِمًى»
  // (the user, 2026-11-14).
  test("the Durrah's 113 for tukhrajun", () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ruways', 'ishaq']);
    for (final id in ['ruways', 'ishaq']) {
      final v = variants
          .at([id], 7, 25, 6)
          .where((v) => v.word == 6 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, 'تُخۡرَجُونَ', 7, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {113}, reason: id);
    }
  });

  // «يُفۡتَحُ» (الأعراف ٤٠): the ya in 684 «وَيُفْتَحُ شَمْلَلَا», the lightening in
  // 685 (the user, 2026-11-14).
  test('yuftah cites 684 with 685', () async {
    final variants = await VariantRepository.discover();
    const ids = ['khalaf_hamzah', 'duri_kisai', 'ishaq', 'susi'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 7, 40, 7)
          .where((v) => v.word == 7 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, 'تُفَتَّحُ', 7, surahs);
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, id == 'susi' ? {685} : {684, 685}, reason: id);
      if (id == 'ishaq') expect(r.asl.map((b) => b.n), [7, 8]);
    }
  });

  // «وَيَبۡصُطُ، بَصۡطَةٗ»: the Shatibiyya's 514-515, the Durrah's 81; «أَءِنَّكُمۡ
  // لَتَأۡتُونَ»: the Shatibiyya's 691 (the user, 2026-11-14).
  test('basta and a-innakum cite their bayts', () async {
    final variants = await VariantRepository.discover();
    const ids = ['duri_kisai', 'khallad', 'ishaq', 'rawh', 'qalun'];
    await variants.ensureLoaded(ids);
    Reference ref(String id, int s, int a, int w, String hafs) =>
        manzumat.referenceOf(
          variants
              .at([id], s, a, w)
              .where((v) => v.word == w && v.kind != VariantKind.usul)
              .first,
          hafs,
          s,
          surahs,
        );
    for (final id in ['duri_kisai', 'qalun']) {
      expect(ref(id, 7, 69, 21, 'بَصۜۡطَةٗ').mention, {514, 515}, reason: id);
      expect(ref(id, 2, 245, 13, 'وَيَبۡصُۜطُ').mention, {
        514,
        515,
      }, reason: id);
    }
    expect(ref('rawh', 7, 69, 21, 'بَصۜۡطَةٗ').mention, {81});
    for (final id in ['duri_kisai', 'khallad']) {
      expect(ref(id, 7, 81, 0, 'إِنَّكُمۡ').mention, {691}, reason: id);
    }
  });

  // «ٱبۡنَ أُمِّ، يَبۡنَؤُمِّ»: «وَمِيمَ ابْنَ أُمَّ اكْسِرْ مَعًا كُفْؤَ صُحْبَةٍ» (701)
  // (the user, 2026-11-14).
  test('ibna umma cites 701', () async {
    final variants = await VariantRepository.discover();
    const ids = ['duri_kisai', 'khallad', 'shubah', 'ishaq'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      for (final (s, a, w) in [(7, 150, 24), (20, 94, 1)]) {
        final v = variants
            .at([id], s, a, w)
            .where((v) => v.word == w && !v.isUsul)
            .single;
        final r = manzumat.referenceOf(v, 'أُمَّ', s, surahs);
        expect(r.poem, Poem.shatibiyya, reason: '$id $s');
        expect(r.mention, {701}, reason: '$id $s');
        if (id == 'ishaq') expect(r.asl.map((b) => b.n), [7, 8]);
      }
    }
  });

  // «طَيۡفٞ» (الأعراف ٢٠١): «وَقُلْ طَائِفٌ طَيْفٌ رِضىً حَقُّهُ» (712) (the user,
  // 2026-11-14).
  test('tayf cites 712', () async {
    final variants = await VariantRepository.discover();
    const ids = ['duri_kisai', 'abul_harith', 'bazzi'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 7, 201, 5)
          .where((v) => v.word == 5 && !v.isUsul)
          .single;
      expect(v.text, 'طَيۡفٞ', reason: id);
      final r = manzumat.referenceOf(v, 'طَٰٓئِفٞ', 7, surahs);
      expect(r.mention, {712}, reason: id);
    }
  });

  // «حَـِۧيَ» (الأنفال ٤٢): the Durrah's 119 «حَيَّ أَظْهِرَنْ فَتًى حُزْ» (the user,
  // 2026-11-14).
  test("hayiya cites the Durrah's 119", () async {
    final variants = await VariantRepository.discover();
    const ids = ['ishaq', 'ruways'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 8, 42, 28)
          .where((v) => v.word == 28 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, 'حَيَّ', 8, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {119}, reason: id);
    }
  });

  // «تَزِيغُ» (التوبة ١١٧): the Durrah's 127 «يَزِيـغُ أَنِّثْ فَشَا» (the user,
  // 2026-11-14).
  test("tazighu cites the Durrah's 127", () async {
    final variants = await VariantRepository.discover();
    const ids = ['ishaq', 'ruways', 'ibn_wardan'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 9, 117, 16)
          .where((v) => v.word == 16 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, 'يَزِيغُ', 9, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {127}, reason: id);
    }
  });

  // «نُنَجِّ» (يونس ١٠٣): 753; the Durrah's 106-107 (the user, 2026-11-14).
  test('nunajji cites 753 and the Durrah 106-107', () async {
    final variants = await VariantRepository.discover();
    const ids = ['khallad', 'ishaq', 'ruways'];
    await variants.ensureLoaded(ids);
    Reference ref(String id, int w) => manzumat.referenceOf(
      variants
          .at([id], 10, 103, w)
          .where((v) => v.word == w && !v.isUsul)
          .single,
      'نُنجِ',
      10,
      surahs,
    );
    expect(ref('khallad', 8).mention, {753, 754});
    expect(ref('ishaq', 8).mention, {106, 107});
    expect(ref('ruways', 1).mention, {106, 107});
  });

  // «ٱرۡكَب مَّعَنَا» (هود ٤٢): 284, the Durrah's 41; «يَٰبُنَيِّ» 757 (the user,
  // 2026-11-14).
  test('irkab ma\'ana cites 284 and the Durrah 41, ya bunayya 757', () async {
    final variants = await VariantRepository.discover();
    const ids = ['duri_kisai', 'warsh', 'ishaq', 'qunbul', 'ibn_wardan'];
    await variants.ensureLoaded(ids);
    Reference ref(String id, int w) => manzumat.referenceOf(
      variants.at([id], 11, 42, w).where((v) => v.word == w).first,
      '',
      11,
      surahs,
    );
    expect(ref('duri_kisai', 13).mention, {284});
    expect(ref('warsh', 13).mention, {284});
    expect(ref('qunbul', 13).mention, {284});
    expect(ref('ishaq', 13).mention, {41});
    expect(ref('ibn_wardan', 13).mention, {41});
    expect(ref('duri_kisai', 12).mention, {757});
  });

  // «يَرۡجِعُ ٱلۡأَمۡرُ» (هود ١٢٣): the Durrah's 63-64 (the user, 2026-11-14).
  test("yarji'u al-amr cites the Durrah's 63-64", () async {
    final variants = await VariantRepository.discover();
    const ids = ['ishaq', 'ruways', 'ibn_wardan'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 11, 123, 5)
          .where((v) => v.word == 5 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, 'يُرۡجَعُ', 11, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {63, 64}, reason: id);
    }
  });

  // «فَنُـۨجِي» (يوسف ١١٠): the Durrah's 137 «الْخِفُّ نُجِّيَ حَامِدٌ» (the user,
  // 2026-11-14).
  test("fa-nunji cites the Durrah's 137", () async {
    final variants = await VariantRepository.discover();
    const ids = ['ishaq', 'ibn_wardan'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 12, 110, 10)
          .where((v) => v.word == 10 && !v.isUsul)
          .single;
      expect(v.text, 'فَنُـۨجِي', reason: id);
      final r = manzumat.referenceOf(v, 'فَنُجِّيَ', 12, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {137}, reason: id);
    }
  });

  // «يُغَشِّي» (الأعراف ٥٤، الرعد ٣): 687, the Durrah's 113-114 (the user,
  // 2026-11-14); no reader's name glued into a bayt's text.
  test("yughashshi cites 687 and the Durrah's 113-114", () async {
    final variants = await VariantRepository.discover();
    const ids = ['duri_kisai', 'ishaq', 'ruways'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      for (final (s, a, w) in [(7, 54, 14), (13, 3, 15)]) {
        final v = variants
            .at([id], s, a, w)
            .where((v) => v.word == w && !v.isUsul)
            .single;
        final r = manzumat.referenceOf(v, 'يُغۡشِي', s, surahs);
        expect(
          r.mention,
          id == 'duri_kisai' ? {687} : {113, 114},
          reason: '$id $s',
        );
      }
    }
    for (final p in Poem.values) {
      for (final b in manzumat.verses(p)) {
        expect(
          '${b.sadr} ${b.ajz}',
          isNot(matches(RegExp('[ً-ْ](يعقوب|روح|رويس|خلف|حمزة)'))),
          reason: '${p.name} ${b.n}',
        );
      }
    }
  });

  // «يَسۡتَوِي» (الرعد ١٦) 794, no idgham of «هل» for al-Ashab; «خَٰلِقُ ...
  // وَٱلۡأَرۡضِ» (إبراهيم ١٩) 797-798 (the user, 2026-11-14).
  test('yastawi cites 794, khaliqu and wal-ardi 797-798', () async {
    final variants = await VariantRepository.discover();
    const ids = ['duri_kisai', 'khallad'];
    await variants.ensureLoaded(ids);
    Reference ref(String id, int s, int a, int w) => manzumat.referenceOf(
      variants.at([id], s, a, w).where((v) => v.word == w && !v.isUsul).single,
      '',
      s,
      surahs,
    );
    for (final id in ids) {
      expect(ref(id, 13, 16, 25).mention, {794}, reason: id);
      expect(ref(id, 14, 19, 4).mention, {797, 798}, reason: id);
      expect(ref(id, 14, 19, 6).mention, {797, 798}, reason: id);
      expect(
        variants.at([id], 13, 16, 24).where((v) => v.rule == 'idgham_saghir'),
        isEmpty,
        reason: id,
      );
    }
  });

  // «لِّعِبَادِي» (إبراهيم ٣١) quiet for Hamza and al-Kisa'i, 408; «تَحۡسِبَنَّ»
  // (إبراهيم ٤٧) 538 and the Durrah's 83; «رُبَّمَا» 802 (the user, 2026-11-14).
  test("li-'ibadi, tahsibanna and rubbama cite their bayts", () async {
    final variants = await VariantRepository.discover();
    const ids = ['duri_kisai', 'khalaf_hamzah', 'ishaq'];
    await variants.ensureLoaded(ids);
    Variant at(String id, int s, int a, int w) =>
        variants.at([id], s, a, w).where((v) => v.word == w).first;
    for (final id in ['duri_kisai', 'khalaf_hamzah']) {
      final v = at(id, 14, 31, 1);
      expect(v.description, 'بإسكان ياء الإضافة', reason: id);
      expect(manzumat.referenceOf(v, '', 14, surahs).mention, {408});
      expect(manzumat.referenceOf(at(id, 15, 2, 0), '', 15, surahs).mention, {
        802,
      });
    }
    expect(
      manzumat.referenceOf(at('duri_kisai', 14, 47, 1), '', 14, surahs).mention,
      {538},
    );
    expect(
      manzumat.referenceOf(at('ishaq', 14, 47, 1), '', 14, surahs).mention,
      {83},
    );
  });

  // «لَمُنجُوهُمۡ» (الحجر ٥٩) 806 and the Durrah's 106-107; «عِيُونٍ» 628 (the
  // user, 2026-11-14).
  test("munjuhum and 'iyun cite their bayts", () async {
    final variants = await VariantRepository.discover();
    const ids = ['duri_kisai', 'ishaq', 'ruways'];
    await variants.ensureLoaded(ids);
    Reference ref(String id, int s, int a, int w, String hafs) =>
        manzumat.referenceOf(
          variants
              .at([id], s, a, w)
              .where((v) => v.word == w && !v.isUsul)
              .single,
          hafs,
          s,
          surahs,
        );
    expect(ref('duri_kisai', 15, 59, 4, 'لَمُنَجُّوهُمۡ').mention, {806});
    expect(ref('ishaq', 15, 59, 4, 'لَمُنَجُّوهُمۡ').mention, {106, 107});
    expect(ref('ruways', 15, 59, 4, 'لَمُنَجُّوهُمۡ').mention, {106, 107});
    expect(ref('duri_kisai', 15, 45, 4, 'وَعُيُونٍ').mention, {628});
  });

  // «أُمَّهَٰتِكُمۡ» (النحل ٧٨ وأخواتها): the Shatibiyya's 590-591; «وَلَنَجۡزِيَنَّ»
  // (النحل ٩٦) with the ya: the Durrah's 143 (the user, 2026-11-15).
  test('ummahatikum and la-yajziyanna cite their bayts', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded([
      'duri_kisai',
      'khalaf_hamzah',
      'rawh',
      'ishaq',
    ]);
    for (final (s, a, w) in const [
      (16, 78, 4),
      (24, 61, 24),
      (39, 6, 17),
      (53, 32, 23),
    ]) {
      for (final id in ['duri_kisai', 'khalaf_hamzah']) {
        final v = variants
            .at([id], s, a, w)
            .where((v) => v.word == w && !v.isUsul)
            .single;
        final r = manzumat.referenceOf(v, 'أُمَّهَٰتِكُمۡ', s, surahs);
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, {590, 591}, reason: '$id $s:$a');
        expect(r.asl, isEmpty, reason: '$id $s:$a');
      }
    }
    for (final id in ['rawh', 'ishaq']) {
      final v = variants
          .at([id], 16, 96, 7)
          .where((v) => v.word == 7 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, 'وَلَنَجۡزِيَنَّ', 16, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {143}, reason: id);
    }
  });

  // «وَيُبَشِّرُ» (الإسراء ٩) light for Hamza and al-Kisa'i: the Durrah's «يُبَشِّرُ
  // كُلاًّ فِدْ» (87) no more: the seven cite the Shatibiyya alone (the user,
  // 2026-11-18).
  test('yabshuru of Hamza and al-Kisai cites the Shatibiyya alone', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'khalaf_hamzah']);
    for (final id in ['duri_kisai', 'khalaf_hamzah']) {
      final v = variants
          .at([id], 17, 9, 7)
          .where((v) => v.word == 7 && !v.isUsul)
          .single;
      expect(v.text, 'وَيَبۡشُرُ', reason: id);
      final r = manzumat.referenceOf(v, 'وَيُبَشِّرُ', 17, surahs);
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.asl, isEmpty, reason: id);
      expect(r.mention, {555}, reason: id);
    }
  });

  // «وَنَـَٔا» (الإسراء ٨٣، فصلت ٥١) its nun and hamza leaned (the user,
  // 2026-11-15).
  test('wa-na\'a leaned, nun and hamza, cites its bayt', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'khalaf_hamzah', 'ishaq']);
    for (final id in ['duri_kisai', 'khalaf_hamzah', 'ishaq']) {
      for (final (s, a) in const [(17, 83), (41, 51)]) {
        final v = variants
            .at([id], s, a, 5)
            .where((v) => v.word == 5 && v.description.contains('النون'))
            .single;
        expect(v.isUsul, isTrue, reason: id);
        expect(v.isImala, isTrue, reason: id);
        final r = manzumat.referenceOf(v, 'وَنَـَٔا', s, surahs);
        expect(r.poem, Poem.shatibiyya, reason: '$id $s');
        expect(r.mention, {312}, reason: '$id $s');
        expect(
          [for (final b in r.asl) b.n],
          id == 'ishaq' ? [7, 8] : isEmpty,
          reason: '$id $s',
        );
      }
    }
  });

  // Ibn Dhakwan's «وَنَآءَ» (الإسراء ٨٣، فصلت ٥١) drawn and told as Abu
  // Ja'far's, citing «نَآى أَخِّرْ مَعاً هَمْزَهُ مَلَا» (the user, 2026-11-15).
  test('Ibn Dhakwan\'s wa-na\'a as Abu Ja\'far\'s, citing 826', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ibn_dhakwan', 'ibn_wardan']);
    for (final (s, a) in const [(17, 83), (41, 51)]) {
      final mine = variants
          .at(['ibn_dhakwan'], s, a, 5)
          .where((v) => v.word == 5 && !v.isUsul)
          .single;
      final his = variants
          .at(['ibn_wardan'], s, a, 5)
          .where((v) => v.word == 5 && !v.isUsul)
          .single;
      expect(mine.text, his.text, reason: '$s');
      expect(mine.description, his.description, reason: '$s');
      final r = manzumat.referenceOf(mine, 'وَنَـَٔا', s, surahs);
      expect(r.poem, Poem.shatibiyya, reason: '$s');
      expect(r.mention, {826}, reason: '$s');
    }
  });

  // الكهف ١٨، ٢٥ (the user, 2026-11-15).
  test('ru\'uban and mi\'ati of al-Kisa\'i cite their bayts', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'khalaf_hamzah', 'ishaq']);
    for (final (id, s, a, w, hafs, bayt) in const [
      ('duri_kisai', 18, 18, 21, 'رُعۡبٗا', 572),
      ('duri_kisai', 18, 25, 4, 'مِاْئَةٖ', 837),
      ('khalaf_hamzah', 18, 25, 4, 'مِاْئَةٖ', 837),
      ('ishaq', 18, 25, 4, 'مِاْئَةٖ', 837),
    ]) {
      final v = variants
          .at([id], s, a, w)
          .where((v) => v.word == w && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, hafs, s, surahs);
      expect(r.poem, Poem.shatibiyya, reason: '$id $a');
      expect(r.mention, {bayt}, reason: '$id $a');
      final asl = [for (final b in r.asl) b.n];
      expect(asl, id == 'ishaq' ? [7, 8] : isEmpty, reason: '$id $a');
      expect(v.text, isNot(contains('ٖ')), reason: id);
    }
  });

  // «بِثُمُرِهِۦ» (الكهف ٤٢) for Hamza, al-Kisa'i and Khalaf al-'Ashir as Ibn
  // Kathir's, Ibn 'Amir's and Ruways's: the same bayt (the user, 2026-11-15).
  test('bi-thumurihi cites as Ibn Kathir\'s and Ibn \'Amir\'s', () async {
    final variants = await VariantRepository.discover();
    final ids = [
      'qunbul',
      'hisham',
      'ruways',
      'duri_kisai',
      'khalaf_hamzah',
      'ishaq',
    ];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 18, 42, 1)
          .where((v) => v.word == 1 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, 'بِثَمَرِهِۦ', 18, surahs);
      expect(v.text, 'بِثُمُرِهِۦ', reason: id);
      expect(v.description, 'بضم الثاء والميم', reason: id);
      expect(r.mention, id == 'ruways' ? {148} : {838}, reason: id);
      expect(
        [for (final b in r.asl) b.n],
        id == 'ishaq' ? [7, 8] : isEmpty,
        reason: id,
      );
    }
  });

  // al-Kisa'i's «أَرَيۡتَ» of the question, wherever it comes: «أَرَيْتَ فِي
  // الاِسْتِفْهَامِ لاَ عَيْنَ رَاجِعٌ ...» (638), the Durrah's «وَسَهِّلَا / أَرَيْتَ
  // وَإِسْرَائِيلَ كَائِنْ وَمَدَّ أُدْ» (33-34) beside it (the user, 2026-11-15).
  test('al-Kisa\'i\'s ara\'ayta cites 638 and the Durrah\'s 33-34', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'abul_harith']);
    final quran = await QuranRepository.load();
    var seen = 0;
    for (final id in ['duri_kisai', 'abul_harith']) {
      final rows =
          (jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                  as Map)['variants']
              as List;
      for (final row in rows.cast<List>()) {
        if (row[5] != 'f' || !'${row[4]}'.contains('رَيۡت')) continue;
        final (s, a, w) = (row[0] as int, row[1] as int, row[2] as int);
        final v = variants
            .at([id], s, a, w)
            .where((v) => v.word == w && !v.isUsul)
            .single;
        final hafs = quran.ayah(s, a).words[w];
        final r = manzumat.referenceOf(v, hafs, s, surahs);
        expect(r.poem, Poem.shatibiyya, reason: '$id $s:$a');
        expect(r.mention, {638}, reason: '$id $s:$a');
        expect(r.asl, isEmpty, reason: '$id $s:$a');
        seen++;
      }
    }
    expect(seen, greaterThan(20));
  });

  // «ٱلسُّدَّيۡنِ» (الكهف ٩٣) of the Durrah's readers: «... ضَمُّ سَدَّيْنِ حُوِّلَا /
  // كَسَدًّا هُنَا» (151-152) (the user, 2026-11-15).
  test('al-suddayni cites the Durrah\'s 151-152', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ishaq', 'idris', 'rawh', 'ruways']);
    for (final (id, a, w, hafs) in const [
      ('ishaq', 93, 4, 'ٱلسَّدَّيۡنِ'),
      ('idris', 93, 4, 'ٱلسَّدَّيۡنِ'),
      ('rawh', 93, 4, 'ٱلسَّدَّيۡنِ'),
      ('rawh', 94, 18, 'سَدّٗا'),
    ]) {
      final v = variants
          .at([id], 18, a, w)
          .where((v) => v.word == w && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, hafs, 18, surahs);
      expect(r.poem, Poem.durrah, reason: '$id $a');
      expect(r.mention, {151, 152}, reason: '$id $a');
    }
  });

  // «يَرِثۡنِي وَيَرِثۡ» (مريم ٦) quiet: «وَحَرْفَا يَرِثْ بِالْجَزْمِ حُلْوُ رِضىً»
  // (860), the Durrah's «يَرِثْ رَفْعُ حُزْ» (153) beside it (the user,
  // 2026-11-15).
  test('yarithni wa-yarith cite 860 and the Durrah\'s 153', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded([
      'duri_abuamr',
      'susi',
      'duri_kisai',
      'abul_harith',
    ]);
    for (final (id, w, hafs) in const [
      ('duri_abuamr', 0, 'يَرِثُنِي'),
      ('duri_abuamr', 1, 'وَيَرِثُ'),
      ('susi', 1, 'وَيَرِثُ'),
      ('duri_kisai', 0, 'يَرِثُنِي وَيَرِثُ'),
      ('abul_harith', 0, 'يَرِثُنِي وَيَرِثُ'),
    ]) {
      final v = variants
          .at([id], 19, 6, w)
          .where((v) => v.word == w && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, hafs, 19, surahs);
      expect(r.poem, Poem.shatibiyya, reason: '$id $w');
      expect(r.mention, {860}, reason: '$id $w');
      expect(r.asl, isEmpty, reason: '$id $w');
    }
  });

  // «نُنجِي» (مريم ٧٢) light: the Durrah's 106-107 (the user, 2026-11-15).
  test('nunji of Maryam cites the Durrah\'s 106-107', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['rawh', 'ruways', 'duri_kisai']);
    for (final id in ['rawh', 'ruways', 'duri_kisai']) {
      final v = variants
          .at([id], 19, 72, 1)
          .where((v) => v.word == 1 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'نُنَجِّي',
        19,
        surahs,
        entries: book.at(19, 72, 1),
      );
      if (id == 'duri_kisai') {
        expect(r.mention, {866}, reason: id);
      } else {
        expect(r.poem, Poem.durrah, reason: id);
        expect(r.mention, {106, 107}, reason: id);
      }
    }
  });

  // «يَكَادُ» (مريم ٩٠) with the ya, Nafi''s and al-Kisa'i's: «... يَكَادُ أَتَى
  // رِضاً» (868), the Durrah's «... فَافْتَحْ يَكَادُ أَنْ / نِثِ» (156) beside it,
  // Abu Ja'far parting from Nafi' there (the user, 2026-11-15).
  test('yakadu of Maryam cites 868 and the Durrah\'s 156', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['qalun', 'warsh', 'duri_kisai']);
    for (final id in ['qalun', 'warsh', 'duri_kisai']) {
      final v = variants
          .at([id], 19, 90, 0)
          .where((v) => v.word == 0 && !v.isUsul)
          .single;
      expect(v.text, 'يَكَادُ', reason: id);
      final r = manzumat.referenceOf(
        v,
        'تَكَادُ',
        19,
        surahs,
        entries: book.at(19, 90, 0),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {868}, reason: id);
      expect(r.asl, isEmpty, reason: id);
    }
    // Qalun's «يُبَشِّرُ» of al-Shura, as Hafs's: no bayt of Khalaf's beside it.
    final shura = manzumat.referenceOf(
      Variant(
        riwayaId: 'qalun',
        surah: 42,
        ayah: 23,
        word: 2,
        count: 1,
        text: 'يُبَشِّرُ',
        kind: VariantKind.farsh,
        description: '',
        rule: 'comparison',
      ),
      'يُبَشِّرُ',
      42,
      surahs,
    );
    expect(shura.asl, isEmpty);
  });

  // «ءَآمَنتُم» (الأعراف ١٢٣، طه ٧١، الشعراء ٤٩), every riwaya's: «وَطه وفِي
  // الأَعْرَافِ وَالشُّعَرَا بِهَا ءَآمَنْتُمُ ...» (189-191), the Durrah's
  // «ءَآمَنْتُم اَخْبِرْ طِبْ» (24) beside it (the user, 2026-11-15).
  test('aamantum cites 189-191 and the Durrah\'s 24 for all', () async {
    final variants = await VariantRepository.discover();
    final ids = [
      'qalun',
      'warsh',
      'qunbul',
      'hisham',
      'shubah',
      'khalaf_hamzah',
      'duri_kisai',
      'ibn_wardan',
      'rawh',
      'ishaq',
    ];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 20, 71, 1)
          .where((v) => v.word == 1 && v.kind != VariantKind.usul)
          .firstOrNull;
      expect(v, isNotNull, reason: id);
      if (v == null) continue;
      final r = manzumat.referenceOf(
        v,
        'ءَامَنتُمۡ',
        20,
        surahs,
        entries: book.at(20, 71, 1),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {189, 190, 191}, reason: id);
      // The Durrah's «ءَآمَنْتُم اَخْبِرْ طِبْ» (24) for its readers alone (the
      // user, 2026-11-18).
      expect(
        [for (final b in r.asl) b.n],
        Poem.of(id) == Poem.durrah ? contains(24) : isEmpty,
        reason: id,
      );
    }
  });

  // «وَسَلُواْ، فَسَلُوٓاْ» with the naql: «... فَسَلْ حَرَّكُوا بِالنَّقْلِ رَاشِدُهُ
  // دَلَا» (598); Khalaf al-'Ashir's, the Durrah's «وَسَلْ مَعْ فَسَلْ فَشَا» (37)
  // (the user, 2026-11-15).
  test('fasalu with the naql cites 598 and the Durrah\'s 37', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'bazzi', 'ishaq']);
    for (final id in ['duri_kisai', 'bazzi', 'ishaq']) {
      for (final (s, a, w) in const [(21, 7, 7), (4, 32, 17), (16, 43, 8)]) {
        final v = variants
            .at([id], s, a, w)
            .where((v) => v.word == w && v.description.contains('نقل'))
            .single;
        final r = manzumat.referenceOf(
          v,
          'فَسۡـَٔلُوٓاْ',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        final ashir = id == 'ishaq';
        expect(r.poem, ashir ? Poem.durrah : Poem.shatibiyya, reason: id);
        expect(r.mention, ashir ? {37} : {598}, reason: '$id $s:$a');
      }
    }
  });

  // «أُفّٖ» (الإسراء ٢٣، الأنبياء ٦٧، الأحقاف ١٧): «وَفَا أُفِّ كُلِّهاَ / بِفَتْحٍ
  // دَناَ ...» (818), the Durrah's «وَأُفِّ افْتَحَنْ حَقًّا» (145); «لِتُحۡصِنَكُم»
  // (الأنبياء ٨٠): the Durrah's 162 (the user, 2026-11-15).
  test('uffin and li-tuhsinakum cite their bayts', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'ishaq', 'ruways', 'shubah']);
    for (final (s, a, w) in const [(17, 23, 18), (21, 67, 0), (46, 17, 3)]) {
      for (final id in ['duri_kisai', 'ishaq', 'ruways', 'shubah']) {
        final v = variants
            .at([id], s, a, w)
            .where((v) => v.word == w && !v.isUsul)
            .first;
        final r = manzumat.referenceOf(v, 'أُفّٖ', s, surahs);
        final durrah = id == 'ishaq' || id == 'ruways';
        expect(r.mention, durrah ? {145} : {818}, reason: '$id $s:$a');
        if (id == 'duri_kisai') {
          expect(r.asl, isEmpty, reason: '$id $s:$a');
        }
      }
    }
    for (final id in ['ishaq', 'ruways']) {
      final v = variants
          .at([id], 21, 80, 4)
          .where((v) => v.word == 4 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(v, 'لِتُحۡصِنَكُم', 21, surahs);
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {162}, reason: id);
    }
  });

  // «وَحِرۡمٌ» (الأنبياء ٩٥) of Hamza and al-Kisa'i: the Durrah's «حَرَامٌ فَشَا»
  // (163) beside the Shatibiyya's (the user, 2026-11-15).
  test('wa-hirmun has the Durrah\'s 163 beside it', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'khalaf_hamzah']);
    for (final id in ['duri_kisai', 'khalaf_hamzah']) {
      final v = variants
          .at([id], 21, 95, 0)
          .where((v) => v.word == 0 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'وَحَرَٰمٌ',
        21,
        surahs,
        entries: book.at(21, 95, 0),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.asl, isEmpty, reason: id);
    }
  });

  // «يُقَٰتِلُونَ» (الحج ٣٩) its ta broken: «... وَالْفَتْحُ فِي تَا يُقَاتِلُو / نَ
  // عَمَّ عُلاَهُ» (899) (the user, 2026-11-15).
  test('yuqatilun of al-Hajj cites 899', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'bazzi', 'khalaf_hamzah']);
    for (final id in ['duri_kisai', 'bazzi', 'khalaf_hamzah']) {
      final v = variants
          .at([id], 22, 39, 2)
          .where((v) => v.word == 2 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'يُقَٰتَلُونَ',
        22,
        surahs,
        entries: book.at(22, 39, 2),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      expect(r.mention, {899}, reason: id);
    }
  });

  // «صَلَوٰتِهِمۡ» (المؤمنون ٩) one prayer, its small alif above the waw:
  // «... صَلاَتِهِمُ شَافٍ» (903) (the user, 2026-11-16).
  test('salatihim of al-Mu\'minun 9 drawn and cited', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'khalaf_hamzah', 'ishaq']);
    for (final id in ['duri_kisai', 'khalaf_hamzah', 'ishaq']) {
      final v = variants
          .at([id], 23, 9, 3)
          .where((v) => v.word == 3 && !v.isUsul)
          .single;
      expect(v.text, 'صَلَوٰتِهِمۡ', reason: id);
      final r = manzumat.referenceOf(
        v,
        'صَلَوَٰتِهِمۡ',
        23,
        surahs,
        entries: book.at(23, 9, 3),
      );
      expect(r.mention, {903}, reason: id);
    }
  });

  // «أَيَحۡسِبُونَ» (المؤمنون ٥٥), its sin broken: «وَيَحْسَبُ كَسْرُ السِّينِ
  // مُسْتَقبِلاً سَمَا / رِضَاهُ» (538); the Durrah's «... كَيَحْسَبُ أُدْ وَاكْسِرْهُ
  // فُقْ» (83) (the user, 2026-11-16).
  test('a-yahsibuna cites 538 and the Durrah\'s 83', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'duri_abuamr', 'qalun', 'ishaq', 'rawh'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 23, 55, 0)
          .where((v) => v.word == 0 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'أَيَحۡسَبُونَ',
        23,
        surahs,
        entries: book.at(23, 55, 0),
      );
      final durrah = id == 'ishaq' || id == 'rawh';
      expect(r.poem, durrah ? Poem.durrah : Poem.shatibiyya, reason: id);
      expect(r.mention, durrah ? {83} : {538}, reason: id);
    }
  });

  // «إِنَّهُمۡ» (المؤمنون ١١١) of Hamza and al-Kisa'i: the Durrah's «وَإِنَّهُمُ
  // افْتَحْ فِدْ» (168) beside the Shatibiyya's (the user, 2026-11-16).
  test('innahum of al-Mu\'minun 111 has the Durrah\'s 168 beside it', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'khalaf_hamzah']);
    for (final id in ['duri_kisai', 'khalaf_hamzah']) {
      final v = variants
          .at([id], 23, 111, 5)
          .where((v) => v.word == 5 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'أَنَّهُمۡ',
        23,
        surahs,
        entries: book.at(23, 111, 5),
      );
      expect(r.mention, {910}, reason: id);
      expect(r.asl, isEmpty, reason: id);
    }
  });

  // «تَرۡجِعُونَ» (المؤمنون ١١٥) of the Durrah's readers: «وَيُرْجَعُ كَيْفَ جَا /
  // إِذَا كَانَ لِلأُخْرَى فَسَمِّ حُلًى حَلَا» (63، 64) (the user, 2026-11-16).
  test('tarji\'una of al-Mu\'minun cites the Durrah\'s 63-64', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['rawh', 'ruways', 'ishaq']);
    for (final id in ['rawh', 'ruways', 'ishaq']) {
      final v = variants
          .at([id], 23, 115, 7)
          .where((v) => v.word == 7 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'تُرۡجَعُونَ',
        23,
        surahs,
        entries: book.at(23, 115, 7),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {63, 64}, reason: id);
    }
  });

  // «بُيُوت» in every place, its ba broken: «وَكَسْرُ بُيُوتٍ ...» (503), the
  // Durrah's «بُيُوتَ اضْمُمًا ...» (77) beside it; Khalaf al-'Ashir's the
  // Durrah's alone (the user, 2026-11-16).
  test('buyut cites 503 and the Durrah\'s 77 everywhere', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'qalun', 'hisham', 'shubah', 'ishaq'];
    await variants.ensureLoaded(ids);
    for (final (s, a, w) in const [(24, 27, 5), (24, 27, 7), (2, 189, 12)]) {
      for (final id in ids) {
        final v = variants
            .at([id], s, a, w)
            .where((v) => !v.isUsul && v.description.contains('بكسر الباء'))
            .firstOrNull;
        if (v == null) continue;
        final r = manzumat.referenceOf(v, 'بُيُوتٗا', s, surahs);
        if (id == 'ishaq') {
          expect(r.poem, Poem.durrah, reason: '$id $s:$a:$w');
          expect(r.mention, {77}, reason: '$id $s:$a:$w');
        } else {
          expect(r.mention, {503}, reason: '$id $s:$a:$w');
          expect(r.asl, isEmpty, reason: '$id $s:$a:$w');
        }
      }
    }
  });

  // «وَيَتَّقۡهِ» (النور ٥٢): the Durrah's «كَيَتَّقْهِ وَامْدُدْ جُدْ وَسَكِّنْ بِهِ»
  // (19), Khalaf al-'Ashir's, and under the Shatibiyya's for Hamza and
  // al-Kisa'i (the user, 2026-11-16).
  test('wa-yattaqhi cites the Durrah\'s 19', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['ishaq', 'duri_kisai', 'khalaf_hamzah']);
    for (final id in ['ishaq', 'duri_kisai', 'khalaf_hamzah']) {
      final v = variants
          .at([id], 24, 52, 6)
          .where((v) => v.word == 6 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'وَيَتَّقۡهِ',
        24,
        surahs,
        entries: book.at(24, 52, 6),
      );
      if (id == 'ishaq') {
        expect(r.poem, Poem.durrah, reason: id);
        expect(r.mention, {19}, reason: id);
      } else {
        expect(r.asl, isEmpty, reason: id);
      }
    }
  });

  // «نَحۡشُرُهُمۡ» (الفرقان ١٧) with the nun: «وَنَحْشُرُ يَا دَارٍ عَلاَ» (921), the
  // Durrah's «وَنَحْشُرُ يَا حُزْ إِذْ» (172) under it; Khalaf al-'Ashir's the
  // Durrah's (the user, 2026-11-16).
  test('nahshuruhum cites 921 and the Durrah\'s 172', () async {
    final variants = await VariantRepository.discover();
    final ids = ['qalun', 'duri_kisai', 'shubah', 'ishaq'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 25, 17, 1)
          .where((v) => v.word == 1 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'يَحۡشُرُهُمۡ',
        25,
        surahs,
        entries: book.at(25, 17, 1),
      );
      if (id == 'ishaq') {
        expect(r.poem, Poem.durrah, reason: id);
        expect(r.mention, {172}, reason: id);
      } else {
        expect(r.mention, {921}, reason: id);
        expect(r.asl, isEmpty, reason: id);
      }
    }
  });

  test('ya-muruna cites 923 and wa-dhurriyyatina the Durrah\'s 172', () async {
    final variants = await VariantRepository.discover();
    final ids = ['khalaf_hamzah', 'duri_kisai', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids.take(2)) {
      final v = variants
          .at([id], 25, 60, 10)
          .where((v) => v.word == 10 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'تَأۡمُرُنَا',
        25,
        surahs,
        entries: book.at(25, 60, 10),
      );
      expect(r.mention, {923}, reason: id);
    }
    for (final id in ids) {
      final v = variants
          .at([id], 25, 74, 7)
          .where((v) => v.word == 7 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'وَذُرِّيَّٰتِنَا',
        25,
        surahs,
        entries: book.at(25, 74, 7),
      );
      if (id == 'idris') {
        expect(r.poem, Poem.durrah, reason: id);
        expect(r.mention, {172}, reason: id);
      } else {
        expect(r.mention, {925}, reason: id);
        expect(r.asl, isEmpty, reason: id);
      }
    }
  });

  test('talaqqafu of al-Shu\'ara cites 878 alone', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris', 'shubah'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 26, 45, 5)
          .where((v) => v.word == 5 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'تَلۡقَفُ',
        26,
        surahs,
        entries: book.at(26, 45, 5),
      );
      expect(r.poem, Poem.shatibiyya, reason: id);
      // «وَتَلَقَّفُ ارْ / فَعِ» (878) alone (the user, 2026-12-16).
      expect(r.mention, {878}, reason: id);
    }
  });

  test('naran of al-Naml 7 is leaned by none', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'warsh', 'duri_abuamr', 'susi', 'abul_harith'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      expect(
        variants
            .at([id], 27, 7, 6)
            .where(
              (v) =>
                  v.word == 6 && v.description.contains(RegExp('إمالة|تقليل')),
            ),
        isEmpty,
        reason: id,
      );
    }
    expect(
      variants
          .at(['duri_kisai'], 27, 8, 7)
          .where((v) => v.description == 'بإمالة الألف'),
      isNotEmpty,
    );
  });

  test('al-Kisa\'i\'s wadi and ala yasjudu as Ruways\'s', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'abul_harith', 'ruways'];
    await variants.ensureLoaded(ids);
    String row(String id, int a, int w) => [
      for (final v in variants.at([id], 27, a, w).where((v) => v.word == w))
        '${v.text}|${v.description}|${v.rule}|${v.stopOnly}',
    ].join(';');
    for (final id in ids.take(2)) {
      expect(row(id, 18, 4), row('ruways', 18, 4), reason: id);
      expect(row(id, 25, 0), row('ruways', 25, 0), reason: id);
      final v = variants
          .at([id], 27, 25, 0)
          .where((v) => v.word == 0 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'أَلَّا',
        27,
        surahs,
        entries: book.at(27, 25, 0),
      );
      expect(r.mention, {934, 935}, reason: id);
      expect(r.asl, isEmpty, reason: id);
    }
  });

  test('yusaddiqni cites 948 and the Durrah\'s 176', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'idris', 'ishaq'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 28, 34, 9)
          .where((v) => v.word == 9 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'يُصَدِّقُنِيٓ',
        28,
        surahs,
        entries: book.at(28, 34, 9),
      );
      if (id == 'duri_kisai') {
        expect(r.mention, {948}, reason: id);
        expect(r.asl, isEmpty, reason: id);
      } else {
        expect(r.poem, Poem.durrah, reason: id);
        expect(r.mention, {176}, reason: id);
      }
    }
  });

  test('yarji\'una of al-Qasas cites 949 and the Durrah\'s 63-64', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 28, 39, 11)
          .where((v) => v.word == 11 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'يُرۡجَعُونَ',
        28,
        surahs,
        entries: book.at(28, 39, 11),
      );
      if (id == 'duri_kisai') {
        expect(r.mention, {949}, reason: id);
        expect(r.asl, isEmpty, reason: id);
      } else {
        expect(r.poem, Poem.durrah, reason: id);
        expect(r.mention, {63, 64}, reason: id);
      }
    }
  });

  test('ummiha and its like cite 590 and the Durrah\'s 94', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      for (final (s, a, w) in [(4, 11, 40), (28, 59, 8), (43, 4, 2)]) {
        final v = variants
            .at([id], s, a, w)
            .where((v) => v.word == w && !v.isUsul)
            .single;
        final r = manzumat.referenceOf(
          v,
          'أُمِّ',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.mention, contains(590), reason: '$id $s:$a');
        expect(r.asl, isEmpty, reason: '$id $s:$a');
      }
    }
  });

  test('la-khusifa cites 950 and the Durrah\'s 177', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris', 'shubah'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 28, 82, 20)
          .where((v) => v.word == 20 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'لَخَسَفَ',
        28,
        surahs,
        entries: book.at(28, 82, 20),
      );
      if (id == 'idris') {
        expect(r.poem, Poem.durrah, reason: id);
        expect(r.mention, {177}, reason: id);
      } else {
        expect(r.mention, {950}, reason: id);
        expect([for (final b in r.asl) b.n], isEmpty, reason: id);
      }
    }
  });

  test('mawaddatan baynakum cites the Durrah\'s 177-178', () async {
    final variants = await VariantRepository.discover();
    final ids = ['idris', 'ishaq', 'duri_kisai', 'ruways'];
    await variants.ensureLoaded(ids);
    for (final id in ids.take(2)) {
      final v = variants
          .at([id], 29, 25, 7)
          .where((v) => v.word == 7 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'مَّوَدَّةَ',
        29,
        surahs,
        entries: book.at(29, 25, 7),
      );
      expect(r.mention, {177, 178}, reason: id);
    }
    for (final id in ids.skip(2)) {
      expect(
        variants
            .at([id], 29, 25, 7)
            .where((v) => v.word == 7 && !v.isUsul)
            .single
            .text,
        isNot(matches(RegExp('ّ[ً-ِ]?ّ'))),
        reason: id,
      );
    }
  });

  test(
    'a-innakum of al-Ankabut cites 789-793 and the Durrah\'s 25-26',
    () async {
      final variants = await VariantRepository.discover();
      final ids = ['duri_kisai', 'khalaf_hamzah', 'idris'];
      await variants.ensureLoaded(ids);
      for (final id in ids) {
        final v = variants
            .at([id], 29, 28, 4)
            .where((v) => v.word == 4 && !v.isUsul)
            .single;
        final r = manzumat.referenceOf(
          v,
          'إِنَّكُمۡ',
          29,
          surahs,
          entries: book.at(29, 28, 4),
        );
        if (id == 'idris') {
          expect(r.poem, Poem.durrah, reason: id);
          expect(r.mention, {25, 26}, reason: id);
        } else {
          expect(r.mention, {789, 790, 791, 792, 793}, reason: id);
          expect(r.asl, isEmpty, reason: id);
        }
      }
    },
  );

  test('la-nunjiyannahu, munjuka and thamudan cite their bayts', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      for (final (a, w, shatibi, durrah) in [
        (32, 9, {806}, {106, 107}),
        (33, 16, {806}, {106, 107}),
        (38, 1, {762}, {132}),
      ]) {
        final v = variants
            .at([id], 29, a, w)
            .where((v) => v.word == w && !v.isUsul)
            .single;
        if (a == 32) expect(v.text, 'لَنُنجِيَنَّهُۥ', reason: id);
        final r = manzumat.referenceOf(
          v,
          '',
          29,
          surahs,
          entries: book.at(29, a, w),
        );
        if (id == 'idris') {
          expect(r.poem, Poem.durrah, reason: '$id $a');
          expect(r.mention, durrah, reason: '$id $a');
        } else {
          expect(r.mention, shatibi, reason: '$id $a');
          expect(r.asl, isEmpty, reason: '$id $a');
        }
      }
    }
  });

  test('ya-ibadiya of al-Ankabut and la-nuthwiyannahum', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'duri_abuamr', 'susi', 'ruways', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final rows = variants.at([id], 29, 56, 0);
      expect(rows.where((v) => !v.isUsul), isEmpty, reason: id);
      expect(
        rows.where((v) => v.rule == 'ya_idafa').single.description,
        'بإسكان ياء الإضافة',
        reason: id,
      );
    }
    for (final id in ['duri_kisai', 'idris']) {
      final v = variants
          .at([id], 29, 58, 4)
          .where((v) => v.word == 4 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'لَنُبَوِّئَنَّهُم',
        29,
        surahs,
        entries: book.at(29, 58, 4),
      );
      if (id == 'idris') {
        expect(r.mention, {30}, reason: id);
      } else {
        expect(r.mention, {956}, reason: id);
        expect(r.asl, isEmpty, reason: id);
      }
    }
  });

  test('Abu Ja\'far\'s la-nubawwiyannahum cites the Durrah\'s 30', () async {
    final variants = await VariantRepository.discover();
    final ids = ['ibn_wardan', 'ibn_jammaz'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 29, 58, 4)
          .where((v) => v.rule == 'ibdal_single')
          .single;
      final r = manzumat.referenceOf(
        v,
        'لَنُبَوِّئَنَّهُم',
        29,
        surahs,
        entries: book.at(29, 58, 4),
      );
      expect(r.poem, Poem.durrah, reason: id);
      expect(r.mention, {30}, reason: id);
    }
  });

  test('ya-bunayya of Luqman 16 cites 757-758 as 13 and 17', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'shubah', 'bazzi'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      for (final a in [13, 16, 17]) {
        final w = a == 13 ? 6 : 0;
        final rows = variants
            .at([id], 31, a, w)
            .where((v) => v.word == w && !v.isUsul);
        if (rows.isEmpty) continue;
        final r = manzumat.referenceOf(
          rows.single,
          'يَٰبُنَيَّ',
          31,
          surahs,
          entries: book.at(31, a, w),
        );
        expect(r.mention, {757, 758}, reason: '$id $a');
      }
    }
  });

  test('al-Rum 50-54 for al-Kisa\'i and Khalaf al-\'Ashir', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'idris'];
    await variants.ensureLoaded(ids);
    // «إِلَىٰٓ ءَاثَٰرِ»: al-Duri's imala on the second word alone.
    expect(
      variants.at(['duri_kisai'], 30, 50, 1).where((v) => v.word == 1),
      isEmpty,
    );
    expect(
      variants
          .at(['duri_kisai'], 30, 50, 2)
          .where((v) => v.word == 2 && v.isImala),
      isNotEmpty,
    );
    // «بِهَٰدِ ٱلۡعُمۡيِ»: the ya at the stop, as Ya'qub's.
    expect(
      variants
          .at(['duri_kisai'], 30, 53, 2)
          .where((v) => v.rule == 'ya_zaida' && v.stopOnly),
      isNotEmpty,
    );
    // «ضُعۡفٖ» with the damma, kept by both.
    for (final id in ids) {
      for (final w in [4, 9, 16]) {
        expect(
          variants
              .at([id], 30, 54, w)
              .where((v) => v.word == w && v.description == 'بضم الضاد'),
          isNotEmpty,
          reason: '$id $w',
        );
      }
    }
  });

  test('Abu Amr stops on bi-ni\'mati of Luqman with the ha', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_abuamr', 'susi'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      expect(
        variants
            .at([id], 31, 31, 7)
            .where((v) => v.rule == 'rasm_stop' && v.stopOnly),
        isNotEmpty,
        reason: id,
      );
    }
  });

  test('lima of al-Sajda and tazaharuna of al-Ahzab', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris', 'ruways'];
    await variants.ensureLoaded(ids);
    expect(
      variants.at(['idris'], 32, 24, 5).where((v) => !v.isUsul && v.word == 5),
      isEmpty,
    );
    for (final id in ['duri_kisai', 'khalaf_hamzah', 'ruways']) {
      final v = variants
          .at([id], 32, 24, 5)
          .where((v) => v.word == 5 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'لَمَّا',
        32,
        surahs,
        entries: book.at(32, 24, 5),
      );
      if (id == 'ruways') {
        expect(r.mention, {181}, reason: id);
      } else {
        expect(r.mention, {964}, reason: id);
        expect(r.asl, isEmpty, reason: id);
      }
    }
    for (final id in ['duri_kisai', 'khalaf_hamzah', 'idris']) {
      final v = variants
          .at([id], 33, 4, 12)
          .where((v) => v.word == 12 && !v.isUsul)
          .single;
      expect(v.text, 'تَظَٰهَرُونَ', reason: id);
      expect(v.description, 'بفتح التاء والهاء', reason: id);
    }
  });

  test('Saba 3 and 9 for Hamza and al-Kisa\'i', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris'];
    await variants.ensureLoaded(ids);
    expect(
      variants
          .at(['duri_kisai'], 34, 3, 10)
          .where((v) => v.word == 10 && !v.isUsul)
          .single
          .description,
      'بتشديد اللام مع الفتح ونقل ألف المد بعد اللام',
    );
    for (final id in ids) {
      // «يَّشَأۡ» and «يَخۡسِفۡ» each its own word: «بِهُمُ» stays drawn.
      final farsh = variants
          .at([id], 34, 9, 12)
          .followedBy(variants.at([id], 34, 9, 13))
          .where((v) => !v.isUsul && v.word >= 12);
      expect([for (final v in farsh) v.count], everyElement(1), reason: id);
    }
    expect(
      variants
          .at(['duri_kisai'], 34, 9, 13)
          .where((v) => v.rule == 'idgham_saghir')
          .single
          .text,
      'يَخۡسِف بِّهُمُ',
    );
  });

  test('udhina of Saba cites the Durrah\'s 186', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 34, 23, 6)
          .where((v) => v.word == 6 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'أَذِنَ',
        34,
        surahs,
        entries: book.at(34, 23, 6),
      );
      if (id == 'idris') {
        expect(r.mention, {186}, reason: id);
      } else {
        expect(r.asl, isEmpty, reason: id);
      }
    }
  });

  test('al-rih one cites 490-491 for al-Ashab too', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      for (final (s, a, w) in [(7, 57, 3), (27, 63, 8), (35, 9, 3)]) {
        final v = variants
            .at([id], s, a, w)
            .where((v) => v.word == w && !v.isUsul)
            .single;
        final r = manzumat.referenceOf(
          v,
          'ٱلرِّيَٰحَ',
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.mention, {490, 491}, reason: '$id $s:$a');
      }
    }
  });

  test(
    'bayyinatin of Fatir cites 985; lu\'lu\'in of Fatir as al-Hajj\'s',
    () async {
      final variants = await VariantRepository.discover();
      final ids = ['duri_kisai', 'khalaf_hamzah', 'khallad', 'idris'];
      await variants.ensureLoaded(ids);
      final v = variants
          .at(['duri_kisai'], 35, 40, 23)
          .where((v) => v.word == 23 && !v.isUsul)
          .single;
      expect(
        manzumat
            .referenceOf(
              v,
              'بَيِّنَتٖ',
              35,
              surahs,
              entries: book.at(35, 40, 23),
            )
            .mention,
        {985},
      );
      for (final id in ids) {
        for (final (s, a, w) in [(22, 23, 18), (35, 33, 9)]) {
          expect(
            variants
                .at([id], s, a, w)
                .where((v) => v.word == w && !v.isUsul)
                .single
                .text,
            startsWith('وَلُؤۡلُؤٖاْ'),
            reason: '$id $s',
          );
        }
      }
      for (final s in [22, 35]) {
        expect(
          variants
              .at(['khalaf_hamzah'], s, s == 22 ? 23 : 33, s == 22 ? 18 : 9)
              .where((v) => v.rule == 'idgham_bila_ghunna')
              .map((v) => v.text),
          everyElement(isNot(contains('لُؤۡلُؤٗا'))),
        );
      }
    },
  );

  test('Ya-Sin leaned as Shu\'ba\'s; his idgham with al-Kisa\'i\'s', () async {
    final variants = await VariantRepository.discover();
    final ids = ['shubah', 'duri_kisai', 'khalaf_hamzah', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final imala = variants
          .at([id], 36, 1, 0)
          .where((v) => v.isImala && v.text.isNotEmpty)
          .single;
      expect(imala.description, 'بإمالة الياء', reason: id);
    }
    for (final id in ['shubah', 'duri_kisai', 'idris']) {
      final rows = variants.at([id], 36, 2, 0);
      expect(
        rows.where((v) => v.rule == 'idgham_saghir'),
        isNotEmpty,
        reason: id,
      );
      expect(rows.where((v) => !v.isUsul), isEmpty, reason: id);
    }
  });

  test('one ya of the idafa a word for al-Ashab (wa-maliya, liya)', () async {
    final variants = await VariantRepository.discover();
    final ids = ['idris', 'khalaf_hamzah', 'duri_kisai'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      for (final (s, a, w) in [(36, 22, 0), (38, 69, 2)]) {
        final rows = variants
            .at([id], s, a, w)
            .where((v) => v.word == w && v.rule == 'ya_idafa');
        expect(rows.length, lessThanOrEqualTo(1), reason: '$id $s');
        expect(rows.where((v) => !v.isUsul), isEmpty, reason: '$id $s');
      }
    }
  });

  test('Ya-Sin 34-68: uyun, thumurihi, marqadina hadha, nankushu', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris', 'qalun', 'warsh'];
    await variants.ensureLoaded(ids);
    Set<int> mention(String id, int a, int w) => manzumat
        .referenceOf(
          variants
              .at([id], 36, a, w)
              .where((v) => v.word == w && !v.isUsul)
              .single,
          '',
          36,
          surahs,
          entries: book.at(36, a, w),
        )
        .mention;
    expect(mention('duri_kisai', 34, 9), {628, 629});
    expect(mention('khalaf_hamzah', 35, 2), {657});
    expect(mention('idris', 68, 2), {192});
    for (final id in ids) {
      final row = variants
          .at([id], 36, 52, 5)
          .where((v) => v.rule == 'no_sakt')
          .single;
      expect(row.count, 2, reason: id);
    }
  });

  test('fa-yakuna cites 476 and 478; ya-bunayya of al-Saffat broken', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris'];
    await variants.ensureLoaded(ids);
    Set<int> mention(String id, int s, int a, int w) => manzumat
        .referenceOf(
          variants
              .at([id], s, a, w)
              .where((v) => v.word == w && !v.isUsul)
              .single,
          '',
          s,
          surahs,
          entries: book.at(s, a, w),
        )
        .mention;
    expect(mention('duri_kisai', 36, 82, 9), {476, 478});
    expect(mention('duri_kisai', 16, 40, 9), {476, 478});
    for (final id in ids) {
      // 757 alone (the user, 2026-12-07).
      expect(mention(id, 37, 102, 5), {757}, reason: id);
    }
  });

  test('ittakhadhnahum with the alif of wasl for al-Ashab', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 38, 63, 0)
          .where((v) => v.word == 0 && !v.isUsul)
          .single;
      expect(v.text, 'ٱتَّخَذۡنَٰهُمۡ', reason: id);
      expect(v.description, 'بهمزة وصل تُكسر ابتداءً', reason: id);
    }
  });

  test(
    'yardahu of al-Zumar with its silah, one wording; lakin of Ibn Amir',
    () async {
      final variants = await VariantRepository.discover();
      final ids = [
        'bazzi',
        'ibn_dhakwan',
        'duri_kisai',
        'ibn_wardan',
        'idris',
        'hisham',
      ];
      await variants.ensureLoaded(ids);
      for (final id in ids.take(5)) {
        expect(
          variants
              .at([id], 39, 7, 12)
              .where((v) => !v.isUsul)
              .single
              .description,
          'بضم الهاء وبمد الصلة',
          reason: id,
        );
      }
      expect(
        variants.at(['hisham'], 2, 102, 10).where((v) => !v.isUsul).single.text,
        allOf(contains('ٰكِنِ'), contains(' ٱل')),
      );
    },
  );

  test('yazhara and al-fasadu cite the Durrah\'s 198-199', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      for (final w in [14, 17]) {
        final v = variants
            .at([id], 40, 26, w)
            .where((v) => v.word == w && !v.isUsul)
            .single;
        final r = manzumat.referenceOf(
          v,
          '',
          40,
          surahs,
          entries: book.at(40, 26, w),
        );
        if (id == 'idris') {
          expect(r.mention, {199}, reason: '$id $w');
        } else {
          expect(r.asl, isEmpty, reason: '$id $w');
        }
      }
    }
  });

  test('a-a\'jamiyyun of Fussilat in the two hamzas of a word', () async {
    final variants = await VariantRepository.discover();
    final plan = {
      'shubah': 'بتحقيق الهمزتين',
      'khalaf_hamzah': 'بتحقيق الهمزتين',
      'duri_kisai': 'بتحقيق الهمزتين',
      'rawh': 'بتحقيق الهمزتين',
      'idris': 'بتحقيق الهمزتين',
      'hisham': 'بهمزة واحدة مفتوحة محققة',
      'qalun': 'بتسهيل الهمزة الثانية مع الإدخال',
      'duri_abuamr': 'بتسهيل الهمزة الثانية مع الإدخال',
      'ibn_wardan': 'بتسهيل الهمزة الثانية مع الإدخال',
      'bazzi': 'بتسهيل الهمزة الثانية بين بين بلا إدخال',
      'ibn_dhakwan': 'بتسهيل الهمزة الثانية بلا إدخال',
      'ruways': 'بتسهيل الهمزة الثانية بين بين بلا إدخال',
    };
    await variants.ensureLoaded(plan.keys.toList());
    plan.forEach((id, desc) {
      final v = variants
          .at([id], 41, 44, 8)
          .where((v) => v.rule == 'tasheel_word' && v.count == 1)
          .single;
      expect(v.description, desc, reason: id);
    });
  });

  test('Fussilat 47 to al-Shura 13: thamaratin, Ha-Mim, yakadu, Isa', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      expect(
        variants
            .at([id], 41, 47, 7)
            .where((v) => v.word == 7 && !v.isUsul)
            .single
            .description,
        'بحذف الألف',
        reason: id,
      );
      for (var s = 40; s <= 46; s++) {
        expect(
          variants
              .at([id], s, 1, 0)
              .where((v) => v.isImala && v.text.isNotEmpty)
              .single
              .description,
          'بالإمالة',
          reason: '$id $s',
        );
      }
      for (final (s, a, w) in [(42, 13, 16), (2, 136, 17), (2, 178, 13)]) {
        expect(
          variants.at([id], s, a, w).where((v) => v.word == w && v.isImala),
          isNotEmpty,
          reason: '$id $s:$a',
        );
      }
    }
    final yakadu = variants
        .at(['duri_kisai'], 42, 5, 0)
        .where((v) => v.word == 0 && !v.isUsul)
        .single;
    expect([
      for (final b
          in manzumat
              .referenceOf(
                yakadu,
                'تَكَادُ',
                42,
                surahs,
                entries: book.at(42, 5, 0),
              )
              .asl)
        b.n,
    ], isEmpty);
  });

  test(
    'every buyut of al-Ashab broken (al-Naml, al-Zukhruf, al-Hashr)',
    () async {
      final variants = await VariantRepository.discover();
      final ids = ['duri_kisai', 'khalaf_hamzah', 'idris'];
      await variants.ensureLoaded(ids);
      for (final id in ids) {
        for (final (s, a, w) in [(27, 52, 1), (43, 34, 0), (59, 2, 33)]) {
          expect(
            variants
                .at([id], s, a, w)
                .where((v) => v.word == w && v.description == 'بكسر الباء'),
            isNotEmpty,
            reason: '$id $s:$a',
          );
        }
      }
    },
  );

  test('al-Kisa\'i\'s annahu of al-Tur 28 as Qalun\'s', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'abul_harith']);
    for (final id in ['duri_kisai', 'abul_harith']) {
      final v = variants
          .at([id], 52, 28, 5)
          .where((v) => v.word == 5 && !v.isUsul)
          .single;
      expect(v.text, 'أَنَّهُۥ', reason: id);
      expect(v.description, 'بفتح الهمزة', reason: id);
    }
  });

  test('al-Kisa\'i\'s al-sa\'qa with its ayn quiet', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'abul_harith']);
    for (final id in ['duri_kisai', 'abul_harith']) {
      final v = variants
          .at([id], 51, 44, 5)
          .where((v) => v.word == 5 && !v.isUsul)
          .single;
      expect(v.text, 'ٱلصَّعۡقَةُ', reason: id);
      expect(v.description, 'بحذف الألف وإسكان العين', reason: id);
    }
  });

  test('li-najziya alone, qawman as Hafs\'s', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 45, 14, 9)
          .where((v) => v.word == 9 && !v.isUsul)
          .single;
      expect(v.count, 1, reason: id);
      expect(v.text, 'لِنَجۡزِيَ', reason: id);
    }
  });

  test('tu\'minuna of al-Jathiya cites the Durrah\'s 205', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final r = manzumat.referenceOf(
        variants
            .at([id], 45, 6, 11)
            .where((v) => v.word == 11 && !v.isUsul)
            .single,
        'يُؤۡمِنُونَ',
        45,
        surahs,
        entries: book.at(45, 6, 11),
      );
      if (id == 'idris') {
        expect(r.mention, {205});
      } else {
        expect(r.asl, isEmpty);
      }
    }
  });

  // «ٱنشُزُواْ فَٱنشُزُواْ» (المجادلة ١١): one way for al-Ashab, the shin
  // broken in both, as Ya'qub's (the user, 2026-11-17).
  test('unshuzu fa-nshuzu of al-Ashab as Ya\'qub\'s', () async {
    final variants = await VariantRepository.discover();
    final ids = ['ruways', 'duri_kisai', 'khalaf_hamzah', 'khallad', 'idris'];
    await variants.ensureLoaded(ids);
    Variant at(String id) => variants
        .at([id], 58, 11, 15)
        .where((v) => v.word == 15 && !v.isUsul)
        .single;
    for (final id in ids.skip(1)) {
      final v = at(id);
      expect(v.count, 2, reason: id);
      expect(v.text, at('ruways').text, reason: id);
      expect(v.description, 'بكسر الشين في الكلمتين', reason: id);
      expect(
        manzumat
            .referenceOf(
              v,
              'ٱنشُزُواْ فَٱنشُزُواْ',
              58,
              surahs,
              entries: book.at(58, 11, 15),
            )
            .mention,
        isNotEmpty,
        reason: id,
      );
    }
  });

  // «رَءُوفٞ» (الحشر ١٠) short cites «... وَرَءُوفٌ قَصْرُ صُحْبَتِهِ حَلَا» (487)
  // as its other places, though the book reads Ya'qub with them (the user,
  // 2026-11-17).
  test('ra\'ufun of al-Hashr cites 487', () async {
    final variants = await VariantRepository.discover();
    final ids = ['shubah', 'duri_abuamr', 'duri_kisai', 'khalaf_hamzah'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 59, 10, 21)
          .where((v) => v.word == 21 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'رَءُوفٞ',
        59,
        surahs,
        entries: book.at(59, 10, 21),
      );
      expect(r.mention, {487}, reason: id);
    }
  });

  // «لَرَءُوفٞ» (الحديد ٩) with the waw dropped for al-Ashab, as Shu'ba's, with
  // his witness (the user, 2026-11-17).
  test('la-ra\'ufun of al-Hadid as Shu\'ba\'s for al-Ashab', () async {
    final variants = await VariantRepository.discover();
    final ids = [
      'shubah',
      'duri_kisai',
      'abul_harith',
      'khalaf_hamzah',
      'khallad',
      'ishaq',
      'idris',
    ];
    await variants.ensureLoaded(ids);
    Variant at(String id) => variants
        .at([id], 57, 9, 15)
        .where((v) => v.word == 15 && !v.isUsul)
        .single;
    Set<int> mention(String id) => manzumat
        .referenceOf(
          at(id),
          'لَرَءُوفٞ',
          57,
          surahs,
          entries: book.at(57, 9, 15),
        )
        .mention;
    final shubah = at('shubah');
    for (final id in ids.skip(1)) {
      expect(at(id).text, shubah.text, reason: id);
      expect(at(id).description, shubah.description, reason: id);
      if (!const {'ishaq', 'idris'}.contains(id)) {
        expect(mention(id), mention('shubah'), reason: id);
      }
    }
  });

  // «أَفَتَمۡرُونَهُۥ» (النجم ١٢): told with its ta and mim, citing the Durrah's
  // «تَمْرُونَهُ حُمْ» (212) (the user, 2026-11-17).
  test('afatamrunahu told whole, citing the Durrah\'s 212', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris', 'ruways', 'rawh'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 53, 12, 0)
          .where((v) => v.word == 0 && !v.isUsul)
          .single;
      expect(v.description, 'بفتح التاء وإسكان الميم وحذف الألف', reason: id);
      final r = manzumat.referenceOf(
        v,
        'أَفَتُمَٰرُونَهُۥ',
        53,
        surahs,
        entries: book.at(53, 12, 0),
      );
      if (const {'idris', 'ruways', 'rawh'}.contains(id)) {
        expect(r.mention, {212}, reason: id);
      } else {
        expect(r.mention, contains(1050), reason: id);
        expect(r.asl, isEmpty, reason: id);
      }
    }
  });

  test('yasudduna and wuldun of al-Zukhruf cite the Durrah', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris'];
    await variants.ensureLoaded(ids);
    Variant at(String id, int a, int w) => variants
        .at([id], 43, a, w)
        .where((v) => v.word == w && !v.isUsul)
        .single;
    List<int> asl(Variant v) => [
      for (final b
          in manzumat
              .referenceOf(
                v,
                '',
                43,
                surahs,
                entries: book.at(43, v.ayah, v.word),
              )
              .asl)
        b.n,
    ];
    expect(asl(at('duri_kisai', 57, 8)), isEmpty);
    expect(
      manzumat
          .referenceOf(
            at('idris', 57, 8),
            '',
            43,
            surahs,
            entries: book.at(43, 57, 8),
          )
          .mention,
      {203},
    );
    expect(asl(at('duri_kisai', 81, 4)), isEmpty);
    expect(asl(at('khalaf_hamzah', 81, 4)), isEmpty);
  });

  test('yabshuru of al-Shura cites the Durrah\'s 87 and 201', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 42, 23, 2)
          .where((v) => v.word == 2 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'يُبَشِّرُ',
        42,
        surahs,
        entries: book.at(42, 23, 2),
      );
      expect(r.asl, isEmpty, reason: id);
    }
  });

  test('al-Duri\'s adhanina leaned on its dhal', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai']);
    final v = variants
        .at(['duri_kisai'], 41, 5, 8)
        .where((v) => v.word == 8 && v.isImala)
        .single;
    expect(v.text, contains('ذَ۪'));
  });

  test('shuyukhan of Ghafir cites 628 and the Durrah\'s 102', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 40, 67, 19)
          .where((v) => v.word == 19 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'شُيُوخٗا',
        40,
        surahs,
        entries: book.at(40, 67, 19),
      );
      expect(r.mention, {628}, reason: id);
      expect(r.asl, isEmpty, reason: id);
    }
  });

  test('ya-ibadi of al-Zumar 53 a ya of the idafa, quiet, alone', () async {
    final variants = await VariantRepository.discover();
    final ids = [
      'duri_abuamr',
      'susi',
      'khalaf_hamzah',
      'duri_kisai',
      'idris',
      'ruways',
      'rawh',
    ];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final rows = variants.at([id], 39, 53, 1).where((v) => v.word == 1);
      expect(rows.where((v) => !v.isUsul), isEmpty, reason: id);
      final ya = rows.where((v) => v.rule == 'ya_idafa').single;
      expect(ya.text, 'يَٰعِبَادِي', reason: id);
      expect(ya.description, 'بإسكان ياء الإضافة', reason: id);
    }
  });

  test('ibadahu cites the Durrah\'s 197; qudiya told with its ya', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'khalaf_hamzah', 'idris'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      final v = variants
          .at([id], 39, 36, 3)
          .where((v) => v.word == 3 && !v.isUsul)
          .single;
      final r = manzumat.referenceOf(
        v,
        'عَبۡدَهُۥ',
        39,
        surahs,
        entries: book.at(39, 36, 3),
      );
      if (id == 'idris') {
        expect(r.mention, {197}, reason: id);
      } else {
        expect(r.asl, isEmpty, reason: id);
      }
      expect(
        variants
            .at([id], 39, 42, 12)
            .where((v) => v.word == 12 && !v.isUsul)
            .single
            .description,
        'بضم القاف وكسر الضاد وفتح الياء',
        reason: id,
      );
    }
  });

  test('yardahu in ha al-kinaya for those who join its silah', () async {
    final variants = await VariantRepository.discover();
    final ids = [
      'bazzi',
      'qunbul',
      'ibn_dhakwan',
      'duri_kisai',
      'abul_harith',
      'ibn_wardan',
      'idris',
      'ishaq',
      // Not al-Duri: his two faces told in the farsh (the user, 2026-12-07).
    ];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      expect(
        variants
            .at([id], 39, 7, 12)
            .where((v) => v.rule == 'ha_kinaya' && v.isUsul),
        hasLength(1),
        reason: id,
      );
    }
  });

  test('arjihi cites 166-167 and the Durrah\'s 20', () async {
    final variants = await VariantRepository.discover();
    final ids = ['duri_kisai', 'abul_harith', 'idris', 'ishaq'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      for (final (s, a) in [(7, 111), (26, 36)]) {
        final v = variants
            .at([id], s, a, 1)
            .where((v) => v.word == 1 && !v.isUsul)
            .single;
        final r = manzumat.referenceOf(
          v,
          'أَرۡجِهۡ',
          s,
          surahs,
          entries: book.at(s, a, 1),
        );
        if (id == 'idris' || id == 'ishaq') {
          expect(r.poem, Poem.durrah, reason: id);
          expect(r.mention, {20}, reason: id);
        } else {
          expect(r.mention, {166, 167}, reason: id);
          expect(r.asl, isEmpty, reason: id);
        }
      }
    }
  });

  // Hamza's and al-Kisa'i's «يَطَّوَّعۡ» (البقرة ١٥٨): «بِحَرْفَيْهِ يَطَّوَّعْ» and
  // «وَفي التَّاءِ يَاءٌ شَاعَ» (the user, 2026-11-18).
  test('Hamza and al-Kisai cite yattawwa with the bayt naming them', () {
    for (final id in [
      'khalaf_hamzah',
      'khallad',
      'abul_harith',
      'duri_kisai',
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 2,
          ayah: 158,
          word: 18,
          count: 1,
          text: 'يَطَّوَّعۡ',
          kind: VariantKind.farsh,
          description: 'بالياء وتشديد الطاء والواو وإسكان العين',
        ),
        'تَطَوَّعَ',
        2,
        surahs,
      );
      expect(r.mention, {489, 490}, reason: id);
    }
  });

  // «إِنَّ ٱللَّهَ يُبَشِّرُكَ» (آل عمران ٣٩) of Ibn 'Amir and Hamza: «وَمِنْ بَعْدُ
  // أَنَّ اللهَ يُكْسَرُ فِي كِلَا», the Shatibiyya alone (the user, 2026-11-18).
  test('inna Allah yubashshiruk cites 554 alone', () {
    for (final id in ['khalaf_hamzah', 'khallad', 'hisham', 'ibn_dhakwan']) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 3,
          ayah: 39,
          word: 7,
          count: 1,
          text: 'إِنَّ',
          kind: VariantKind.farsh,
          description: 'بكسر الهمزة',
        ),
        'أَنَّ',
        3,
        surahs,
      );
      expect(r.mention, {554}, reason: id);
      expect(r.asl, isEmpty, reason: id);
    }
  });

  // The dal of «قَدۡ» merged (قَد ضَّلَلۡتُ، الأنعام ٥٦): «ذِكْرُ دَالِ قَدْ»'s
  // «وَقَدْ سَحَبَتْ ذَيْلاً ...» and «فَاظْهَرَهَا نَجْمٌ ...»; Khalaf al-'Ashir's
  // after the Durrah's two (the user, 2026-11-19).
  // «أُورِثۡتُمُوهَا» merged (الأعراف ٤٣، الزخرف ٧٢): «... وَأُورِثْتُمُوا حَـ / لَا
  // لَهُ شَرْعُهُ ...», usul or farsh (the user, 2026-11-20).
  test('the idgham of urithtumuha cites 279 and 280', () {
    for (final (id, kind) in const [
      ('khalaf_hamzah', VariantKind.usul),
      ('duri_kisai', VariantKind.usul),
      ('hisham', VariantKind.usul),
      ('duri_abuamr', VariantKind.farsh),
      ('susi', VariantKind.farsh),
    ]) {
      final r = manzumat.referenceOf(
        Variant(
          riwayaId: id,
          surah: 7,
          ayah: 43,
          word: 32,
          count: 1,
          text: 'أُورِثتُّمُوهَا',
          kind: kind,
          description: 'بإدغام الثاء في التاء',
          rule: kind == VariantKind.usul ? 'idgham_saghir' : '',
        ),
        'أُورِثۡتُمُوهَا',
        7,
        surahs,
      );
      expect(r.chapter, 'بَابُ حُرُوفٍ قَرُبَتْ مَخَارِجُهَا', reason: id);
      expect(r.mention, {279, 280}, reason: id);
    }
  });

  test('the idgham of qad cites its chapter', () {
    Reference qad(
      String id,
      String text, [
      String description = '',
      String hafs = 'قَدۡ ضَلَلۡتُ',
    ]) => manzumat.referenceOf(
      Variant(
        riwayaId: id,
        surah: 6,
        ayah: 56,
        word: 14,
        count: text.contains(' ') ? 2 : 1,
        text: text,
        kind: VariantKind.usul,
        description: description,
        rule: 'idgham_saghir',
      ),
      hafs,
      6,
      surahs,
    );
    for (final id in ['khalaf_hamzah', 'khallad', 'duri_kisai', 'hisham']) {
      for (final text in [
        'قَد ضَّلَلۡتُ',
        'وَلَقَد جَّآءَكُم',
        'لَّقَد سَّمِعَ',
      ]) {
        final r = qad(id, text);
        expect(r.chapter, 'ذِكْرُ دَالِ قَدْ', reason: '$id $text');
        expect(r.mention, {262, 263}, reason: '$id $text');
      }
    }
    // Warsh's, the dal's word alone.
    expect(qad('warsh', '', 'بإدغام الدال في الضاد').mention, {262, 263});
    // The ta of the feminine (حَمَلَت ظُّهُورُهُمَآ، الأنعام ١٤٦): «وَأَبْدَتْ سَنَا
    // ثَغْرٍ ...» and «فَإِظْهَارُهُ دُرٌّ ...»; not the plural's with its kasra.
    expect(qad('khalaf_hamzah', 'حَمَلَت ظُّهُورُهُمَآ').mention, {266, 267});
    expect(qad('warsh', '', 'بإدغام التاء في الظاء', 'حَمَلَتۡ').mention, {
      266,
      267,
    });
    expect(
      qad('khalaf_hamzah', 'وَٱلصَّٰٓفَّٰتِ صَّفّٗا').mention,
      isNot(contains(266)),
    );
    final ishaq = qad('ishaq', 'قَد ضَّلَلۡتُ');
    expect(ishaq.mention, {262, 263});
    expect(ishaq.asl.map((b) => b.n), [7, 8]);
    // «إِذۡ», «هَلۡ» and «بَلۡ», «لَبِثۡتَ» from their chapters (the user,
    // 2026-11-20).
    for (final id in ['khalaf_hamzah', 'khallad', 'duri_kisai', 'hisham']) {
      final idh = qad(id, 'إِذ تَّبَرَّأَ');
      expect(idh.chapter, 'ذِكْرُ ذَالِ إِذْ', reason: id);
      expect(idh.mention, {259, 260, 261}, reason: id);
      expect(qad(id, 'وَإِذ جَّعَلۡنَا').mention, {259, 260, 261});
      final hal = qad(id, 'هَل تَّنقِمُونَ');
      expect(hal.chapter, 'ذِكْرُ لامِ هَلْ وَبَلْ', reason: id);
      expect(hal.mention, {270, 271, 272, 273}, reason: id);
      expect(qad(id, 'بَل طَّبَعَ').mention, {270, 271, 272, 273});
      expect(qad(id, 'لَبِثتَّ', 'بإدغام الثاء في التاء').mention, {282});
    }
    // Khalaf's idgham without the ghunna: «وَفِي الْوَاوِ وَالْيَا دُونَهَا خَلَفٌ
    // تَلَا».
    final ghunna = manzumat.referenceOf(
      Variant(
        riwayaId: 'khalaf_hamzah',
        surah: 2,
        ayah: 19,
        word: 6,
        count: 2,
        text: 'ظُلُمَٰتٞ وَّرَعۡدٞ',
        kind: VariantKind.usul,
        description: 'بإدغام التنوين في الواو وترك الغنة',
        rule: 'idgham_bila_ghunna',
      ),
      'ظُلُمَٰتٞ وَرَعۡدٞ',
      2,
      surahs,
    );
    expect(ghunna.mention, {287});
    final idris = qad('idris', 'إِذ تَّبَرَّأَ');
    expect(idris.mention, {259, 260, 261});
    expect(idris.asl.map((b) => b.n), [7, 8]);
  });

  // «رَءَا كَوۡكَبٗا» (الأنعام ٧٦) with «وَحَرْفَيْ رَأَى كُلاًّ أَمِلْ ...»; «رَءَا
  // ٱلۡقَمَرَ، رَءَا ٱلشَّمۡسَ» with «وَقَبلَ السُّكُونِ الرَّا ...» and «وَقِفْ فِيهِ
  // كَالأُولَى ...» (the user, 2026-11-19).
  test('raa of al-An\'am cites its bayts', () {
    Reference raa(String id, int ayah, int word) => manzumat.referenceOf(
      Variant(
        riwayaId: id,
        surah: 6,
        ayah: ayah,
        word: word,
        count: 1,
        text: 'رَ۪ءَ۪ا',
        kind: VariantKind.usul,
        description: ayah == 76
            ? 'بإمالة الهمزة والراء وقفًا ووصلًا'
            : 'بإمالة الراء والهمزة وقفًا',
      ),
      'رَءَا',
      6,
      surahs,
    );
    for (final id in ['ibn_dhakwan', 'shubah', 'khalaf_hamzah', 'duri_kisai']) {
      expect(raa(id, 76, 4).mention, {646, 647}, reason: id);
      expect(raa(id, 77, 1).mention, {648, 649}, reason: id);
      expect(raa(id, 78, 1).mention, {648, 649}, reason: id);
    }
    expect(raa('ishaq', 77, 1).poem, Poem.shatibiyya);
    expect(raa('ishaq', 77, 1).asl.map((b) => b.n), [7, 8]);
  });

  // «سَيُكۡتَبُ ... وَقَتۡلُهُمُ ... وَيَقُولُ» (آل عمران ١٨١) of Hamza: one bayt,
  // «سَنَكْتُبُ يَاءٌ ضُمَّ مَعْ فَتْحِ ضَمِّهِ / وَقَتْلَ ارْفَعُوا مَعْ يَا نَقُولُ
  // فَيَكْمُلَا» (581) (the user, 2026-11-18).
  test('sayuktabu, qatluhum and yaqulu cite 581', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['khalaf_hamzah', 'khallad']);
    for (final id in ['khalaf_hamzah', 'khallad']) {
      for (final (w, hafs) in [
        (11, 'سَنَكۡتُبُ'),
        (14, 'وَقَتۡلَهُمُ'),
        (18, 'وَنَقُولُ'),
      ]) {
        final v = variants
            .at([id], 3, 181, w)
            .where((v) => v.word == w && !v.isUsul)
            .single;
        final r = manzumat.referenceOf(
          v,
          hafs,
          3,
          surahs,
          entries: book.at(3, 181, w),
        );
        expect(r.mention, {581}, reason: '$id $w');
      }
    }
  });

  test(
    'the ten verbs cite «وَكَيْفَ الثُّلاَثِيْ ...» with «وَحَاقَ ...»',
    () async {
      final quran = await QuranRepository.load();
      final variants = await VariantRepository.discover();
      await variants.ensureLoaded(['khalaf_hamzah', 'khallad', 'ishaq']);
      for (final (id, s, a, w) in [
        ('khalaf_hamzah', 9, 25, 15),
        ('khallad', 9, 118, 11),
        ('khalaf_hamzah', 2, 10, 3),
        ('khallad', 11, 8, 16),
        ('khalaf_hamzah', 29, 53, 5),
        ('ishaq', 9, 48, 9),
      ]) {
        final v = variants.at([id], s, a, w).firstWhere((v) => v.isImala);
        final r = manzumat.referenceOf(
          v,
          quran.ayah(s, a).words[w],
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.mention, {318, 319}, reason: '$id $s:$a:$w');
      }
    },
  );

  test(
    '«مَجۡر۪ىٰهَا» (هود ٤١) leaned cites «وَحَفْصُهُمْ يُوَالِي بِمَجْرَاهَا»',
    () async {
      final quran = await QuranRepository.load();
      final variants = await VariantRepository.discover();
      final ids = [
        'khalaf_hamzah',
        'khallad',
        'duri_kisai',
        'abul_harith',
        'susi',
        'duri_abuamr',
      ];
      await variants.ensureLoaded(ids);
      for (final id in ids) {
        final v = variants
            .forBand({id}, 11, 41, 5)
            .firstWhere((v) => v.isUsul && v.isImala && v.word == 5);
        final r = manzumat.referenceOf(
          v,
          quran.ayah(11, 41).words[5],
          11,
          surahs,
          entries: book.at(11, 41, 5),
        );
        expect(r.mention, {311}, reason: id);
      }
    },
  );

  test('«مُوسَىٰ، عِيسَىٰ، يَتَٰمَىٰ» cite 294; the ra «وَمَا بَعْدَ رَاءٍ شَاعَ حُكْمًا» alone', () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_kisai', 'khallad']);
    // «وَكَيْفَ جَرَتْ فَعْلَى فَفِيهَا وُجُودُهَا وَإِنْ ضُمَّ أَوْ يُفْتَحْ فَعَالَى
    // فَحَصِّلَا» (the user, 2026-11-26).
    for (final id in ['duri_kisai', 'khallad']) {
      for (final (s, a, w) in [(2, 51, 2), (2, 87, 9), (2, 83, 13)]) {
        final v = variants
            .forBand({id}, s, a, w)
            .firstWhere((v) => v.isImala && v.word == w);
        final r = manzumat.referenceOf(
          v,
          quran.ayah(s, a).words[w],
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.mention, {294}, reason: '$id $s:$a:$w');
      }
      // «وَبُشۡرَىٰ» (البقرة ٩٧): the half-bayt alone.
      final v = variants
          .forBand({id}, 2, 97, 16)
          .firstWhere((v) => v.isImala && v.word == 16);
      final r = manzumat.referenceOf(
        v,
        quran.ayah(2, 97).words[16],
        2,
        surahs,
        entries: book.at(2, 97, 16),
      );
      final b = r.verses.firstWhere((b) => b.n == 311);
      expect(b.sadr, 'وَمَا بَعْدَ رَاءٍ شَاعَ حُكْمًا', reason: id);
      expect(b.ajz, isEmpty, reason: id);
      // «مَجۡر۪ىٰهَا» (هود ٤١): the whole bayt, «يُوَالِي بِمَجْرَاهَا» (the
      // user, 2026-11-26).
      final m = variants
          .forBand({id}, 11, 41, 5)
          .firstWhere((v) => v.isUsul && v.isImala && v.word == 5);
      final whole = manzumat
          .referenceOf(
            m,
            quran.ayah(11, 41).words[5],
            11,
            surahs,
            entries: book.at(11, 41, 5),
          )
          .verses
          .firstWhere((b) => b.n == 311);
      expect(whole.ajz, contains('بِمَجْرَاهَا'), reason: id);
    }
  });

  test(
    'the ba of the jussive into the fa cites «وَإِدْغَامُ بَاءِ الْجَزْمِ»',
    () async {
      final quran = await QuranRepository.load();
      final variants = await VariantRepository.discover();
      await variants.ensureLoaded(['khallad', 'duri_kisai']);
      for (final id in ['khallad', 'duri_kisai']) {
        for (final (s, a, w) in [(4, 74, 16), (13, 5, 1), (49, 11, 35)]) {
          final v = variants
              .at([id], s, a, w)
              .firstWhere((v) => v.rule == 'idgham_saghir' && v.word == w);
          final r = manzumat.referenceOf(
            v,
            quran.ayah(s, a).words[w],
            s,
            surahs,
            entries: book.at(s, a, w),
          );
          expect(r.mention, {277}, reason: '$id $s:$a');
        }
      }
    },
  );

  test(
    "Hamza's taqlil of «ٱلۡبَوَارِ» and «ٱلۡقَهَّارِ» cites bayt 325",
    () async {
      final quran = await QuranRepository.load();
      final variants = await VariantRepository.discover();
      await variants.ensureLoaded(['khalaf_hamzah', 'khallad']);
      for (final id in ['khalaf_hamzah', 'khallad']) {
        for (final (s, a, w) in [(14, 28, 11), (14, 48, 9), (40, 16, 14)]) {
          final v = variants
              .at([id], s, a, w)
              .firstWhere((v) => v.word == w && v.isUsul);
          expect(v.description, 'بالتقليل', reason: '$id $s:$a');
          final r = manzumat.referenceOf(
            v,
            quran.ayah(s, a).words[w],
            s,
            surahs,
            entries: book.at(s, a, w),
          );
          expect(r.mention, {325}, reason: '$id $s:$a');
        }
      }
    },
  );

  test("Hamza's taqlil of the words with two ra's cites bayt 326", () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['khalaf_hamzah', 'khallad']);
    for (final id in ['khalaf_hamzah', 'khallad']) {
      for (final (s, a, w) in [
        (14, 26, 12),
        (3, 193, 19),
        (38, 62, 9),
        (40, 39, 10),
      ]) {
        final v = variants
            .at([id], s, a, w)
            .firstWhere((v) => v.word == w && v.description.contains('تقليل'));
        expect(v.description, 'بالتقليل', reason: '$id $s:$a');
        final r = manzumat.referenceOf(
          v,
          quran.ayah(s, a).words[w],
          s,
          surahs,
          entries: book.at(s, a, w),
        );
        expect(r.mention, {326}, reason: '$id $s:$a');
      }
    }
  });

  test('«تُشۡرِكُونَ» with the ta cites bayt 745 alone', () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    final ids = ['khalaf_hamzah', 'khallad', 'duri_kisai', 'abul_harith'];
    await variants.ensureLoaded(ids);
    for (final id in ids) {
      for (final (s, a) in [(10, 18), (16, 1), (16, 3), (30, 40)]) {
        final v = variants
            .allOf(id)
            .where(
              (v) =>
                  v.surah == s &&
                  v.ayah == a &&
                  !v.isUsul &&
                  v.text.contains('تُشۡرِكُونَ'),
            )
            .firstOrNull;
        if (v == null) continue;
        final r = manzumat.referenceOf(
          v,
          quran.ayah(s, a).words[v.word],
          s,
          surahs,
          entries: book.at(s, a, v.word),
        );
        expect(r.mention, {745}, reason: '$id $s:$a');
      }
    }
  });
  test("al-Susi's big idgham and ibdal cite their bayts", () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['susi']);
    Set<int> cited(bool Function(Variant) which) {
      final v = variants.allOf('susi').firstWhere(which);
      return manzumat
          .referenceOf(
            v,
            quran.ayah(v.surah, v.ayah).words[v.word],
            v.surah,
            surahs,
            entries: book.at(v.surah, v.ayah, v.word),
          )
          .mention;
    }

    // «وَمَا كَانَ مِنْ مِثْلَيْنِ فِي كِلْمَتَيْهِمَا ... كَيَعْلَمُ مَا فِيهِ هُدًى».
    expect(
      cited((v) => v.rule == 'idgham_kabir' && v.usulText.startsWith('فِيهِ')),
      {118, 119},
    );
    // Close letters: «وَمَهْماَ يَكُونَا كِلْمَتَيْنِ» with the dal's bayt.
    expect(
      cited((v) => v.rule == 'idgham_kabir' && v.usulText == 'بَعۡدِ ذَٰلِكَ'),
      // After a sound sakin: the idgham or the ikhtilas (156-157).
      {156, 157},
    );
    expect(
      // «وَاِدْغَامُ ذِي التَّحْرِيمِ طَلَّقَكُنَّ قُلْ أَحَقُّ».
      cited((v) => v.rule == 'idgham_kabir' && v.surah == 66 && v.ayah == 5),
      {135},
    );
    // «وَيُبْدَلُ لِلسُّوسِيِّ كُلُّ مُسَكَّنٍ».
    expect(
      cited((v) => v.rule == 'ibdal_single' && v.surah == 2 && v.ayah == 3),
      {216},
    );
  });
  test('the ya opened before a hamza with a fatha cites 390', () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    final ids = ['qalun', 'warsh', 'bazzi', 'qunbul', 'duri_abuamr', 'susi'];
    await variants.ensureLoaded(ids);
    // «إِنِّيٓ أَعۡلَمُ» (البقرة ٣٠): «فَتِسْعُونَ مَعْ هَمْزٍ بِفَتْحٍ ... سَمَا فَتْحُهَا».
    for (final id in ids) {
      final v = variants
          .at([id], 2, 30, 23)
          .firstWhere((v) => v.rule == 'ya_idafa');
      final r = manzumat.referenceOf(
        v,
        quran.ayah(2, 30).words[23],
        2,
        surahs,
        entries: book.at(2, 30, 23),
      );
      expect(r.mention, {390}, reason: id);
    }
  });
  test('the ya before the article cites 407', () async {
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['qalun', 'bazzi']);
    // «عَهۡدِي ٱلظَّٰلِمِينَ» (البقرة ١٢٤): «وَفِي اللاَّمِ لِلتَّعْرِيفِ أَرْبَعُ عَشْرَةٍ
    // فَإِسْكَانُهَا فَاشٍ وَعَهْدِيَ فِي عُلَا».
    for (final id in ['qalun', 'bazzi']) {
      final v = variants
          .at([id], 2, 124, 17)
          .firstWhere((v) => v.rule == 'ya_idafa');
      expect(manzumat.referenceOf(v, '', 2, surahs).mention, {407}, reason: id);
    }
  });
  test('qadruhu cites 513', () async {
    final quran = await QuranRepository.load();
    final variants = await VariantRepository.discover();
    await variants.ensureLoaded(['duri_abuamr', 'susi']);
    // «مَعًا قَدْرُ حَرِّكْ مِنْ صَحَابٍ».
    for (final id in ['duri_abuamr', 'susi']) {
      for (final w in [16, 19]) {
        final v = variants.at([id], 2, 236, w).firstWhere((v) => v.word == w);
        expect(
          manzumat
              .referenceOf(v, quran.ayah(2, 236).words[w], 2, surahs)
              .mention,
          {513},
          reason: '$id $w',
        );
      }
    }
  });
}
