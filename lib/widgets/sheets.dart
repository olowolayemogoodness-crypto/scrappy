import 'package:flutter/material.dart';
import '../data/courses.dart';
Future<String?> pickCourse(BuildContext context, {required String current, String title = 'Move to'}) => showModalBottomSheet<String> (
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (ctx) => SafeArea(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            ),
            for (final c in courses) 
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: c.color.withValues(alpha:  0.12),
                  child: Icon(c.icon, color: c.color, size: 20),
                ),
                title: Text(c.code, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(c.title),
                trailing: c.code == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx,c.code),
              ),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: unsortedColor.withValues(alpha: 0.12),
                  child: const Icon(Icons.inbox_outlined, color: unsortedColor, size: 20),
                ),
                title: const Text('Unsorted', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: current.isEmpty? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, ''),
              ),
        ],
      ),
    ),
  )
); 

Future<bool> confirm(BuildContext context, {required String title, required String body, String action = 'Delete'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
        ],
      ),
    ) ==
    true;

Future<bool> confirmDelete(BuildContext context, String what) => confirm(context, title: 'Delete?', body: '"$what" will be gone for good.');

Future<String?> askText(BuildContext context, {required String title, String initial =''}) {
  final ctl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(title),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text), child: const Text('Save')),
      ],
    ),
  );
} 

Future<List<String>?> editTags(BuildContext context, List<String> current, List<String> all) {
  final tags = [...current];
  final ctl = TextEditingController();
  return showDialog<List<String>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) {
        void add(String raw){
          final t = raw.trim().replaceAll('#', '').replaceAll(RegExp(r'\s+'), '-').toLowerCase();
          if (t.isNotEmpty && !tags.contains(t)) set(() => tags.add(t));
          ctl.clear();
        }
        final suggestions = all.where((t) => !tags.contains(t)).toList();
        return AlertDialog(
          title: const Text('Tags'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                  TextField(
                    controller: ctl,
                    autofocus: true,
                    decoration: const InputDecoration(hintText:'Add a tag, e.g exam', prefixText: '#' ),
                    onSubmitted: add,
                  ),
                  const SizedBox(height: 12,),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final t in tags) InputChip(label: Text('#$t'), onDeleted: () => set(() =>tags.remove(t)))],
                  ),
                  if (suggestions.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text('Used before', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final t in tags) InputChip(label: Text('#$t'), onDeleted: () => tags.remove((t)))],
                    ),
                    if (suggestions.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text('Used before', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [for (final t in suggestions)  ActionChip(label: Text('#$t'), onPressed: () => set(() => tags.add(t)))],
                      ),
                    ]
                  ]
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('cancel')),
            FilledButton(
              onPressed: () {
                add(ctl.text);
                Navigator.pop(ctx,tags);
              },
              child: const Text('Save'),
              ),
          ],
        );
      })
  );
}