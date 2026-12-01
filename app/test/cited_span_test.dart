import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/ui/poem_verse.dart';
import 'package:qiraat_mushaf/data/manzumat.dart';

void main() {
  List<String> verse(String s) => s.split(' ');
  const b539 =
      'وَقُلْ فَأْذَنُوا بِالْمَدِّ وَاكْسِرْ فَتىً صَفَا '
      'وَمَيْسَرَةٍ بِالضَّمِّ في السِّينِ أُصِّلَا';
  const b540 =
      'وَتَصَّدَّقُوا خِفٌّ نَمَا تُرْجَعُونَ قُلْ '
      'بِضَمٍّ وَفَتْحٍ عَنْ سِوَى وَلَدِ الْعَلَا';
  const next = [
    'وَأَن',
    'تَصَدَّقُواْ',
    'خَيۡرٞ',
    'لَّكُمۡ',
    'وَٱتَّقُواْ',
    'يَوۡمٗا',
    'تُرۡجَعُونَ',
  ];

  test('the word opening its clause starts the evidence', () {
    expect(citedSpan(verse(b539), 'مَيۡسَرَةٖۚ', next), (6, 11));
  });

  test('the evidence stops before the next Quran word', () {
    expect(citedSpan(verse(b540), 'تَصَدَّقُواْ', next), (0, 3));
  });

  test('a «و» before the word opens it, up to the next word', () {
    expect(citedSpan(verse(b539), 'فَأۡذَنُواْ', ['بِحَرۡبٖ', 'مَيۡسَرَةٖۚ']), (
      0,
      6,
    ));
  });

  test('without the Quran after it, to the verse end', () {
    expect(citedSpan(verse(b540), 'تَصَدَّقُواْ'), (0, 11));
  });

  test('the reviewed evidence by word, by description, else the rest', () {
    const ev = [
      (keys: ['تصدقوا'], span: (0, 3)),
      (keys: ['~بإسكان'], span: (3, 5)),
      (keys: ['*'], span: (3, 11)),
    ];
    expect(reviewedSpan(ev, 11, 'تَصَدَّقُواْ', ''), (0, 3));
    expect(reviewedSpan(ev, 11, 'تُرۡجَعُونَ', 'بإسكان الهاء'), (3, 5));
    expect(reviewedSpan(ev, 11, 'تُرۡجَعُونَ', 'بالياء'), (3, 11));
    expect(reviewedSpan(null, 11, 'تُرۡجَعُونَ', ''), isNull);
  });

  test('a key short but for its alifs names the word with them', () {
    const ev = <EvidenceSpan>[
      (keys: ['جزء'], span: (0, 5)),
      (keys: ['أكل'], span: (5, 13)),
      (keys: ['*'], span: null),
    ];
    expect(reviewedSpan(ev, 13, 'أُكُلَهَا', 'بإسكان الكاف'), (5, 13));
    expect(reviewedSpan(ev, 13, 'جُزۡءٗا', 'بضم الزاي'), (0, 5));
  });
}
