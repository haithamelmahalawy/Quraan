/// The link a printed page's code holds (the user, 2026-12-28):
/// «https://haithamelmahalawy.github.io/Quraan/?p=3&c=5», page 3 of the
/// Madinah mushaf with the readers it was printed with, one bit each of a
/// number in base 36, short so the code's squares are big enough to scan on
/// paper. A web address, as
/// every camera opens one; its page opens the app by «khudh://p/3?c=5».
class PageLink {
  const PageLink(this.page, this.readers);

  /// The app's own links' scheme, the web page's way into the app.
  static const scheme = 'khudh';

  /// The web page the code opens.
  static const web = 'https://haithamelmahalawy.github.io/Quraan/';

  /// Each reader's bit, in this order for good: new readers only added at the
  /// end, so every printed code keeps opening its readers.
  static const letters = [
    'hafs', 'qalun', 'warsh', 'bazzi', 'qunbul', 'duri_abuamr', 'susi', //
    'hisham', 'ibn_dhakwan', 'shubah', 'khalaf_hamzah', 'khallad',
    'abul_harith', 'duri_kisai', 'ibn_wardan', 'ibn_jammaz', 'ruways', 'rawh',
    'ishaq', 'idris',
  ];

  final int page;
  final List<String> readers;

  /// The link of [page] with [readers]: their bits, or their names where one
  /// has no bit.
  static String of(int page, Iterable<String> readers) {
    final sorted = readers.toSet().toList()..sort();
    if (sorted.every(letters.contains)) {
      final code = sorted
          .fold(0, (bits, r) => bits | 1 << letters.indexOf(r))
          .toRadixString(36);
      return '$web?p=$page&c=$code';
    }
    return '$web?p=$page&r=${sorted.join(',')}';
  }

  /// [link] read, or null where it is not a page's.
  static PageLink? parse(String? link) {
    final uri = link == null ? null : Uri.tryParse(link);
    if (uri == null) return null;
    final String? number;
    if (uri.scheme == scheme && uri.host == 'p') {
      number = uri.pathSegments.length == 1 ? uri.pathSegments.single : null;
    } else if (link!.startsWith(web)) {
      number = uri.queryParameters['p'];
    } else {
      return null;
    }
    final page = number == null ? null : int.tryParse(number);
    if (page == null || page < 1 || page > 604) return null;
    final bits = int.tryParse(uri.queryParameters['c'] ?? '', radix: 36) ?? 0;
    final readers = <String>[
      for (var i = 0; i < letters.length; i++)
        if (bits & 1 << i != 0) letters[i],
      ...(uri.queryParameters['r'] ?? '').split(',').where((r) => r.isNotEmpty),
    ];
    return PageLink(page, readers);
  }
}
