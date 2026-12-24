import 'dart:io';
import 'dart:ui' as ui;

import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart' as ml;

import '../data/models/ink.dart';

class Recognizer {
  static const lang = 'en-US';
  final _models = ml.DigitalInkRecognizerModelManager();
  ml.DigitalInkRecognizer? _r;

  static bool get supported => Platform.isAndroid || Platform.isIOS;

  Future<bool> ready() async => supported && await _models.isModelDownloaded(lang);

  /// Downloads the handwriting model if needed and returns true when it is ready.
  Future<bool> prepare() async {
    if (!supported) return false;
    if (await _models.isModelDownloaded(lang)) return true;
    return _models.downloadModel(lang, isWifiRequired: false);
  }

  /// The best reading first, then the alternatives.
  /// [pre] is the text written just before (helps tell x from 8), [area] represents the size of the writing line and [origin] is its top-left corner (helps tell small o from 0, x from X).
  Future<List<String>> read(List<StrokeItem> strokes, {String pre = '', ui.Size? area, ui.Offset origin = ui.Offset.zero}) async {
    if (!await prepare()) throw Exception('The handwriting model is not downloaded yet. Connect to the internet once.');
    _r ??= ml.DigitalInkRecognizer(languageCode: lang);
    final ink = ml.Ink();
    for (final s in strokes) {
      final st = ml.Stroke();
      for (final p in s.points) {
        st.points.add(ml.StrokePoint(x: p.x - origin.dx, y: p.y - origin.dy, t: p.t));
      }
      ink.strokes.add(st);
    }
    final c = await _r!.recognize(ink, context: ml.DigitalInkRecognitionContext(
      preContext: pre.length > 20 ? pre.substring(pre.length - 20) : pre,
      writingArea: area == null ? null : ml.WritingArea(width: area.width, height: area.height),
    ));
    return [for (final x in c) x.text].where((t) => t.trim().isNotEmpty).toList();
  }

  void close() => _r?.close();
}
