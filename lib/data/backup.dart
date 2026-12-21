import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'models/flashcard.dart';
import 'models/note.dart';
import 'models/pdf_doc.dart';
import 'store.dart';

class Backup {
  static const marker = 'edulink-notes-backup.txt';

  static Future<Uint8List> build(NoteStore store) async {
    final archive = Archive();
    final rootPath = store.root.path;
    await for (final e in store.root.list(recursive: true)) {
      if (e is! File || e.path.endsWith('.tmp') || e.path.endsWith('settings.json')) continue;
      final name = e.path.substring(rootPath.length + 1);
      archive.addFile(ArchiveFile.bytes(name, await e.readAsBytes()));
    }
    archive.addFile(ArchiveFile.string(marker, 'Edulink Notes backup made ${DateTime.now().toIso8601String()}'));
    return ZipEncoder().encodeBytes(archive);
  }

  static Future<({int notes, int pdfs, int cards})> restore(NoteStore store, List<int> bytes) async {
    final archive = ZipDecoder().decodeBytes(bytes);
    if (archive.findFile(marker) == null) throw Exception('That file is not an Edulink Notes backup.');

    var notes = 0;
    for (final f in archive.files) {
      final name = f.name;
      if (!f.isFile || name.contains('..')) continue;
      if (name.startsWith('notes/') && name.endsWith('.json')) {
        final incoming = Note.fromJson(jsonDecode(utf8.decode(f.content)));
        final here = store.noteFile(incoming.id);
        if (await here.exists()) {
          final mine = Note.fromJson(jsonDecode(await here.readAsString()));
          if (mine.updated > incoming.updated) continue;
        }
        await here.writeAsBytes(f.content, flush: true);
        notes++;
      } else if (name.startsWith('images/') || name.startsWith('pdfs/')) {
        final out = File('${store.root.path}/$name');
        if (!await out.exists()) await out.writeAsBytes(f.content, flush: true);
      }
    }

    List<Map<String, dynamic>> listIn(String name) {
      final f = archive.findFile(name);
      if (f == null) return [];
      try {
        return [for (final j in jsonDecode(utf8.decode(f.content)) as List) Map<String, dynamic>.from(j as Map)];
      } catch (_) {
        return [];
      }
    }

    final pdfs = await store.listPdfs();
    final pdfIds = pdfs.map((d) => d.id).toSet();
    var newPdfs = 0;
    for (final j in listIn('pdfs.json')) {
      final d = PdfDoc.fromJson(j);
      if (pdfIds.add(d.id)) {
        pdfs.add(d);
        newPdfs++;
      }
    }
    await store.savePdfs(pdfs);

    final cards = await store.listCards();
    final cardIds = cards.map((c) => c.id).toSet();
    var newCards = 0;
    for (final j in listIn('flashcards.json')) {
      final c = Flashcard.fromJson(j);
      if (cardIds.add(c.id)) {
        cards.add(c);
        newCards++;
      }
    }
    await store.saveCards(cards);

    return (notes: notes, pdfs: newPdfs, cards: newCards);
  }
}
