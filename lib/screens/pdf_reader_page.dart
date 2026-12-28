import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/courses.dart';
import '../data/models/pdf_doc.dart';

class PdfReaderPage extends StatefulWidget {
  const PdfReaderPage({super.key, required this.doc});
  final PdfDoc doc;

  @override
  State<PdfReaderPage> createState() => _PdfReaderPageState();
}

class _PdfReaderPageState extends State<PdfReaderPage> {
  final ctl = PdfViewerController();
  int page = 1, total = 0;

  @override
  Widget build(BuildContext context) {
    final bg = context.isDark ? const Color(0xFF0C0A09) : const Color(0xFFE7E5E4);
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.doc.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            Text(
              '${courseLabel(widget.doc.course)}${total > 0 ? '  ·  page $page of $total' : ''}',
              style: TextStyle(fontSize: 12, color: context.muted),
            ),
          ],
        ),
      ),
      body: PdfViewer.file(
        context.lib.store.pdfFile(widget.doc).path,
        controller: ctl,
        params: PdfViewerParams(
          backgroundColor: bg,
          margin: 12,
          onViewerReady: (doc, _) => setState(() => total = doc.pages.length),
          onPageChanged: (p) {
            if (p != null) setState(() => page = p);
          },
          viewerOverlayBuilder: (context, size, handle) => [
            PdfViewerScrollThumb(
              controller: ctl,
              orientation: ScrollbarOrientation.right,
              thumbSize: const Size(44, 28),
              thumbBuilder: (context, size, p, ctl) => Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                ),
                alignment: Alignment.center,
                child: Text('${p ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
