class PdfDoc {
  PdfDoc({
    required this.id,
    required this.file,
    required this.name,
    this.course = '',
    required this.added,
    this.pages = 0,
    this.sortedBy = '',
    this.reason = '',
    this.pinned = false,
  });

  final String id;
  final String file;
  String name;
  String course;
  final int added;
  int pages;
  String sortedBy;
  String reason;
  bool pinned;

  Map<String, dynamic> toJson() => {
        'id': id,
        'file': file,
        'name': name,
        'course': course,
        'added': added,
        'pages': pages,
        'sortedBy': sortedBy,
        'reason': reason,
        'pinned': pinned,
      };

  static PdfDoc fromJson(Map<String, dynamic> j) => PdfDoc(
        id: j['id'],
        file: j['file'],
        name: j['name'] ?? 'PDF',
        course: j['course'] ?? '',
        added: j['added'] ?? 0,
        pages: j['pages'] ?? 0,
        sortedBy: j['sortedBy'] ?? '',
        reason: j['reason'] ?? '',
        pinned: j['pinned'] == true,
      );
}
