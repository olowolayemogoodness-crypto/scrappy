import 'package:flutter/material.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/courses.dart';
import '../widgets/common.dart';
import '../widgets/note_card.dart';
import '../widgets/pdf_tile.dart';
import 'actions.dart';
import 'deck_page.dart';

class CoursePage extends StatefulWidget {
  const CoursePage({super.key, required this.course});
  final String course;

  @override
  State<CoursePage> createState() => _CoursePageState();
}

class _CoursePageState extends State<CoursePage> {
  String? tag;

  @override
  Widget build(BuildContext context) {
    final lib = context.lib;
    final course = widget.course;
    return ListenableBuilder(
      listenable: lib,
      builder: (context, _) {
        final c = courseByCode(course);
        final allNotes = lib.notesIn(course);
        final tags = {for (final n in allNotes) ...n.tags}.toList()..sort();
        if (tag != null && !tags.contains(tag)) tag = null;
        final notes = tag == null ? allNotes : allNotes.where((n) => n.tags.contains(tag)).toList();
        final pdfs = lib.pdfsIn(course);
        final due = lib.dueIn(course);
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(courseLabel(course), style: TextStyle(fontWeight: FontWeight.w900, color: courseColor(course))),
                if (c != null) Text(c.title, style: TextStyle(fontSize: 13, color: context.muted)),
              ],
            ),
            actions: [
              if (course.isEmpty && pdfs.isNotEmpty)
                TextButton.icon(
                  onPressed: lib.sorting > 0 ? null : () => sortPdfs(context, pdfs),
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: Text(lib.sorting > 0 ? 'Sorting…' : 'Sort PDFs'),
                ),
              IconButton(
                tooltip: 'Flashcards',
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DeckPage(course: course))),
                icon: Badge(isLabelVisible: due > 0, label: Text('$due'), child: const Icon(Icons.style_outlined)),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(onPressed: () => showAddSheet(context, course), icon: const Icon(Icons.add), label: const Text('Add')),
          body: allNotes.isEmpty && pdfs.isEmpty
              ? EmptyState(
                  title: course.isEmpty ? 'All sorted' : 'Nothing here yet',
                  body: course.isEmpty ? 'Notes and PDFs that are not in a course show up here.' : 'Tap Add to write a note or add a PDF.',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                  children: [
                    if (tags.isNotEmpty) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(label: const Text('All notes'), selected: tag == null, onSelected: (_) => setState(() => tag = null)),
                          for (final t in tags) ChoiceChip(label: Text('#$t'), selected: tag == t, onSelected: (_) => setState(() => tag = tag == t ? null : t)),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (notes.isNotEmpty) ...[
                      SectionLabel('Handwritten notes', count: notes.length),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 240,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.8,
                        ),
                        itemCount: notes.length,
                        itemBuilder: (context, i) => NoteCard(note: notes[i], onTap: () => openNote(context, notes[i]), onMenu: () => noteMenu(context, notes[i])),
                      ),
                      const SizedBox(height: 20),
                    ],
                    if (pdfs.isNotEmpty) ...[
                      SectionLabel('PDFs', count: pdfs.length),
                      for (final d in pdfs)
                        PdfTile(
                          doc: d,
                          onTap: () => openPdf(context, d),
                          onMenu: () => pdfMenu(context, d),
                          onMoveTo: (to) => lib.movePdf(d, to),
                        ),
                    ],
                  ],
                ),
        );
      },
    );
  }
}
