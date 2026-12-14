# Book Borrowing Tracker

## Project Overview

Book Borrowing Tracker is a Flutter application for managing a small book
collection and tracking borrowing activity. It is intended for students and
library users who need a simple way to view book availability, record
borrowing and returns, and review borrowing history.

The app stores books and borrowing-history entries in Firebase Realtime
Database through its REST API.

-----------------------------------------------------------

## Project Objectives

- Make it easy to browse and manage a book collection.
- Track whether each book is available or borrowed, including its due date.
- Keep a searchable, filterable history of borrowing and return activity.
- Present collection statistics in a responsive interface.

-----------------------------------------------------------

## Developer Information

- Student: Daryl Mark C. Gabuya
- Course: CSIT284 — Platform-based Development (Mobile)
- Section: G02

-----------------------------------------------------------

## Features

- Demo sign-in by entering the student ID configured in `lib/main.dart`.
- Browse and search the collection; sort books by title.
- Add, edit, and delete book records.
- Borrow and return books, with a 14-day due date when borrowed.
- Display available, borrowed, due-soon, and overdue status.
- Search and filter borrowing history by action; entries are grouped by date.
- View total, available, borrowed, and overdue collection statistics.
- Responsive navigation and layouts for narrow and wide screens.
- Loading, validation, empty, and request-error feedback.

-----------------------------------------------------------

## Technology Stack

- **Flutter / Dart** — cross-platform application and UI.
- **`http` package** — HTTP requests to the database REST API.
- **Firebase Realtime Database** — persistent book and borrowing-history data.
- **`flutter_test`** — widget and behavior tests.

This project uses the Firebase Realtime Database REST API; it does not use
Firebase Authentication or the Firebase Flutter SDK.

-----------------------------------------------------------

## Project Structure

```text
lib/
  main.dart                         App theme and demo sign-in gate
  models/                           Book and borrowing-history data models
  screens/                          Login, collection, history, and profile
  services/                         Firebase Realtime Database REST client
  widgets/                          Collection, book-item, and dialog widgets
```
-----------------------------------------------------------

## Installation and Setup

### Prerequisites

- Flutter SDK with a Dart SDK compatible with the constraint in `pubspec.yaml`.
- An available Flutter target, such as Chrome or an Android emulator/device.
- Access to the Firebase Realtime Database configured in
  `lib/services/realtime_database_service.dart`.

### Run locally

Clone the repository and enter its folder:

```powershell
git clone https://github.com/lorieemaee/CSIT284-Capstone-Gabuya.git
cd CSIT284-Capstone-Gabuya
```

Then fetch dependencies, run the tests, and launch the app from the repository
root:

```powershell
flutter pub get
flutter run -d chrome
```

Sign in using the student ID configured in `lib/main.dart`. For an Android
emulator or connected device, replace `-d chrome` with the appropriate Flutter
target (or omit the device flag to select one interactively).

The database URL is configured in `RealtimeDatabaseService`. No Firebase
service-account key or `google-services.json` file is required by this
REST-based implementation. If using a different database, update the host
there and ensure its Realtime Database rules permit the intended requests.

-----------------------------------------------------------

## Database Structure

The app reads and writes two paths:

```text
books/
  <book-id>/
    title: string
    author: string
    isBorrowed: boolean
    dueDate: ISO-8601 string or null

borrowing-history/
  <entry-id>/
    message: string
    timestamp: ISO-8601 string
```

If the `books` path is empty, the app initializes it with sample books.

-----------------------------------------------------------

## Screenshots

  - Sign-in Page:
    ![Sign-in page](image.png)

  - Book Collection Page:
    ![Book collection page](image-1.png)

  - Borrowing History Page:
    ![Borrowing history page](image-2.png)

  - Profile Page:
    ![Profile page](image-3.png)

-----------------------------------------------------------

## Known Limitations

- Sign-in is a demo gate, not secure authentication. Its expected ID is
  hardcoded in the client and checked locally.
- Borrowing-history entries are shared in one database path and are not tied
  to an authenticated student.
- The app does not prevent two users from borrowing the same book concurrently.
- Database security rules are managed in Firebase and are not included in this
  repository. Need reviewing before exposing real data or deploying publicly.
- There is no live database subscription; data is loaded when the collection
  screen starts and changes are written through REST requests.

-----------------------------------------------------------

## Future Improvements

- Add Firebase Authentication and associate records with authenticated users.
- Enforce authorization and borrowing constraints with secure database rules
  and server-side transactions.
- Support multiple library roles, such as student and librarian.
- Add automated deployment, release builds, and broader integration testing.

