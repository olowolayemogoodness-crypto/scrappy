part of 'editor_page.dart';

extension _Sheets on _EditorPageState {
  void toast(String m) {
    if (!mounted) return;
    snack(context, m);
  }

  Future<void> editText(TextItem t) async {
    final ctl = TextEditingController(text: t.text);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Fix this line'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: ctl, autofocus: true, maxLines: null, style: GoogleFonts.getFont(note.font, fontSize: 26)),
            if (t.alts.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('Or did you write:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final a in t.alts) ActionChip(label: Text(a), onPressed: () => ctl.text = a)],
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, '\u0000delete'), child: const Text('Delete', style: TextStyle(color: Colors.red))),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text), child: const Text('Save')),
        ],
      ),
    );
    ctl.dispose();
    if (res == null) return;
    checkpoint();
    if (res == '\u0000delete' || res.trim().isEmpty) {
      note.items.remove(t);
    } else {
      t.text = res.trim();
    }
    changed();
  }

  void pickFont() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('Handwriting font', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          for (final f in handFonts)
            ListTile(
              title: Text('The quick brown fox jumps', style: GoogleFonts.getFont(f, fontSize: 28)),
              subtitle: Text(f),
              trailing: note.font == f ? Icon(Icons.check_circle, color: context.cs.primary) : null,
              onTap: () {
                Navigator.pop(ctx);
                update(() => note.font = f);
                scheduleSave();
              },
            ),
        ],
      ),
    );
  }

  void pickPaper() {
    const papers = {'ruled': 'Lined', 'grid': 'Grid', 'dots': 'Dotted', 'blank': 'Blank'};
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final e in papers.entries)
              ChoiceChip(
                label: Text(e.value),
                selected: note.paper == e.key,
                onSelected: (_) {
                  Navigator.pop(ctx);
                  update(() => note.paper = e.key);
                  scheduleSave();
                },
              ),
          ],
        ),
      ),
    );
  }

  void palmSettings() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => ListenableBuilder(
        listenable: settings,
        builder: (ctx, _) {
          void put(String k, Object v) {
            settings.set(k, v);
            update(() {});
          }

          final muted = ctx.muted;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Resting your hand', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Your pen feels like a finger to the tablet, so these stop your hand from writing.', style: TextStyle(color: muted)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pen-only mode', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('The newest touch is the pen; your hand already on the screen is ignored. Scroll with the bar on the right edge.'),
                  value: settings.penOnly,
                  onChanged: (v) => put('penOnly', v),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Calibrate the pen', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(settings.penSize > 0
                      ? 'Done: pen touch size ${settings.penSize.toStringAsFixed(1)}. Bigger touches are ignored.'
                      : 'Draw a line so the app learns how small the pen is.'),
                  trailing: FilledButton.tonal(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await calibrate();
                      palmSettings();
                    },
                    child: const Text('Start'),
                  ),
                ),
                const Divider(),
                const Text('Palm rest zone', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final g in const {'off': 'Off', 'bottom': 'Bottom', 'right': 'Right side', 'left': 'Left side'}.entries)
                      ChoiceChip(label: Text(g.value), selected: settings.guard == g.key, onSelected: (_) => put('guard', g.key)),
                  ],
                ),
                if (settings.guard != 'off') ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Text('Size'),
                      Expanded(child: Slider(value: settings.guardSize, min: 0.12, max: 0.5, onChanged: (v) => put('guardSize', v))),
                    ],
                  ),
                  Text('Touches inside the shaded zone never write. Right-handed? Pick Bottom or Right side.', style: TextStyle(fontSize: 12.5, color: muted)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> calibrate() async {
    final sizes = <double>[];
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Calibrate the pen'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Draw a few lines in the box with the pen only. Keep your hand off the screen.'),
              const SizedBox(height: 12),
              Listener(
                onPointerMove: (e) {
                  if (e.radiusMajor > 0) sizes.add(e.radiusMajor);
                  set(() {});
                },
                child: Container(
                  height: 180,
                  width: 340,
                  decoration: BoxDecoration(
                    color: ctx.cs.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ctx.cs.primary),
                  ),
                  alignment: Alignment.center,
                  child: Text(sizes.isEmpty ? 'Draw here' : 'Got ${sizes.length} readings', style: TextStyle(color: ctx.cs.onPrimaryContainer)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: sizes.length < 15 ? null : () => Navigator.pop(ctx), child: const Text('Done')),
          ],
        ),
      ),
    );
    if (sizes.length < 15) {
      toast(sizes.isEmpty ? "This tablet doesn't report touch size. Use Pen-only mode and the palm rest zone instead." : 'Draw a bit more next time.');
      return;
    }
    sizes.sort();
    final typical = sizes[(sizes.length * 0.9).floor().clamp(0, sizes.length - 1)];
    await settings.set('penSize', typical);
    toast('Calibrated. Touches much bigger than the pen are now ignored.');
    update(() {});
  }
}
