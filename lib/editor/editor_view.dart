part of 'editor_page.dart';

extension _View on _EditorPageState {
  Widget page(double h) {
    final accent = context.cs.primary;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: CustomPaint(painter: PaperPainter(note.paper))),
        Positioned(
          left: kLeft + 6,
          right: 24,
          top: 28,
          height: 64,
          child: TextField(
            controller: titleCtl,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Color(0xFF1C1917)),
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Title',
              hintStyle: TextStyle(color: Color(0xFFA8A29E)),
            ),
          ),
        ),
        for (final m in note.items.whereType<ImageItem>()) picture(m),
        for (final b in note.items.whereType<BulletItem>())
          Positioned(
            left: bulletAt(b.line).dx - 6,
            top: bulletAt(b.line).dy - 6,
            width: 12,
            height: 12,
            child: IgnorePointer(child: Container(decoration: BoxDecoration(color: inks[0], shape: BoxShape.circle))),
          ),
        for (final t in note.items.whereType<TextItem>())
          Positioned(
            left: t.x,
            top: kTop + t.line * kLineH,
            right: 16,
            height: kLineH,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: tool == Tool.hand ? () => editText(t) : null,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(t.text, style: styleFor(t), maxLines: 1, overflow: TextOverflow.visible, softWrap: false),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: InkPainter(strokes.toList(), version)))),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: LivePainter(live, tool == Tool.highlighter ? highlight : color, tool == Tool.highlighter, accent, lasso: tool == Tool.lasso),
            ),
          ),
        ),
        if (picked.isNotEmpty) ...selection(accent),
      ],
    );
  }

  List<Widget> selection(Color accent) {
    final r = pickedRect().inflate(8);
    Widget btn(String label, IconData icon, VoidCallback f) => TextButton.icon(
          onPressed: f,
          icon: Icon(icon, size: 18),
          label: Text(label),
          style: TextButton.styleFrom(foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10)),
        );
    final menuTop = r.top - 104 < kTop - 60 ? r.bottom + 10 : r.top - 104;
    return [
      Positioned.fromRect(
        rect: r,
        child: IgnorePointer(
          child: Container(
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              border: Border.all(color: accent, width: 1.6),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
      Positioned(
        left: r.left.clamp(8.0, math.max(8.0, pageW - 560)),
        top: menuTop,
        child: Listener(
          onPointerDown: (_) => menuTap = true,
          child: Material(
            color: const Color(0xFF1C1917),
            borderRadius: BorderRadius.circular(14),
            elevation: 6,
            child: IntrinsicWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      btn('Copy', Icons.copy, copyPicked),
                      btn('Duplicate', Icons.library_add_outlined, duplicatePicked),
                      btn('Cut', Icons.content_cut, () => copyPicked(cut: true)),
                      btn('Delete', Icons.delete_outline, deletePicked),
                    ],
                  ),
                  Container(height: 1, color: const Color(0x33FFFFFF)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      btn('Topic', Icons.title, () => formatPicked('topic')),
                      btn('Subtopic', Icons.text_fields, () => formatPicked('subtopic')),
                      btn('Bold', Icons.format_bold, () => formatPicked('bold')),
                      btn('Underline', Icons.format_underlined, () => formatPicked('underline')),
                      btn('Card', Icons.style_outlined, cardFromPicked),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Widget scrollRail(double h) {
    final frac = maxScroll <= 0 ? 0.0 : scrollY / maxScroll;
    final thumbH = math.max(60.0, viewH * viewH / h);
    return Positioned(
      right: 0,
      top: 0,
      bottom: 0,
      width: 30,
      child: Listener(
        onPointerDown: (_) => menuTap = true,
        child: GestureDetector(
          onVerticalDragUpdate: (d) => update(() => scrollY = (scrollY + d.delta.dy * (h / viewH)).clamp(0.0, maxScroll)),
          child: Container(
            color: const Color(0x08000000),
            child: Stack(
              children: [
                Positioned(
                  top: (viewH - thumbH) * frac,
                  left: 7,
                  right: 7,
                  height: thumbH,
                  child: Container(
                    decoration: BoxDecoration(color: context.cs.primary.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget picture(ImageItem m) {
    final sel = selected == m.id && tool == Tool.hand;
    final accent = context.cs.primary;
    return Positioned(
      left: m.x,
      top: m.y,
      width: m.w,
      height: m.h,
      child: GestureDetector(
        onTap: tool == Tool.hand ? () => update(() => selected = sel ? null : m.id) : null,
        onPanStart: sel ? (_) => checkpoint() : null,
        onPanUpdate: sel
            ? (d) => update(() {
                  m.x += d.delta.dx;
                  m.y += d.delta.dy;
                })
            : null,
        onPanEnd: sel ? (_) => changed() : null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: sel ? Border.all(color: accent, width: 2.5) : null,
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.file(
                  lib.store.imageFile(m.path),
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => const ColoredBox(color: Color(0xFFE7E5E4), child: Center(child: Icon(Icons.broken_image_outlined))),
                ),
              ),
            ),
            if (sel) ...[
              Positioned(
                right: -14,
                bottom: -14,
                child: GestureDetector(
                  onPanStart: (_) => checkpoint(),
                  onPanUpdate: (d) => update(() {
                    final r = m.h / m.w;
                    m.w = math.max(80, m.w + d.delta.dx);
                    m.h = m.w * r;
                  }),
                  onPanEnd: (_) => changed(),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                    child: const Icon(Icons.open_in_full, size: 16, color: Colors.white),
                  ),
                ),
              ),
              Positioned(
                right: -14,
                top: -14,
                child: GestureDetector(
                  onTap: () {
                    checkpoint();
                    note.items.remove(m);
                    selected = null;
                    changed();
                  },
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(color: Color(0xFF1C1917), shape: BoxShape.circle),
                    child: const Icon(Icons.close, size: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget toolbar() {
    final cs = context.cs;
    ButtonStyle on(bool active) => IconButton.styleFrom(
          backgroundColor: active ? cs.primaryContainer : null,
          foregroundColor: active ? cs.onPrimaryContainer : null,
        );
    Widget toolBtn(Tool t, IconData i, String tip) => IconButton(
          tooltip: tip,
          onPressed: () => update(() {
            tool = t;
            selected = null;
            if (t != Tool.lasso) picked = {};
          }),
          icon: Icon(i),
          style: on(tool == t),
        );
    return Material(
      color: context.card,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back)),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    toolBtn(Tool.pen, Icons.edit, 'Pen'),
                    toolBtn(Tool.highlighter, Icons.border_color, 'Highlighter'),
                    toolBtn(Tool.eraser, Icons.auto_fix_normal, 'Eraser'),
                    toolBtn(Tool.lasso, Icons.gesture, 'Lasso: circle writing to copy, move or format it'),
                    toolBtn(Tool.hand, Icons.pan_tool_alt_outlined, 'Hand: scroll, move pictures, fix text'),
                    const SizedBox(width: 6),
                    for (final c in inks)
                      GestureDetector(
                        onTap: () => update(() {
                          color = c;
                          if (tool != Tool.pen) tool = Tool.pen;
                        }),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(color: color == c ? cs.primary : context.card, width: 3),
                            boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 2)],
                          ),
                        ),
                      ),
                    const SizedBox(width: 10),
                    FilterChip(
                      label: Text(sketch ? 'Sketch' : 'Write'),
                      avatar: Icon(sketch ? Icons.draw_outlined : Icons.text_fields, size: 18),
                      selected: sketch,
                      onSelected: (v) {
                        update(() => sketch = v);
                        toast(v ? 'Sketch mode: drawings stay as drawings.' : 'Write mode: double-tap a line with the pen to turn it into text.');
                      },
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      label: const Text('Math'),
                      avatar: const Icon(Icons.functions, size: 18),
                      selected: mathMode,
                      onSelected: (v) {
                        update(() => mathMode = v);
                        toast(v ? 'Math mode: lines turn into equations (x² + x = 11).' : 'Math off: lines turn into normal words.');
                      },
                    ),
                    IconButton(tooltip: 'Handwriting font', onPressed: pickFont, icon: const Icon(Icons.font_download_outlined)),
                    IconButton(tooltip: 'Add a picture', onPressed: addPicture, icon: const Icon(Icons.add_photo_alternate_outlined)),
                    IconButton(tooltip: 'Paper', onPressed: pickPaper, icon: const Icon(Icons.grid_4x4)),
                    IconButton(tooltip: 'Convert all handwriting', onPressed: convertAll, icon: const Icon(Icons.auto_awesome)),
                    IconButton(tooltip: 'Make flashcards from questions ending with ?', onPressed: makeCards, icon: const Icon(Icons.style_outlined)),
                    IconButton(
                      tooltip: 'Bullet points',
                      onPressed: () {
                        update(() => bullets = !bullets);
                        toast(bullets ? 'Bullets on: every line you start writing gets a bullet.' : 'Bullets off.');
                      },
                      icon: const Icon(Icons.format_list_bulleted),
                      style: on(bullets),
                    ),
                    if (clipboard.isNotEmpty) TextButton.icon(onPressed: paste, icon: const Icon(Icons.content_paste), label: const Text('Paste')),
                    IconButton(
                      tooltip: 'Resting your hand',
                      onPressed: palmSettings,
                      icon: const Icon(Icons.back_hand_outlined),
                      style: on(settings.penOnly || settings.guard != 'off'),
                    ),
                    IconButton(tooltip: 'Undo', onPressed: undoStack.isEmpty ? null : undo, icon: const Icon(Icons.undo)),
                    IconButton(tooltip: 'Redo', onPressed: redoStack.isEmpty ? null : redo, icon: const Icon(Icons.redo)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
