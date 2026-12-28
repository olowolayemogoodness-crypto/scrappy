import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models/ink.dart';

const double kLineH = 64;
const double kTop = 120;
const double kLeft = 72;
const double kPalm = 28;
const inks = [Color(0xFF1C1917), Color(0xFF1D4ED8), Color(0xFFDC2626), Color(0xFF15803D)];
const highlight = Color(0xFFFDE047);
const paperColor = Color(0xFFFFFEFB);

class PaperPainter extends CustomPainter {
  PaperPainter(this.paper);
  final String paper;

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = paperColor);
    final line = Paint()
      ..color = const Color(0xFFBFD7F2)
      ..strokeWidth = 1.1;
    if (paper == 'ruled') {
      for (var y = kTop + kLineH; y < s.height; y += kLineH) {
        c.drawLine(Offset(0, y), Offset(s.width, y), line);
      }
      c.drawLine(const Offset(kLeft, 0), Offset(kLeft, s.height), Paint()
        ..color = const Color(0xFFF2A7A7)
        ..strokeWidth = 1.4);
    } else if (paper == 'grid') {
      const g = kLineH / 2;
      final p = Paint()
        ..color = const Color(0xFFDCE7F3)
        ..strokeWidth = 1;
      for (var y = kTop; y < s.height; y += g) {
        c.drawLine(Offset(0, y), Offset(s.width, y), p);
      }
      for (var x = 0.0; x < s.width; x += g) {
        c.drawLine(Offset(x, kTop), Offset(x, s.height), p);
      }
    } else if (paper == 'dots') {
      const g = kLineH / 2;
      final p = Paint()..color = const Color(0xFFB8C4D0);
      for (var y = kTop; y < s.height; y += g) {
        for (var x = g; x < s.width; x += g) {
          c.drawCircle(Offset(x, y), 1.4, p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(PaperPainter old) => old.paper != paper;
}

Path strokePath(List<Pt> pts) {
  final path = Path();
  if (pts.isEmpty) return path;
  path.moveTo(pts.first.x, pts.first.y);
  if (pts.length < 3) {
    for (final p in pts.skip(1)) {
      path.lineTo(p.x, p.y);
    }
    return path;
  }
  for (var i = 1; i < pts.length - 1; i++) {
    final a = pts[i], b = pts[i + 1];
    path.quadraticBezierTo(a.x, a.y, (a.x + b.x) / 2, (a.y + b.y) / 2);
  }
  path.lineTo(pts.last.x, pts.last.y);
  return path;
}

void drawStroke(Canvas c, List<Pt> pts, Color color, double width, bool highlighter) {
  final paint = Paint()
    ..color = highlighter ? color.withValues(alpha: 0.38) : color
    ..strokeWidth = width
    ..style = PaintingStyle.stroke
    ..strokeCap = highlighter ? StrokeCap.square : StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;
  if (pts.length == 1) {
    c.drawCircle(Offset(pts.first.x, pts.first.y), width * 0.75, paint..style = PaintingStyle.fill);
    return;
  }
  c.drawPath(strokePath(pts), paint);
}

class InkPainter extends CustomPainter {
  InkPainter(this.strokes, this.version);
  final List<StrokeItem> strokes;
  final int version;

  @override
  void paint(Canvas c, Size s) {
    for (final st in strokes.where((x) => x.tool == 'highlighter')) {
      drawStroke(c, st.points, Color(st.color), st.width, true);
    }
    for (final st in strokes.where((x) => x.tool != 'highlighter')) {
      drawStroke(c, st.points, Color(st.color), st.width, false);
    }
  }

  @override
  bool shouldRepaint(InkPainter old) => old.version != version || old.strokes.length != strokes.length;
}

class LivePainter extends CustomPainter {
  LivePainter(this.live, this.color, this.highlighter, this.accent, {this.lasso = false}) : super(repaint: live);
  final ValueNotifier<List<Pt>> live;
  final Color color, accent;
  final bool highlighter, lasso;

  @override
  void paint(Canvas c, Size s) {
    if (!lasso) return drawStroke(c, live.value, color, highlighter ? 18 : 2.6, highlighter);
    final pts = live.value;
    if (pts.length < 2) return;
    final path = Path()..addPolygon([for (final p in pts) Offset(p.x, p.y)], false);
    c.drawPath(path, Paint()..color = accent.withValues(alpha: 0.07));
    final dash = Paint()
      ..color = accent
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 12) {
        c.drawPath(m.extractPath(d, math.min(d + 7, m.length)), dash);
      }
    }
  }

  @override
  bool shouldRepaint(LivePainter old) => old.color != color || old.highlighter != highlighter || old.lasso != lasso || old.accent != accent;
}
