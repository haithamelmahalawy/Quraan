import 'dart:typed_data';

import 'package:zxing2/qrcode.dart';

import 'page_scanner.dart';

/// The text of a QR code in [frame], or null where none is read: the printed
/// page's code, read by the app's own camera (the user, 2026-12-28).
///
/// Its luminance halved where the frame is large, for speed; the code's
/// squares are large enough on paper for that.
String? readQr(Frame frame) {
  final step = frame.width > 1600 ? 2 : 1;
  final width = frame.width ~/ step, height = frame.height ~/ step;
  final grey = Int8List(width * height);
  final bytes = frame.bytes;
  for (var y = 0; y < height; y++) {
    final row = y * step * frame.bytesPerRow;
    for (var x = 0; x < width; x++) {
      final int value;
      if (frame.bgra) {
        final at = row + x * step * 4;
        if (at + 2 >= bytes.length) continue;
        value =
            (bytes[at + 2] * 77 + bytes[at + 1] * 150 + bytes[at] * 29) >> 8;
      } else {
        final at = row + x * step;
        if (at >= bytes.length) continue;
        value = bytes[at];
      }
      grey[y * width + x] = value;
    }
  }
  return readQrGrey(grey, width, height);
}

/// [readQr] on a grey picture, a byte a pixel.
String? readQrGrey(Int8List grey, int width, int height) {
  try {
    return QRCodeReader()
        .decode(BinaryBitmap(HybridBinarizer(_Grey(grey, width, height))))
        .text;
  } on ReaderException {
    return null;
  } catch (_) {
    return null;
  }
}

class _Grey extends LuminanceSource {
  _Grey(this._pixels, super.width, super.height);

  final Int8List _pixels;

  @override
  Int8List getRow(int y, Int8List? row) {
    final out = row != null && row.length >= width ? row : Int8List(width);
    out.setRange(0, width, _pixels, y * width);
    return out;
  }

  @override
  Int8List getMatrix() => _pixels;
}
