import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../data/courses.dart';
import '../data/models/note.dart';
import '../data/models/pdf_doc.dart';
import '../editor/editor_page.dart';
import '../widgets/sheets.dart';
import 'pdf_reader_page.dart';

void snack(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

String cardsMessage(int found, int added) {
  if (found == 0) return 'No questions found. Write a question ending with ? and its answer on the next line, turn both into text, then try again.';
  if (added == 0) return 'Your ${plural(found, 'flashcard')} are up to date.';
  return 'Made ${plural(added, 'new flashcard')}.';
}

Future<void> openNote(BuildContext context, Note n) async {
  final lib = context.lib;
  await Navigator.push(context, MaterialPageRoute(builder: (_) => EditorPage(note: n)));
  await lib.closeNote(n);
}

Future<void> newNote(BuildContext context, String course) => openNote(context, context.lib.newNote(course));

void openPdf(BuildContext context, PdfDoc d) => Navigator.push(context, MaterialPageRoute(builder: (_) => PdfReaderPage(doc: d)));

Future<void> addPdfs(BuildContext context, {String course = ''}) async {
  final lib = context.lib;
  final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf'], allowMultiple: true);
  if (picked.isEmpty) return;
  final added = await lib.addPdfs(picked, course: course);
  if (course.isNotEmpty || !context.mounted) return;
  await sortPdfs(context, added);
}

Future<void> sortPdfs(BuildContext context, List<PdfDoc> list) async {
  final messenger = ScaffoldMessenger.of(context);
  final r = await context.lib.sortPdfs(list);
  final placed = r.placed;
  final parts = [
    if (placed.isNotEmpty) 'Filed ${placed.length == 1 ? 'under ${placed.first}' : '${placed.length} PDFs into ${placed.toSet().join(', ')}'}',
    if (r.unsorted > 0) '${r.unsorted} left in Unsorted',
  ];
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(parts.join('  ·  '))));
}

Future<String?> _menu(BuildContext context, String title, List<(String, IconData, String, String?)> options) => showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
            for (final (key, icon, label, sub) in options)
              ListTile(
                leading: Icon(icon, color: key == 'delete' ? Colors.red : null),
                title: Text(label, style: key == 'delete' ? const TextStyle(color: Colors.red) : null),
                subtitle: sub == null ? null : Text(sub),
                onTap: () => Navigator.pop(ctx, key),
              ),
          ],
        ),
      ),
    );

Future<void> noteMenu(BuildContext context, Note n) async {
  final lib = context.lib;
  final a = await _menu(context, n.name, [
    ('pin', n.pinned ? Icons.push_pin : Icons.push_pin_outlined, n.pinned ? 'Unpin' : 'Pin to the top', null),
    ('tags', Icons.sell_outlined, 'Tags', n.tags.isEmpty ? null : n.tags.map((t) => '#$t').join('  ')),
    ('cards', Icons.style_outlined, 'Make flashcards', 'From questions that end with ?'),
    ('move', Icons.drive_file_move_outline, 'Move to a course', null),
    ('delete', Icons.delete_outline, 'Delete', null),
  ]);
  if (!context.mounted) return;
  switch (a) {
    case 'pin':
      await lib.togglePin(n);
    case 'tags':
      final tags = await editTags(context, n.tags, lib.allTags);
      if (tags != null) await lib.setTags(n, tags);
    case 'cards':
      final r = await lib.makeCards(n);
      if (context.mounted) snack(context, cardsMessage(r.found, r.added));
    case 'move':
      final to = await pickCourse(context, current: n.course);
      if (to == null || to == n.course) return;
      await lib.moveNote(n, to);
      if (context.mounted) snack(context, 'Moved "${n.name}" to ${courseLabel(to)}');
    case 'delete':
      if (await confirmDelete(context, n.name)) await lib.deleteNote(n);
  }
}

Future<void> pdfMenu(BuildContext context, PdfDoc d) async {
  final lib = context.lib;
  final a = await _menu(context, d.name, [
    ('pin', d.pinned ? Icons.push_pin : Icons.push_pin_outlined, d.pinned ? 'Unpin' : 'Pin to the top', null),
    ('move', Icons.drive_file_move_outline, 'Move to a course', null),
    ('sort', Icons.auto_awesome_outlined, 'Sort it for me', 'Let the app pick the course'),
    ('rename', Icons.edit_outlined, 'Rename', null),
    ('delete', Icons.delete_outline, 'Delete', null),
  ]);
  if (!context.mounted) return;
  switch (a) {
    case 'pin':
      await lib.togglePdfPin(d);
    case 'move':
      final to = await pickCourse(context, current: d.course);
      if (to != null && to != d.course) await lib.movePdf(d, to);
    case 'sort':
      await sortPdfs(context, [d]);
    case 'rename':
      final name = await askText(context, title: 'Rename PDF', initial: d.name);
      if (name != null && name.trim().isNotEmpty) await lib.renamePdf(d, name.trim());
    case 'delete':
      if (await confirmDelete(context, d.name)) await lib.deletePdf(d);
  }
}

Future<void> showAddSheet(BuildContext context, String course) => showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final c = courseByCode(course);
        final cs = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(c == null ? 'Add' : 'Add to ${c.code}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              ),
              ListTile(
                leading: CircleAvatar(backgroundColor: cs.primaryContainer, child: Icon(Icons.edit_outlined, color: cs.onPrimaryContainer)),
                title: const Text('Write a note', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Handwrite on lined paper'),
                onTap: () {
                  Navigator.pop(ctx);
                  newNote(context, course);
                },
              ),
              ListTile(
                leading: CircleAvatar(backgroundColor: cs.secondaryContainer, child: Icon(Icons.picture_as_pdf_outlined, color: cs.onSecondaryContainer)),
                title: const Text('Add PDF', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(c == null ? 'Pick one or more. They are sorted into your courses automatically.' : 'Pick one or more PDFs for ${c.code}'),
                onTap: () {
                  Navigator.pop(ctx);
                  addPdfs(context, course: course);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
