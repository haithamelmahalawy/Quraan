import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:qiraat_mushaf/data/page_link.dart';
import 'package:qiraat_mushaf/services/page_scanner.dart';
import 'package:qiraat_mushaf/services/qr_frame.dart';
import 'package:qr/qr.dart';

/// [text]'s code drawn [scale] pixels a square on white, with a margin.
Int8List _drawn(String text, int scale, int margin, int size) {
  final qr = QrImage(
    QrCode.fromData(data: text, errorCorrectLevel: QrErrorCorrectLevel.M),
  );
  final grey = Int8List(size * size)..fillRange(0, size * size, -1);
  for (var y = 0; y < qr.moduleCount; y++) {
    for (var x = 0; x < qr.moduleCount; x++) {
      if (!qr.isDark(y, x)) continue;
      for (var dy = 0; dy < scale; dy++) {
        for (var dx = 0; dx < scale; dx++) {
          grey[(margin + y * scale + dy) * size + margin + x * scale + dx] = 0;
        }
      }
    }
  }
  return grey;
}

void main() {
  final link = PageLink.of(14, PageLink.letters);

  test('a printed page\'s code is read from a grey picture', () {
    final grey = _drawn(link, 6, 60, 400);
    expect(readQrGrey(grey, 400, 400), link);
    expect(PageLink.parse(readQrGrey(grey, 400, 400))!.page, 14);
  });

  test('and from a camera frame, its luminance plane', () {
    const size = 1200;
    final grey = _drawn(link, 12, 300, size);
    final frame = Frame.raw(
      width: size,
      height: size,
      bytesPerRow: size,
      rotation: 90,
      bgra: false,
      bytes: Uint8List.view(grey.buffer),
    );
    expect(readQr(frame), link);
  });

  test('a frame with no code reads nothing', () {
    final frame = Frame.raw(
      width: 300,
      height: 200,
      bytesPerRow: 300,
      rotation: 0,
      bgra: false,
      bytes: Uint8List(300 * 200)..fillRange(0, 300 * 200, 200),
    );
    expect(readQr(frame), isNull);
  });
}
