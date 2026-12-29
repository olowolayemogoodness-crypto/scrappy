import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';

import 'app.dart';
import 'data/library.dart';
import 'data/settings.dart';
import 'data/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await pdfrxFlutterInitialize();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final store = NoteStore();
  await store.init();
  final lib = Library(store)..load();
  runApp(NotesApp(lib: lib, settings: AppSettings(store)));
}
