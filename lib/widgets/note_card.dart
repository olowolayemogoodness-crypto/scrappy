import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/models/note.dart';
import 'common.dart';

class NoteCard extends StatelessWidget {
  const NoteCard({super.key, required this.note, required this.onTap, required this.onMenu, this.showCourse = false});
  final Note note;
  final VoidCallback onTap, onMenu;
  final bool showCourse;

  @override
  Widget build(BuildContext context) => CardBox(
        onTap: onTap,
        onLongPress: onMenu,
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text.rich(
                      TextSpan(children: [
                        if (note.pinned) WidgetSpan(child: Padding(padding: const EdgeInsets.only(right: 4), child: Icon(Icons.push_pin, size: 15, color: context.cs.primary))),
                        TextSpan(text: note.name),
                      ]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                ),
                IconButton(onPressed: onMenu, icon: const Icon(Icons.more_vert, size: 20), visualDensity: VisualDensity.compact, tooltip: 'More'),
              ],
            ),
            if (showCourse) Padding(padding: const EdgeInsets.only(top: 2, bottom: 2), child: CourseBadge(note.course)),
            const SizedBox(height: 4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  note.preview.isEmpty ? plural(note.items.length, 'item') : note.preview,
                  overflow: TextOverflow.fade,
                  style: GoogleFonts.getFont(note.font, fontSize: 21, color: context.cs.onSurface.withValues(alpha: 0.8)),
                ),
              ),
            ),
            if (note.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4, right: 12),
                child: Text(
                  note.tags.map((t) => '#$t').join('  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.cs.primary),
                ),
              ),
            Text(when(note.updated), style: TextStyle(fontSize: 12, color: context.muted)),
          ],
        ),
      );
}
