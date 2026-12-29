import 'ink.dart';

class Note {
  Note({
    required this.id,
    this.title = '',
    this.course = '',
    required this.created,
    required this.updated,
    this.paper = 'ruled',
    this.font = 'Caveat',
    this.pinned = false,
    List<String>? tags,
    List<Item>? items,
  })  : tags = tags ?? [],
        items = items ?? [];

  final String id;
  String title;
  String course;
  final int created;
  int updated;
  String paper;
  String font;
  bool pinned;
  List<String> tags;
  List<Item> items;

  String get name => title.trim().isEmpty ? 'Untitled' : title.trim();

  bool get isEmpty => items.isEmpty && title.trim().isEmpty;

  List<TextItem> get lines => items.whereType<TextItem>().toList()..sort((a, b) => a.line.compareTo(b.line));

  String get preview => lines.map((t) => t.text).take(3).join(' ');

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'course': course,
        'created': created,
        'updated': updated,
        'paper': paper,
        'font': font,
        'pinned': pinned,
        'tags': tags,
        'items': items.map((i) => i.toJson()).toList(),
      };

  static Note fromJson(Map<String, dynamic> j) => Note(
        id: j['id'],
        title: j['title'] ?? '',
        course: j['course'] ?? '',
        created: j['created'] ?? 0,
        updated: j['updated'] ?? 0,
        paper: j['paper'] ?? 'ruled',
        font: j['font'] ?? 'Caveat',
        pinned: j['pinned'] == true,
        tags: [for (final t in (j['tags'] as List? ?? [])) '$t'],
        items: [for (final i in (j['items'] as List? ?? [])) Item.fromJson(Map<String, dynamic>.from(i as Map))],
      );
}
