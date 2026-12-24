import 'dart:convert';
import 'dart:io';

import 'package:pdfrx/pdfrx.dart';

import '../data/courses.dart';
import 'sorter_config.dart';

class SortResult {
  const SortResult(this.course, this.by, this.reason, {this.pages = 0});
  final String course; // '' = could not tell
  final String by; // name | keywords | ai | ''
  final String reason;
  final int pages;
}

class Sorter {
  static final _codeRe = RegExp(r'\b(FSEN|CSC|ENT|SEN|COS|MTH|IFT)[\s_\-]*(\d{3})\b', caseSensitive: false);
  // Any course-code-looking thing (CHM 102, APH102, GST 111...), to spot PDFs for other courses.
  static final _anyCodeRe = RegExp(r'(?:^|[^A-Za-z])([A-Za-z]{3,4})[\s_\-]*(\d{3})(?!\d)');

  /// The course codes mentioned in [s], most-mentioned first (only your courses count).
  static Map<String, int> _codes(String s) {
    final hits = <String, int>{};
    for (final m in _codeRe.allMatches(s)) {
      final prefix = m.group(1)!.toUpperCase();
      final code = prefix == 'FSEN' ? 'FSEN${m.group(2)}' : '$prefix ${m.group(2)}';
      if (courseByCode(code) != null) hits[code] = (hits[code] ?? 0) + 1;
    }
    return hits;
  }

  static String? _top(Map<String, int> m) {
    if (m.isEmpty) return null;
    final e = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return e.first.key;
  }

  /// Reads the text of the first [maxPages] pages.
  static Future<(String, int)> readText(File f, {int maxPages = 4}) async {
    PdfDocument? doc;
    try {
      doc = await PdfDocument.openFile(f.path);
      final b = StringBuffer();
      for (final p in doc.pages.take(maxPages)) {
        final t = await p.loadText();
        if (t != null) b.write('${t.fullText}\n');
      }
      return (b.toString(), doc.pages.length);
    } catch (_) {
      return ('', 0);
    } finally {
      await doc?.dispose();
    }
  }

  static Future<SortResult> sort(File f, String name) async {
    final (text, pages) = await readText(f);
    return decide(name, text, pages: pages);
  }

  /// Picks the course from the file name and the text of the first pages.
  static Future<SortResult> decide(String name, String text, {int pages = 0}) async {
    // 1. Code in the file name, then in the text.
    final inName = _top(_codes(name));
    if (inName != null) return SortResult(inName, 'name', 'Code in the file name', pages: pages);
    final inText = _top(_codes(text));
    if (inText != null) return SortResult(inText, 'name', 'Code written in the PDF', pages: pages);

    // A different course's code in the file name (e.g. CHM 102): only file it if the topics clearly match.
    String? foreign;
    for (final m in _anyCodeRe.allMatches(name)) {
      final p = m.group(1)!.toUpperCase();
      if (RegExp(r'^\d').hasMatch(p) || ['PAGE', 'WEEK', 'PART', 'UNIT', 'NOTE', 'TEST'].contains(p)) continue;
      foreign = '$p ${m.group(2)}';
      break;
    }

    // 2. Keywords.
    final lower = ' ${'$name $text'.toLowerCase().replaceAll(RegExp(r'[_\-]+'), ' ')} ';
    final scores = <String, int>{};
    for (final c in courses) {
      var n = 0;
      for (final k in c.keywords) {
        n += RegExp('\\b${RegExp.escape(k)}', caseSensitive: false).allMatches(lower).length;
      }
      scores[c.code] = n;
    }
    final ranked = scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final best = ranked[0], second = ranked[1];
    if (foreign != null) {
      final guess = best.value >= 3 && best.value >= second.value * 1.5 ? ' Maybe ${best.key}?' : '';
      return SortResult('', '', 'Looks like $foreign, which is not one of your courses.$guess', pages: pages);
    }

    if (best.value >= 6 && best.value >= second.value * 2) {
      return SortResult(best.key, 'keywords', 'Matched ${courseByCode(best.key)!.title} topics', pages: pages);
    }

    // 3. Free Cloudflare AI (one retry if the first try fails).
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
        final req = await client.postUrl(Uri.parse(sorterUrl));
        req.headers.set('authorization', 'Bearer $sorterToken');
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode({'name': name, 'text': text.length > 6000 ? text.substring(0, 6000) : text})));
        final res = await req.close().timeout(const Duration(seconds: 30));
        final body = jsonDecode(await res.transform(utf8.decoder).join()) as Map;
        client.close();
        final code = body['course'] as String?;
        final conf = (body['confidence'] as num?)?.toDouble() ?? 0;
        final why = '${body['reason'] ?? ''}';
        if (code != null && conf >= 0.6) return SortResult(code, 'ai', why, pages: pages);
        if (code != null) return SortResult('', '', 'Maybe $code? $why', pages: pages);
        return SortResult('', '', why.isEmpty ? 'Doesn\'t look like any of your courses' : why, pages: pages);
      } catch (_) {
        if (attempt == 0) continue;
        // Offline: fall back to the best keyword guess if there is one.
        if (best.value >= 3 && best.value > second.value) {
          return SortResult(best.key, 'keywords', 'Matched ${courseByCode(best.key)!.title} topics (offline guess)', pages: pages);
        }
        return SortResult('', '', text.trim().isEmpty ? 'No readable text (scanned?). Move it yourself.' : 'Offline. Tap Sort PDFs when you\'re online.', pages: pages);
      }
    }
    return SortResult('', '', 'Could not sort', pages: pages);
  }
}
