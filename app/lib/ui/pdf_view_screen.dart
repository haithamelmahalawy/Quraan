import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/pdf_export.dart';
import 'theme.dart';

/// The PDF just made, shown in the app at once: its pages one under the
/// other, pinched to zoom, with an icon to share it (WhatsApp, mail, Drive,
/// the Files) and one to keep it in the Downloads (the user, 2026-12-02).
class PdfViewScreen extends StatefulWidget {
  const PdfViewScreen({
    super.key,
    required this.file,
    required this.title,
    required this.pictures,
  });

  final File file;
  final String title;

  /// Each page's JPEG in [file]: its start and length.
  final List<(int, int)> pictures;

  @override
  State<PdfViewScreen> createState() => _PdfViewScreenState();
}

class _PdfViewScreenState extends State<PdfViewScreen> {
  RandomAccessFile? _in;
  final _cache = <int, Future<Uint8List>>{};
  // One read at a time: the file's position is shared.
  Future<void> _reading = Future.value();

  Future<Uint8List> _page(int i) => _cache.putIfAbsent(i, () {
    final done = _reading.then((_) async {
      final f = _in ??= await widget.file.open();
      final (start, length) = widget.pictures[i];
      await f.setPosition(start);
      return f.read(length);
    });
    _reading = done.then((_) {}, onError: (_) {});
    return done;
  });

  @override
  void dispose() {
    // Closed after the read under way, if any.
    _reading.whenComplete(() => _in?.close());
    super.dispose();
  }

  void _tell(String text) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text, textDirection: TextDirection.rtl),
      duration: const Duration(seconds: 6),
    ),
  );

  Future<void> _share() async {
    final failed = await PdfExport.share(widget.file, widget.title);
    if (failed != null && mounted) _tell(failed);
  }

  Future<void> _save() async {
    final (at, failed) = await PdfExport.save(widget.file);
    if (!mounted) return;
    _tell(failed ?? 'حُفظ الملف في: $at');
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: Colors.grey.shade300,
      appBar: AppBar(
        backgroundColor: MushafColors.paper,
        title: Text(
          widget.title,
          style: const TextStyle(fontSize: 15),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            key: const ValueKey('pdf-view-share'),
            tooltip: 'مشاركة',
            icon: Icon(Icons.share, color: MushafColors.green),
            onPressed: _share,
          ),
          IconButton(
            key: const ValueKey('pdf-view-save'),
            tooltip: 'حفظ في التنزيلات',
            icon: Icon(Icons.save_alt, color: MushafColors.green),
            onPressed: _save,
          ),
        ],
      ),
      body: InteractiveViewer(
        maxScale: 4,
        child: ListView.builder(
          key: const ValueKey('pdf-view-pages'),
          padding: const EdgeInsets.all(8),
          itemCount: widget.pictures.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FutureBuilder<Uint8List>(
              future: _page(i),
              builder: (context, snap) => snap.hasData
                  ? Image.memory(snap.data!, gaplessPlayback: true)
                  : const AspectRatio(
                      aspectRatio: 1 / 1.75,
                      child: ColoredBox(color: Colors.white),
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}
