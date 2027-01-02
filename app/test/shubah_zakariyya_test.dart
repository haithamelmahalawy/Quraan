import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/variant_repository.dart';

/// Shu'bah's «زكرياء», its seven places: a farsh in the hamesh, never under
/// «زيادة الهمزة» in the usul (the user, 2026-12-23; in the usul from
/// 2026-11-13).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Shubah reads Zakariyya with the added hamza as a farsh', () async {
    final variants = VariantRepository({'shubah'});
    await variants.ensureLoaded(['shubah']);
    final rows = variants
        .allOf('shubah')
        .where((v) => v.text.contains('زَكَرِي'))
        .toList();
    expect(
      [for (final v in rows) '${v.surah}:${v.ayah}:${v.word}'],
      ['3:37:8', '3:37:12', '3:38:2', '6:85:0', '19:2:4', '19:7:0', '21:89:0'],
    );
    for (final v in rows) {
      expect(v.isUsul, isFalse, reason: '${v.surah}:${v.ayah}');
      expect(
        v.description,
        v.text.contains('ءَ')
            ? 'بزيادة الهمزة وفتحها مع المد'
            : 'بزيادة الهمزة وضمها مع المد',
      );
    }
  });

  // «ٱئۡتُونِي» twice in 18:96, its hamza on a nabra (the user, 2026-11-24),
  // both in the hamesh alike, the first drawn without the madd (2026-11-13).
  test('Shubah reads both of 18:96 in the hamesh', () async {
    final variants = VariantRepository({'shubah'});
    await variants.ensureLoaded(['shubah']);
    final rows = variants
        .allOf('shubah')
        .where(
          (v) => v.surah == 18 && v.ayah == 96 && v.text.contains('تُونِي'),
        )
        .toList();
    expect([for (final v in rows) v.word], [0, 15]);
    for (final v in rows) {
      expect(v.isUsul, isFalse, reason: '${v.word}');
      expect(v.description, rows.first.description);
    }
    expect(rows.first.text, 'ٱئۡتُونِي');
    expect(rows.first.description, 'بإسكان الهمزة وحذف الألف');
  });
}
