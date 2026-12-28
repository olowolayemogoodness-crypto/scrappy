import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../app.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/courses.dart';
import '../data/models/pdf_doc.dart';
import 'common.dart';

class PdfTile extends StatelessWidget {
  const PdfTile({super.key, required this.doc, required this.onTap, required this.onMenu, this.onMoveTo, this.showCourse = false});
  final PdfDoc doc;
  final VoidCallback onTap, onMenu;
  final void Function(String course)? onMoveTo;
  final bool showCourse;

  @override
  Widget build(BuildContext context) {
    final color = courseColor(doc.course);
    final unsorted = doc.course.isEmpty;
    final m = RegExp(r'Maybe ([A-Z]{3,4} ?\d{3})\?').firstMatch(doc.reason);
    final suggestion = m != null && courseByCode(m.group(1)!) != null ? m.group(1) : null;
    final how = switch (doc.sortedBy) {
      'name' => 'Sorted by course code',
      'keywords' => 'Sorted by topics',
      'ai' => 'Sorted by AI',
      _ => '',
    };
    final sub = [if (doc.pages > 0) plural(doc.pages, 'page'), when(doc.added), if (how.isNotEmpty) how].join('  ·  ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CardBox(
        radius: 16,
        onTap: onTap,
        onLongPress: onMenu,
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(8), child: PdfThumb(file: context.lib.store.pdfFile(doc), color: color)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(children: [
                      if (doc.pinned) WidgetSpan(child: Padding(padding: const EdgeInsets.only(right: 4), child: Icon(Icons.push_pin, size: 14, color: context.cs.primary))),
                      TextSpan(text: doc.name),
                    ]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  if (showCourse) Padding(padding: const EdgeInsets.only(top: 4), child: CourseBadge(doc.course)),
                  const SizedBox(height: 4),
                  Text(sub, style: TextStyle(fontSize: 12, color: context.muted)),
                  if (unsorted && doc.reason.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(doc.reason, style: const TextStyle(fontSize: 12, color: Color(0xFFB45309))),
                    ),
                  if (unsorted && suggestion != null && onMoveTo != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: FilledButton.tonalIcon(
                        onPressed: () => onMoveTo!(suggestion),
                        icon: const Icon(Icons.drive_file_move_outline, size: 18),
                        label: Text('Move to $suggestion'),
                        style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(onPressed: onMenu, icon: const Icon(Icons.more_vert), tooltip: 'More'),
          ],
        ),
      ),
    );
  }
}

class PdfThumb extends StatelessWidget {
  const PdfThumb({super.key, required this.file, required this.color});
  final File file;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 48,
        height: 62,
        color: color.withValues(alpha: 0.08),
        child: !file.existsSync()
            ? Icon(Icons.picture_as_pdf_outlined, color: color)
            : PdfDocumentViewBuilder.file(
                file.path,
                builder: (context, document) => document == null
                    ? Icon(Icons.picture_as_pdf_outlined, color: color)
                    : PdfPageView(document: document, pageNumber: 1, alignment: Alignment.topCenter),
              ),
      );
}
