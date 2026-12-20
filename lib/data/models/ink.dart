import 'dart:ui';

class Pt {
  const Pt(this.x, this.y, this.t);
  final double x, y;
  final int t;

  List<num> toJson() => [double.parse(x.toStringAsFixed(1)), double.parse(y.toStringAsFixed(1)), t];
  static Pt fromJson(List j) => Pt((j[0] as num).toDouble(), (j[1] as num).toDouble(), (j[2] as num).toInt());
}

sealed class Item {
  String get id;
  Map<String, dynamic> toJson();

  static Item fromJson(Map<String, dynamic> j) => switch (j['type']) {
        'text' => TextItem.fromJson(j),
        'image' => ImageItem.fromJson(j),
        'bullet' => BulletItem.fromJson(j),
        _ => StrokeItem.fromJson(j),
      };
}

class StrokeItem extends Item {
  StrokeItem({required this.id, required this.tool, required this.color, required this.width, required this.points, this.sketch = false});
  @override
  final String id;
  final String tool;
  final int color;
  final double width;
  final bool sketch;
  final List<Pt> points;
  Rect? _b;

  StrokeItem withWidth(double w) => StrokeItem(id: id, tool: tool, color: color, width: w, sketch: sketch, points: points);

  StrokeItem shifted(double dx, double dy) => StrokeItem(
        id: id,
        tool: tool,
        color: color,
        width: width,
        sketch: sketch,
        points: [for (final p in points) Pt(p.x + dx, p.y + dy, p.t)],
      );

  Rect get bounds {
    if (_b != null) return _b!;
    var l = double.infinity, t = double.infinity, r = -double.infinity, b = -double.infinity;
    for (final p in points) {
      if (p.x < l) l = p.x;
      if (p.x > r) r = p.x;
      if (p.y < t) t = p.y;
      if (p.y > b) b = p.y;
    }
    return _b = Rect.fromLTRB(l, t, r, b).inflate(width);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'stroke',
        'id': id,
        'tool': tool,
        'color': color,
        'width': width,
        'sketch': sketch,
        'points': points.map((p) => p.toJson()).toList(),
      };

  static StrokeItem fromJson(Map<String, dynamic> j) => StrokeItem(
        id: j['id'],
        tool: j['tool'] ?? 'pen',
        color: j['color'] ?? 0xFF1C1917,
        width: (j['width'] as num?)?.toDouble() ?? 2.6,
        sketch: j['sketch'] == true,
        points: [for (final p in (j['points'] as List)) Pt.fromJson(p as List)],
      );
}

class TextItem extends Item {
  TextItem({required this.id, required this.line, required this.x, required this.text, this.alts = const [], this.style = 'body', this.bold = false, this.underline = false});
  @override
  final String id;
  int line;
  double x;
  String text;
  List<String> alts;
  String style;
  bool bold, underline;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'text',
        'id': id,
        'line': line,
        'x': x,
        'text': text,
        'alts': alts,
        'style': style,
        'bold': bold,
        'underline': underline,
      };

  static TextItem fromJson(Map<String, dynamic> j) => TextItem(
        id: j['id'],
        line: j['line'],
        x: (j['x'] as num).toDouble(),
        text: j['text'] ?? '',
        alts: [for (final a in (j['alts'] as List? ?? [])) '$a'],
        style: j['style'] ?? 'body',
        bold: j['bold'] == true,
        underline: j['underline'] == true,
      );
}

class BulletItem extends Item {
  BulletItem({required this.id, required this.line});
  @override
  final String id;
  int line;

  @override
  Map<String, dynamic> toJson() => {'type': 'bullet', 'id': id, 'line': line};
  static BulletItem fromJson(Map<String, dynamic> j) => BulletItem(id: j['id'], line: j['line']);
}

class ImageItem extends Item {
  ImageItem({required this.id, required this.path, required this.x, required this.y, required this.w, required this.h});
  @override
  final String id;
  final String path;
  double x, y, w, h;

  @override
  Map<String, dynamic> toJson() => {'type': 'image', 'id': id, 'path': path, 'x': x, 'y': y, 'w': w, 'h': h};

  static ImageItem fromJson(Map<String, dynamic> j) => ImageItem(
        id: j['id'],
        path: j['path'],
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        w: (j['w'] as num).toDouble(),
        h: (j['h'] as num).toDouble(),
      );
}
