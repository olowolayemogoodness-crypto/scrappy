<p align="center"><img src="assets/branding/logo.png" width="120" alt="Scrappy logo"></p>

<h1 align="center">Scrappy</h1>
<p align="center">A handwriting notes app for students, built with Flutter.</p>

<p align="center"><a href="https://github.com/olowolayemogoodness-crypto/scrappy/releases/tag/v1.0.0"><b>Download the Android app</b></a></p>

## What it does

- **Write by hand** on lined paper with a pen, highlighter, eraser and lasso. Palm rejection and pen-only mode for tablets.
- **Handwriting becomes text** using Google ML Kit, on the device. A maths mode reads powers, fractions and square roots from the shape of your strokes.
- **PDFs sort themselves** into your courses: keywords first, then a Cloudflare Workers AI model when it isn't sure.
- **Flashcards from your notes.** Any line ending in "?" becomes a question, and the lines under it become the answer. Reviews are spaced out with the Leitner system.
- **Search, tags and pins** across notes and PDFs.
- **Backup and restore** everything to a single zip file.
- **Dark mode and colour themes.**

## Screenshots

<p>
<img src="assets/screenshots/1_home.png" width="30%">
<img src="assets/screenshots/2_unsorted.png" width="30%">
<img src="assets/screenshots/3_editor.png" width="30%">
</p>

## Run it yourself

```bash
flutter pub get
flutter run
```

PDF sorting with AI needs `lib/services/sorter_config.dart` (not in git, because it holds a key):

```dart
const sorterUrl = 'https://<your-worker>.workers.dev/classify';
const sorterToken = '<your token>';
```

The Cloudflare Worker that does the sorting is in [`worker/`](worker). Without a key, keyword sorting still works.

## Tests

```bash
flutter test
```
