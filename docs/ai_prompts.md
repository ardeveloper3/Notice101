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
