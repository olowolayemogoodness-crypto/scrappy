import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'models/flashcard.dart';
import 'models/ink.dart';
import 'models/note.dart';
import 'models/pdf_doc.dart';

class NoteStore {
  late Directory root, notesDir, imagesDir, pdfsDir;
  late File settingsFile, pdfIndexFile, cardsFile;
  Map<String, dynamic> settings = {};

  Future<void> init() async {
    final base = await getApplicationDocumentsDirectory();
    root = await Directory('${base.path}/edulink_notes').create(recursive: true);
    notesDir = await Directory('${root.path}/notes').create();
    imagesDir = await Directory('${root.path}/images').create();
    pdfsDir = await Directory('${root.path}/pdfs').create();
    settingsFile = File('${root.path}/settings.json');
    pdfIndexFile = File('${root.path}/pdfs.json');
    cardsFile = File('${root.path}/flashcards.json');
    try {
      settings = Map<String, dynamic>.from(jsonDecode(await settingsFile.readAsString()));
    } catch (_) {}
  }

  Future<void> writeSafely(File f, String data) async {
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(data, flush: true);
    await tmp.rename(f.path);
  }

  Future<List<Map<String, dynamic>>> readList(File f) async {
    try {
      return [for (final j in jsonDecode(await f.readAsString()) as List) Map<String, dynamic>.from(j as Map)];
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSettings() => writeSafely(settingsFile, jsonEncode(settings));

  File noteFile(String id) => File('${notesDir.path}/$id.json');

  Future<List<Note>> listNotes() async {
    final out = <Note>[];
    await for (final f in notesDir.list()) {
      if (f is File && f.path.endsWith('.json')) {
        try {
          out.add(Note.fromJson(jsonDecode(await f.readAsString())));
        } catch (_) {}
      }
    }
    out.sort((a, b) => b.updated.compareTo(a.updated));
    return out;
  }

  Future<void> saveNote(Note n, {bool touch = true}) async {
    if (touch) n.updated = DateTime.now().millisecondsSinceEpoch;
    await writeSafely(noteFile(n.id), jsonEncode(n.toJson()));
  }

  Future<void> deleteNote(Note n) async {
    final f = noteFile(n.id);
    if (await f.exists()) await f.delete();
    for (final i in n.items.whereType<ImageItem>()) {
      final img = imageFile(i.path);
      if (await img.exists()) await img.delete();
    }
  }

  File imageFile(String name) => File('${imagesDir.path}/$name');

  Future<String> keepImage(List<int> bytes, String ext) async {
    final name = 'img_${DateTime.now().microsecondsSinceEpoch}.$ext';
    await imageFile(name).writeAsBytes(bytes, flush: true);
    return name;
  }

  File pdfFile(PdfDoc d) => File('${pdfsDir.path}/${d.file}');

  Future<List<PdfDoc>> listPdfs() async {
    final out = [for (final j in await readList(pdfIndexFile)) PdfDoc.fromJson(j)];
    out.sort((a, b) => b.added.compareTo(a.added));
    return out;
  }

  Future<void> savePdfs(List<PdfDoc> all) => writeSafely(pdfIndexFile, jsonEncode([for (final d in all) d.toJson()]));

  Future<void> updatePdf(PdfDoc d) async {
    final all = await listPdfs();
    final i = all.indexWhere((x) => x.id == d.id);
    if (i >= 0) {
      all[i] = d;
    } else {
      all.add(d);
    }
    await savePdfs(all);
  }

  Future<PdfDoc> keepPdf({required String originalName, String? path, List<int>? bytes, String course = ''}) async {
    final now = DateTime.now().microsecondsSinceEpoch;
    final d = PdfDoc(
      id: 'p$now',
      file: 'pdf_$now.pdf',
      name: originalName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), ''),
      course: course,
      added: DateTime.now().millisecondsSinceEpoch,
      sortedBy: course.isEmpty ? '' : 'you',
    );
    if (path != null) {
      await File(path).copy(pdfFile(d).path);
    } else {
      await pdfFile(d).writeAsBytes(bytes!, flush: true);
    }
    await updatePdf(d);
    return d;
  }

  Future<void> deletePdf(PdfDoc d) async {
    final f = pdfFile(d);
    if (await f.exists()) await f.delete();
    final all = await listPdfs()
      ..removeWhere((x) => x.id == d.id);
    await savePdfs(all);
  }

  Future<List<Flashcard>> listCards() async => [for (final j in await readList(cardsFile)) Flashcard.fromJson(j)];

  Future<void> saveCards(List<Flashcard> all) => writeSafely(cardsFile, jsonEncode([for (final c in all) c.toJson()]));
}
