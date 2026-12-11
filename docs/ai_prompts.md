# AI Prompts

## Setup Step

This is an existing Flutter project, already connected to GitHub. We are building
"Notice 101", a single-screen notice board. Do ONLY the setup step now: packages
and folder structure. No features or UI yet.

1. Add packages with flutter pub add (do not hand-write version numbers):
   flutter pub add flutter_riverpod riverpod_annotation go_router dio freezed_annotation json_annotation easy_localization shared_preferences connectivity_plus skeletonizer
   flutter pub add dev:build_runner dev:riverpod_generator dev:freezed dev:json_serializable

2. Create this structure, with .gitkeep in empty folders:
   lib/core/config/
   lib/core/theme/
   lib/core/router/
   lib/core/network/
   lib/core/storage/
   lib/features/notices/data/
   lib/features/notices/domain/
   lib/features/notices/presentation/
   assets/translations/en.json   (content: {})
   assets/translations/bn.json   (content: {})
   assets/mock/notices.json      (content: {"notices": []})
   docs/ai_prompts.md

3. Register assets/translations/ and assets/mock/ in pubspec.yaml.

4. Save this whole prompt as the next entry in docs/ai_prompts.md.

5. Run flutter pub get and flutter analyze, and fix any setup issues.

Rule for later steps: presentation must never import from data.

Do not change main.dart and do not commit. At the end, list every file you
changed and explain why in simple words.

## Step 2: Theming and Localization

ROLE
You are a senior software engineer with strong Flutter and Dart 3 experience.

GOAL
Complete step 2 of "Notice 101", a single-screen student notice board: theming
and Bangla/English localization. Read the existing project and pubspec.yaml
first. Do not build the notice list, models, API or state yet.

DESIGN
Calm, clear and scannable. Unread items must be obvious at a glance, not by
colour alone. Read items fade back but stay readable.
Palette: primary #0891B2, soft tint #E6F6FA, ink #0F2530, error #E5484D.

INSTRUCTIONS
1. In lib/core/theme/ create:
   - app_colors.dart: the only file with raw colour values
   - app_spacing.dart: spacing and radius constants
   - app_theme.dart: Material 3 light and dark ThemeData, with text, chip, card,
     badge, button and snackbar styles
   - a ThemeExtension for unread/read card colours and snackbar action colour
     (orange on a dark snackbar)
   Derive the dark theme from the ink colour. Keep text contrast readable.

2. Fill assets/translations/en.json and bn.json with identical keys and natural
   Bangla, covering: Notices, Mark all read, All, Unread, Exams, Classes,
   General, New, Couldn't mark as read, Retry, No notices yet, New notices from
   your school show up here, Couldn't load notices, Check your connection and
   try again, You're all caught up, and relative time (just now, minutes ago,
   hours ago, yesterday).

3. In lib/core/router/ create a go_router setup with one route "/".

4. Create a placeholder NoticesScreen in lib/features/notices/presentation/
   showing the translated title and a language toggle button.

5. Update main.dart: EasyLocalization (en, bn, fallback en), ProviderScope,
   MaterialApp.router, light and dark themes, ThemeMode.system.

6. Add CFBundleLocalizations (en, bn) to ios/Runner/Info.plist.

7. Replace the old counter test in test/ so it does not break.

RULES
- No hard-coded user-facing text. Use translation keys.
- No raw colours or spacing numbers in widgets.
- Presentation never imports data.
- No new packages without asking me.
- Append this full prompt to docs/ai_prompts.md.
- Do not commit. Do not claim you ran commands if you cannot.

OUTPUT
List each file changed and explain the reason in simple words.

## Step 3: Mock Data, Models, Mock API and Repository

ROLE
You are a senior software engineer with strong Flutter, Dart 3, Dio, freezed and
Riverpod codegen experience.

GOAL
Complete step 3 of "Notice 101": mock data, models, mock API and repository.
Read the existing code and the attached brief first. No UI and no screen state
management in this step.

INSTRUCTIONS

1. Mock data (assets/mock/notices.json)
- Exactly 12 notices: the 5 from the brief with their text and read flags
  unchanged, plus 7 new fictional ones in natural English and Bangla.
- Fields: id, category (classes, exams, general), title_en, title_bn, body_en,
  body_bn, published_at, is_read, and an optional link on two new notices.
- Add top-level server_time "2026-12-10T21:00:00". Make published_at a full ISO
  date-time on or before it. Keep the given times for the original 5 and spread
  dates so we can show hours ago, yesterday and weekdays.

2. Domain (features/notices/domain/), pure Dart, no Dio or storage imports
- freezed Notice entity and category enum
- NoticeRepository interface: fetch all or unread (returning server time and
  notices), mark one read, mark all read
- A simple failure type, so raw errors never reach the UI
- An interface for a "fail the next load or save once" debug switch
- Riverpod providers for these interfaces, overridden in main.dart

3. Data (features/notices/data/)
- freezed + json_serializable DTOs mapped to the domain entity
- A custom Dio HttpClientAdapter (no new packages) for:
  GET /notices -> { server_time, notices }
  GET /notices?filter=unread -> same shape, unread only
  POST /notices/{id}/read -> { id, is_read: true }
  POST /notices/read-all -> { updated: count }
- GET delay 5 seconds, POST delay 500 ms, both injectable for tests
- Read flags are kept in memory and saved with shared_preferences, and restored
  after an app restart
- A failed save must change neither memory nor storage
- With no connection (connectivity_plus), every call fails; it works again after
  reconnecting
- No random errors. The debug switch fails exactly one call
- One clearly commented line I can comment out to return an empty list
- Repository implementation that converts Dio errors to the domain failure

4. Wiring
- Base URL in lib/core/config/ using String.fromEnvironment with a default
- Initialize and override providers in main.dart (the composition root)

5. Tests
- 12 notices load, unread filter, mark one, mark all, fail once, and read state
  surviving a new repository instance

RULES
- presentation never imports data; domain never imports data
- Use current syntax: "abstract class X with _$X" for freezed, "Ref" for
  Riverpod functions
- Append this full prompt to docs/ai_prompts.md
- Do not commit, and do not claim you ran commands if you cannot

OUTPUT
List each file changed and explain why in simple words.

## Step 4: State Management (Optimistic Update and Rollback)

ROLE
You are a senior software engineer with strong Flutter, Dart 3, freezed and
Riverpod codegen experience.

GOAL
Complete step 4 of "Notice 101": state management with optimistic mark-as-read
and rollback. Read the existing code and the attached brief first. Do not build
the final UI yet.

INSTRUCTIONS

1. In features/notices/presentation/, create a Riverpod codegen notifier with a
   freezed state, using only the domain layer.
   State: notices, server time, filter (all/unread), expanded notice id, pending
   saves. Provide the visible list and unread count as derived values.

2. Loading
- Expose loading, data, empty and error. Retry shows loading again.
- Disable Riverpod's automatic retry if this version has it, so the error state
  and "fail once" switch behave correctly.
- Pull to refresh keeps the current list visible. If it fails, keep the old data
  and report the failure.

3. Open a notice
- Tap expands it in place; tap again collapses it.
- If unread, mark it read immediately (count drops at once), then save.
- If saving fails, make only that notice unread again.

4. Mark all read
- Mark everything read immediately, then save.
- If saving fails, restore only the notices this action changed.

5. Safety
- Double taps must not send a second save for the same notice or for mark all.
- Disable mark all while any save is pending.
- A refresh must not undo a read that is pending or was saved while it loaded.
- One failed save must never undo another successful one.

6. Unread filter
- Filter locally, so changing chips does not wait 5 seconds.
- An expanded notice stays visible after becoming read, until it is collapsed.

7. Errors
- Actions return success or failure so the UI can show a snackbar with Retry.
- Retry repeats the failed action. Never expose raw errors.

8. Tests, using a fake repository with controllable delays
- optimistic update, rollback, retry, double tap, mark all rollback, refresh
  during a save, unread filter with an expanded notice, load error then retry

RULES
- presentation never imports data
- No new packages without asking me
- Append this full prompt to docs/ai_prompts.md
- Do not commit, and do not claim you ran commands if you cannot

OUTPUT
List each file changed and explain the reason in simple words. Explain the
rollback flow with one example.

## Step 5: Complete Notice Board UI

ROLE
You are a senior Flutter engineer with a strong eye for mobile UI/UX and
accessibility.

GOAL
Complete step 5 of "Notice 101": the full UI and all states. Read the attached
brief, including every wireframe, and the existing code first. Where wireframe
and written requirement differ, follow the written requirement.

INSTRUCTIONS

1. Header
- "Notices" title on the left, "Mark all read" on the right (disabled when
  nothing is unread or a save is pending)
- Keep a small language toggle
- Chips that wrap: All, Unread, Exams, Classes (single selection). Show the
  unread count badge on the Unread chip. Extend the existing filter state.

2. Notice card
- Rounded bordered card, tinted square icon per category, title, "time ·
  category", and "New" on the right for unread
- Unread: bold title plus "New". Read: no "New", normal weight, faded but
  readable. Never rely on colour alone.
- Tap expands the SAME card with a smooth animation to show the full body; tap
  again collapses. No detail screen.
- Newest first. Show title and body in the selected language.
- Time relative to server_time: just now, minutes, hours, yesterday, weekday,
  then date for older than 6 days. Localized, including Bangla digits.

3. States
- Loading: title and 5 skeleton rows (square + two lines) using skeletonizer,
  for the whole 5 second delay
- Empty: tinted circle with megaphone, "No notices yet", "New notices from your
  school show up here"
- Error: soft red circle with warning icon, "Couldn't load notices", "Check
  your connection and try again.", Retry button
- Unread filter with nothing left: "You're all caught up"
- Pull to refresh on the list, empty and caught-up views. If refresh fails, keep
  the list and show a snackbar with Retry.

4. Save failure
- Notice becomes unread again; dark snackbar "Couldn't mark as read" with an
  orange RETRY. Same for mark all.
- One snackbar at a time, auto-dismissing after about 4 seconds (set
  persist: false if this Flutter version needs it). No raw errors.

5. Debug switch (kDebugMode only)
- A small menu reachable in every state: "Fail next load or save once" and
  "Reload screen" (full load, so the error state can be shown)

6. Quality
- Split into small widget files
- Colours and spacing only from the theme; all text through easy_localization,
  with keys in both en.json and bn.json
- Light and dark mode, 48dp touch targets, semantic labels, no overflow on a
  small phone or with large text
- Hide the debug banner
- Widget tests: unread vs read, expand, the states, rollback snackbar and Retry

RULES
- presentation never imports data
- Only new package allowed: intl, if needed for date formatting
- Do not build swipe or attachment chips yet
- Append this full prompt to docs/ai_prompts.md
- Do not commit

OUTPUT
Run build_runner, format, analyze and tests, and report the real results. List
each changed file with its reason in simple words.

## Step 6: Bonus Notice Features

ROLE
You are a senior Flutter engineer experienced in Riverpod, gesture UX and
accessibility.

GOAL
Complete step 6 of "Notice 101": all three bonus features from the attached
brief, without breaking any core behaviour. Read the brief and existing code
first.

INSTRUCTIONS

1. Category filter chips
- All, Unread, Exams, Classes, General (single selection, wrapping)
- Check what already exists and only fill the gaps
- Add a friendly translated empty view for a category with no notices

2. Swipe to mark read or unread, with undo
- Swiping a card toggles read/unread. The card is never deleted.
- The swipe background shows an icon and text for the action.
- Update the UI and unread badge instantly, then save.
- Add POST /notices/{id}/unread to the mock API and repository. The unread
  state must survive an app restart, even if the JSON says is_read: true.
- Show a snackbar "Marked as read" or "Marked as unread" with Undo, dismissing
  after about 4 seconds.
- Undo must work even while the first save is still pending. Run saves for one
  notice in order, so the latest choice wins.
- If a save fails, restore the last saved state and show a friendly snackbar
  with Retry instead of Undo.
- Provide a screen reader action as an alternative to swiping.
- In the Unread filter, a notice swiped to read leaves the list, and Undo brings
  it back.

3. Attachment chip
- Show it only when a notice has a link.
- Tapping the chip copies the link and shows "Link copied". It must not expand
  the card or mark it read.
- Check that the link field is mapped from JSON to the domain entity.

4. Tests
- category filters, swipe both ways, undo (including during a pending save),
  failed save rollback, unread persisted after restart, attachment chip

RULES
- presentation never imports data
- No new packages
- All text in en.json and bn.json; colours and spacing from the theme
- Existing tests must still pass
- Append this full prompt to docs/ai_prompts.md
- Do not commit

OUTPUT
Run build_runner, format, analyze and tests, and report the real results. List
each changed file with its reason in simple words.

## Step 7: Ui polish prompts

1. @notice_filter_chips.dart  see the color and border of filter chip to given image at when app is on light mode background  , but if you see our notice filter chip is not as like the image just modify color and border ,of our chip acording to image i give you example
2. as though theme is currently light selected chip inside text color should be white also
3. still as though theme is light selected chip is All but text is also black inside the chip it should be white
4. solve the errors from here,if you want i can give you flutter analyze report
5. The argument type 'CardTheme' can't be assigned to the parameter type 'CardThemeData?'. The argument type 'CardTheme' can't be assigned to the parameter type 'CardThemeData?'.
6. now if you see the image none selected chip text are also white for that none selected chip button text now showing
7. why not attachment text does not show ,i mark with red color for you better understanding there you see text is white as because theme is currenlty light so if text also white it not showing so make it black when theme is white ,at attuchment
8. still attachment text not showing you can see on practice exam dates  card inside below,and mock test series card inside below,
9. if you see this image this is from assessment here which notice is not read done that look bright with text ,category icon background color,whole card ,and those are read done they are look not bold black text,catagory text color also look not so bright,whole card card look also little decrease but in our notice card we just work with card title text if not read make boldotherwise simple text  analyze the imae very well and do the tusk give me report after done the tusk
