import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// «هُزُوٗا» a farsh for every reader, out of the ibdal and the added hamza:
/// «بالهمز», Hamza's and Khalaf's «بإسكان الزاي وبالهمز»; Hamza's stop on it
/// kept in its chapter (the user, 2026-12-02).
void main() {
  final quran =
      jsonDecode(File('assets/data/quran.json').readAsStringSync()) as Map;
  final places = {
    for (final a in (quran['ayahs'] as List).cast<List>())
      for (final (i, w) in '${a[4]}'.split(' ').indexed)
        if (w.startsWith('هُزُو')) '${a[0]}:${a[1]}:$i',
  };
  List<List> rowsOf(String id) =>
      ((jsonDecode(File('assets/data/qiraat/$id.json').readAsStringSync())
                  as Map)['variants']
              as List)
          .cast<List>()
          .where((v) => places.contains('${v[0]}:${v[1]}:${v[2]}'))
          .toList();

  test('its eleven places', () => expect(places, hasLength(11)));
  for (final f in Directory(
    'assets/data/qiraat',
  ).listSync().whereType<File>()) {
    if (!f.path.endsWith('.json')) continue;
    final id = f.uri.pathSegments.last.replaceAll('.json', '');
    final rows = rowsOf(id);
    if (rows.isEmpty) continue;
    test(id, () {
      final hamza = const {
        'khalaf_hamzah',
        'khallad',
        'idris',
        'ishaq',
      }.contains(id);
      final farsh = rows.where((v) => '${v[4]}'.contains('ؤ') && v[5] == 'f');
      expect(farsh, hasLength(11));
      for (final v in farsh) {
        expect(v[6], hamza ? 'بإسكان الزاي وبالهمز' : 'بالهمز');
      }
      expect(
        rows.where(
          (v) =>
              v.length > 7 &&
              const {'hamza_zaida', 'ibdal_single'}.contains(v[7]),
        ),
        isEmpty,
      );
    });
  }

  test('Hamza\'s stop on it kept, both narrators', () {
    for (final id in ['khalaf_hamzah', 'khallad']) {
      expect(
        rowsOf(id).where((v) => v.length > 7 && v[7] == 'hisham_waqf'),
        hasLength(11),
        reason: id,
      );
    }
  });
}
