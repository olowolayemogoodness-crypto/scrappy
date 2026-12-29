import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/courses.dart';
import '../widgets/common.dart';
import '../widgets/folder_card.dart';
import '../widgets/note_card.dart';
import '../widgets/pdf_tile.dart';
import 'actions.dart';
import 'course_page.dart';
import 'flashcards_page.dart';
import 'search_page.dart';
import 'settings_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  void push(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final lib = context.lib;
    final settings = context.settings;
    return ListenableBuilder(
      listenable: Listenable.merge([lib, settings]),
      builder: (context, _) {
        final unsorted = lib.notesIn('').length + lib.pdfsIn('').length;
        final pinnedNotes = lib.pinnedNotes;
        final pinnedPdfs = lib.pinnedPdfs;
        final due = lib.dueIn(null);
        final hasStuff = lib.notes.isNotEmpty || lib.pdfs.isNotEmpty;
        final backupOld = DateTime.now().millisecondsSinceEpoch - settings.lastBackup > const Duration(days: 7).inMilliseconds;
        const pad = EdgeInsets.symmetric(horizontal: 20);
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: context.cs.primary, borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.edit_note, color: context.cs.onPrimary),
                ),
                const SizedBox(width: 10),
                const Text('Scrappy', style: TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
            actions: [
              IconButton(tooltip: 'Search', onPressed: () => push(context, const SearchPage()), icon: const Icon(Icons.search)),
              IconButton(
                tooltip: 'Flashcards',
                onPressed: () => push(context, const FlashcardsPage()),
                icon: Badge(isLabelVisible: due > 0, label: Text('$due'), child: const Icon(Icons.style_outlined)),
              ),
              IconButton(tooltip: 'Settings', onPressed: () => push(context, const SettingsPage()), icon: const Icon(Icons.settings_outlined)),
            ],
            bottom: lib.sorting > 0
                ? PreferredSize(
                    preferredSize: const Size.fromHeight(28),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('Sorting ${plural(lib.sorting, 'PDF')} into your courses…', style: TextStyle(color: context.muted)),
                    ),
                  )
                : null,
          ),
          floatingActionButton: FloatingActionButton.extended(onPressed: () => showAddSheet(context, ''), icon: const Icon(Icons.add), label: const Text('Add')),
          body: !lib.loaded
              ? const Center(child: CircularProgressIndicator())
              : CustomScrollView(
                  slivers: [
                    if (hasStuff && backupOld)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                        sliver: SliverToBoxAdapter(
                          child: Material(
                            color: context.cs.tertiaryContainer,
                            borderRadius: BorderRadius.circular(16),
                            child: ListTile(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              leading: Icon(Icons.cloud_upload_outlined, color: context.cs.onTertiaryContainer),
                              title: Text('Back up your notes', style: TextStyle(fontWeight: FontWeight.w800, color: context.cs.onTertiaryContainer)),
                              subtitle: Text('Last backup: ${ago(settings.lastBackup)}', style: TextStyle(color: context.cs.onTertiaryContainer)),
                              trailing: Icon(Icons.chevron_right, color: context.cs.onTertiaryContainer),
                              onTap: () => push(context, const SettingsPage()),
                            ),
                          ),
                        ),
                      ),
                    if (pinnedNotes.isNotEmpty || pinnedPdfs.isNotEmpty) ...[
                      const SliverPadding(padding: EdgeInsets.fromLTRB(20, 8, 20, 0), sliver: SliverToBoxAdapter(child: SectionLabel('Pinned'))),
                      if (pinnedNotes.isNotEmpty)
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 220,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: pad,
                              itemCount: pinnedNotes.length,
                              separatorBuilder: (_, _) => const SizedBox(width: 14),
                              itemBuilder: (context, i) => SizedBox(
                                width: 200,
                                child: NoteCard(
                                  note: pinnedNotes[i],
                                  showCourse: true,
                                  onTap: () => openNote(context, pinnedNotes[i]),
                                  onMenu: () => noteMenu(context, pinnedNotes[i]),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (pinnedPdfs.isNotEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                          sliver: SliverList.list(children: [
                            for (final d in pinnedPdfs)
                              PdfTile(doc: d, showCourse: true, onTap: () => openPdf(context, d), onMenu: () => pdfMenu(context, d)),
                          ]),
                        ),
                    ],
                    const SliverPadding(padding: EdgeInsets.fromLTRB(20, 16, 20, 0), sliver: SliverToBoxAdapter(child: SectionLabel('My courses'))),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      sliver: SliverGrid(
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 280,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 1.1,
                        ),
                        delegate: SliverChildBuilderDelegate(childCount: courses.length, (context, i) {
                          final c = courses[i];
                          return FolderCard(
                            course: c,
                            notes: lib.notesIn(c.code).length,
                            pdfs: lib.pdfsIn(c.code).length,
                            due: lib.dueIn(c.code),
                            onTap: () => push(context, CoursePage(course: c.code)),
                          );
                        }),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                      sliver: SliverToBoxAdapter(
                        child: CardBox(
                          padding: EdgeInsets.zero,
                          onTap: () => push(context, const CoursePage(course: '')),
                          child: ListTile(
                            leading: const Icon(Icons.inbox_outlined, color: unsortedColor),
                            title: const Text('Unsorted', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text(unsorted == 0 ? 'Nothing waiting' : '${plural(unsorted, 'item')} not in a course yet'),
                            trailing: const Icon(Icons.chevron_right),
                          ),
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
