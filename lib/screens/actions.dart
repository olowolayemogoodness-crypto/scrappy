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
    if(found == 0) return 'No questions found. Write a question ending with ? and its answer on the next line, turn both into text, then try again.';
    if (added == 0) return 'Your ${plural(found,'flashcard')} are up to date';
    return 'Made ${plural(added, 'new flashcard')}';
  }

  Future<void> openNote(BuildContext context, Note n) async {
    final lib = context.lib;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EditorPage(note: n,)));
    await lib.closeNote(n);
  }

  Future<void> newNote(BuildContext context, String course) => openNote(context, context.lib.newNote(course));
  void openPdf(BuildContext context, PdfDoc d) => Navigator.push(context, MaterialPageRoute(builder: (_) => PdfReaderPage(doc: d)));

  Future<void> addPdfs(BuildContext context, {String course = ''}) async{
    final lib = context.lib;
    final picked =await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (picked.isEmpty) return;
    final added = await lib.addPdfs(picked, course: course);
    if (course.isNotEmpty || !context.mounted) return;
    await sortedPdfs(context, added);
  }

  Future<void> sortPdfs(BuildContext context, List<PdfDoc> list) async {
    final messenger = ScaffoldMessenger.of(context);
    final r  = await context.lib.sortPdfs(list);
    final placed = r.placed;
    final parts = [
      if (placed.isNotEmpty) 'Filed ${placed.length == 1 ? 'under ${placed.first}' : '${placed,length} PDFs into ${placed.toSet().join(', ')}'}',
      if (r.unsorted > 0)'${r.unsorted} left in Unsorted',
    ];
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(parts.join('  .  '))));
  }

  Future<String?> _menu(BuildContext context, String title, List<(String, IconData, String, String?)> options) => showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(title: Text(title, style: const TextStyle(fontWeight: ),),)
        ],
      ))
  )