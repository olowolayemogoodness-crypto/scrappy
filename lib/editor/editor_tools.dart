part of 'editor_page.dart';

extension _Tools on _EditorPageState {
  TextStyle styleFor(TextItem t) {
    final size = switch (t.style) {
      'topic' => kLineH * 0.8,
      'subtopic' => kLineH * 0.68,
      _ => kLineH * 0.56,
    };
    final heavy = t.bold || t.style == 'topic' || t.style == 'subtopic';
    final ink = t.style == 'topic' ? const Color(0xFF9A3412) : inks[0];
    return GoogleFonts.getFont(
      note.font,
      fontSize: size,
      height: 1.0,
      color: ink,
      fontWeight: heavy ? FontWeight.w700 : FontWeight.w400,
      decoration: t.underline ? TextDecoration.underline : null,
      decorationThickness: 2,
      decorationColor: ink,
    );
  }

  Rect textRect(TextItem t) {
    final tp = TextPainter(text: TextSpan(text: t.text, style: styleFor(t)), textDirection: TextDirection.ltr, maxLines: 1)..layout();
    return Rect.fromLTWH(t.x, kTop + t.line * kLineH + 8, math.max(tp.width, 20), kLineH - 12);
  }

  Rect rectOf(Item i) => switch (i) {
        StrokeItem s => s.bounds,
        TextItem t => textRect(t),
        BulletItem b => Rect.fromCircle(center: bulletAt(b.line), radius: 8),
        ImageItem m => Rect.fromLTWH(m.x, m.y, m.w, m.h),
      };

  Rect pickedRect() {
    Rect? r;
    for (final i in note.items) {
      if (picked.contains(i.id)) r = r == null ? rectOf(i) : r.expandToInclude(rectOf(i));
    }
    return r ?? Rect.zero;
  }

  void lassoSelect(List<Pt> pts) {
    if (pts.length < 4) {
      update(() => picked = {});
      return;
    }
    final loop = Path()..addPolygon([for (final p in pts) Offset(p.x, p.y)], true);
    final got = <String>{};
    for (final i in note.items) {
      switch (i) {
        case StrokeItem s:
          final inside = s.points.where((q) => loop.contains(Offset(q.x, q.y))).length;
          if (inside >= math.max(1, s.points.length * 0.6)) got.add(s.id);
        case TextItem t:
          if (loop.contains(textRect(t).center)) got.add(t.id);
        case BulletItem b:
          if (loop.contains(bulletAt(b.line))) got.add(b.id);
        case ImageItem m:
          if (loop.contains(Rect.fromLTWH(m.x, m.y, m.w, m.h).center)) got.add(m.id);
      }
    }
    update(() => picked = got);
    if (got.isEmpty) toast('Nothing inside. Draw a loop around your writing.');
  }

  void movePicked(double dx, double dy) {
    textDrift += dy;
    final lines = (textDrift / kLineH).truncate();
    if (lines != 0) textDrift -= lines * kLineH;
    for (var k = 0; k < note.items.length; k++) {
      final i = note.items[k];
      if (!picked.contains(i.id)) continue;
      switch (i) {
        case StrokeItem s:
          note.items[k] = s.shifted(dx, dy);
        case TextItem t:
          t.x += dx;
          t.line = math.max(0, t.line + lines);
        case BulletItem b:
          b.line = math.max(0, b.line + lines);
        case ImageItem m:
          m.x += dx;
          m.y += dy;
      }
    }
    version++;
    update(() {});
  }

  void copyPicked({bool cut = false}) {
    clipboard = [for (final i in note.items) if (picked.contains(i.id)) i.toJson()];
    if (cut) {
      checkpoint();
      note.items.removeWhere((i) => picked.contains(i.id));
      picked = {};
      changed();
    }
    toast(cut ? 'Cut. Tap Paste where you want it.' : 'Copied. Tap Paste to put it anywhere, even in another note.');
    update(() {});
  }

  void deletePicked() {
    checkpoint();
    note.items.removeWhere((i) => picked.contains(i.id));
    picked = {};
    changed();
  }

  Set<String> addCopies(List<Map<String, dynamic>> items, double dx, double dy) {
    final ids = <String>{};
    final lineShift = (dy / kLineH).round();
    for (final j in items) {
      final it = Item.fromJson(Map<String, dynamic>.from(j)..['id'] = newId());
      switch (it) {
        case StrokeItem s:
          note.items.add(s.shifted(dx, dy));
        case TextItem t:
          t.x += dx;
          t.line = math.max(0, t.line + lineShift);
          note.items.add(t);
        case BulletItem b:
          b.line = math.max(0, b.line + lineShift);
          note.items.add(b);
        case ImageItem m:
          m.x += dx;
          m.y += dy;
          note.items.add(m);
      }
      ids.add(note.items.last.id);
    }
    return ids;
  }

  void duplicatePicked() {
    final items = [for (final i in note.items) if (picked.contains(i.id)) i.toJson()];
    checkpoint();
    final ids = addCopies(items, 24, kLineH);
    update(() {
      picked = ids;
      tool = Tool.lasso;
    });
    changed();
  }

  void paste() {
    if (clipboard.isEmpty) return;
    Rect? r;
    for (final j in clipboard) {
      final i = Item.fromJson(Map<String, dynamic>.from(j));
      r = r == null ? rectOf(i) : r.expandToInclude(rectOf(i));
    }
    final targetY = kTop + (math.max(0, lineAt(scrollY + 100)) + 1) * kLineH;
    checkpoint();
    final ids = addCopies(clipboard, (kLeft + 16) - r!.left, targetY - r.top);
    update(() {
      picked = ids;
      tool = Tool.lasso;
    });
    changed();
  }

  Future<void> formatPicked(String kind) async {
    bool isHand(StrokeItem s) => picked.contains(s.id) && s.tool == 'pen' && !s.sketch;
    final handLines = note.items.whereType<StrokeItem>().where(isHand).map(strokeLine).where((l) => l >= 0).toSet();
    if ((kind == 'topic' || kind == 'subtopic') && handLines.isNotEmpty) {
      final keep = {...picked};
      for (final l in handLines.toList()..sort()) {
        await convertLine(l, quiet: true);
      }
      picked = {
        ...keep.where((id) => note.items.any((i) => i.id == id)),
        for (final t in note.items.whereType<TextItem>())
          if (handLines.contains(t.line)) t.id,
      };
    }
    final texts = note.items.whereType<TextItem>().where((t) => picked.contains(t.id)).toList();
    final hand = note.items.whereType<StrokeItem>().where(isHand).toList();
    if (texts.isEmpty && hand.isEmpty) {
      toast('Circle some writing first.');
      return;
    }
    checkpoint();
    switch (kind) {
      case 'topic' || 'subtopic':
        final on = texts.every((t) => t.style == kind);
        for (final t in texts) {
          t.style = on ? 'body' : kind;
        }
      case 'bold':
        final on = texts.every((t) => t.bold) && hand.every((s) => s.width > 3.5);
        for (final t in texts) {
          t.bold = !on;
        }
        for (var k = 0; k < note.items.length; k++) {
          final i = note.items[k];
          if (i is StrokeItem && hand.contains(i)) note.items[k] = i.withWidth(on ? 2.6 : 4.4);
        }
      case 'underline':
        final on = texts.every((t) => t.underline);
        for (final t in texts) {
          t.underline = !on;
        }
        final byLine = <int, List<StrokeItem>>{};
        for (final s in hand) {
          (byLine[strokeLine(s)] ??= []).add(s);
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        byLine.forEach((line, ss) {
          final l = ss.map((s) => s.bounds.left).reduce(math.min);
          final r = ss.map((s) => s.bounds.right).reduce(math.max);
          final y = kTop + (line + 1) * kLineH - 5;
          final u = StrokeItem(
            id: newId(),
            tool: 'pen',
            color: color.toARGB32(),
            width: 2.4,
            sketch: true,
            points: [Pt(l, y, now), Pt((l + r) / 2, y, now + 40), Pt(r, y, now + 80)],
          );
          note.items.add(u);
          picked.add(u.id);
        });
    }
    changed();
  }

  int strokeLine(StrokeItem s) {
    final b = s.bounds.deflate(s.width);
    return lineAt(b.top + b.height * 0.3);
  }

  Future<void> convertLine(int line, {bool quiet = false}) async {
    if (line < 0) return;
    final cand = strokes.where((s) => s.tool == 'pen' && !s.sketch).toList();
    final mine = cand.where((s) => strokeLine(s) == line).toList();
    for (var grew = true; grew && mine.isNotEmpty;) {
      grew = false;
      for (final s in cand) {
        if (mine.contains(s) || (strokeLine(s) - line).abs() != 1) continue;
        final joined = mine.any((m) => m.bounds.inflate(4).overlaps(s.bounds) && (m.points.first.t - s.points.first.t).abs() < 4000);
        if (joined) {
          mine.add(s);
          grew = true;
        }
      }
    }
    if (mine.isEmpty) {
      if (!quiet) toast('Write on a line, then double-tap it with the pen.');
      return;
    }
    if (!Recognizer.supported) {
      toast('Turning handwriting into text works on Android and iPad.');
      return;
    }
    update(() => converting = true);
    try {
      mine.sort((a, b) => a.points.first.t.compareTo(b.points.first.t));
      final read = mathMode ? [await mathReader.read(mine)] : await recog.read(mine);
      if (read.isEmpty) {
        if (!quiet) toast("Couldn't read that line. Try writing a little bigger.");
        return;
      }
      checkpoint();
      final ids = mine.map((s) => s.id).toSet();
      note.items.removeWhere((i) => ids.contains(i.id));
      final existing = note.items.whereType<TextItem>().where((t) => t.line == line).firstOrNull;
      if (existing != null) {
        final before = existing.text;
        existing.text = '$before ${read.first}'.trim();
        existing.alts = read.skip(1).map((a) => '$before $a'.trim()).take(4).toList();
      } else {
        final x = mine.map((s) => s.bounds.left).reduce(math.min).clamp(kLeft + 6, pageW - 40).toDouble();
        note.items.add(TextItem(id: newId(), line: line, x: x, text: read.first, alts: read.skip(1).take(4).toList()));
      }
      changed();
    } catch (e) {
      toast('$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) update(() => converting = false);
    }
  }

  Future<void> convertAll() async {
    final lines = strokes.where((s) => s.tool == 'pen' && !s.sketch).map(strokeLine).where((l) => l >= 0).toSet().toList()..sort();
    if (lines.isEmpty) {
      toast('No handwriting to convert.');
      return;
    }
    for (final l in lines) {
      await convertLine(l, quiet: true);
    }
  }

  Future<void> addPicture() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2400);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final ratio = frame.image.height / frame.image.width;
    final ext = x.name.contains('.') ? x.name.split('.').last.toLowerCase() : 'jpg';
    final name = await lib.store.keepImage(bytes, ext);
    final w = math.min(440.0, pageW - kLeft - 40);
    final y = kTop + (math.max(0, lineAt(scrollY + 140)) + 1) * kLineH;
    checkpoint();
    note.items.add(ImageItem(id: newId(), path: name, x: kLeft + 12, y: y, w: w, h: w * ratio));
    update(() {
      tool = Tool.hand;
      selected = note.items.last.id;
    });
    changed();
    toast('Drag the picture to move it, drag its corner to resize.');
  }

  Future<void> makeCards() async {
    await lib.store.saveNote(note);
    final r = await lib.makeCards(note);
    toast(cardsMessage(r.found, r.added));
  }

  Future<void> cardFromPicked() async {
    final texts = note.items.whereType<TextItem>().where((t) => picked.contains(t.id)).toList()..sort((a, b) => a.line.compareTo(b.line));
    if (texts.length < 2) {
      toast('Circle a question and its answer. Turn both into text first.');
      return;
    }
    await lib.addCard(Flashcard(
      id: newId(),
      course: note.course,
      noteId: note.id,
      front: texts.first.text,
      back: texts.skip(1).map((t) => t.text).join('\n'),
    ));
    toast('Flashcard added.');
  }
}
