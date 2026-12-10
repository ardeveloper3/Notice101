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
