# My Courses Notebook

**Mobile Applications Development · Phase 1 · Flutter**

A student can keep a notebook for each university course, find an entry by a phrase in its content, and see event dates across all courses. The app opens with four example courses and ten editable entries. All sample names, codes and dates are illustrative.

| My Courses | Course notebook | Important Dates |
| --- | --- | --- |
| ![Four notebook covers](docs/courses.png) | ![Course details and two filters](docs/notebook.png) | ![All dated entries in calendar order](docs/dates.png) |

## Run in VS Code on Windows

1. Extract the ZIP. In VS Code, choose **File → Open Folder** and select the `my_courses_notebook` folder containing `pubspec.yaml`.
2. Start an Android emulator in Android Studio's **Device Manager** or connect an Android phone with USB debugging enabled. The Android build supports API 24 and higher.
3. Open **Terminal → New Terminal** in VS Code and run the commands below.

```powershell
flutter doctor
flutter pub get
flutter devices
flutter run
```

If Flutter lists multiple targets, choose the Android device. With the Flutter extension, you can also select the device in the VS Code status bar and press **F5**. To stop a terminal run, press **q** in the terminal.

**Browser option.** Run `flutter run -d chrome --web-port=7357` on a computer with Chrome. Reusing the same port and browser profile keeps the same local browser storage between runs.

**Build environment.** Tested with Flutter 3.38.9, Dart 3.10.8 and JDK 17. The Android build used SDK platforms 35 and 36, Build Tools 35.0.0 and 36.0.0, NDK 28.2.13676358 and CMake 3.22.1. Android Studio's SDK Manager can install missing components. The first build needs internet access to fetch packages. No API keys or backend setup are needed.

## Two-minute demonstration

| Action | Expected result |
| --- | --- |
| Search **time quantum** on My Courses. | **Round-robin scheduling** appears because the phrase is in the content. Clear the search. |
| Open **Mobile App Development**, select **Lecture note** and **Bookmarked**. | **Introduction to StatefulWidget** is the only match. Set both filters back to **All types** and **All entries**. |
| Open **Flutter navigation guide**. | A selectable URL and a button to open the Flutter documentation appear. Return to the course. |
| Add a note with a title, content, event date and bookmark. Optionally attach an image. | The note appears in its notebook, Bookmarks and Dates. Tap the image in Entry details to zoom in. |
| Edit the content, then close and reopen the app. | The saved change, original creation time, image and bookmark remain. |
| Create a temporary course, change its icon, add an entry and delete the course. | Confirmation shows how many entries will be deleted. Other notebooks remain intact. |
| Tap the initials at the top right, log out and create a local profile with a sample email. | The new profile starts empty. Log out and choose **Open demo notebook** to return to the previous data. |

## Rules and scope

- Course name and code are required. Instructor and description are optional. Each course has a color and an icon.
- Each entry belongs to one course. The five types are **Lecture note**, **Important date**, **Announcement**, **Resource** and **General note**. A title and content are required. An Important date also requires an event day. Other entries can have an optional event day.
- Notebook search checks the title and content without case sensitivity. Combine a type with either bookmark status. Most lists show recent entries first. Dates includes every entry with an event day, ordered from earliest to latest and grouped by month.
- Each entry can contain one local image of up to 2 MB after processing. The image is stored alongside the entry. Resource links open in the device's browser.
- **Local profiles are for demonstration only.** An email selects a notebook without verifying identity. Use non-sensitive test data. Data stays on this installation or browser origin. Clearing its storage removes the notebooks. Supabase authentication, cloud storage and access policies belong to Phase 2. The AI assistant belongs to Phase 3.

## Code guide

| File or directory | Responsibility |
| --- | --- |
| `lib/main.dart` | Opens the local database, displays loading or retry states with `FutureBuilder`, and chooses the initial screen. |
| `lib/models.dart` | Defines `Course`, `NotebookEntry`, `EntryType` and `Notebook`. Handles JSON conversion, search, filters and ordering. |
| `lib/data/notebook_store.dart` | Saves updates through Hive, notifies the UI via `ChangeNotifier` and supplies the active notebook. Deleting a course also removes its entries. |
| `lib/data/sample_notebook.dart` | Creates the sample courses and relative event dates on first use. |
| `lib/screens/` | Holds navigation, course and entry screens, forms, dates, bookmarks and profiles. Form input and filters use local `setState`. |
| `lib/ui/` | Shares styles, notebook covers, entry rows, bookmarks, filters, confirmation dialogs and form controls. |
| `test/` | Tests models, real local storage and interactions with Flutter widgets. |

## Verify or rebuild

```powershell
flutter analyze
flutter test
flutter build apk --release
```

The APK is generated at `build/app/outputs/flutter-apk/app-release.apk`. The Gradle configuration uses a local debug signing key for a classroom installation. A build on another computer may use a different key. Use a separate emulator for development if you want to keep data from a previously installed APK.

## References

- **My Courses Notebook** project brief, sections 2.2–2.4, 4, 5.1, 6 and 7. Section 6 defines the Phase 1 deliverables as a working Flutter application and its source code.
- Course examples on Dart callbacks, Flutter stateful widgets and FutureBuilder.
- Flutter guides for [navigation](https://docs.flutter.dev/cookbook/navigation/navigation-basics), [form validation](https://docs.flutter.dev/cookbook/forms/validation), [state management](https://docs.flutter.dev/data-and-backend/state-mgmt/simple) and [widget testing](https://docs.flutter.dev/cookbook/testing/widget/introduction).
- Package references for [Hive CE Flutter](https://pub.dev/packages/hive_ce_flutter), [image_picker](https://pub.dev/packages/image_picker), [url_launcher](https://pub.dev/packages/url_launcher) and [intl](https://pub.dev/packages/intl). Bundled font licenses are in `assets/fonts`.
