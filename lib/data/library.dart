import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../core/format.dart';
import '../services/sorter.dart';
import 'backup.dart';
import 'courses.dart';
import 'models/flashcard.dart';
import 'models/note.dart';
import 'models/pdf_doc.dart';
import 'store.dart';

class Library extends ChangeNotifier {
  Library(this.store);
  final NoteStore store;

  List<Note> notes = [];
  List<PdfDoc> pdfs = [];
  List<Flashcard> cards = [];
  bool loaded = false;
  int sorting = 0;

  Future<void> load() async {
    notes = await store.listNotes();
    pdfs = await store.listPdfs();
    cards = await store.listCards();
    loaded = true;
    notifyListeners();
  }

  List<T> _pinnedFirst<T>(Iterable<T> list, bool Function(T) pinned) => [...list.where(pinned), ...list.where((x) => !pinned(x))];

  List<Note> notesIn(String course) => _pinnedFirst(notes.where((n) => n.course == course), (n) => n.pinned);
  List<PdfDoc> pdfsIn(String course) => _pinnedFirst(pdfs.where((p) => p.course == course), (p) => p.pinned);
  List<Note> get pinnedNotes => notes.where((n) => n.pinned).toList();
  List<PdfDoc> get pinnedPdfs => pdfs.where((p) => p.pinned).toList();
  List<String> get allTags => {for (final n in notes) ...n.tags}.toList()..sort();

  String _courseWords(String code) {
    final c = courseByCode(code);
    return c == null ? 'unsorted' : '${c.code} ${c.title}';
  }

  ({List<Note> notes, List<PdfDoc> pdfs}) search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return (notes: <Note>[], pdfs: <PdfDoc>[]);
    if (q.startsWith('#')) {
      final tag = q.substring(1);
      return (notes: notes.where((n) => n.tags.any((t) => t.toLowerCase() == tag)).toList(), pdfs: <PdfDoc>[]);
    }
    final words = q.split(RegExp(r'\s+'));
    bool hit(String hay) {
      final h = hay.toLowerCase();
      return words.every(h.contains);
    }

    return (
      notes: notes.where((n) => hit('${n.title} ${n.lines.map((t) => t.text).join(' ')} ${n.tags.map((t) => '#$t').join(' ')} ${_courseWords(n.course)}')).toList(),
      pdfs: pdfs.where((d) => hit('${d.name} ${_courseWords(d.course)}')).toList(),
    );
  }

  Note newNote(String course) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return Note(id: 'n$now', course: course, created: now, updated: now);
  }

  Future<void> closeNote(Note n) async {
    if (n.isEmpty) {
      await store.deleteNote(n);
    } else {
      await store.saveNote(n);
    }
    await load();
  }

  Future<void> moveNote(Note n, String course) async {
    n.course = course;
    for (final c in cards.where((c) => c.noteId == n.id)) {
      c.course = course;
    }
    await store.saveCards(cards);
    await store.saveNote(n);
    await load();
  }

  Future<void> togglePin(Note n) async {
    n.pinned = !n.pinned;
    await store.saveNote(n, touch: false);
    notifyListeners();
  }

  Future<void> setTags(Note n, List<String> tags) async {
    n.tags = tags;
    await store.saveNote(n, touch: false);
    notifyListeners();
  }

  Future<void> deleteNote(Note n) async {
    await store.deleteNote(n);
    await load();
  }

  Future<List<PdfDoc>> addPdfs(List<PlatformFile> files, {String course = ''}) async {
    final added = <PdfDoc>[];
    for (final f in files) {
      final path = f.path;
      added.add(path != null
          ? await store.keepPdf(originalName: f.name, path: path, course: course)
          : await store.keepPdf(originalName: f.name, bytes: await f.readAsBytes(), course: course));
    }
    if (course.isNotEmpty) {
      for (final d in added) {
        d.pages = (await Sorter.readText(store.pdfFile(d), maxPages: 0)).$2;
        await store.updatePdf(d);
      }
    }
    await load();
    return added;
  }

  Future<({List<String> placed, int unsorted})> sortPdfs(List<PdfDoc> list) async {
    sorting += list.length;
    notifyListeners();
    final placed = <String>[];
    var unsorted = 0;
    for (final d in list) {
      final r = await Sorter.sort(store.pdfFile(d), d.name);
      d
        ..course = r.course
        ..sortedBy = r.by
        ..reason = r.reason
        ..pages = r.pages > 0 ? r.pages : d.pages;
      await store.updatePdf(d);
      if (r.course.isEmpty) {
        unsorted++;
      } else {
        placed.add(r.course);
      }
      sorting--;
      await load();
    }
    return (placed: placed, unsorted: unsorted);
  }

  Future<void> movePdf(PdfDoc d, String course) async {
    d
      ..course = course
      ..sortedBy = 'you'
      ..reason = '';
    await store.updatePdf(d);
    await load();
  }

  Future<void> renamePdf(PdfDoc d, String name) async {
    d.name = name;
    await store.updatePdf(d);
    await load();
  }

  Future<void> togglePdfPin(PdfDoc d) async {
    d.pinned = !d.pinned;
    await store.updatePdf(d);
    notifyListeners();
  }

  Future<void> deletePdf(PdfDoc d) async {
    await store.deletePdf(d);
    await load();
  }

  List<Flashcard> cardsIn(String course) => cards.where((c) => c.course == course).toList();

  int dueIn(String? course) => cards.where((c) => (course == null || c.course == course) && c.isDue).length;

  Future<void> saveCards() async {
    await store.saveCards(cards);
    notifyListeners();
  }

  Future<void> addCard(Flashcard c) async {
    cards.add(c);
    await saveCards();
  }

  Future<void> deleteCard(Flashcard c) async {
    cards.remove(c);
    await saveCards();
  }

  Future<({int found, int added})> makeCards(Note n) async {
    final made = Flashcard.fromNote(n);
    var added = 0;
    for (final (front, back) in made) {
      final existing = cards.where((c) => c.noteId == n.id && c.front == front).firstOrNull;
      if (existing != null) {
        existing.back = back;
        continue;
      }
      cards.add(Flashcard(id: newId(), course: n.course, noteId: n.id, front: front, back: back));
      added++;
    }
    await saveCards();
    return (found: made.length, added: added);
  }

  Future<({int notes, int pdfs, int cards})> restore(List<int> bytes) async {
    final r = await Backup.restore(store, bytes);
    await load();
    return r;
  }
}
