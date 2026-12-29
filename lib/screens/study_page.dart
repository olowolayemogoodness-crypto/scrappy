import 'package:flutter/material.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/models/flashcard.dart';
import '../widgets/common.dart';

class StudyPage extends StatefulWidget {
  const StudyPage({super.key, required this.cards});
  final List<Flashcard> cards;

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  int index = 0, knew = 0;
  bool flipped = false;

  Future<void> answer(bool gotIt) async {
    widget.cards[index].answer(gotIt);
    await context.lib.saveCards();
    setState(() {
      if (gotIt) knew++;
      index++;
      flipped = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.cards.length;
    final done = index >= total;
    return Scaffold(
      appBar: AppBar(title: Text(done ? 'Done' : 'Card ${index + 1} of $total')),
      body: SafeArea(
        child: done
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  EmptyState(title: 'Nice work', body: 'You knew $knew of $total. Missed cards come back today, the rest come back later.'),
                  FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Finish')),
                ],
              )
            : Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    LinearProgressIndicator(value: index / total, borderRadius: BorderRadius.circular(4)),
                    const SizedBox(height: 20),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => flipped = !flipped),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: CardBox(
                            key: ValueKey('$index$flipped'),
                            padding: const EdgeInsets.all(28),
                            child: SizedBox.expand(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(flipped ? 'ANSWER' : 'QUESTION', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: context.cs.primary)),
                                  const SizedBox(height: 16),
                                  Text(
                                    flipped ? widget.cards[index].back : widget.cards[index].front,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.3),
                                  ),
                                  if (!flipped) ...[
                                    const SizedBox(height: 24),
                                    Text('Tap to see the answer', style: TextStyle(color: context.muted)),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: flipped ? () => answer(false) : null,
                            icon: const Icon(Icons.close),
                            label: const Text('Again'),
                            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: flipped ? () => answer(true) : null,
                            icon: const Icon(Icons.check),
                            label: const Text('Got it'),
                            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
