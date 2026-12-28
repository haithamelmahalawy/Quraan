import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/page_link.dart';

void main() {
  test('a printed page\'s code keeps its page and readers', () {
    final link = PageLink.of(3, ['warsh', 'hafs', 'susi']);
    expect(
      link,
      'https://haithamelmahalawy.github.io/Quraan/?p=3&c=${(1 | 4 | 64).toRadixString(36)}',
    );
    final back = PageLink.parse(link)!;
    expect(back.page, 3);
    expect(back.readers, ['hafs', 'warsh', 'susi']);
  });

  test('all twenty readers and Hafs in a short link', () {
    final link = PageLink.of(604, PageLink.letters);
    expect(link.length, lessThan(60));
    expect(PageLink.parse(link)!.readers, PageLink.letters);
  });

  test('a reader without a letter is named', () {
    final link = PageLink.of(5, ['hafs', 'new_one']);
    expect(PageLink.parse(link)!.readers, ['hafs', 'new_one']);
  });

  test('other links are not a page', () {
    expect(PageLink.parse(null), isNull);
    expect(PageLink.parse('https://p/3'), isNull);
    expect(PageLink.parse('khudh://p/700'), isNull);
    expect(PageLink.parse('khudh://p/x'), isNull);
    expect(PageLink.parse('https://example.com/?p=3'), isNull);
  });

  test('the web page opens the app by its own link', () {
    final back = PageLink.parse('khudh://p/12?c=3')!;
    expect(back.page, 12);
    expect(back.readers, ['hafs', 'qalun']);
  });
}
