import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../ui/theme.dart';

/// «الإبلاغ عن خطأ» from the lamp's panel (the user, 2026-12-01): the whole
/// screen taken as it is, the reader's own words on the problem asked for,
/// then both sent by WhatsApp to the app's number.
class ErrorReport {
  ErrorReport._();

  /// The app's screen, wrapped round every route (main.dart), taken whole.
  static final screenKey = GlobalKey();

  /// The number the reports go to, international without the «+» or «00».
  static const phone = '96569910677';

  static const _channel = MethodChannel('qiraat/report');

  /// The screen as it is now, as a PNG; null where it cannot be taken.
  static Future<Uint8List?> capture() async {
    final box = screenKey.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary) return null;
    final ratio = ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
    final image = await box.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  }

  /// Takes the screen, asks what is wrong, and sends both, [where] (the
  /// word's surah, ayah and word) told with them.
  static Future<void> report(BuildContext context, {String? where}) async {
    // Taken first: the screen as the reader saw it, before the dialog.
    final shot = await capture();
    if (!context.mounted) return;
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _ReportDialog(shot: shot),
    );
    if (text == null || !context.mounted) return;
    final message = [
      'إبلاغ عن خطأ في مصحف القراءات',
      ?where,
      if (text.trim().isNotEmpty) text.trim(),
    ].join('\n');
    String? path;
    if (shot != null) {
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/report_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(shot);
      path = file.path;
    }
    var sent = false;
    try {
      sent =
          await _channel.invokeMethod<bool>('whatsapp', {
            'phone': phone,
            'text': message,
            'image': path,
          }) ??
          false;
    } on PlatformException {
      sent = false;
    } on MissingPluginException {
      sent = false;
    }
    if (!sent && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('تعذّر فتح واتساب. تأكد من تثبيته ثم أعد المحاولة.'),
        ),
      );
    }
  }
}

/// The reader's words on the problem, under the screen taken.
class _ReportDialog extends StatefulWidget {
  const _ReportDialog({required this.shot});

  final Uint8List? shot;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: const Text('الإبلاغ عن خطأ'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.shot case final shot?)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: MushafColors.gold),
                  ),
                  child: Image.memory(shot, fit: BoxFit.contain),
                ),
              ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('report-text'),
              controller: _text,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              textDirection: TextDirection.rtl,
              decoration: const InputDecoration(
                hintText: 'اكتب توضيح المشكلة',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'تُرسل الصورة والتوضيح عبر واتساب.',
              style: TextStyle(
                fontSize: 12,
                color: MushafColors.ink.withValues(alpha: .7),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton.icon(
          key: const ValueKey('report-send'),
          onPressed: () => Navigator.of(context).pop(_text.text),
          icon: const Icon(Icons.send),
          label: const Text('إرسال'),
        ),
      ],
    ),
  );
}
