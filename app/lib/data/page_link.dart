/// The link a printed page's code holds (the user, 2026-12-28):
/// «khudh://p/3?c=abq», page 3 of the Madinah mushaf with the readers it was
/// printed with, a letter each, short so the code's squares are big enough
/// to scan on paper.
class PageLink {
  const PageLink(this.page, this.readers);

  /// The links' scheme.
  static const scheme = 'khudh';

  /// Each reader's letter, in this order for good: new readers only added at
  /// the end, so every printed code keeps opening its readers.
  static const letters = [
    'hafs', 'qalun', 'warsh', 'bazzi', 'qunbul', 'duri_abuamr', 'susi', //
    'hisham', 'ibn_dhakwan', 'shubah', 'khalaf_hamzah', 'khallad',
    'abul_harith', 'duri_kisai', 'ibn_wardan', 'ibn_jammaz', 'ruways', 'rawh',
    'ishaq', 'idris',
  ];

  static const _alphabet = 'abcdefghijklmnopqrstuvwxyz';

  final int page;
  final List<String> readers;

  /// The link of [page] with [readers]: their letters, or their names where
  /// one has no letter.
  static String of(int page, Iterable<String> readers) {
    final sorted = readers.toSet().toList()..sort();
    if (sorted.every(letters.contains)) {
      final code = (sorted.map(letters.indexOf).toList()..sort())
          .map((i) => _alphabet[i])
          .join();
      return '$scheme://p/$page?c=$code';
    }
    return '$scheme://p/$page?r=${sorted.join(',')}';
  }

  /// [link] read, or null where it is not a page's.
  static PageLink? parse(String? link) {
    final uri = link == null ? null : Uri.tryParse(link);
    if (uri == null || uri.scheme != scheme || uri.host != 'p') return null;
    final segments = uri.pathSegments;
    final page = segments.length == 1 ? int.tryParse(segments.single) : null;
    if (page == null || page < 1 || page > 604) return null;
    final readers = <String>[
      for (final c in (uri.queryParameters['c'] ?? '').split(''))
        if (_alphabet.indexOf(c) case final i when i >= 0 && i < letters.length)
          letters[i],
      ...(uri.queryParameters['r'] ?? '').split(',').where((r) => r.isNotEmpty),
    ];
    return PageLink(page, readers);
  }
}
