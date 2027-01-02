import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../data/mutashabihat_repository.dart';
import '../data/quran_repository.dart';
import '../data/variant_repository.dart';
import '../models/qiraat_catalog.dart';
import '../state/reader_settings.dart';
import '../ui/mushaf_decor.dart';
import '../ui/mushaf_page.dart';
import '../ui/theme.dart';
import 'qcf_fonts.dart';
import '../ui/pdf_view_screen.dart';

/// An app on the device that takes the PDF, as the share sheet shows it.
class ShareTarget {
  const ShareTarget({
    required this.app,
    required this.activity,
    required this.label,
    this.icon,
  });

  /// The app's package and the activity that takes the file.
  final String app, activity;
  final String label;

  /// Its icon, a PNG; null where it could not be drawn.
  final Uint8List? icon;

  /// The apps shown first, in this order (the user, 2026-12-03: «واتس او
  /// فيس او ... تليجرام»).
  static const first = [
    'com.whatsapp',
    'com.whatsapp.w4b',
    'org.telegram',
    'org.thunderdog.challegram',
    'com.facebook.orca',
    'com.facebook.katana',
    'com.facebook.lite',
    'com.google.android.gm',
    'com.google.android.apps.docs',
  ];
}

/// What is exported: the page in sight, its surah, or the whole mushaf.
enum PdfScope { page, surah, mushaf }

/// The sizes of the notes tried, printed small, largest first: a page of
/// few notes in a large hand, a full one in a small (the user, 2026-12-18).
const printScales = [
  // A step a twentieth smaller each, the sheet filled close to its foot
  // (the user, 2026-12-19: «يرجي استغلال المساحات ويرجي تكبير الخط»).
  1.5, 1.43, 1.35, 1.29, 1.22, 1.16, 1.1, 1.05, 1.0, 0.95, //
  0.9, 0.86, 0.81, 0.77, 0.74, 0.7, 0.66, 0.63, 0.6, 0.57, //
  0.54, 0.51, 0.49, 0.46, 0.44, 0.42, 0.4, 0.38, 0.36, 0.34, //
  0.32, 0.3, 0.29, 0.27, 0.26, 0.25,
];

/// The largest size of the notes printed.
double maxPrintScale = 0.7;

/// The largest of [printScales] that [fits], by halves: the sizes are
/// tried a few at a time, not each, then two larger; the smallest where
/// none does.
Future<double> fitScale(Future<bool> Function(double scale) fits) async {
  // No larger than the ten's page shows its notes, a few asls drawn no
  // bigger than «فواتح السور» there (the user, 2026-12-19: «يرجي وضع حد
  // للخط بحيث لا يكبر كثيرا»).
  final top = printScales.indexWhere((s) => s <= maxPrintScale);
  var (lo, hi) = (top, printScales.length - 1);
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    if (await fits(printScales[mid])) {
      hi = mid;
    } else {
      lo = mid + 1;
    }
  }
  // A size or two larger tried too: one more farsh beside the page may
  // leave less below it, the sheet filled the more (the user, 2026-12-19).
  var best = lo;
  for (var up = lo - 1; up >= top && up >= lo - 5; up--) {
    if (await fits(printScales[up])) best = up;
  }
  // Between it and the size above, a little larger while it fits: any room
  // left used, the type larger (the user, 2026-12-31: «يرجي استغلال اي
  // مساحة بتكبير خط الكلام»).
  if (best > top) {
    final above = printScales[best - 1], at = printScales[best];
    for (var sc = above - 0.005; sc > at + 1e-9; sc -= 0.005) {
      final tried = double.parse(sc.toStringAsFixed(3));
      if (await fits(tried)) return tried;
    }
  }
  return printScales[best];
}

/// The pictures of the sheets four times the page's size, about 190 dots
/// to the inch on A4 (the user, 2026-12-18: «جودة عالية»).
const printRatio = 4.0;

/// A4's height by its width.
const a4 = 297 / 210;

/// [rgba] of [w] by [h] cut into A4 sheets, the last filled out with the
/// paper's colour.
List<(Uint8List, int)> a4Sheets(Uint8List rgba, int w, int h) {
  final sh = (w * printSheetRatio).round();
  final sheets = <(Uint8List, int)>[];
  for (var top = 0; top < h; top += sh) {
    final sheet = Uint8List(w * sh * 4);
    final rows = math.min(sh, h - top);
    sheet.setRange(0, rows * w * 4, rgba, top * w * 4);
    final paper = MushafColors.printPaper;
    for (var i = rows * w * 4; i < sheet.length; i += 4) {
      sheet[i] = (paper.r * 255).round();
      sheet[i + 1] = (paper.g * 255).round();
      sheet[i + 2] = (paper.b * 255).round();
      sheet[i + 3] = 255;
    }
    sheets.add((sheet, sh));
  }
  return sheets;
}

/// A sheet of [w] by [h] of the paper alone.
Uint8List _blank(int w, int h) {
  final sheet = Uint8List(w * h * 4);
  final paper = MushafColors.printPaper;
  for (var i = 0; i < sheet.length; i += 4) {
    sheet[i] = (paper.r * 255).round();
    sheet[i + 1] = (paper.g * 255).round();
    sheet[i + 2] = (paper.b * 255).round();
    sheet[i + 3] = 255;
  }
  return sheet;
}

/// [boundary] on A4 sheets at twice its size, each sheet taken as a picture
/// of its own, never one taller than a sheet; the last filled out with the
/// paper's colour.
Future<List<(Uint8List, int, int)>> sheetsOf(
  RenderRepaintBoundary boundary, {
  double pixelRatio = printRatio,
}) async {
  // What RenderRepaintBoundary.toImage takes, a part of it at a time.
  // ignore: invalid_use_of_protected_member
  final layer = boundary.layer! as OffsetLayer;
  final size = boundary.size;
  // As OffsetLayer.toImage makes it: the size by the ratio, rounded up.
  final w = (size.width * pixelRatio).ceil();
  final sh = (w * printSheetRatio).round();
  final step = sh / pixelRatio;
  final sheets = <(Uint8List, int, int)>[];
  // Less than two points left over: within the sheet's rounding, no sheet
  // of its own.
  for (var top = 0.0; top < size.height - 2; top += step) {
    final rect = Rect.fromLTWH(
      0,
      top,
      size.width,
      math.min(step, size.height - top),
    );
    final picture = await layer.toImage(rect, pixelRatio: pixelRatio);
    final raw = await picture.toByteData(format: ui.ImageByteFormat.rawRgba);
    final (pw, ph) = (picture.width, picture.height);
    picture.dispose();
    if (raw == null || pw != w) continue;
    final (sheet, _) = a4Sheets(
      raw.buffer.asUint8List(),
      w,
      math.min(ph, sh),
    ).first;
    sheets.add((sheet, w, sh));
  }
  return sheets;
}

/// A PDF of the mushaf as it is shown: the riwaya shown in place of Hafs and
/// the hamesh of the riwayat chosen, its usul below each page (the user,
/// 2026-12-02). Each page is drawn off the screen as the reader draws it,
/// taken as a picture and written at once, so the whole mushaf fits.
class PdfExport {
  PdfExport._();

  static const _channel = MethodChannel('qiraat/report');

  /// The pages of [scope] around [page].
  static List<int> pagesOf(QuranRepository quran, int page, PdfScope scope) {
    switch (scope) {
      case PdfScope.page:
        return [page];
      case PdfScope.surah:
        final surah = quran.page(page).first.surah;
        return [
          for (var p = quran.firstPage; p <= quran.lastPage; p++)
            if (quran.page(p).any((a) => a.surah == surah)) p,
        ];
      case PdfScope.mushaf:
        return [for (var p = quran.firstPage; p <= quran.lastPage; p++) p];
    }
  }

  /// Draws [pages] into a PDF, a progress over the screen, and gives it to
  /// be shared or saved. False when cancelled or failed.
  static Future<bool> export(
    BuildContext context, {
    required List<int> pages,
    required String title,
    required QuranRepository quran,
    required VariantRepository variants,
    required MutashabihatRepository mutashabihat,
    required ReaderSettings settings,
    PrintStyle style = PrintStyle.full,
    FarshShow farsh = FarshShow.all,
  }) async {
    final overlay = Overlay.of(context, rootOverlay: true);
    final media = MediaQuery.of(context);
    // A page as tall as the phone's, upright: its hamesh beside it as read.
    // Printed small: an A4 sheet (the user, 2026-12-18).
    final size = Size(
      media.size.shortestSide,
      media.size.shortestSide *
          (style == PrintStyle.full ? 1.75 : printSheetRatio),
    );
    final done = ValueNotifier(0);
    var cancelled = false;
    final now = ValueNotifier<int?>(null);
    // Printed small: the notes' size tried, the largest that fits a sheet.
    final scale = ValueNotifier<double?>(null);
    final columns = ValueNotifier<int?>(null);
    // The usul larger till the sheets are full (the user, 2026-12-27).
    final boost = ValueNotifier<double>(1);
    final key = GlobalKey();
    // Printed small: a page on one sheet, the ten's on two facing (the
    // user, 2026-12-19: «صفحتين فقط في القراءات العشر وصفحة لكل راوي»).
    final most = style != PrintStyle.full && settings.selected.length > 6
        ? 2
        : 1;
    // Printed small: every reader's hamesh, Hafs's with them (the user,
    // 2026-12-19), the reader's own choice back after.
    final (hafsWas, farshWas) = (settings.compareHafs, settings.farshShow);
    if (style != PrintStyle.full) {
      settings
        ..compareHafs = true
        ..farshShow = farsh;
    }
    // Printed in the thin double navy frame, the fifth (the user,
    // 2027-01-02); the screen keeps its own.
    final frameWas = OrnamentFrame.printThin;
    OrnamentFrame.printThin = printFrame;
    final ruleWas = MushafColors.printRule;
    MushafColors.printRule = printRuleColor;
    final pageWas = MushafColors.printPage;
    MushafColors.printPage = const Color(0xFFFFFFFF);

    final progress = OverlayEntry(
      builder: (_) => _Progress(
        total: pages.length,
        done: done,
        onCancel: () => cancelled = true,
      ),
    );
    final drawing = OverlayEntry(
      builder: (_) => Positioned(
        left: 0,
        top: 0,
        width: size.width,
        height: size.height,
        child: IgnorePointer(
          child: MediaQuery(
            data: media.copyWith(
              size: size,
              padding: EdgeInsets.zero,
              viewPadding: EdgeInsets.zero,
              viewInsets: EdgeInsets.zero,
            ),
            child: Material(
              color: MushafColors.paper,
              child: ListenableBuilder(
                listenable: Listenable.merge([now, scale, columns, boost]),
                builder: (context, _) => now.value == null
                    ? const SizedBox()
                    : MushafPage(
                        key: ValueKey('pdf-page-${now.value}'),
                        page: now.value!,
                        quran: quran,
                        variants: variants,
                        mutashabihat: mutashabihat,
                        settings: settings,
                        onWordTap: (_, _) {},
                        showHamesh: true,
                        captureKey: key,
                        printStyle: style,
                        printScale: scale.value,
                        printColumns: columns.value,
                        printUsulBoost: boost.value,
                        qcf:
                            settings.qcfFont &&
                            quran.edition == MushafEdition.madani &&
                            QcfFonts.instance.isReady(now.value!),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(progress);
    overlay.insert(drawing, below: progress);

    final messenger = ScaffoldMessenger.maybeOf(context);
    void tell(String text, {SnackBarAction? action}) => messenger?.showSnackBar(
      SnackBar(
        content: Text(text, textDirection: TextDirection.rtl),
        duration: const Duration(seconds: 8),
        action: action,
      ),
    );
    final dir = await getTemporaryDirectory();
    final name = title.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').trim();
    final file = File('${dir.path}/$name.pdf');
    final pdf = JpegPdf(file);
    try {
      await pdf.open();
      for (final page in pages) {
        if (cancelled) break;
        if (settings.qcfFont && quran.edition == MushafEdition.madani) {
          try {
            await QcfFonts.instance.ensure([page]);
          } catch (_) {
            // Without its print font: drawn in the Hafs font.
          }
        }
        Future<void> settle() async {
          // Built, laid out and painted, its fonts in place.
          for (var i = 0; i < 3; i++) {
            await WidgetsBinding.instance.endOfFrame;
          }
          await Future<void>.delayed(const Duration(milliseconds: 60));
          await WidgetsBinding.instance.endOfFrame;
        }

        now.value = page;
        if (style != PrintStyle.full) {
          // The largest size of the notes that keeps it on one sheet; at the
          // smallest still read, on to a second.
          Future<void> drawAt(double s) async {
            scale.value = s;
            await settle();
            for (var i = 0; i < 3; i++) {
              await Future<void>.delayed(const Duration(milliseconds: 60));
              await WidgetsBinding.instance.endOfFrame;
            }
          }

          bool fits() {
            final drawn = key.currentContext?.size;
            return drawn != null && drawn.height <= most * size.height - 2;
          }

          // Measured in two columns, then tried in one.
          columns.value = null;
          boost.value = 1;
          var best = await fitScale((s) async {
            await drawAt(s);
            return fits();
          });
          if (scale.value != best) await drawAt(best);
          // Drawn afresh it may settle taller than measured: a step
          // smaller until it fits.
          while (!fits() && best > printScales.last) {
            final now = best;
            best = printScales.firstWhere(
              (s) => s < now,
              orElse: () => printScales.last,
            );
            await drawAt(best);
          }
          // The notes below in one column where it fits the sheets so; two
          // only where one runs past them (the user, 2026-12-19).
          columns.value = 1;
          await drawAt(best);
          if (!fits()) {
            columns.value = 2;
            await drawAt(best);
          }
          // The room left on the last sheet: the usul and their bayts
          // larger, step by step, while it stays on its sheets (the user,
          // 2026-12-27: «يرجي استغلالها وفرد الكلام وتكبيره»).
          // Never past the largest size: a reader alone, his notes no more
          // than a size over the mushaf's letters (the user, 2026-12-27).
          final cap = math.min(1.6, maxPrintScale / best);
          for (var b = 1.02; b <= cap + 1e-9; b += 0.02) {
            boost.value = b;
            await drawAt(best);
            if (!fits()) {
              boost.value = b - 0.02;
              await drawAt(best);
              break;
            }
          }
        }
        await settle();
        // The notes beside the small page measured, and those that do not
        // fit moved below it; the bayts of the evidence read in.
        // The rows kept off the sheets' edges and the evidence numbered in
        // the order it is read: a few frames more.
        if (style != PrintStyle.full) {
          for (var i = 0; i < 12; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            await WidgetsBinding.instance.endOfFrame;
          }
        }
        final boundary = key.currentContext?.findRenderObject();
        if (boundary is! RenderRepaintBoundary) continue;
        if (style != PrintStyle.full) {
          // Each A4 sheet taken apart: the whole of a long page (al-Baqara
          // with all the readers' evidence) in one picture passed the GPU's
          // largest and came out zoomed (the user, 2026-12-18).
          final sheets = await sheetsOf(boundary);
          for (final (sheet, w, sh) in sheets) {
            await pdf.addPage(
              await _jpegApart(sheet, w, sh),
              w,
              sh,
              margin: true,
            );
          }
          // The ten: each page a whole spread, the next on the next one.
          if (sheets.isNotEmpty) {
            final (_, w, sh) = sheets.first;
            for (var n = sheets.length; n % most != 0; n++) {
              await pdf.addPage(
                await _jpegApart(_blank(w, sh), w, sh),
                w,
                sh,
                margin: true,
              );
            }
          }
          done.value++;
          continue;
        }
        final picture = await boundary.toImage(pixelRatio: 3);
        final raw = await picture.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        final (w, h) = (picture.width, picture.height);
        picture.dispose();
        if (raw == null) continue;
        final jpeg = await _jpegApart(raw.buffer.asUint8List(), w, h);
        await pdf.addPage(jpeg, w, h);
        done.value++;
      }
      await pdf.close();
    } catch (e) {
      cancelled = true;
      tell('تعذّر إنشاء ملف PDF: $e');
    } finally {
      OrnamentFrame.printThin = frameWas;
      MushafColors.printRule = ruleWas;
      MushafColors.printPage = pageWas;
      if (style != PrintStyle.full) {
        settings
          ..compareHafs = hafsWas
          ..farshShow = farshWas;
      }
      drawing.remove();
      progress.remove();
      done.dispose();
      now.dispose();
      scale.dispose();
      columns.dispose();
    }
    final drawn = done.value;
    if (cancelled || drawn == 0) {
      if (await file.exists()) await file.delete();
      // Never silent: a page that could not be drawn is told (the user,
      // 2026-12-02: «ضغطت علي تصدير ولم يحدث شيئا»).
      if (!cancelled) tell('تعذّر رسم الصفحات، فلم يُنشأ ملف PDF');
      return false;
    }
    // Shown in the app at once, with its share and save icons (the user,
    // 2026-12-02).
    if (context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PdfViewScreen(
            file: file,
            title: title,
            pictures: [...pdf.pictures],
          ),
        ),
      );
    }
    return true;
  }

  /// The apps on the device that take a PDF, WhatsApp, Telegram, Facebook
  /// and mail first; none where they cannot be asked for.
  static Future<List<ShareTarget>> shareTargets() async {
    try {
      final found = await _channel.invokeMethod<List<Object?>>('shareTargets', {
        'mime': 'application/pdf',
      });
      final targets = [
        for (final t in found ?? const <Object?>[])
          if (t is Map)
            ShareTarget(
              app: '${t['package']}',
              activity: '${t['activity']}',
              label: '${t['label']}',
              icon: t['icon'] is Uint8List ? t['icon'] as Uint8List : null,
            ),
      ];
      int rank(ShareTarget t) {
        final i = ShareTarget.first.indexWhere((p) => t.app.startsWith(p));
        return i < 0 ? ShareTarget.first.length : i;
      }

      return targets..sort((a, b) => rank(a).compareTo(rank(b)));
    } catch (_) {
      return const [];
    }
  }

  /// [file] to [to], or to the app the reader chooses in the system's list.
  static Future<String?> share(
    File file,
    String title, {
    ShareTarget? to,
  }) async {
    try {
      await _channel.invokeMethod<bool>('share', {
        'path': file.path,
        'mime': 'application/pdf',
        'title': title,
        if (to != null) 'package': to.app,
        if (to != null) 'activity': to.activity,
      });
      return null;
    } on MissingPluginException {
      // Never silent (the user, 2026-12-03).
      return 'المشاركة غير متاحة على هذا الجهاز';
    } catch (e) {
      return 'تعذّرت مشاركة الملف: $e';
    }
  }

  /// [file] kept in «التنزيلات/مصحف القراءات»: the place, or the failure.
  static Future<(String?, String?)> save(File file) async {
    try {
      final at = await _channel.invokeMethod<String>('saveDownload', {
        'path': file.path,
        'name': file.uri.pathSegments.last,
        'mime': 'application/pdf',
      });
      return (at, null);
    } on MissingPluginException {
      return (file.path, null);
    } catch (e) {
      return (null, 'تعذّر حفظ الملف: $e');
    }
  }

  /// The file's title: the riwaya shown, the riwayat of the hamesh, and
  /// what was taken.
  static String titleOf(
    ReaderSettings settings,
    QuranRepository quran,
    int page,
    PdfScope scope,
  ) {
    final shown = settings.displayed == null
        ? 'حفص'
        : riwayaById(settings.displayed!).nameAr;
    final what = switch (scope) {
      PdfScope.page => 'صفحة $page',
      PdfScope.surah =>
        'سورة ${quran.surah(quran.page(page).first.surah).nameAr}',
      PdfScope.mushaf => 'المصحف كاملا',
    };
    return 'مصحف $shown - $what';
  }
}

/// [jpegOf] on another isolate. Its closure is built here, away from
/// [PdfExport.export], so it carries only the bytes: a closure made inside
/// export captured the whole context, the VariantRepository and its Future
/// with it, and the isolate refused it as unsendable.
Future<Uint8List> _jpegApart(Uint8List rgba, int w, int h) =>
    Isolate.run(() => jpegOf(rgba, w, h));

/// A page's picture, its RGBA bytes, as a JPEG.
@visibleForTesting
Uint8List jpegOf(Uint8List rgba, int w, int h, {int quality = 92}) =>
    img.encodeJpg(
      img.Image.fromBytes(
        width: w,
        height: h,
        bytes: rgba.buffer,
        numChannels: 4,
        order: img.ChannelOrder.rgba,
      ),
      quality: quality,
    );

/// A PDF of JPEG pages, each written as it comes, one page to a picture.
@visibleForTesting
class JpegPdf {
  JpegPdf(this.file);

  final File file;
  late final RandomAccessFile _out;
  var _offset = 0;
  final _offsets = <int, int>{};
  final _pages = <int>[];

  /// Each page's JPEG: where it starts in the file, and its length; the
  /// pages shown in the app from the file itself.
  final pictures = <(int, int)>[];
  // 1 the catalog, 2 the pages.
  var _next = 3;

  Future<void> open() async {
    _out = await file.open(mode: FileMode.write);
    await _write(latin1.encode('%PDF-1.4\n'));
    await _write([0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);
  }

  Future<void> _write(List<int> bytes) async {
    await _out.writeFrom(bytes);
    _offset += bytes.length;
  }

  Future<void> _object(int n, List<List<int>> parts, {int? picture}) async {
    _offsets[n] = _offset;
    await _write(latin1.encode('$n 0 obj\n'));
    for (var i = 0; i < parts.length; i++) {
      if (i == picture) pictures.add((_offset, parts[i].length));
      await _write(parts[i]);
    }
    await _write(latin1.encode('\nendobj\n'));
  }

  /// [margin]: the picture on an A4 sheet within 1 cm of blank paper on
  /// every edge (the user, 2026-12-27); else a page of A4's width as tall
  /// as the picture.
  Future<void> addPage(
    Uint8List jpeg,
    int w,
    int h, {
    bool margin = false,
  }) async {
    final image = _next++, content = _next++, page = _next++;
    const pw = 595.28, cm = 72 / 2.54;
    final iw = margin ? pw - 2 * cm : pw;
    final ih = iw * h / w;
    final ph = margin ? pw * a4 : ih;
    final width = pw.toStringAsFixed(2), height = ph.toStringAsFixed(2);
    final at = margin
        ? '1 0 0 1 ${cm.toStringAsFixed(2)} ${(ph - cm - ih).toStringAsFixed(2)} cm '
        : '';
    await _object(image, [
      latin1.encode(
        '<< /Type /XObject /Subtype /Image /Width $w /Height $h '
        '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode '
        '/Length ${jpeg.length} >>\nstream\n',
      ),
      jpeg,
      latin1.encode('\nendstream'),
    ], picture: 1);
    final draw =
        'q $at${iw.toStringAsFixed(2)} 0 0 ${ih.toStringAsFixed(2)} 0 0 cm /Im0 Do Q';
    await _object(content, [
      latin1.encode('<< /Length ${draw.length} >>\nstream\n$draw\nendstream'),
    ]);
    await _object(page, [
      latin1.encode(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $width $height] '
        '/Resources << /XObject << /Im0 $image 0 R >> >> '
        '/Contents $content 0 R >>',
      ),
    ]);
    _pages.add(page);
  }

  Future<void> close() async {
    await _object(1, [latin1.encode('<< /Type /Catalog /Pages 2 0 R >>')]);
    await _object(2, [
      latin1.encode(
        '<< /Type /Pages /Kids [${_pages.map((p) => '$p 0 R').join(' ')}] '
        '/Count ${_pages.length} >>',
      ),
    ]);
    final xref = _offset;
    final table = StringBuffer('xref\n0 $_next\n0000000000 65535 f \n');
    for (var n = 1; n < _next; n++) {
      table.write(
        '${(_offsets[n] ?? 0).toString().padLeft(10, '0')} 00000 n \n',
      );
    }
    table.write(
      'trailer\n<< /Size $_next /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n',
    );
    await _write(latin1.encode(table.toString()));
    await _out.close();
  }
}

/// «جارٍ إنشاء ملف PDF»: the pages done, and a way to stop.
class _Progress extends StatelessWidget {
  const _Progress({
    required this.total,
    required this.done,
    required this.onCancel,
  });

  final int total;
  final ValueNotifier<int> done;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: Material(
      color: Colors.black54,
      child: Center(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            key: const ValueKey('pdf-progress'),
            width: 280,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: MushafColors.paper,
              borderRadius: BorderRadius.circular(14),
            ),
            child: ValueListenableBuilder<int>(
              valueListenable: done,
              builder: (context, n, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'جارٍ إنشاء ملف PDF',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: MushafColors.green,
                    ),
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(value: total == 0 ? null : n / total),
                  const SizedBox(height: 8),
                  Text('الصفحة $n من $total'),
                  const SizedBox(height: 6),
                  TextButton(onPressed: onCancel, child: const Text('إلغاء')),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
