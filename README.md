# Augustos

> **Elevator pitch:** A free study buddy for Brazilian students and the parents who help them: quick starting-point quizzes, math practice and curriculum-based AI lessons, on the phone they already have.

Augustos is also the name of the eagle mascot. Full context: [docs/context.md](docs/context.md). Sourced data: [docs/evidence.md](docs/evidence.md).

## About the project

### Inspiration

It started in a barbershop. Fernando has lived and worked in his São Paulo community for 17 years. We asked him about school, and he told us that out of 10 kids, only two or three break through. (We paraphrase him from our field notes.)

That was his impression, so we checked the data. In 2023, only 5.2% of students finishing high school in Brazil had adequate math learning (Saeb 2023). He also told us that parents have to be part of the solution, and that price and usage limits keep people away from AI.

### What it does

Augustos is a study app for students from 6th grade to the end of high school, and for their parents.

- **Students** find their starting point in math or science with 6 questions, no grade and no timer. They see where they need help, get a study plan that becomes their learning trail, and practice percentages with hints before answers.
- **Parents** follow up to five children and get short lessons that help them teach at home. A child who studies on their own phone can share progress with a QR code.
- **AI lessons** are based on skills from Brazil's national curriculum (BNCC).
- **Every question, answer and lesson can be read aloud**, using the phone's own voice, for anyone who finds reading hard.
- **It works in Portuguese and English.** Starting points and practice work without an AI connection. If the AI is unavailable, parents get a built-in lesson.
- **Privacy:** the account stays on the phone. An AI lesson request sends the topic, grade, time and language, but never the child's name or results.

### How we built it

- **App:** Flutter and Dart.
- **AI lessons:** a small Python server that calls the Claude API, with Supabase as an optional database for curriculum skills and saved lessons.
- **Checks:** our code recalculates the math in each lesson, then a second AI call looks for wrong rules. A lesson that fails is rewritten once. If it fails again, it isn't shown.
- **Design:** a comic-book look across the whole app, with our characters José, Maria and Augustos the eagle, three themes, and a favela scene drawn in code, so there is no video to download.

We also used Claude Code to help write code, tests and documentation.

### Challenges we ran into

**AI can get the numbers right and still teach the wrong rule.** All three lessons we scored in our first pilot failed our review. One said 20% is "slightly more than one fifth", when it is exactly one fifth. We tightened the instructions and added the second AI check. In the rerun, all three passed our accuracy rubric, although one still missed content we had asked for: comparing two discount offers. We added that rule and confirmed it in a live run. That scoring was AI-assisted, and a teacher's review is still to come.

We also had to help parents follow a child's progress without collecting children's data online, and design for both 11- and 18-year-olds.

### Accomplishments that we're proud of

- A working app, not just a mockup.
- Starting from a real conversation, then checking it against public data.
- Catching our AI's mistakes and turning them into automated tests.
- Giving parents their own place in the app.

### What we learned

- Listen first. One conversation changed what we thought the problem was.
- A correct answer is not the same as a good explanation.
- "Free" is not enough. An app also has to be simple, private and light on data.
- One interview is a starting point, not proof. We need to hear from more people.

### What's next for Augustos

- Test it with students, parents and teachers in the community.
- Have teachers review the AI lessons and the science questions.
- Add more subjects and practice topics (Portuguese has no starting point yet).
- Finish exam generation, so students can make full practice exams.
- Host the AI server and find a way to keep it free for families.

## Main features

Augustos covers math from 6º ano to the 3ª série do Ensino Médio (the ENEM year), with a science starting point for the same grades. Everything except the AI lessons works offline, and everything a person enters stays on their phone.

**Kept simple on purpose.** The student home has only five things: **Practice now**, **My starting point**, **My study plan**, **Make a lesson with AI** and, on a student's own phone, **Share with my parent**. Every lesson, starting point and practice round ends with **Finish · back to home**, so a student is never left on a screen with nowhere obvious to go.

**In progress:** letting students generate full practice exams. It isn't in the app yet.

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
| `data/`, `scripts/` | Public safety data for Perus and the script that fetches it. |

## Run it

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install). The team keeps a local copy in `flutter/`, which is not committed.

**App only (no AI lessons):**

```bash
cd flutter_application_1
flutter run
```

**With AI lessons:** set up and start the server first ([server/README.md](server/README.md)), then point the app at it:

```bash
server/.venv/bin/python server/app.py --port 8787
```

```bash
cd flutter_application_1
flutter run --dart-define=LESSON_SERVER=http://10.0.2.2:8787
```

`10.0.2.2` is how the Android emulator reaches your computer. On a real phone on the same wifi, start the server with `--host 0.0.0.0` and use your computer's wifi address instead.

Never put an API key in the app, in this repo or in chat. The server reads it from your own sign-in or from `server/.env`, which is not committed.

## Test

```bash
cd flutter_application_1
flutter analyze
flutter test
```

```bash
server/.venv/bin/python -m pytest server -q
```

The server tests use a fake Claude client, so they cost nothing.

## Team

Howard, Kyra (curriculum and quality), Pedro (UI), Dani and Marcus. Field interview roles: Pedro asked the questions, Dani took photos, Marcus observed and Kyra took notes.
