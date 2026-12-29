import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/backup.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import 'actions.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool busy = false;

  Future<void> backUp() async {
    final lib = context.lib;
    final settings = context.settings;
    setState(() => busy = true);
    try {
      final bytes = await Backup.build(lib.store);
      final d = DateTime.now();
      final saved = await FilePicker.saveFile(
        fileName: 'scrappy-${d.year}-${two(d.month)}-${two(d.day)}.zip',
        bytes: bytes,
        mimeType: 'application/zip',
      );
      if (saved == null) return;
      await settings.set('lastBackup', d.millisecondsSinceEpoch);
      if (mounted) snack(context, 'Backed up ${plural(lib.notes.length, 'note')}, ${plural(lib.pdfs.length, 'PDF')} and ${plural(lib.cards.length, 'flashcard')}.');
    } catch (e) {
      if (mounted) snack(context, 'Backup failed: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> restore() async {
    final lib = context.lib;
    final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['zip']);
    if (picked.isEmpty || !mounted) return;
    final ok = await confirm(
      context,
      title: 'Restore this backup?',
      body: 'Notes, PDFs and flashcards from the backup are added to this device. Nothing here is deleted. If a note is on both, the newer one is kept.',
      action: 'Restore',
    );
    if (!ok) return;
    setState(() => busy = true);
    try {
      final r = await lib.restore(await picked.first.readAsBytes());
      if (mounted) snack(context, 'Restored ${plural(r.notes, 'note')}, ${plural(r.pdfs, 'PDF')} and ${plural(r.cards, 'flashcard')}.');
    } catch (e) {
      if (mounted) snack(context, '$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w800)),
          bottom: busy ? const PreferredSize(preferredSize: Size.fromHeight(4), child: LinearProgressIndicator()) : null,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            const SectionLabel('Appearance'),
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Theme', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('Auto'), icon: Icon(Icons.brightness_auto_outlined)),
                      ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (s) => settings.setTheme(s.first),
                  ),
                  const SizedBox(height: 20),
                  const Text('Accent colour', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final e in accents.entries)
                        Tooltip(
                          message: e.key,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => settings.set('accent', e.value),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Color(e.value),
                                shape: BoxShape.circle,
                                border: Border.all(color: settings.accent == e.value ? context.cs.onSurface : Colors.transparent, width: 3),
                              ),
                              child: settings.accent == e.value ? const Icon(Icons.check, color: Colors.white) : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Note pages stay white like paper, even in dark mode.', style: TextStyle(fontSize: 12.5, color: context.muted)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionLabel('Backup'),
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Last backup: ${ago(settings.lastBackup)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'Saves every note, picture, PDF and flashcard into one .zip file. Keep it in Google Drive or send it to yourself, so your notes are safe if you change or reset your phone.',
                    style: TextStyle(color: context.muted),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(onPressed: busy ? null : backUp, icon: const Icon(Icons.cloud_upload_outlined), label: const Text('Back up')),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(onPressed: busy ? null : restore, icon: const Icon(Icons.restore), label: const Text('Restore')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
