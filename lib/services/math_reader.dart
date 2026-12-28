import 'dart:math' as math;
import 'dart:ui';

import '../data/models/ink.dart';
import 'recognizer.dart';

class MathReader {
  MathReader(this.recog);
  final Recognizer recog;

  static const _sup = {'0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', '6': '⁶', '7': '⁷', '8': '⁸', '9': '⁹', '+': '⁺', '-': '⁻', '−': '⁻', '=': '⁼', '(': '⁽', ')': '⁾', 'n': 'ⁿ', 'x': 'ˣ', 'y': 'ʸ', 'a': 'ᵃ', 'b': 'ᵇ', 'i': 'ⁱ', 'k': 'ᵏ', 'm': 'ᵐ', 't': 'ᵗ'};
  static const _sub = {'0': '₀', '1': '₁', '2': '₂', '3': '₃', '4': '₄', '5': '₅', '6': '₆', '7': '₇', '8': '₈', '9': '₉', '+': '₊', '-': '₋', '−': '₋', '=': '₌', '(': '₍', ')': '₎', 'a': 'ₐ', 'e': 'ₑ', 'x': 'ₓ', 'n': 'ₙ', 'i': 'ᵢ'};
  ///maths symbols
  static final _ok = RegExp(r'^([0-9]+|[a-zA-Z]|sin|cos|tan|log|ln|[+\-=×÷/().,<>%π])$');
  static const _lookalike = {'l': '1', 'I': '1', '|': '1', 'O': '0', 'o': '0', 'S': '5', 'Z': '2', 'z': '2', 'g': '9', 'q': '9', 'B': '8', 'G': '6', 'b': '6'};

  late Rect _area;
  String _soFar = '';

  Future<String> read(List<StrokeItem> strokes) async {
    if (strokes.isEmpty) return '';
    _area = _box(strokes).inflate(8);
    _soFar = '';
    return _tidy(await _readRow(strokes));
  }

  Rect _raw(StrokeItem s) => s.bounds.deflate(s.width);
  Rect _box(List<StrokeItem> ss) => ss.map(_raw).reduce((a, b) => a.expandToInclude(b));
  double _median(List<double> v) { v.sort(); return v[v.length ~/ 2]; }

  Future<String> _readRow(List<StrokeItem> strokes) async {
    if (strokes.isEmpty) return '';
    // Size of normal symbols on this row (ignoring flat strokes like minus signs), and where they sit.
    bool flat(StrokeItem s) => _raw(s).height < _raw(s).width * 0.3;
    final upright = strokes.where((s) => !flat(s)).toList();
    final tall = (upright.isEmpty ? strokes : upright).map((s) => _raw(s).height).toList();
    final h = math.max(_median([...tall]), 10.0);
    final normal = strokes.where((s) => _raw(s).height >= h * 0.6).toList();
    final base = normal.isEmpty ? _box(strokes).bottom : _median(normal.map((s) => _raw(s).bottom).toList());
    final topLine = normal.isEmpty ? _box(strokes).top : _median(normal.map((s) => _raw(s).top).toList());
    final mid = (base + topLine) / 2;

    final sup = <StrokeItem>[], sub = <StrokeItem>[], main = <StrokeItem>[];
    for (final s in strokes) {
      final b = _raw(s);
      final small = b.height < h * 0.8;
      if (!flat(s) && small && b.bottom < mid - h * 0.05 && b.bottom < base - h * 0.35) {
        sup.add(s);
      } else if (!flat(s) && small && b.top > mid + h * 0.1 && b.bottom > base + h * 0.25) {
        sub.add(s);
      } else {
        main.add(s);
      }
    }
    final symbols = _clusters(main);
    final scripts = [for (final c in _clusters(sup)) (c, true), for (final c in _clusters(sub)) (c, false)];
    scripts.sort((a, b) => _box(a.$1).left.compareTo(_box(b.$1).left));

    final out = StringBuffer();
    var si = 0;
    for (final c in symbols) {
      final b = _box(c);

      while (si < scripts.length && _box(scripts[si].$1).center.dx < b.left) { out.write(await _script(scripts[si])); si++; }
      final t = await _symbol(c, h);
      out.write(t);
      _soFar += t;
    }
    while (si < scripts.length) { out.write(await _script(scripts[si])); si++; }
    return out.toString();
  }

  Future<String> _script((List<StrokeItem>, bool) s) async {
    final t = await _readRow(s.$1);
    final map = s.$2 ? _sup : _sub;
    final low = t.toLowerCase();
    if (low.isNotEmpty && low.split('').every(map.containsKey)) return low.split('').map((ch) => map[ch]).join();
    return s.$2 ? '^($t)' : '_($t)';
  }


  List<List<StrokeItem>> _clusters(List<StrokeItem> strokes) {
    final sorted = [...strokes]..sort((a, b) => _raw(a).left.compareTo(_raw(b).left));
    final out = <List<StrokeItem>>[];
    for (final s in sorted) {
      final b = _raw(s);
      if (out.isNotEmpty) {
        final c = _box(out.last);
        final overlap = math.min(c.right, b.right) - math.max(c.left, b.left);
        if (overlap > math.min(c.width, b.width) * 0.35) { out.last.add(s); continue; }
      }
      out.add([s]);
    }
    return out;
  }

  Future<String> _symbol(List<StrokeItem> c, double h) async {
    final root = await _root(c);
    if (root != null) return root;
    final frac = await _fraction(c);
    if (frac != null) return frac;
    final shape = _shape(c, h);
    if (shape != null) return shape;
    final b = _box(c);
    final cands = (await recog.read(c, pre: _soFar, area: _area.size, origin: _area.topLeft))
        .map((x) => x.replaceAll(' ', ''))
        .where((x) => x.isNotEmpty)
        .toList();
    if (cands.isEmpty) return '';
    if (c.length == 2 && cands.take(5).any((x) => x == 'x' || x == 'X' || x == '×')) return 'x';
    final pick = cands.take(8).firstWhere(_ok.hasMatch, orElse: () => cands.first);
    if (pick.length == 1 && _lookalike.containsKey(pick)) {
      final digitAlt = cands.take(6).firstWhere((x) => RegExp(r'^\d$').hasMatch(x), orElse: () => '');
      if (digitAlt.isNotEmpty) return digitAlt;
      if (RegExp(r'\d$').hasMatch(_soFar) || b.height > h * 0.95) return _lookalike[pick]!;
    }
    return switch (pick) { 'X' || '×' => 'x', 'Y' => 'y', '—' || '–' || '_' || '−' => '-', _ => pick };
  }

  String? _shape(List<StrokeItem> c, double h) {
    String kind(StrokeItem s) {
      final b = _raw(s);
      if (b.height < b.width * 0.35) return 'flat';
      if (b.width < b.height * 0.35) return 'up';
      final first = s.points.first, last = s.points.last;
      final down = (last.y - first.y) * (last.x - first.x) > 0; // top-left to bottom-right
      return down ? 'diagDown' : 'diagUp';
    }
    bool cross(StrokeItem a, StrokeItem b) {
      final ra = _raw(a), rb = _raw(b);
      final la = ra.longestSide, lb = rb.longestSide;
      return ra.overlaps(rb) && math.min(la, lb) / math.max(la, lb) > 0.55 && (ra.center - rb.center).distance < math.max(la, lb) * 0.3;
    }
    final k = c.map(kind).toList();
    if (c.length == 1) {
      final b = _raw(c.first);
      if (k[0] == 'flat' && b.width > 6) return '-';
      if (k[0] == 'up' && b.height > h * 0.6 && c.first.points.length > 2) return '1';
      return null;
    }
    if (c.length == 2) {
      final a = _raw(c[0]), b = _raw(c[1]);
      if (k[0] == 'flat' && k[1] == 'flat' && (a.center.dy - b.center.dy).abs() > 3) return '=';
      if (((k[0] == 'flat' && k[1] == 'up') || (k[0] == 'up' && k[1] == 'flat')) && cross(c[0], c[1])) return '+';
      if (((k[0] == 'diagDown' && k[1] == 'diagUp') || (k[0] == 'diagUp' && k[1] == 'diagDown')) && cross(c[0], c[1])) return 'x';
    }
    return null;
  }

  Future<String?> _root(List<StrokeItem> c) async {
    for (final s in c) {
      final b = _raw(s);
      if (b.width < 20 || s.points.length < 6) continue;
      // The right part of the stroke is a flat roof along the top...
      final right = s.points.where((p) => p.x > b.left + b.width * 0.55).toList();
      if (right.length < 3) continue;
      final ry = right.map((p) => p.y);
      final roofFlat = ry.reduce(math.max) - ry.reduce(math.min) < b.height * 0.22 + 3;
      final roofHigh = ry.reduce((a, b) => a + b) / right.length < b.top + b.height * 0.3;
      // ...and the left part dips down to the bottom (the tick).
      final left = s.points.where((p) => p.x < b.left + b.width * 0.35);
      final tick = left.isNotEmpty && left.map((p) => p.y).reduce(math.max) > b.top + b.height * 0.7;
      if (!roofFlat || !roofHigh || !tick) continue;
      final roofStart = right.map((p) => p.x).reduce(math.min);
      final inside = c.where((o) => o != s && _raw(o).center.dx > roofStart - 6 && _raw(o).center.dy > b.top).toList();
      final rest = c.where((o) => o != s && !inside.contains(o)).toList();
      final body = inside.isEmpty ? '' : await _readRow(inside);
      final tail = rest.isEmpty ? '' : await _readRow(rest);
      return '√${body.length > 1 ? '($body)' : body}$tail';
    }
    final flats = c.where((s) => _raw(s).width > 20 && _raw(s).height < _raw(s).width * 0.2).toList();
    for (final bar in flats) {
      final r = _raw(bar);
      final ticks = c.where((s) => s != bar && (_raw(s).right - r.left).abs() < 14 && _raw(s).top <= r.bottom + 4 && _raw(s).bottom > r.bottom + 10).toList();
      if (ticks.isEmpty) continue;
      final inside = c.where((o) => o != bar && !ticks.contains(o) && _raw(o).center.dy > r.center.dy && _raw(o).center.dx > r.left).toList();
      if (inside.isEmpty) continue;
      final rest = c.where((o) => o != bar && !ticks.contains(o) && !inside.contains(o)).toList();
      final body = await _readRow(inside);
      final tail = rest.isEmpty ? '' : await _readRow(rest);
      return '√${body.length > 1 ? '($body)' : body}$tail';
    }
    return null;
  }

  Future<String?> _fraction(List<StrokeItem> c) async {
    if (c.length < 3) return null;
    for (final bar in c) {
      final b = _raw(bar);
      if (b.width < 18 || b.height > b.width * 0.22) continue;
      final rest = c.where((s) => s != bar).toList();
      final above = rest.where((s) => _raw(s).center.dy < b.center.dy && _raw(s).center.dx > b.left - 6 && _raw(s).center.dx < b.right + 6).toList();
      final below = rest.where((s) => _raw(s).center.dy > b.center.dy && _raw(s).center.dx > b.left - 6 && _raw(s).center.dx < b.right + 6).toList();
      if (above.isEmpty || below.isEmpty) continue;
      final others = rest.where((s) => !above.contains(s) && !below.contains(s)).toList();
      final top = await _readRow(above), bot = await _readRow(below);
      String wrap(String x) => x.length > 1 && !RegExp(r'^\d+$').hasMatch(x) ? '($x)' : x;
      final tail = others.isEmpty ? '' : await _readRow(others);
      return '${wrap(top)}/${wrap(bot)}$tail';
    }
    return null;
  }

  String _tidy(String s) {
    s = s.replaceAllMapped(RegExp(r'(?<=\d)[oO](?=\d|$|[^a-zA-Z])|(?<=^|[^a-zA-Z])[oO](?=\d)'), (_) => '0');
    s = s.replaceAllMapped(RegExp(r'(?<=[=+\-×÷(])[oO](?![a-zA-Z])'), (_) => '0');
    s = s.replaceAllMapped(RegExp(r'(?<=\d)[lI|](?=\d|$|[^a-zA-Z])|(?<=^|[^a-zA-Z])[lI|](?=\d)'), (_) => '1');
    s = s.replaceAll('*', '×');
    s = s.replaceAllMapped(RegExp(r'\s*([=+<>≤≥×÷])\s*'), (m) => ' ${m[1]} ');
    s = s.replaceAllMapped(RegExp(r'(?<=[\w)²³⁰¹⁴-⁹ⁿˣʸ])\s*-\s*(?=[\w(√])'), (_) => ' − ');
    return s.replaceAll(RegExp(r' {2,}'), ' ').trim();
  }
}
