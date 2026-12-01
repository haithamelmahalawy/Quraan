import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/ui/mushaf_page.dart';

void main() {
  test(
    'a raa at the end after a kasra, a sakin ya or a sakin after a kasra',
    () {
      for (final w in [
        'خَبِيرٞ',
        'بَصِيرٌ',
        'خَيۡرٞ',
        'ذِكۡرٞ',
        'كَافِرٞ',
        'يُكَفِّرُ',
        'خَبِيرُۢ',
        'ٱلسَّيۡرَۖ',
      ]) {
        expect(endsInSoftRaa(w), isTrue, reason: w);
      }
      for (final w in [
        'خَبِيرٗا',
        'كَثِيرَةٞ',
        'يُبۡصِرُونَ',
        'غَيۡرَهُۥ',
        'طَيۡرَۢا',
        'ٱلۡأَخِرَةِ',
      ]) {
        expect(endsInSoftRaa(w), isFalse, reason: w);
      }
    },
  );
}
