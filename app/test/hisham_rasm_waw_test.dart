import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/waqf_hamza.dart';
import 'package:qiraat_mushaf/ui/mushaf_page.dart';

/// A final hamza on a waw after an alif (أَبۡنَٰٓؤُاْ، جَزَٰٓؤُاْ): Hisham's
/// twelve as Hamza's, the rawm's madd «على مذهبه في مد المتصل», told as
/// «باثني عشر وجهًا: أولًا الخمس القياس (…)، ثانيًا السبع على الرسم (…)»
/// (the user, 2026-12-02).
void main() {
  List<List> rows(String id) =>
      ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                  as Map)['variants']
              as List)
          .cast<List>();

  test('the wording of the twelve', () {
    final told = numberedWays([...qiyasFive, ...rasmSevenWaw]);
    expect(told, startsWith('باثني عشر وجهًا: أولًا الخمس القياس ('));
    expect(told, contains(rawmMaddOwn));
    expect(told, contains('، ثانيًا السبع على الرسم (إبدالها واوًا مع'));
    // Any other faces numbered as before.
    expect(numberedWays(['أ', 'ب']), '1- أ؛ 2- ب');
  });

  test('Hisham and Hamza alike on the nineteen words', () {
    Map<String, List> of(String id) => {
      for (final v in rows(id))
        if (v.length > 8 &&
            v[7] == 'hisham_waqf' &&
            '${v[6]}'.contains('باثني عشر'))
          '${v[0]}:${v[1]}:${v[2]}': [
            for (final w in (v[8] as Map)['ways'] as List) rawmMaddShared('$w'),
          ],
    };
    final hisham = of('hisham');
    expect(hisham, hasLength(19));
    for (final id in ['khalaf_hamzah', 'khallad']) {
      final hamza = of(id);
      expect(hamza.keys.toSet(), hisham.keys.toSet(), reason: id);
      for (final k in hisham.keys) {
        // بُرَءَٰٓؤُاْ: Hamza's first hamza told before the twelve.
        if (k == '60:4:13') continue;
        expect(hamza[k], hisham[k], reason: '$id $k');
      }
    }
    expect(hisham['5:18:4'], [...qiyasFive, ...rasmSevenWaw]);
  });
}
