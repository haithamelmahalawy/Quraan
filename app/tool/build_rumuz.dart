// The rumuz and names in each bayt of the Shatibiyya and the Durrah:
// assets/data/rumuz.json, {"poem:n": [word indices]}, the words counted over
// the sadr then the ajz as the evidence spans count them. Run:
//   dart run tool/build_rumuz.dart
import 'dart:convert';
import 'dart:io';

import 'package:qiraat_mushaf/data/rumuz.dart';

/// Bayts reviewed by hand: their rumuz as the user and the books read them,
/// over what the rule finds.
const _reviewed = <String, List<int>>{
  // «وَعَنْدَ سِرَاطٍ وَالسِّرَاطَ لِ قُنْبُلَا»: «سراط» is the Quran's word.
  'shatibiyya:108': [3, 4, 9],
  // «بِقِيْلَ»'s ba the preposition, not Ibn Wardan's (the user, 2026-12-08).
  'durrah:63': [9, 10, 11],
  // «وَلِلْمَكِّيِّ عَكْسٌ تَحَوَّلَا»: the Makki named, «عكس» and «تحولا» no ramz
  // (the user, 2026-12-08).
  'shatibiyya:452': [5],
  // «وَفي الرُّومِ صِفْ عَنْ خُلْفِ فَصْلٍ»: Shu'ba, Hafs by khulf, Hamza; «خلف»
  // the khulf, not Khalaf (the user, 2026-12-09).
  'shatibiyya:723': [2, 3, 5, 12, 13],
  // «وَتَأْمُرُهُمْ تَلَا»: «له» Abu 'Amr's of 453's «حَلَا», «تلا» no ramz; the
  // Durrah's «اتْلُ ... أَتِمَّ حُمْ ... فِدًا»: «بارئ» and «باب» the words, not
  // rumuz (the user, 2026-12-09).
  'shatibiyya:454': [],
  'durrah:66': [1, 5, 6, 8],
  // «عَنِ الْدُّورِيِّ مُخْتَلِساً جَلَا»: al-Duri named, «جلا» no ramz (the
  // user, 2026-12-09).
  'shatibiyya:455': [6],
  // «وَبَعْدُ كَمْ نَمَا»: Ibn 'Amir's kaf and 'Asim's nun; «صُحْبَةٌ» of
  // «يَسْتَبِينَ» (the user, 2026-12-09).
  'shatibiyya:641': [2, 3, 5, 6, 8],
  // «وَأَنْجَيْتَ لِلْكُوفِيِّ أَنْجَى تَحَوَّلَا»، «يُثَقِّلُ مَعْهُمُ هِشَامٌ وَشَامٍ»: the
  // Kufis, Hisham and the Shami named; «أنجى»، «تحولا»، «معهم» no rumuz (the
  // user, 2026-12-09).
  'shatibiyya:644': [5, 7],
  'shatibiyya:645': [5, 6],
  // «مَنْ لَهُ بِخُلْفٍ أَتَى»: Ibn Dhakwan, Hisham by khulf, Nafi'; «بخلف» the
  // khulf, not Khalaf (the user, 2026-12-09).
  'shatibiyya:650': [5, 6, 8],
  // «وَمَا بَعْدَ هَمْزِ الْوَصْلِ إيتِ وَبَعْضُهُمْ ...» (174): Warsh's, no ramz;
  // «فَلِلْكُلِّ ذَا أَوْلَى» (193): for all, no ramz (the user, 2026-12-09).
  'shatibiyya:174': [],
  // «لِكُلِّهِمْ ... عَزْمٌ كَآدَمَ أُوهِلَا» (225): for all, no ramz.
  'shatibiyya:225': [],
  // «وَضُمَّ فِي سَنَقْتُلُ وَاكْسِرْ ضَمَّهُ مُتَثَقِّلَا» (694): «مُتَثَقِّلَا» no ramz.
  'shatibiyya:694': [4],
  // «وَفِي ارْكَبْ هُدَى بَرٍّ قَرِيبٍ بِخُلْفِهِمْ كَمَا ضاَعَ جاَ يَلْهَثْ لَهُ دَارِ
  // جُهَّلَا» (284): «بِخُلْفِهِمْ» the khulf, not Khalaf.
  'shatibiyya:284': [2, 3, 4, 6, 7, 8, 10, 11, 12],
  // «يَلْهَثَ اَظْهِرْ أُدْ وَفِي ارْكَبْ فَشَا أَلَا» (الدرة 41): «ارْكَبْ» no ramz.
  'durrah:41': [3, 4, 8, 11, 14, 15],
  // «وَفي يُونُسٍ وَالطَّوْلِ حَامِيهِ ظَلَّلَا» (661): «يُونُسٍ» a sura, no ramz.
  'shatibiyya:661': [5, 9, 10],
  // «فَبِالْهَاءِ قِفْ حَقَّا رِضًى» (378): «حَقَّا» and «رِضًى» alone.
  'shatibiyya:378': [7, 8],
  // «وَلِنَافِعٍ لَدَى يُونُسٍ آلانَ بِالنَّقْلِ نُقِّلَا» (229): Nafi' by name.
  'shatibiyya:229': [3, 4],
  'shatibiyya:193': [],
};

void main() {
  final poems =
      jsonDecode(File('assets/data/manzumat.json').readAsStringSync()) as Map;
  final quranJson =
      jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
  final quran = {
    for (final a in quranJson['ayahs'] as List)
      for (final w in (a[4] as String).split(' '))
        if (quranBare(w).length > 1) quranBare(w),
  };
  final spans = jsonDecode(
    File('assets/data/evidence_spans.json').readAsStringSync(),
  ) as Map;
  final out = <String, List<int>>{};
  for (final poem in ['shatibiyya', 'durrah']) {
    for (final b in poems[poem] as List) {
      final words = [
        for (final half in [b[2] as String, b[3] as String])
          for (final w in half.split(' '))
            if (w.isNotEmpty) w,
      ];
      final key = '$poem:${b[0]}';
      final found =
          _reviewed[key] ??
          (findRumuz(
            words,
            durrah: poem == 'durrah',
            quran: quran,
            bounds: {
              for (final e in spans[key] as List? ?? const [])
                if ((e as Map)['s'] case [final int a, final int b]) ...[a, b],
            },
          ).toList()..sort());
      if (found.isNotEmpty) out[key] = found;
    }
  }
  File('assets/data/rumuz.json').writeAsStringSync(jsonEncode(out));
  stdout.writeln('${out.length} bayts with rumuz');
}
