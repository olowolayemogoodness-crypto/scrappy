import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'core/theme.dart';
import 'data/library.dart';
import 'data/settings.dart';
import 'screens/home_page.dart';

class AppScope extends InheritedWidget{
    const AppScope({super.key, required this.lib, required this.settings, required super.child});
    final Library lib;
    final AppSettings settings;
    
    static AppScope of (BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!;

    @override
    bool updateShouldNotify(AppScope oldWidget) => false;
}
extension Scope on BuildContext{
    Library get lib => AppScope.of(this).lib;
    AppSettings get settings => AppScope.of(this).settings;
}

class NotesApp extends StatelessWidget{
    const NotesApp({super.key, required this.lib, required this.settings});
    final Library lib;
    final AppSettings settings;

    @override
    Widget build(BuildContext context) => AppScope(
        lib: lib,
        settings: settings,
        child: ListenableBuilder(
            listenable: settings,
            builder: (context, _){
                final seed = Color(settings.accent);
                return MaterialApp(
                    title: 'Scrappy',
                    debugShowCheckedModeBanner: false,
                    themeMode: settings.themeMode,
                    theme: buildTheme(seed, Brightness.light),
                    darkTheme: buildTheme(seed, Brightness.dark),
                    home: const Homepage(),
                );
            }),
    );
}