import 'note.dart';

class Flashcard {
  Flashcard({
    required this.id,
    required this.course,
    this.noteId = '',
    required this.front,
    required this.back,
    this.box = 0,
    this.due = 0,
  });

  final String id;
  String course;
  String noteId;
  String front;
  String back;
  int box;
  int due;

  static const gapDays = [0, 1, 3, 7, 16];

  bool get isDue => due <= DateTime.now().millisecondsSinceEpoch;

  void answer(bool knew) {
    box = knew ? (box + 1).clamp(0, gapDays.length - 1) : 0;
    due = knew ? DateTime.now().add(Duration(days: gapDays[box])).millisecondsSinceEpoch : 0;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'course': course,
        'noteId': noteId,
        'front': front,
        'back': back,
        'box': box,
        'due': due,
      };

  static Flashcard fromJson(Map<String, dynamic> j) => Flashcard(
        id: j['id'],
        course: j['course'] ?? '',
        noteId: j['noteId'] ?? '',
        front: j['front'] ?? '',
        back: j['back'] ?? '',
        box: j['box'] ?? 0,
        due: j['due'] ?? 0,
      );

  static List<(String, String)> fromNote(Note n) {
    final byLine = <int, String>{};
    for (final t in n.lines) {
      byLine[t.line] = '${byLine[t.line] ?? ''} ${t.text}'.trim();
    }
    final keys = byLine.keys.toList()..sort();
    final out = <(String, String)>[];
    String? question;
    final answer = <String>[];
    var last = -10;

    void flush() {
      if (question != null && answer.isNotEmpty) out.add((question!, answer.join('\n')));
      question = null;
      answer.clear();
    }

    for (final k in keys) {
      final text = byLine[k]!;
      if (text.endsWith('?')) {
        flush();
        question = text;
      } else if (question != null && k - last <= 2) {
        answer.add(text);
      } else {
        flush();
      }
      last = k;
    }
    flush();
    return out;
  }
}
