import 'dart:io';

import 'package:edulink_notes/core/format.dart';
import 'package:edulink_notes/data/backup.dart';
import 'package:edulink_notes/data/models/flashcard.dart';
import 'package:edulink_notes/data/models/ink.dart';
import 'package:edulink_notes/data/models/note.dart';
import 'package:edulink_notes/data/store.dart';
import 'package:flutter_test/flutter_test.dart';

Note sampleNote() => Note(
      id: 'n1',
      title: 'Calculus',
      course: 'MTS201',
      created: 1,
      updated: 1,
      paper: 'grid',
      pinned: true,
      tags: ['exam'],
      items: [
        TextItem(id: 'a', line: 0, x: 0, text: 'What is a derivative?'),
        TextItem(id: 'b', line: 1, x: 0, text: 'Rate of change'),
        TextItem(id: 'c', line: 5, x: 0, text: 'Random line'),
        TextItem(id: 'd', line: 6, x: 0, text: 'What is pi?'),
        TextItem(id: 'e', line: 7, x: 0, text: '3.14'),
      ],
    );

Future<NoteStore> tempStore(String name) async {
  final dir = await Directory.systemTemp.createTemp(name);
  final s = NoteStore()
    ..root = dir
    ..notesDir = await Directory('${dir.path}/notes').create()
    ..imagesDir = await Directory('${dir.path}/images').create()
    ..pdfsDir = await Directory('${dir.path}/pdfs').create();
  s
    ..settingsFile = File('${dir.path}/settings.json')
    ..pdfIndexFile = File('${dir.path}/pdfs.json')
    ..cardsFile = File('${dir.path}/flashcards.json');
  return s;
}

void main() {
  test('ago() reads milliseconds and says today/yesterday', () {
    final now = DateTime.now().millisecondsSinceEpoch;
    expect(ago(0), 'never');
    expect(ago(now), 'today');
    expect(ago(now - const Duration(days: 1, hours: 1).inMilliseconds), 'yesterday');
    expect(ago(now - const Duration(days: 5, hours: 1).inMilliseconds), '5 days ago');
  });

  test('note survives a save/load round trip with pin, tags and paper', () {
    final back = Note.fromJson(sampleNote().toJson());
    expect(back.paper, 'grid');
    expect(back.pinned, true);
    expect(back.tags, ['exam']);
    expect(back.items.length, 5);
    expect(back.preview, startsWith('What is a derivative?'));
  });

  test('flashcards come from "question?" lines and the lines under them', () {
    final cards = Flashcard.fromNote(sampleNote());
    expect(cards, [('What is a derivative?', 'Rate of change'), ('What is pi?', '3.14')]);
  });

  test('Leitner boxes move up when known and reset when missed', () {
    final c = Flashcard(id: '1', course: '', front: 'q', back: 'a');
    expect(c.isDue, true);
    c.answer(true);
    expect(c.box, 1);
    expect(c.isDue, false);
    for (var i = 0; i < 10; i++) {
      c.answer(true);
    }
    expect(c.box, Flashcard.gapDays.length - 1);
    c.answer(false);
    expect(c.box, 0);
    expect(c.isDue, true);
  });

  test('backup restores notes into an empty store', () async {
    final a = await tempStore('scrappy_a');
    await a.saveNote(sampleNote());
    final zip = await Backup.build(a);

    final b = await tempStore('scrappy_b');
    final r = await Backup.restore(b, zip);
    expect(r.notes, 1);
    final notes = await b.listNotes();
    expect(notes.single.title, 'Calculus');
    expect(notes.single.tags, ['exam']);
  });

  test('restore refuses a zip that is not a Scrappy backup', () async {
    final b = await tempStore('scrappy_c');
    expect(() => Backup.restore(b, [80, 75, 5, 6, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]), throwsA(anything));
  });
}
