import 'package:flutter/material.dart';

import '../app.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/note_card.dart';
import '../widgets/pdf_tile.dart';
import 'actions.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final ctl = TextEditingController();

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  void setQuery(String q) {
    ctl.text = q;
    ctl.selection = TextSelection.collapsed(offset: q.length);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.lib;
    return ListenableBuilder(
      listenable: lib,
      builder: (context, _) {
        final q = ctl.text.trim();
        final r = lib.search(q);
        final tags = lib.allTags;
        return Scaffold(
          appBar: AppBar(
            title: TextField(
              controller: ctl,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search notes, PDFs, #tags',
                border: InputBorder.none,
                suffixIcon: q.isEmpty ? null : IconButton(onPressed: () => setQuery(''), icon: const Icon(Icons.close)),
              ),
            ),
          ),
          body: q.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text('Search looks inside note titles, the text you converted, tags, PDF names and course names.', style: TextStyle(color: context.muted)),
                    if (tags.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const SectionLabel('Your tags'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [for (final t in tags) ActionChip(label: Text('#$t'), onPressed: () => setQuery('#$t'))],
                      ),
                    ],
                  ],
                )
              : r.notes.isEmpty && r.pdfs.isEmpty
                  ? EmptyState(title: 'Nothing found', body: 'No notes or PDFs match "$q".')
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                      children: [
                        if (r.notes.isNotEmpty) ...[
                          SectionLabel('Notes', count: r.notes.length),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 240,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: 0.75,
                            ),
                            itemCount: r.notes.length,
                            itemBuilder: (context, i) => NoteCard(
                              note: r.notes[i],
                              showCourse: true,
                              onTap: () => openNote(context, r.notes[i]),
                              onMenu: () => noteMenu(context, r.notes[i]),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                        if (r.pdfs.isNotEmpty) ...[
                          SectionLabel('PDFs', count: r.pdfs.length),
                          for (final d in r.pdfs) PdfTile(doc: d, showCourse: true, onTap: () => openPdf(context, d), onMenu: () => pdfMenu(context, d)),
                        ],
                      ],
                    ),
        );
      },
    );
  }
}
