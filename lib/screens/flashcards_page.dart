import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/courses.dart';
import '../widgets/common.dart';
import 'deck_page.dart';
import 'study_page.dart';

class FlashcardsPage extends StatelessWidget {
  const FlashcardsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = context.lib;
    return ListenableBuilder(
      listenable: lib,
      builder: (context, _) {
        final codes = [for (final c in courses) c.code, if (lib.cardsIn('').isNotEmpty) ''];
        final due = lib.cards.where((c) => c.isDue).toList();
        return Scaffold(
          appBar: AppBar(title: const Text('Flashcards', style: TextStyle(fontWeight: FontWeight.w800))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      due.isEmpty ? 'All caught up' : '${plural(due.length, 'card')} to study today',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cards you know come back after 1, 3, 7 and 16 days. Cards you miss come back today.',
                      style: TextStyle(color: context.muted),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: due.isEmpty ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudyPage(cards: due..shuffle()))),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Study all due cards'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionLabel('By course'),
              for (final code in codes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: CardBox(
                    padding: EdgeInsets.zero,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DeckPage(course: code))),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: courseColor(code).withValues(alpha: 0.12),
                        child: Icon(courseByCode(code)?.icon ?? Icons.inbox_outlined, color: courseColor(code), size: 20),
                      ),
                      title: Text(courseLabel(code), style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${plural(lib.cardsIn(code).length, 'card')}  ·  ${lib.dueIn(code)} due'),
                      trailing: const Icon(Icons.chevron_right),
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
