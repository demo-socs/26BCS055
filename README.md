# KeyKeeper (26BCS055)

> **Student:** Mounica Sri P — `26BCS055`  
> **Platform:** Android (Flutter)  
> **Package ID:** `com.keykeeper.app`  
> **Latest Release:** `v1.0.0` — [`apk/KeyKeeper-v1.0.0.apk`](apk/KeyKeeper-v1.0.0.apk) (26.3 MB)  
> **Status:** Completed — Offline & Privacy-First

---

## Description

KeyKeeper is a private, offline-first household item management app built with Flutter and Material 3. It helps families and individuals organize every belonging across a clear **Room → Cupboard → Drawer** hierarchy, attach private storage photos, and **manually mark items directly on zoomable photos** using custom colored pins.

Users can add items with photos, categories, quantities, tags, and descriptions; search instantaneously by name, category, tag, description, or storage location; and filter by room, category, and availability. Items can be moved between locations with full move history, and KeyKeeper's built-in **Borrowers & Lending** system tracks who borrowed what, borrow and due dates, overdue alerts, and return history. All data lives locally inside SQLite (WAL mode with enforced foreign keys) and app-private `.nomedia`-protected storage, with verified offline `.zip` backup and restore.

---

## Key Features

- **Material 3 Four-Tab Shell:** Home dashboard, Locations hierarchy, Search with filters, and Borrowed tracker with light/dark/system themes.
- **Locations CRUD:** Create, edit, and delete **Rooms**, **Cupboards**, and **Drawers** with custom icons, colors, notes, and cascading safety confirmations.
- **Private Camera & Gallery Photos:** Capture or pick storage and item photos and store them exclusively in KeyKeeper's private app storage (`.nomedia` protected).
- **Storage Details & Manual Photo Marking:** View nested storages, photo galleries, and stored items. Pinch-to-zoom storage photos and tap to place, edit, or delete numbered pins linked to items.
- **Items Management & Move History:** Add/edit items with name, category, quantity stepper, tags, description, and optional photo. Move items between locations with recorded move history.
- **Smart Search & Filters:** Search by name, category, tags, description, or location breadcrumb; filter by **Room**, **Category**, and **Availability** (All, Available, Borrowed, Overdue). Results show item photos and full locations.
- **Borrowers & Overdue Tracking:** Manage borrowers, lend items with quantity limits, borrow/due dates, notes, overdue badges, one-tap returns, and complete borrowing history on every Item Details page.
- **Offline Backup, Restore & Privacy:** Export/save a SHA-256 verified `.zip` containing all SQLite tables and private photos; inspect and restore offline anytime. Cloud auto-backup is disabled (`android:allowBackup="false"` and `data_extraction_rules.xml`).

---

## Technology Used

| Category | Technology / Tool |
|---|---|
| **Framework & Language** | Flutter 3.29.3, Dart 3.7.2 |
| **UI & Design** | Material 3 (`ThemeData`, light/dark themes, animations, Hero transitions) |
| **State Management** | `ChangeNotifier` (`KeyKeeperController`) |
| **Database & Persistence** | SQLite (`sqflite` with WAL, `PRAGMA foreign_keys = ON`, indexes), `SharedPreferences` |
| **Media & Private Storage** | `image_picker`, `path_provider`, `uuid` |
| **Offline Backup & Restore** | `archive`, `crypto` (SHA-256), `file_picker`, `share_plus` |
| **Testing** | `flutter_test`, `sqflite_common_ffi`, `flutter analyze` |

---

## Latest Release & APK

- **Version:** `v1.0.0`
- **APK File:** [`apk/KeyKeeper-v1.0.0.apk`](apk/KeyKeeper-v1.0.0.apk) (`26.3 MB`)
- **Build Command:** `flutter build apk --release`

### Install on Android
Copy `apk/KeyKeeper-v1.0.0.apk` to your phone and open it to install (allow "Install unknown apps" if prompted), or install via USB:
```bash
adb install -r apk/KeyKeeper-v1.0.0.apk
```

---

## Testing & Verification

| Check | Command | Result |
|---|---|---|
| Static Analysis | `flutter analyze` | PASS — `No issues found!` |
| Unit & Widget Tests | `flutter test` | PASS — `4/4 tests passed` |
| Release Build | `flutter build apk --release` | PASS — `26.3 MB` (`KeyKeeper-v1.0.0.apk`) |
