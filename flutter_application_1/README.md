# Augustos app (Flutter)

The phone app. The project overview, features and privacy rules are in the [main README](../README.md).

## Run

```bash
flutter run
```

AI lessons need the lesson server ([server/README.md](../server/README.md)). On the Android emulator, point the app at it with:

```bash
flutter run --dart-define=LESSON_SERVER=http://10.0.2.2:8787
```

Without `LESSON_SERVER`, the AI buttons are hidden and everything else works offline.

## Check

```bash
flutter analyze
flutter test
```

## Where things are

| Path | What it is |
|---|---|
| `lib/main.dart`, `lib/app_scope.dart` | App start and shared services (progress, voice, question maker). |
| `lib/practice.dart`, `lib/practice_screen.dart` | ENEM practice: multiple-choice questions made by code, hints, badges. |
| `lib/voice.dart` | Read-aloud with the phone's own voice: picks the most natural offline voice and reads prices the way people say them. |
| `lib/portal/signup.dart`, `account.dart`, `store.dart` | Sign-up, accounts and saving, all on the phone. |
| `lib/portal/student.dart`, `parent.dart` | Student and parent portals. |
| `lib/portal/checkins.dart` | Starting point in math and science. |
| `lib/portal/plan.dart`, `lessons.dart` | Study plan, the trail and the built-in lessons. |
| `lib/portal/ai_plan.dart`, `student_ai.dart` | AI lessons: request, layout, audio, multiple-choice quick check, reload on language switch. |
| `lib/portal/read_aloud.dart` | The "Listen" button. |
| `lib/portal/share.dart` | QR and text-code sharing with a parent. |
| `lib/portal/ui.dart`, `comic.dart` | Comic-style widgets, themes and the drawn background. |
| `lib/assistant.dart`, `safety_data.dart`, `voice_consent.dart` | The earlier offline safety assistant and its microphone notice. |
| `test/` | Widget and unit tests, one file per feature. |
