import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../app.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/models/flashcard.dart';
import '../data/models/ink.dart';
import '../data/models/note.dart';
import '../screens/actions.dart';
import '../services/math_reader.dart';
import '../services/recognizer.dart';
import 'fonts.dart';
import 'painters.dart';

part 'editor_input.dart';
part 'editor_tools.dart';
part 'editor_sheets.dart';
part 'editor_view.dart';

enum Tool { pen, highlighter, eraser, lasso, hand }

List<Map<String, dynamic>> clipboard = [];

class _Tap {
  _Tap(this.at, this.pos, this.strokeId);
  final int at;
  final Offset pos;
  final String strokeId;
}

class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.note});
  final Note note;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final Note note = widget.note;
  late final lib = context.lib;
  late final settings = context.settings;
  late final titleCtl = TextEditingController(text: note.title);
  final recog = Recognizer();
  late final mathReader = MathReader(recog);

  Tool tool = Tool.pen;
  bool mathMode = false;
  bool sketch = false;
  bool bullets = false;
  Color color = inks[0];
  double scrollY = 0, viewH = 800, viewW = 800, pageW = 800;

  final Map<int, Offset> pointers = {};
  final Set<int> palms = {};
  int? drawId;
  int downAt = 0;
  Offset downPos = Offset.zero;
  bool panning = false;
  final live = ValueNotifier<List<Pt>>([]);
  _Tap? lastTap;

  int version = 0;
  final undoStack = <String>[], redoStack = <String>[];
  String? selected;
  Set<String> picked = {};
  bool movingPick = false, menuTap = false;
  Offset? lastMove;
  double textDrift = 0;

  Timer? saveTimer;
  bool converting = false;
  String? modelNote;

  @override
  void initState() {
    super.initState();
    titleCtl.addListener(() {
      note.title = titleCtl.text;
      scheduleSave();
    });
    if (Recognizer.supported) {
      recog.ready().then((ok) {
        if (ok || !mounted) return;
        setState(() => modelNote = 'Getting handwriting recognition ready (one-time download, about 20 MB)…');
        const offline = 'Connect to the internet once so handwriting can turn into text.';
        recog.prepare().then((done) {
          if (mounted) setState(() => modelNote = done ? null : offline);
        }).catchError((_) {
          if (mounted) setState(() => modelNote = offline);
        });
      });
    }
  }

  @override
  void dispose() {
    saveTimer?.cancel();
    recog.close();
    live.dispose();
    titleCtl.dispose();
    super.dispose();
  }

  void update(VoidCallback fn) => setState(fn);

  void scheduleSave() {
    saveTimer?.cancel();
    saveTimer = Timer(const Duration(milliseconds: 600), () => lib.store.saveNote(note));
  }

  String snap() => jsonEncode(note.items.map((i) => i.toJson()).toList());

  void restore(String s) => note.items = [for (final j in jsonDecode(s) as List) Item.fromJson(Map<String, dynamic>.from(j as Map))];

  void checkpoint() {
    undoStack.add(snap());
    if (undoStack.length > 60) undoStack.removeAt(0);
    redoStack.clear();
  }

  void changed() {
    version++;
    scheduleSave();
    setState(() {});
  }

  void undo() {
    if (undoStack.isEmpty) return;
    redoStack.add(snap());
    restore(undoStack.removeLast());
    selected = null;
    picked = {};
    changed();
  }

  void redo() {
    if (redoStack.isEmpty) return;
    undoStack.add(snap());
    restore(redoStack.removeLast());
    picked = {};
    changed();
  }

  Iterable<StrokeItem> get strokes => note.items.whereType<StrokeItem>();

  double get pageH {
    var bottom = 0.0;
    for (final i in note.items) {
      final b = switch (i) {
        StrokeItem s => s.bounds.bottom,
        TextItem t => kTop + (t.line + 1) * kLineH,
        BulletItem b => kTop + (b.line + 1) * kLineH,
        ImageItem m => m.y + m.h,
      };
      bottom = math.max(bottom, b);
    }
    return math.max(viewH * 1.6, bottom + viewH * 0.8);
  }

  double get maxScroll => math.max(0, pageH - viewH);
  int lineAt(double y) => ((y - kTop) / kLineH).floor();
  Offset toPage(Offset local) => local + Offset(0, scrollY);

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) => saveTimer?.cancel(),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              toolbar(),
              if (modelNote != null)
                Container(
                  width: double.infinity,
                  color: cs.secondaryContainer,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(modelNote!, style: TextStyle(fontSize: 13, color: cs.onSecondaryContainer)),
                ),
              Expanded(
                child: LayoutBuilder(builder: (context, c) {
                  viewH = c.maxHeight;
                  viewW = c.maxWidth;
                  pageW = c.maxWidth;
                  final h = pageH;
                  if (scrollY > maxScroll) scrollY = maxScroll;
                  return Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: onDown,
                    onPointerMove: onMove,
                    onPointerUp: onUp,
                    onPointerCancel: onUp,
                    onPointerSignal: (s) {
                      if (s is PointerScrollEvent) setState(() => scrollY = (scrollY + s.scrollDelta.dy).clamp(0.0, maxScroll));
                    },
                    child: ClipRect(
                      child: Stack(
                        children: [
                          Positioned(top: -scrollY, left: 0, width: pageW, height: h, child: page(h)),
                          if (settings.guard != 'off')
                            Positioned.fromRect(
                              rect: guardRect,
                              child: IgnorePointer(
                                child: Container(
                                  color: cs.primary.withValues(alpha: 0.08),
                                  alignment: Alignment.center,
                                  child: Text('Palm rest', style: TextStyle(color: cs.primary.withValues(alpha: 0.55), fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ),
                          if (settings.penOnly) scrollRail(h),
                          if (converting)
                            const Positioned(
                              right: 16,
                              top: 12,
                              child: Card(
                                child: Padding(
                                  padding: EdgeInsets.all(10),
                                  child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
