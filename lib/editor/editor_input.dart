part of 'editor_page.dart';

extension _Input on _EditorPageState {
  bool isPalm(PointerEvent e) {
    if (e.kind == PointerDeviceKind.stylus || e.kind == PointerDeviceKind.invertedStylus || e.kind == PointerDeviceKind.mouse) return false;
    if (e.radiusMajor <= 0) return false;
    final penSize = settings.penSize;
    final limit = penSize > 0 ? math.max(penSize * 1.8, penSize + 6) : kPalm;
    return e.radiusMajor > limit;
  }

  Rect get guardRect {
    final size = settings.guardSize;
    return switch (settings.guard) {
      'bottom' => Rect.fromLTWH(0, viewH * (1 - size), viewW, viewH * size),
      'left' => Rect.fromLTWH(0, 0, viewW * size, viewH),
      'right' => Rect.fromLTWH(viewW * (1 - size), 0, viewW * size, viewH),
      _ => Rect.zero,
    };
  }

  void onDown(PointerDownEvent e) {
    if (menuTap) {
      menuTap = false;
      return;
    }
    if (isPalm(e) || guardRect.contains(e.localPosition)) {
      palms.add(e.pointer);
      return;
    }
    if (settings.penOnly && drawId != null) {
      final old = drawId!;
      final quick = DateTime.now().millisecondsSinceEpoch - downAt < 350 || live.value.length < 6;
      if (!quick || movingPick) {
        palms.add(e.pointer);
        return;
      }
      live.value = [];
      drawId = null;
      movingPick = false;
      palms.add(old);
      pointers.remove(old);
    }
    pointers[e.pointer] = e.localPosition;
    if (!settings.penOnly && pointers.length >= 2) {
      panning = true;
      drawId = null;
      live.value = [];
      movingPick = false;
      return;
    }
    if (tool == Tool.hand) return;
    final p = toPage(e.localPosition);
    if (p.dy < kTop - 24 && tool != Tool.lasso) return;
    drawId = e.pointer;
    downAt = DateTime.now().millisecondsSinceEpoch;
    downPos = e.localPosition;
    if (tool == Tool.eraser) {
      checkpoint();
      erase(p);
      return;
    }
    if (bullets && tool == Tool.pen && !sketch) addBullet(lineAt(p.dy));
    if (tool == Tool.lasso) {
      if (picked.isNotEmpty && pickedRect().inflate(12).contains(p)) {
        checkpoint();
        movingPick = true;
        lastMove = p;
        return;
      }
      if (picked.isNotEmpty) update(() => picked = {});
    }
    live.value = [Pt(p.dx, p.dy, downAt)];
  }

  void onMove(PointerMoveEvent e) {
    if (palms.contains(e.pointer) || !pointers.containsKey(e.pointer)) return;
    final prev = pointers[e.pointer];
    pointers[e.pointer] = e.localPosition;
    if (panning) {
      if (prev != null) update(() => scrollY = (scrollY - (e.localPosition.dy - prev.dy) / pointers.length).clamp(0.0, maxScroll));
      return;
    }
    if (tool == Tool.hand && prev != null && pointers.length == 1 && selected == null) {
      update(() => scrollY = (scrollY - (e.localPosition.dy - prev.dy)).clamp(0.0, maxScroll));
      return;
    }
    if (e.pointer != drawId) return;
    final p = toPage(e.localPosition);
    if (tool == Tool.eraser) {
      erase(p);
      return;
    }
    if (movingPick) {
      final d = p - lastMove!;
      lastMove = p;
      movePicked(d.dx, d.dy);
      return;
    }
    final pts = live.value;
    if (pts.isNotEmpty && (Offset(pts.last.x, pts.last.y) - p).distance < 0.8) return;
    live.value = [...pts, Pt(p.dx, p.dy, DateTime.now().millisecondsSinceEpoch)];
  }

  void onUp(PointerEvent e) {
    if (palms.remove(e.pointer)) return;
    pointers.remove(e.pointer);
    if (panning) {
      if (pointers.isEmpty) panning = false;
      return;
    }
    if (e.pointer != drawId) return;
    drawId = null;
    if (tool == Tool.eraser) return;
    if (movingPick) {
      movingPick = false;
      textDrift = 0;
      changed();
      return;
    }
    final pts = live.value;
    live.value = [];
    if (pts.isEmpty) return;
    if (tool == Tool.lasso) {
      lassoSelect(pts);
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final first = Offset(pts.first.x, pts.first.y);
    final travel = pts.fold<double>(0, (m, p) => math.max(m, (Offset(p.x, p.y) - first).distance));
    final isTap = now - downAt < 260 && travel < 7;
    final hl = tool == Tool.highlighter;
    final s = StrokeItem(
      id: newId(),
      tool: hl ? 'highlighter' : 'pen',
      color: (hl ? highlight : color).toARGB32(),
      width: hl ? 18 : 2.6,
      sketch: sketch || hl,
      points: pts,
    );
    if (isTap && tool == Tool.pen) {
      final prevTap = lastTap;
      if (prevTap != null && now - prevTap.at < 420 && (prevTap.pos - first).distance < 34) {
        lastTap = null;
        note.items.removeWhere((i) => i.id == prevTap.strokeId);
        changed();
        if (!sketch) convertLine(lineAt(first.dy));
        return;
      }
      lastTap = _Tap(now, first, s.id);
    }
    checkpoint();
    note.items.add(s);
    changed();
  }

  Offset bulletAt(int line) => Offset(kLeft - 26, kTop + line * kLineH + kLineH * 0.62);

  void addBullet(int line) {
    if (line < 0 || note.items.any((i) => i is BulletItem && i.line == line)) return;
    note.items.add(BulletItem(id: newId(), line: line));
    changed();
  }

  void erase(Offset p) {
    const r = 14.0;
    final before = note.items.length;
    note.items.removeWhere((i) => i is BulletItem && (bulletAt(i.line) - p).distance < 24);
    note.items.removeWhere((i) => i is StrokeItem && i.bounds.inflate(r).contains(p) && i.points.any((q) => (Offset(q.x, q.y) - p).distance < r + i.width));
    if (note.items.length != before) changed();
  }
}
