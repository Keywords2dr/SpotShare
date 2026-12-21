# SpotShare

SpotShare is a mobile community app for independent travelers to discover and share places: beaches, scenic spots, cafes with great views, local food, camping spots, and cultural landmarks. Each spot comes with practical travel tags: best time to visit, transport options, and an estimated price range.

The app UI is displayed in Vietnamese.

---

## Tech Stack

| Area | Technology |
|---|---|
| Framework | Flutter, Dart SDK `^3.13.7` |
| State management | Riverpod (`flutter_riverpod` 3.x) |
| Routing | GoRouter 18 (`StatefulShellRoute.indexedStack`) |
| UI | Material Design 3, light/dark theme following the system (`CompactUiTheme`) |
| Backend | Firebase Authentication, Cloud Firestore (offline persistence enabled) |
| Sign-in | Email/password, Google |
| Image storage | Cloudinary (unsigned upload preset, images compressed to under 600 KB before upload) |
| Place search | Photon (Komoot), restricted to Vietnam |
| Networking | Dio |
| Other | `image_picker`, `flutter_image_compress`, `cached_network_image`, `flutter_dotenv`, `device_preview` |

---

## Features

**Authentication**
- Sign up, sign in with email or Google, password reset.
- Automatic redirect based on login state (unauthenticated users are sent to the login screen).

**Explore**
- Paginated spot feed with Trending and Newest sorting.
- Filters by category and tags.
- Search spots and search users by `@username`.
- Trending score is computed from likes, rating count, and average rating, decaying over time since posting.

**Spots**
- Create, edit, and delete spots with up to 6 images.
- Address and coordinate suggestions while typing.
- 6 default categories: Beach, Scenic / Check-in, Local Food, Scenic Cafe, Camping / Chill, Heritage / Culture.
- Best-time, transport, and price options change depending on the category.
- Detail page with image carousel, full-screen gallery, and a report option for moderation.

**Social**
- Like and save spots.
- Star ratings with comments and photos, plus threaded replies.
- Spot average rating is updated automatically.

**Profile**
- Unique `@handle` username (3-20 characters: `a-z`, `0-9`, `_`, `.`).
- Edit profile, avatar, and bio.
- Follow and unfollow users, view public profiles.
- Tabs: posted spots, liked spots, saved collections (create, edit, delete collections and assign spots to multiple collections).

**Notifications**
- In-app inbox for likes, reviews, replies, and follows.
- Mark as read, mark all as read, delete, and an unread badge on the navigation bar.

---

## Project Architecture (Feature-First)

```text
lib/
├── main.dart                      # Initializes dotenv, Firebase, Firestore, ProviderScope
├── firebase_options.dart
├── core/
│   ├── constants/                 # Categories, quick tags
│   ├── presentation/              # MainShellScreen, bottom navigation bar
│   ├── router/                    # app_router.dart (GoRouter + auth redirect)
│   ├── services/                  # CloudinaryService, PlaceSearchService
│   ├── theme/                     # app_theme.dart, compact_ui_theme.dart
│   └── utils/                     # Distance, date/time, Cloudinary URL helpers
└── features/
    ├── auth/                      # Sign in, sign up, password reset
    ├── explore/                   # Feed, sorting, filters, search
    ├── spots/                     # Create, view, edit, delete spots, spot likes
    ├── social/                    # Reviews, threaded comments, interactions
    ├── profile/                   # Profile, follow, liked spots, saved collections
    └── notifications/             # Notification inbox
```

Each feature is split into `data`, `domain`, and `presentation` layers. The `data` layer typically contains:

- `XxxLogic`: pure logic, easy to unit test.
- `XxxGateway`: abstract interface.
- `FirestoreXxxRepository`: Firestore implementation.
- `XxxErrorMapper`: maps errors to user-facing messages.

This separation lets tests swap the gateway for a fake.

### Routes

| Route | Screen |
|---|---|
| `/login`, `/register`, `/forgot-password` | Authentication |
| `/explore` | Home (tab 1) |
| `/create` | Create spot (tab 2) |
| `/notifications` | Inbox (tab 3) |
| `/profile` | Profile (tab 4) |
| `/profile/edit` | Edit profile |
| `/users/:uid` | Public profile |
| `/spots/:id` | Spot detail (supports `?reviewId=` to scroll to a review) |
| `/spots/:id/edit` | Edit spot |

### Firestore Collections

`users`, `spots`, `reviews`, `likes`, `collections`, `savedSpots`, `followers`, `following`, `usernames`, `notifications`, `reports`.

---

## Prerequisites

1. **Git**.
2. **Flutter SDK** with Dart `^3.13.7` (as declared in `pubspec.yaml`), added to your `PATH`.
   ```bash
   flutter --version
   flutter doctor
   ```
3. **IDE & target device**:
   - Android: Android Studio or VS Code with the Flutter and Dart extensions, plus an emulator or a physical device with USB debugging enabled.
   - Web: Microsoft Edge or Google Chrome.
4. **Internet connection** for Firebase, Cloudinary, and place search.
5. **Configuration files**:
   - `.env` copied from `.env.example`.
   - `android/app/google-services.json` for Android.

---

## Quick Start Guide

### 1. Clone the Repository

```bash
git clone https://github.com/Keywords2dr/SpotShare.git
cd SpotShare
git checkout dev
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Set Up Environment Variables

Copy `.env.example` to `.env` in the project root:

- Windows (PowerShell):
  ```powershell
  Copy-Item ".env.example" ".env"
  ```
- macOS / Linux / Git Bash:
  ```bash
  cp .env.example .env
  ```

Fill in the values provided by the team lead:

```env
CLOUDINARY_CLOUD_NAME=your_cloud_name
CLOUDINARY_UPLOAD_PRESET=your_unsigned_upload_preset
GEMINI_API_KEY=your_gemini_api_key
```

Place `google-services.json` inside `android/app/`.

### 4. Run the App

```bash
flutter devices
flutter run
flutter run -d edge
```

When running on web in debug mode, the app enables `device_preview` so you can preview multiple device sizes.

### 5. Code Quality and Tests

```bash
dart analyze
flutter test
```

---

## Environment Variables (.env)

| Variable | Description | Status |
|---|---|---|
| `CLOUDINARY_CLOUD_NAME` | Cloudinary account cloud name | In use |
| `CLOUDINARY_UPLOAD_PRESET` | Unsigned upload preset for direct image uploads from the app | In use |
| `GEMINI_API_KEY` | Google Gemini API key for planned AI features | Declared, not used in code yet |

Note: `.env` is listed under `assets` in `pubspec.yaml`, so it is bundled into the build. Do not put high-value secrets in this file.

---

## Testing

The `test/` directory contains widget and logic tests organized by feature:

- `auth`: login, forgot password.
- `explore`: explore feed.
- `spots`: spot detail, spot likes, image carousel.
- `social`: review section.
- `profile`: profile screen, liked spots, saved collections.
- `notifications`: notification inbox.
- `core`: compact navigation UI.

---

## Supported Platforms

The project has platform folders for Android, iOS, Web, Windows, macOS, and Linux. Firebase is configured for Android, iOS, macOS, Web, and Windows (see `firebase.json`). Android and Web are the primary development targets.

---

## Roadmap

Items that have dependencies or configuration in place but are not yet implemented in code:

- **Interactive map** with category markers (`flutter_map`, `latlong2`, and `geolocator` are already added).
- **AI assistant** for spot descriptions and trip itineraries using Gemini (`GEMINI_API_KEY`; the saved collections UI already has a placeholder for this).
- **Push notifications (FCM)**: `firebase_messaging`, the `fcmToken` field, and `firebase-messaging-sw.js` exist, but notifications currently work only in the in-app inbox.