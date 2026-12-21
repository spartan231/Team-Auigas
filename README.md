# Augustos

A free study app for students in Brazil and the parents who help them: a quick starting-point quiz, math practice with hints, and short AI lessons based on Brazil's national curriculum (BNCC). It runs on the phone a family already has. Augustos is also the name of the eagle mascot.

This README is for a new developer or a community partner who wants to understand the project and keep it going.

## Team

| Person | Role |
|---|---|
| Howard | Backend: AI lesson server and app logic |
| Kyra | Backend: curriculum data, lesson checks and quality |
| Pedro | Frontend: screens and design |
| Dani | Frontend: screens and design |

In the field interview, Pedro asked the questions, Dani took photos and Kyra took notes.

## The problem

**Where:** Recanto dos Humildes, a low-income neighborhood in the Perus district on the northern edge of São Paulo.

**What we heard:** we interviewed Fernando, a barbershop owner who has lived and worked in the community for 17 years. His words below are paraphrased from our field notes, not exact quotes.

- School feels "very far away and detached" from the community. Out of 10 kids, he said, 2 or 3 break through. The rest don't.
- Parents have to be part of it: school and family together.
- AI could help, but price, usage limits and not knowing how to use it keep people away. "It would serve the community better if it were more accessible and cheaper."

**What the data says:**

- In 2023, only 5.2% of students finishing high school in Brazil had adequate learning in math (Saeb 2023).
- 87% of internet users in classes D and E go online only by phone, and 16% of them used generative AI in the last 3 months, against 69% in class A (TIC Domicílios 2025, Cetic.br).
- We could not find dropout or math results for the high schools in Perus itself (unverified data).

**Who it affects:** students from 6th grade to the end of high school, and parents who want to help with homework but don't remember the math or can't pay a tutor.

More: field research in [docs/context.md](docs/context.md), sourced data in [docs/evidence.md](docs/evidence.md).

## What Augustos does

- **Students** take a 6-question starting point in math or science, with no grade and no timer. They see what they're strong in and what needs help, build a study plan that shows up as a trail, and practice percentages with a hint before the answer.
- **Parents** follow up to five children on one phone and get short lessons that help them teach at home. A child with their own phone can send their progress to a parent with a QR code.
- **AI lessons** are written by Claude from BNCC skills, then checked before anyone sees them.
- **Everything can be read aloud** with the phone's own voice, in Portuguese or English.
- **Privacy:** the account stays on the phone. There is no online account, and no child's name or results ever leave the phone.

**Main working feature:** the starting point that leads into percentage practice. It works fully offline, with no server and no AI, so it can be shown live anywhere. With the lesson server running, the AI lessons work too and are part of the live demo.

The full feature list is in [Feature details](#feature-details) below. A timed 5-minute demo script is in [docs/demo_walkthrough.md](docs/demo_walkthrough.md).

## How to run it

### 1. Get the tools

- [Flutter SDK](https://docs.flutter.dev/get-started/install), stable channel (the app needs Dart 3.14 or newer; we built with Flutter 3.50). The team keeps a copy in `flutter/`, which is not committed.
- Android Studio with an Android emulator, or an Android phone with USB debugging on. Chrome also works.
- Python 3, only if you want AI lessons.

```bash
git clone https://github.com/spartan231/Team-Auigas.git
cd Team-Auigas
```

### 2. Run the app (no AI)

Everything except AI lessons works this way.

```bash
cd flutter_application_1
flutter pub get
flutter run
```

Pick a device when Flutter asks. Create an account in the app: it lives only on that phone or browser.

### 3. Add AI lessons (optional)

The AI lessons need the small Python server in `server/`. It calls the Claude API, which is paid, so set a monthly spending limit in the Claude Console first.

1. Set up the server once:

   ```bash
   python3 -m venv server/.venv
   server/.venv/bin/pip install -r server/requirements.txt -r server/requirements-dev.txt
   ```

2. Sign in to the Claude API with Anthropic's CLI (`ant auth login`), or set `ANTHROPIC_API_KEY` in your shell. Details: [server/README.md](server/README.md). Never put a key in the app, in this repo or in a chat.
3. Start the server:

   ```bash
   server/.venv/bin/python server/app.py --port 8787
   ```

4. In another terminal, run the app pointing at it:

   ```bash
   cd flutter_application_1
   flutter run --dart-define=LESSON_SERVER=http://10.0.2.2:8787
   ```

   `10.0.2.2` is how the Android emulator reaches your computer. In Chrome, use `http://localhost:8787`. On a real phone on the same wifi, start the server with `--host 0.0.0.0` and use your computer's wifi address.

Supabase is optional. Without it, the server uses `server/data/curriculum.json` and keeps lessons in memory. Setup is in [server/README.md](server/README.md).

### 4. Build to share

**Web**, served from your computer:

```bash
cd flutter_application_1
flutter build web --dart-define=LESSON_SERVER=http://localhost:8787
python3 -m http.server 8765 --directory build/web
```

Then open `http://localhost:8765`.

**Android APK:**

```bash
cd flutter_application_1
flutter build apk --release --split-per-abi
```

The files are in `build/app/outputs/flutter-apk/`. Most phones need the `arm64-v8a` one. This build is signed with the debug key, which is fine for testing but not for the Play Store.

### 5. Test

```bash
cd flutter_application_1
flutter analyze
flutter test
```

```bash
server/.venv/bin/python -m pytest server -q
```

The server tests use a fake Claude client, so they cost nothing.

## AI tools, libraries, APIs and data

| What | Used for | Why we picked it |
|---|---|---|
| Claude API (`claude-opus-5-5`, Anthropic Python SDK) | Writing AI lessons, and a second call that reviews each lesson's rules | Strong Brazilian Portuguese and reasoning. The key stays on the server. |
| Our own checking code (Python) | Recomputes every number in a lesson and checks the quick-check choices | AI can get a rule wrong even when the numbers look right |
| Flutter and Dart | The app, for Android and the web | One codebase, runs on cheap Android phones |
| `flutter_tts` | Read aloud | Uses the phone's own voice, so no data and no audio sent anywhere |
| `shared_preferences`, `crypto` | Saving everything on the phone; hashing the password (PBKDF2) | No online account needed |
| `qr_flutter`, `mobile_scanner` | Sharing a child's progress by QR code | Works phone to phone, no server |
| `http` | Asking the lesson server for a lesson | |
| `flutter_svg` | Drawings and characters | Small files instead of images or video |
| Supabase (optional) | Curriculum table that Kyra edits, and a cache so each lesson is paid for once | Free tier; only the server talks to it |
| BNCC (MEC) | The skills each question and lesson is tied to | Brazil's national curriculum |
| ENEM reference framework (INEP) | High-school question style | The exam students prepare for |
| SSP-SP crime data for Perus | The earlier safety assistant (see below) | Official source |
| Claude Code | Helped write code, tests and docs | |

Licensing notes for the curriculum sources: [docs/curriculum_licensing.md](docs/curriculum_licensing.md).

## What works, what's limited, what's planned

**Works now**

- Sign-up, the starting point (math and science), percentage practice with hints and badges, the study plan and trail, read aloud, Portuguese and English, the parent portal, and QR sharing. All of this is offline.
- AI lessons for students and parents, when the lesson server is running. Each one is checked by code and by a second AI call, and a lesson that fails twice is not shown.
- 107 app tests and the server tests pass.

**Limited or simulated for the demo**

- The lesson server runs on a laptop. It is not hosted, so AI lessons work only where that server can be reached.
- Parent and child are linked by a QR code that the child shares again after more work. There is no live sync.
- Our lesson quality scores were done with AI help. No teacher has reviewed the lessons or the science questions yet.
- The earlier safety assistant (answers from official Perus crime data, with voice input) is still in the code (`lib/assistant.dart`, `lib/safety_data.dart`) but is not on any screen. The app now shows only the emergency numbers: 190, 192 and 188. The `speech_to_text` package is used only by that screen.

**Planned**

- Students generating full practice exams (in progress, not in the app yet).
- More subjects and practice topics. Portuguese has no starting point yet.
- Hosting the lesson server and finding a way to keep it free for families.

## Known limitations

- **Release builds can't reach an `http://` server.** Android blocks plain `http` in release builds, so the APK shows the built-in lessons instead of AI lessons. Use a debug build, or put the server behind `https://`.
- **Data lives on one phone.** Uninstalling the app or clearing the browser erases the account and progress. There is no backup. A forgotten password means deleting the data on that phone and starting over.
- **Math practice covers only percentages.** The starting point covers more areas than the practice does.
- **One interview.** The problem comes from one conversation, checked against public data. We have not yet tested with students, parents or teachers from the community.
- **AI cost.** Every new AI lesson is a paid call. The cache helps, but someone has to pay for the server.
- **Curriculum licensing is not settled.** Our BNCC summaries are written in our own words, and no source is cleared for copying word for word.

## Next steps for anyone continuing

1. Run it first: follow [How to run it](#how-to-run-it), then the demo in [docs/demo_walkthrough.md](docs/demo_walkthrough.md).
2. Test it with a few students and parents in Recanto dos Humildes, and write down what confuses them.
3. Ask a math teacher and a science teacher to review the AI lessons and the science questions. Reviews so far: [docs/lesson_plan_review.md](docs/lesson_plan_review.md).
4. Host the lesson server on `https` with a spending limit, so the APK can use AI lessons.
5. Add practice for more math skills, starting with fractions, which the starting point already checks.
6. Finish exam generation, with the same two checks as the lessons.
7. Decide whether to bring back the safety assistant or remove its code.

## Feature details

Everything except AI lessons works offline, and everything a person enters stays on their phone. The student home has only five buttons: **Practice now**, **My starting point**, **My study plan**, **Make a lesson with AI** and, on a student's own phone, **Share with my parent**.

### 1. Sign-up and sign-in (everyone)

- **One question per screen, in comic style:** pick a character, say if you're a student or a parent, choose your grade or add your children, then a nickname and password. The character hops and answers in a speech bubble at each step.
- **Characters:** José, Maria or Augustos. The one you pick replaces the eagle at the top of every page.
- **Parents can add up to 5 children**, each with only a nickname and a grade, never a full name.
- **Stays signed in.** Leaving and reopening the app goes straight to your home screen, and a parent comes back to the same child. The password is asked again only after **Sign out**, which is how to hand a shared phone to someone else.
- **The account lives only on the phone.** The password is stored as a salted hash (PBKDF2), not as text. Nothing is sent to a server.
- **Delete my data:** one button, with a confirmation, erases everything the app saved on the phone.

### 2. Starting point ("Ponto de partida") in math or science

- **Six ungraded questions** matched to the grade band: 6º–7º ano, 8º–9º ano, or Ensino Médio in ENEM style. No timer, and any question can be skipped.
- **Math** covers percentages, fractions, numbers, algebra, geometry and statistics. Each question is tagged to a BNCC skill or the ENEM reference framework.
- **Science** covers the three BNCC science units: Matéria e energia (matter and energy), Vida e evolução (life and evolution) and Terra e Universo (Earth and the universe). For example: melting ice, cells, day and night, renewable energy, seasons, photosynthesis and the dengue mosquito.
- **Optional confidence rating** on each question ("guessed", "somewhat sure", "sure"), so a lucky guess isn't counted as mastery.
- **Honest results:** strong areas, areas that need help (worst first), and skipped areas left out of both lists.
- **Math and science results are kept side by side.** Taking one doesn't erase the other.
- **Leads straight into** a suggested lesson for the weakest area, or **Back to home**. Science suggests the water lesson.

### 3. My trail

- **Your study plan, drawn as a winding road.** Each day of the plan is a stop: done days are green, today is yellow with "you are here", and later days are locked. The progress bar counts real days done.
- **Before there's a plan,** the trail shows the steps that make one: find your starting point, then build your plan.
- **Continue** opens today's lesson. Finishing it marks the day done and goes back home, so the next visit starts on the next day.
- **Days marked "AI"** have their lesson written by the AI from the BNCC when opened.
- **Each child on a shared phone** sees their own trail.
- **Built-in lessons** (discounts in math, and "Where does the water go?" about evaporation in science) with steps, materials found at home and a few questions at the end.

### 4. ENEM percentage practice

- **Four skills:** percent of a number, discounts, increases, and "what percent is this".
- **Multiple choice, made and graded by code.** Each question has four choices: the right answer and three common mistakes (for example, only the discount, or the percent taken off as reais). No answer is guessed or written by AI.
- **Wrong pick? A hint comes first,** and that choice is marked "Not this one". A second wrong pick shows the right answer and how it's worked out.
- **Badges reward effort, not just right answers.** For example, "Kept going" for getting a question right after the hint. Badges are never ranked against other people.
- **Flag a question** for the team to review.
- **The home card shows what's next.** After a round, the Practice now card names the skill to practice next.

### 5. Read aloud ("Ouvir")

- **A "Listen" button on every question:** the starting point, both kinds of practice, and the AI lessons' quick check.
- **Lessons can be heard too:** "Listen to the whole lesson" (with a stop button) and "Listen to this step" on AI lessons, and listen buttons on the built-in lessons and the parent's home lesson.
- **It reads the question with all its choices** ("Option A: …"), then the hint and the answer with its explanation.
- **Uses the phone's own voice**, so it needs no data and sends no audio anywhere. It reads in Portuguese, or English when the app is in English.
- **Sounds more natural:** it picks the best-quality voice the phone has offline, speaks at an everyday pace, and says "R$ 40" as "40 reais" instead of spelling out symbols.

### 6. Study plan ("Meu plano de estudo")

- **You choose the topic, minutes per day and number of days.** The app builds the calendar by code, starting with what the starting point said needs help.
- **Days use the lessons and practice already in the app.** A day whose lesson the app doesn't have is written by the AI lesson server when you open it.
- **Save my plan** goes back to the home page, where **My study plan** shows "Day 1 of …".
- **A day is marked done when its lesson is finished,** so the trail shows real progress. Opening a lesson from another day doesn't skip ahead.
- **Parents see the plan's progress** ("Day 3 of 7") on the child's page.

### 7. AI lessons ("Crie sua aula com IA")

- **Pick a topic** (percentages, fractions, decimals, area and perimeter, equations, measurement), a grade and a time. A short lesson comes back laid out as cards: what you'll learn, numbered steps split into one idea per line, and a home activity using cheap things from home.
- **Quick check is multiple choice:** 3 questions with 3 choices each, one right and two common mistakes. Tap an answer to see if it's right and why. The server drops a question if the right answer isn't a choice, if a wrong choice has the right value, or if choices repeat.
- **Grounded in the curriculum:** it uses BNCC skills for your grade band, stored in Supabase. If nothing in your grade covers the topic, it uses an earlier grade as a review or another official source, and says which one.
- **Listen and switch language:** the whole lesson or one step can be read aloud, and switching PT/EN reloads the lesson in that language.
- **When a topic isn't covered,** the app says so in plain words and offers your other weak areas instead.
- **ENEM and price topics compare two competing offers** (for example, 20% then 10% off against 30% off at once) and ask the student to choose the better deal.

### 8. Parent portal

- **One phone, several children.** Each child's practice, starting point and study plan are saved separately. The student portal shows "Who is studying" with a switcher, so siblings can share the phone.
- **Overview for each child:** practice rounds and first-try answers, what they're learning, strong areas and areas that need help, and a button to redo the starting point with them.
- **Progress by topic,** from the child's real results.
- **"Create a home lesson":** pick a topic and the time you have (for example 15 minutes), then one button, **Create the 15-minute lesson**. The AI writes a step-by-step lesson from the BNCC to teach at home; if it can't answer, the app offers the ready-made one.

### 9. Share with a parent by QR code

- **For a child who studies on their own phone.** The student taps **Share with my parent** and gets a QR code and a text code.
- **The code carries only** the grade, the date, starting point results, practice results and the study plan. No name and no password.
- **The parent opens the child's page, taps "Update from [child]'s phone",** and scans the QR or pastes the text code. The results show under "From [child]'s own phone".
- **One picture of the child.** When a child has no work on the parent's phone, the page shows only what the code carried: starting point, practice and plan, with the date the code was made.
- **A new code replaces the last one** for that child only. A code doesn't update by itself; the child shares again after more practice.
- **Grade check:** a code from a different grade than the child's is flagged before it's used.
- **Nothing goes through a server.** The code carries the results from one phone to the other.

### 10. Looks and language

- **Three comic themes:** Comic, Graffiti and Night (dark). The background is a favela drawn in code, so it uses no mobile data. Animation stops when the phone asks for reduced motion.
- **Portuguese or English** with one tap, on every screen. An open AI lesson reloads in the new language; switching back shows the first one again without a new request.

## How the AI is kept safe

- Only the topic, grade, minutes and language go to the server. No names and no results.
- Every lesson is checked twice before anyone sees it. Code recomputes each worked example, and a second Claude call reviews the rules written in words. One fix round is allowed; a plan that still fails is not shown.
- Lessons are labeled "Gerado e conferido por IA a partir da BNCC. Revise antes de usar."
- The AI never replaces a doctor, the police or a teacher. The app points to real services: 190 (police), 192 (SAMU) and 188 (CVV, emotional support).
- If the server is missing or fails, the app shows the offline lesson instead.

More: [docs/ai_safety_and_messages.md](docs/ai_safety_and_messages.md), [docs/lesson_plan_review.md](docs/lesson_plan_review.md).

## Repository layout

| Path | What's there |
|---|---|
| `flutter_application_1/` | The Flutter app. Screens are in `lib/portal/`; the comic look is `lib/portal/comic.dart` and `lib/portal/ui.dart`. |
| `server/` | Python lesson-plan server (Claude API, optional Supabase). Setup: [server/README.md](server/README.md). |
| `server/data/curriculum.json` | BNCC skill summaries the lessons are grounded in. |
| `docs/` | Research, evidence, curriculum notes, pilot reports and pitch materials. |
| `data/`, `scripts/` | Official crime counts for Perus (SSP-SP) and the script that fetches them. Used by the earlier safety assistant, which is no longer on any screen. |
