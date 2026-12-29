import 'package:flutter/material.dart';

import 'store.dart';

class AppSettings extends ChangeNotifier {
  AppSettings(this.store);
  final NoteStore store;

  Map<String, dynamic> get _m => store.settings;

  ThemeMode get themeMode => switch (_m['theme']) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
  int get accent => (_m['accent'] as int?) ?? 0xFFEA580C;
  bool get penOnly => _m['penOnly'] == true;
  double get penSize => (_m['penSize'] as num?)?.toDouble() ?? 0;
  String get guard => (_m['guard'] as String?) ?? 'off';
  double get guardSize => (_m['guardSize'] as num?)?.toDouble() ?? 0.28;
  int get lastBackup => (_m['lastBackup'] as int?) ?? 0;

  Future<void> set(String key, Object value) async {
    _m[key] = value;
    notifyListeners();
    await store.saveSettings();
  }

  Future<void> setTheme(ThemeMode mode) => set('theme', mode.name);
}
