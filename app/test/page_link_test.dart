import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/page_link.dart';

void main() {
  test('a printed page\'s code keeps its page and readers', () {
    final link = PageLink.of(3, ['warsh', 'hafs', 'susi']);
    expect(link, 'khudh://p/3?c=acg');
    final back = PageLink.parse(link)!;
    expect(back.page, 3);
    expect(back.readers, ['hafs', 'warsh', 'susi']);
  });

  test('all twenty readers and Hafs in a short link', () {
    final link = PageLink.of(604, PageLink.letters);
    expect(link.length, lessThan(40));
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
  });
}
