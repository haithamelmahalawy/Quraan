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

  /// The app's own share sheet: the apps that take a PDF, WhatsApp,
  /// Telegram and Facebook first, then «المزيد» for the system's list,
  /// which showed nothing on some devices (the user, 2026-12-03).
  Future<void> _share() async {
    final targets = await PdfExport.shareTargets();
    if (!mounted) return;
    // None listed (iOS, which lists no apps): the system's own sheet at once,
    // WhatsApp, Telegram and the rest in it (the user, 2026-12-03).
    if (targets.isEmpty) {
      final failed = await PdfExport.share(widget.file, widget.title);
      if (failed != null && mounted) _tell(failed);
      return;
    }
    final chosen = await showModalBottomSheet<_Choice>(
      context: context,
      backgroundColor: MushafColors.paper,
      isScrollControlled: true,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'مشاركة الملف عبر',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                Flexible(
                  child: GridView.extent(
                    key: const ValueKey('pdf-share-sheet'),
                    shrinkWrap: true,
                    maxCrossAxisExtent: 96,
                    childAspectRatio: 0.85,
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                    children: [
                      for (final t in targets)
                        _tile(
                          context,
                          key: ValueKey('pdf-share-${t.app}/${t.activity}'),
                          icon: t.icon == null
                              ? Icon(
                                  Icons.apps,
                                  size: 44,
                                  color: MushafColors.green,
                                )
                              : Image.memory(t.icon!, width: 44, height: 44),
                          label: t.label,
                          choice: _Choice(t),
                        ),
                      _tile(
                        context,
                        key: const ValueKey('pdf-share-more'),
                        icon: Icon(
                          Icons.more_horiz,
                          size: 44,
                          color: MushafColors.green,
                        ),
                        label: 'المزيد',
                        choice: const _Choice(null),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    final failed = await PdfExport.share(
      widget.file,
      widget.title,
      to: chosen.target,
    );
    if (failed != null && mounted) _tell(failed);
  }

  Widget _tile(
    BuildContext context, {
    required Key key,
    required Widget icon,
    required String label,
    required _Choice choice,
  }) => InkWell(
    key: key,
    borderRadius: BorderRadius.circular(12),
    onTap: () => Navigator.of(context).pop(choice),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        icon,
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    ),
  );

  Future<void> _save() async {
    final (at, failed) = await PdfExport.save(widget.file);
    if (!mounted) return;
    // iOS keeps it by the system's sheet, «حفظ في الملفات» in it.
    _tell(
      failed ??
          (Platform.isIOS
              ? 'اختر «حفظ في الملفات» من القائمة'
              : 'حُفظ الملف في: $at'),
    );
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

/// The share sheet's choice: an app, or the system's list (null).
class _Choice {
  const _Choice(this.target);
  final ShareTarget? target;
}
