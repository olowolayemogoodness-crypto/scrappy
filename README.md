SCRAPPY 


My name is Olowolayemo Goodness Olusore, I am a student of the Federal University of Technology Akure, Nigeria. I built "Scrappy", a note taking app on the tablet that automatically reads my handwriting and makes I =t easier for the notes to autocorrect and keep it as a default human writing. One of the problems I had with her note taking apps was that they did not have everything I needed, I needed something  to read my handwriting and set it to a default font rather than keep my own handwriting because my handwriting is not really legible to read, and I also needed something  for effective file organization. For instance, I have SEN 101 pdf and IFT 207 pdfs, I still needed a way to keep my notes and pdfs into each course folder. Most apps that sole this exist on iPads but I use an android tablet. So I started the app by hardcoding the courses I offer this semester which are SEN, IFT, COS, CSC and MTH.
Questions to answer in your own words:


The App Tech Stack
App 
- Flutter 3.44 / Dart 3.12, one codebase. Main target: Android tablets (tested on
  a Redmi Pad). It also builds for iOS and macOS.
- No backend database: everything is saved as JSON files on the device.

Packages (pubspec.yaml)
- google_mlkit_digital_ink_recognition: turns pen strokes into text, on the
  device. Downloads a ~20 MB language model once, then works offline.
- pdfrx: opens PDFs, renders page thumbnails, and pulls out the text to be used for
  sorting.
- file_picker: picks PDFs to import and saves and also opens backup files.
- archive: builds and reads the backup .zip.
- image_picker: adds photos into a note.
- path_provider: finds the app's private storage folder.
- google_fonts: handwriting-style fonts (Caveat, Kalam, Patrick Hand ...) used to
  show your converted text.

Cloud (PDF sorting)
- A Cloudflare Worker (JavaScript, in the worker/ folder) using Cloudflare
  Workers AI with Meta's Llama 3.3 70B model.
- The app sends the PDF's name plus the text of its first pages. The worker
  answers with { course, confidence, reason }.
- Protected with a secret Bearer token, so only your app can call it.

Testing / tools
- flutter_test: 6 unit tests (dates, saving notes, flashcards, spaced
  repetition, backup round trip, rejecting a fake backup).
- flutter analyze (lints) shows 0 issues.
- Hackatime for tracking hours, and Git + GitHub.


The app Architecture  
Folder layout (lib/):
  core/       format.dart (dates, ids), theme.dart (light/dark themes from one
              accent colour)
  data/       models/ (Note, Item types, PdfDoc, Flashcard), store.dart (reads
              and writes the JSON files), library.dart (the app's state,
              a ChangeNotifier), settings.dart, courses.dart (your courses +
              keywords), backup.dart (zip export/import)
  services/   recognizer.dart (ML Kit), math_reader.dart (maths from strokes),
              sorter.dart (PDF sorting), sorter_config.dart (secret, not in git)
  editor/     the handwriting editor, split into 5 files with Dart "part"
              files: page, input (pen/touch), tools, sheets (menus), view
              (drawing). Plus painters.dart (draws ink, paper lines) and
              fonts.dart.
  widgets/    reusable pieces (cards, PDF tile, bottom sheets)
  screens/    home, course page, PDF reader, search, flashcards, study,
              settings
  app.dart    AppScope (an InheritedWidget) that gives every screen the library
              and settings: context.lib, context.settings
  main.dart   starts everything

Data on the device (app_flutter/edulink_notes/):
  notes/<id>.json   one file per note (strokes, text lines, bullets, images)
  pdfs/             the PDF files
  pdfs.json         list of PDFs + which course each one is in
  flashcards.json   cards + their Leitner box and due date
  images/           photos added to notes
  settings.json     theme, accent colour, pen-only mode, palm guard
Files are written "safely": write to a .tmp file, then rename it, so a crash
mid-save can't corrupt a note.

Handwriting -> text
- every  pen stroke is saved as a list of points (x, y, time). When you tap "Write", the strokes on a line go to ML Kit, which returns the text plus alternatives. The text is placed on the same ruled line.
- Maths mode (math_reader.dart) does its own work before ML Kit. it cuts off small raised strokes as powers, so x² stays x² instead of "x2" there is a flat bar with writing above and below = a fraction, a tick with a long roof = a square root, and what's under it is the inside and two crossing strokes = x (in maths it's almost always x, not k or 8). Also a digit-looking letter becomes a digit when the writing looks like a number

PDF sorting (sorter.dart), in 3 steps, cheapest:
  1. Course code in the file name or text (e.g. "SEN 201") -> filed straight away.
  2. Keyword scoring: count each course's keywords in the text. If one course
     clearly wins (6+ hits and twice the runner-up), file it.
  3. Otherwise ask the Cloudflare AI worker. Only accept its answer if
     confidence >= 0.6. If offline, fall back to the best keyword guess, or
     leave the PDF in "Unsorted" with a reason.
Cloudlflare AI worker was chosen because it is cheap

Flashcards
- Flashcard.fromNote groups converted text by line. A line ending in "?" starts
  a card, and the next lines (within 2 lines) are the answer.
- Leitner spaced repetition: boxes with gaps of 0, 1, 3, 7 and 16 days. Knew it
  -> move up a box; missed it -> back to box 0.

Backup
- Zips everything in the app folder (except settings) with a marker file.
  Restore checks for the marker, keeps whichever version of a note is newer,
  and merges PDFs and flashcards by id, so nothing gets duplicated.


 PROBLEMS AND STRUGGLES (these really happened during this build)
Pick the ones you remember best and tell them your way.

1. Not losing my old notes
   The data only lived on my tablet. `flutter install` uninstalls the app first, which wipes its data. I had to keep the same app id (com.joinedulink.edulink_notes) and the same save folder and format, and
   always use `flutter run` and  before installing, I backed up all 12 notes from the tablet with adb. I initially started the rough app with an app named edulink notes before using srappy as the main project.

2.While rebuilding the app I encountered some micro errors
fromMicrosecondsSinceEpoch instead of fromMillisecondsSinceEpoch, so dates were wrong. 'course' in quotes in pdf_doc.dart, so every PDF saved its course as the word "course" misspelled font names ("Gloria Halleluyah") that would crash the font picker, typos in the sorting keywords ("software engneering") that made sorting worse so to avoid future errors I flutter analyzed after every file.

3. My secret key almost went public
   The PDF sorter needs a secret token. I kept it out of git with .gitignore,
   but the first release APK had the key compiled inside it. Anyone could have
   unzipped the APK and used up my Cloudflare AI quota. I rebuilt the public APK
   with an empty key and searched the APK's code to prove the key wasn't in it.

4. The release build crashed on launch, but the debug build was fine
   The R8 code shrinker removed a class that WorkManager (used by a plugin)
   creates by reflection, so the app crashed before Flutter even started. I
   found it with `adb logcat` ("Failed to create an instance of
   androidx.work.impl.WorkDatabase") and fixed it by turning off minify/shrink
   for release.

5. Testing on a real tablet over flaky internet
   I ran the app on my Redmi Pad over wireless debugging (adb pair / connect).
   My Mac was on my phone's hotspot, the connection kept dropping, and the
   tablet's port changed every time it slept. Gradle downloads also failed
   halfway on bad internet. Hackatime couldn't send my coding time either, but
   it saves it offline and syncs later.

6. Handwriting recognition needs a one-time download
   ML Kit's model is ~20 MB and needs internet the first time, so the editor
   shows a banner while it downloads and a message if you're offline.

7. Reading maths is hard
   ML Kit reads text well, but maths isn't a line of words: "x²" came out as
   "x2", and fractions came out as three separate lines. I wrote my own
   stroke-geometry rules (powers, fractions, roots, x vs 8).



5. SETUP INSTRUCTIONS 

A) Just try the app (Android phone or tablet)
   1. On your Android device, open
      https://github.com/olowolayemogoodness-crypto/scrappy/releases/tag/v1.0.0
   2. Download scrappy.apk.
   3. Open it. If Android asks, allow "Install unknown apps" for your browser or
      Files app.
   4. Open Scrappy. The first time you tap "Write" in a note, it downloads the
      handwriting model (~20 MB), so be online once.
   Note: the public APK has no AI key, so PDF sorting uses keywords only
   (course codes + topic words). Everything else works fully.
   Needs Android 7.0+ and a 64-bit device (almost every phone or tablet from
   2017 on).

B) To Build it from source:
   Requirements: Flutter 3.44+ (Dart 3.12+), Android Studio or the Android SDK,
   and a device or emulator with USB/wireless debugging on.
     git clone https://github.com/olowolayemogoodness-crypto/scrappy.git
     cd scrappy
     flutter pub get
     flutter run
   Optional, for AI PDF sorting: create lib/services/sorter_config.dart:
     const sorterUrl = 'https://<your-worker>.workers.dev/classify';
     const sorterToken = '<your secret token>';
   Without this file the app won't compile, so if you don't want AI sorting,
   create it with an empty token: const sorterToken = '';
   The file is in git.ignored on purpose 
   
   Run the tests:   flutter test
   Check the code:  flutter analyze
   Build an APK:    flutter build apk --release

C) Deploy your own sorting worker 
   Requirements: a free Cloudflare account and Node.js.
     cd worker
     npx wrangler login
     npx wrangler deploy
     npx wrangler secret put APP_TOKEN     (type any long random string)
   Put the worker's URL + /classify and the same token into sorter_config.dart.
   Test it:
     curl -X POST https://<your-worker>.workers.dev/classify \
       -H "authorization: Bearer <token>" -H "content-type: application/json" \
       -d '{"name":"SEN 201 week 3","text":"waterfall model, requirements, testing"}'

D) How to use it (like "controls" for a game)
   - + Add -> Write a note: handwrite on lined paper.
   - Toolbar: pen, highlighter, eraser, lasso (select + move), hand (scroll),
     4 ink colours.
   - "Write": turn the handwriting into text.  "Math": read maths.
   - + Add -> Add PDF: pick one or more PDFs, which are sorted automatically.
     Wrongly filed? Tap "Move to ..." on the PDF.
   - Flashcards icon (top bar): study cards made from lines ending in "?".
   - Search icon: search notes, PDFs and #tags. Long-press a card to pin or tag.
   - Settings: dark mode, accent colour, pen-only mode, palm rest guard,
     backup/restore.



6. AI DISCLOSURE 
- I used Claude (Anthropic's AI, through Claude Code) as a helper on this
  project.
- Claude helped me in finalizing the project when I had issue with the pen recognition distinguishing between notes and numbers.
- When I got stuck near the end, Claude wrote the last screens study, deck, flashcards, search, and course, settings
  and fixed copy mistakes in earlier files.
- Claude also helped with: debugging (the release crash, the key leak), the unit
  tests, the logo/icon/splash script, building the APK and the GitHub release,
  and running the app on my tablet.
- The idea, the features, my notes and courses, testing on my own tablet, the
  demo video, and this README are mine.


7. IMAGES 
Already in the repo:
  assets/branding/logo.png
  assets/screenshots/1_home.png
  assets/screenshots/2_unsorted.png
  assets/screenshots/3_editor.png



8. THE DEMO LINK

"missing/corrupt".
Watch the demo: https://youtube.com/shorts/ECrpC0GYiVc?si=sXHjNeWxTr_UkD7n
download the android release https://github.com/olowolayemogoodness-crypto/scrappy/releases/tag/v1.0.0




Rewrote the README myself with my idea, problems I faced, the tech stack, an AI
disclosure, screenshots and full setup instructions (install the APK, build
from source, deploy the worker, how to use it). Replaced the demo link with a
demo video, since the APK only opens on Android.
