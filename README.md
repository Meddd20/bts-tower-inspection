# SiteCheck

**Field inspection, offline-first.** A Flutter app for BTS tower technicians to conduct structured inspections, capture photos, and sync data to the cloud -- even with no signal.

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-%3E%3D3.1.3-0175C2?logo=dart)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey)
![License](https://img.shields.io/badge/License-Proprietary-red)

---

## Project Overview

SiteCheck is a mobile inspection tool built for telecom field engineers working on BTS (Base Transceiver Station) towers. Technicians complete structured checklists, photograph equipment, and record GPS-tagged findings -- all without requiring a live connection. Once connectivity is restored, a built-in sync engine pushes queued data to the backend automatically. The offline-first design is what separates SiteCheck from generic form apps: it never blocks a technician mid-inspection due to poor signal.

---

## Features

- Structured inspection checklists with per-item status tracking
- Photo capture with on-device compression before storage
- GPS location tagging on each inspection record
- Secure local credential storage with encrypted SQLite via Drift
- Offline-first sync queue: records saved locally, pushed when online
- Auth-gated routing with automatic redirect on session state change
- Connectivity-aware sync dashboard showing pending and completed uploads

---

## Screenshots

> Screenshots coming soon. Place mockups or recordings in `docs/screenshots/` and reference them here.

```
docs/
  screenshots/
    login.png
    inspection_list.png
    checklist_detail.png
    sync_dashboard.png
```

---

## Architecture and Tech Stack

| Layer | Choice |
|---|---|
| Framework | Flutter |
| Language | Dart >=3.1.3 |
| State management | Riverpod (flutter_riverpod ^3.3.1) |
| Routing | GoRouter ^17.2.2 |
| Local database | Drift (SQLite ORM) + sqlite3_flutter_libs |
| Secure storage | flutter_secure_storage |
| HTTP client | Dio ^5.9.2 with auth interceptor |
| Geolocation | geolocator ^14.0.2 |
| Image handling | image_picker + flutter_image_compress |
| Code generation | build_runner + drift_dev |

The app follows a clean architecture layout: `features/` contains self-contained modules (auth, inspection, photo, sync), each with its own repository, provider, and UI layers. The sync engine uses a queue table in the local Drift database to track records pending upload.

---

## Setup and Installation

**Prerequisites**

- Flutter SDK (channel stable, 3.x recommended)
- Dart SDK >=3.1.3
- Android Studio or Xcode for device/emulator targets
- Java 17 (required by the Android Gradle build)

**Steps**

```bash
git clone https://github.com/your-org/bts_tower_inspection.git
cd bts_tower_inspection
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

If targeting Android, ensure your `JAVA_HOME` points to a Java 17 installation before running `flutter run`.

---

## Roadmap and Status

| Feature | Status |
|---|---|
| Auth flow (login, secure token storage) | Done |
| Inspection checklist CRUD | Done |
| Photo capture and compression | Done |
| GPS tagging on inspections | Done |
| Offline sync queue | Done |
| Sync dashboard UI | Done |
| Backend API integration (endpoints + auth interceptor) | Done |
| Sync engine reliability (retry logic, queue cleanup, error state) | In progress |
| Push notifications for sync failures | Planned |
| PDF report export | Planned |
| Multi-site / multi-technician support | Planned |
