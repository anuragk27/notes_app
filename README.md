# Notes App

A clean, Google Keep–inspired Notes application built with **Flutter** and **Cloud Firestore**. Create, search, archive, soft-delete, and export notes as formatted PDFs with real-time cloud sync.

## Features

- **Real-time Cloud Sync** — Notes are stored in Firebase Cloud Firestore (`notes` and `deleted_notes` collections) and update live across screens.
- **Create & Edit Notes** — Clean distraction-free editor that saves automatically on back navigation or check-button tap.
- **Search & View Controls** — Filter notes by title or body, switch between **Grid** and **List** layouts, and reverse sort order.
- **Archive** — Archive and unarchive notes from the card menu with quick **Undo** support.
- **Trash (Deleted Notes)** — Soft-delete notes into the `Deleted` view, with options to **Restore** or **Permanently Delete**.
- **PDF Export & Sharing** — Preview, print/download, and share any non-empty note as a paginated A4 PDF (`pdf` and `printing`).
- **Device Preview (Debug)** — Built-in `device_preview` wrapper for testing responsive layouts in debug builds.

## Tech Stack

- **Framework:** Flutter (Dart SDK `^3.12.2`)
- **Backend / Database:** Firebase Core (`firebase_core`), Cloud Firestore (`cloud_firestore`)
- **UI:** Material 3 (`material_ui`), `cupertino_icons`
- **PDF & Printing:** `pdf`, `printing`
- **Dev Tools:** `device_preview`, `flutter_lints`, `flutter_launcher_icons`

## Project Structure

```text
lib/
├── main.dart                     # App entry point, Firebase & DevicePreview setup
├── firebase_options.dart         # FlutterFire generated configuration
├── models/
│   └── note.dart                 # Note data model & Firestore serialization
├── screens/
│   ├── home_page.dart            # Main notes feed, search bar, grid/list toggle
│   ├── note_editor_page.dart     # Create & edit note screen
│   ├── deleted_notes_page.dart   # Trash view with restore & permanent delete
│   └── pdf_preview_page.dart     # PDF preview, download & share screen
├── services/
│   ├── firestore_service.dart    # Firestore CRUD, archive, and trash operations
│   └── pdf_service.dart          # PDF generation, download, and share logic
└── widgets/
    ├── keep_drawer.dart          # Navigation drawer (All Notes, Archive, Deleted)
    └── note_card.dart            # Note card UI & action menu
test/
├── pdf_service_test.dart
└── widget_test.dart
```

---

## How to Clone and Run

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) installed (Dart SDK `^3.12.2`)
- An emulator, simulator, connected device, or desktop/web target
- *(Optional)* Your own Firebase project if you want to connect a separate Firestore database (ensure Firestore read/write rules are configured)

### Steps

1. **Clone the repository**

   ```bash
   git clone https://github.com/anuragk27/flutterproject.git
   cd flutterproject
   ```

2. **Install dependencies**

   ```bash
   flutter pub get
   ```

3. **(Optional) Configure your own Firebase project**

   If you want to point the app to your own Firebase project, install the FlutterFire CLI and regenerate `lib/firebase_options.dart`:

   ```bash
   flutterfire configure
   ```

4. **Run the app**

   ```bash
   flutter run
   ```

   To run in debug mode **without** Device Preview:

   ```bash
   flutter run --dart-define=DEVICE_PREVIEW=false
   ```

5. **Run tests**

   ```bash
   flutter test
   ```
