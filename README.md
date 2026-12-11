# Notice 101

A single-screen student notice board app built with Flutter. This project focuses on calm design, scannability, and robust offline-first state management with optimistic updates.

## Overview

Notice 101 provides a central feed for school announcements, localized in both English and Bangla.

- **Core Features**:
  - Feed of categorized notices (Exams, Classes, General).
  - Localization support with instant toggle.
  - Expandable cards for detailed reading.
  - "Mark all as read" functionality.
- **Bonus Features**:
  - **Optimistic UI**: Mark as read/unread or swipe actions update the UI instantly, with background synchronization.
  - **Swipe Actions**: Swipe left or right to toggle read status with an instant "Undo" option.
  - **Attachment Support**: Notices with links display a chip that copies the URL to the clipboard.
  - **Persistent State**: User read/unread choices are saved to local storage and survive app restarts.

## How to Run

### Requirements
- **Flutter**: 3.13.1
- **Dart**: 3.1.0

### Setup & Execution
1. Fetch packages:
   ```bash
   flutter pub get
   ```
2. Generate code (Riverpod, Freezed, JSON Serializer):
   ```bash
   flutter pub run build_runner build --delete-conflicting-outputs
   ```
3. Run the app:
   ```bash
   flutter run
   ```
4. Run tests:
   ```bash
   flutter test
   ```
5. Static Analysis:
   ```bash
   flutter analyze
   ```

## How to Test the States

The app uses a custom Mock API layer to simulate real-world conditions.

- **Loading State**: Every fetch includes a 5-second delay. You will see the Skeletonizer UI immediately upon opening or reloading.
- **Empty State**: Open `lib/features/notices/data/mock_http_adapter.dart` and uncomment line 55: `// data['notices'] = [];`.
- **Error State**: Tap the three-dot menu in the AppBar and select "Fail next load or save once". Then, pull to refresh or toggle a notice's read state.
- **Rollback Logic**: Trigger a "Fail next save" from the Debug Menu, then mark a notice as read. The UI will update instantly and then revert (rollback) with a descriptive snackbar once the mock "server" fails.
- **Persistence**: Mark a notice as read/unread and restart the app. The status is saved via `shared_preferences`.

## Project Structure

- `lib/core/`: Centralized theme, router, and network providers.
- `lib/features/notices/domain/`: Pure Dart entities, failure types, and repository interfaces.
- `lib/features/notices/data/`: DTOs, Repository implementations, and the Custom Dio Mock Adapter.
- `lib/features/notices/presentation/`: Riverpod controllers and UI widgets.

## Key Decisions

- **Clean Architecture**: Presentation never imports from Data. It only knows about the Domain Repository interfaces and Entities.
- **Custom Dio Adapter**: Instead of mocking the repository, I wrote a `MockHttpClientAdapter` for Dio. This allows the app to exercise the full network stack, including JSON parsing and DTO mapping.
- **Injection of Latency**: A 5s load delay and 500ms save delay are used to ensure the UI handles asynchronous transitions gracefully.
- **Optimistic Updates**: The `NoticeBoardController` uses a revision system. Changes are applied to the UI immediately, and rollbacks only occur if the specific network request for that revision fails.
- **Double Tap Protection**: The controller queues saves per-notice ID, ensuring rapid taps don't trigger redundant network requests or race conditions.
- **Local Filtering**: Filtering for "Unread" is done locally. This prevents an expanded notice from disappearing while the user is still reading it.
- **Accessibility**: Unread notices are distinguished by **bold** weight and a **"New"** badge, not just color, ensuring clarity for all users.
- **Written Brief over Wireframe**: We prioritized the written requirement for relative time ("minutes ago", "yesterday") over the static dates in the wireframes.

## What I Cut
- **Real Backend**: Data is served from local assets through the Dio mock adapter.
- **URL Launcher**: Tapping attachment chips copies the link to the clipboard instead of opening a browser to avoid external dependencies.

## With More Time
- **Pagination/Infinite Scroll**: Implementing `SliverChildBuilderDelegate` for handling thousands of notices efficiently.
- **Search functionality**: Adding a local search bar to filter by notice content.
- **Push Notification integration**: Deep-linking directly to a specific expanded notice.

## AI Usage
- **Claude**: Architectural planning, state management logic, and prompt engineering.
- **Gemini & Copilot**: Code generation for Freezed models, DTOs, and repetitive UI patterns.
- Detailed prompt log: [docs/ai_prompts.md](docs/ai_prompts.md).

## Screenshots and Recording
*Screenshots  will  be found in `docs/screenshots/ ` *
* recording of the app in action: 'docs/recording/'*
