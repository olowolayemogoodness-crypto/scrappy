import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/courses.dart';
import '../data/models/flashcard.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import 'study_page.dart';

Future<(String, String)?> editCard(BuildContext context, {String front = '', String back = ''}) {
  final f = TextEditingController(text: front);
  final b = TextEditingController(text: back);
  return showDialog<(String, String)>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(front.isEmpty ? 'New flashcard' : 'Edit flashcard'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: f, autofocus: true, maxLines: null, decoration: const InputDecoration(labelText: 'Question')),
          const SizedBox(height: 12),
          TextField(controller: b, maxLines: null, decoration: const InputDecoration(labelText: 'Answer')),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (f.text.trim().isEmpty || b.text.trim().isEmpty) return;
            Navigator.pop(ctx, (f.text.trim(), b.text.trim()));
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

class DeckPage extends StatelessWidget {
  const DeckPage({super.key, required this.course});
  final String course;

  Future<void> add(BuildContext context) async {
    final lib = context.lib;
    final r = await editCard(context);
    if (r == null) return;
    await lib.addCard(Flashcard(id: newId(), course: course, front: r.$1, back: r.$2));
  }

  Future<void> edit(BuildContext context, Flashcard c) async {
    final lib = context.lib;
    final r = await editCard(context, front: c.front, back: c.back);
    if (r == null) return;
    c
      ..front = r.$1
      ..back = r.$2;
    await lib.saveCards();
  }

  void study(BuildContext context, List<Flashcard> cards) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => StudyPage(cards: [...cards]..shuffle())));

  @override
  Widget build(BuildContext context) {
    final lib = context.lib;
    return ListenableBuilder(
      listenable: lib,
      builder: (context, _) {
        final cards = lib.cardsIn(course);
        final due = cards.where((c) => c.isDue).toList();
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Flashcards', style: TextStyle(fontWeight: FontWeight.w800)),
                Text(courseLabel(course), style: TextStyle(fontSize: 13, color: courseColor(course), fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(onPressed: () => add(context), icon: const Icon(Icons.add), label: const Text('New card')),
          body: cards.isEmpty
              ? const EmptyState(
                  title: 'No flashcards yet',
                  body: 'In a note, write a question ending with ? and its answer on the next line. Turn both into text, then tap the flashcard button. Or tap New card.',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: due.isEmpty ? null : () => study(context, due),
                            icon: const Icon(Icons.play_arrow),
                            label: Text(due.isEmpty ? 'Nothing due' : 'Study ${due.length} due'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(onPressed: () => study(context, cards), icon: const Icon(Icons.replay), label: const Text('Study all')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SectionLabel('Cards', count: cards.length),
                    for (final c in cards)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: CardBox(
                          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                          onTap: () => edit(context, c),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c.front, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                    const SizedBox(height: 4),
                                    Text(c.back, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.muted)),
                                    const SizedBox(height: 6),
                                    Text(
                                      c.isDue ? 'Due now' : 'Level ${c.box + 1} of ${Flashcard.gapDays.length}',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.isDue ? context.cs.primary : context.muted),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                onPressed: () async {
                                  if (await confirmDelete(context, c.front)) await lib.deleteCard(c);
                                },
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}
