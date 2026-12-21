# Demo walkthrough: 5 minutes

A timed script that fits in **5 minutes**. Rehearse it once with a timer. Everything is made **before** the demo: accounts, the study plan, the AI lessons and the parent's link. In a 10-minute rehearsal (December 20), about 4 minutes went to typing accounts, building a plan live and waiting for AI lessons that weren't made ahead. This script shows only things that load instantly.

## What the AI makes, and what code makes

Be ready for this question.

| Feature | Made by | Notes |
|---|---|---|
| **Lessons** ("Make a lesson with AI", the parent's "Create the 15-minute lesson", and AI days in a study plan) | **AI** (Claude, through our lesson server) | Grounded in BNCC skills for the grade. Checked twice before it shows. One rewrite if it fails, then not shown. |
| **Study plan** (the calendar of days) | **Code** | Built from the starting point results. Days the app has no lesson for are marked **· AI**, and the AI writes that day's lesson when you open it. |
| **My trail** (the winding road) | **Code**, from the study plan | One stop per plan day, with real progress. |
| **Starting point, practice questions, answers, hints** | **Code** | No answer is written or guessed by AI. |
| **Read aloud** | The phone's own voice | No AI and no internet. |

**Short answer:** yes, the AI makes lessons. The learning path is a **study plan built by code** from what the student needs, drawn as the student's trail, and the AI writes the lessons for the days the app doesn't already have.

## Every feature in the app

"Live" means the 5-minute demo shows it. "Say" means you mention it in one line while something else is on screen. "Q&A" means keep it for questions.

| # | Feature | In the demo |
|---|---|---|
| | **Accounts and privacy** | |
| 1 | Comic-style sign-up, one question per screen, with José, Maria or Augustos | Say (step 1) |
| 2 | Student accounts (6º ano to 3ª série) and parent accounts with up to 5 children, nickname and grade only | Say (step 1) |
| 3 | Stays signed in until **Sign out**; a parent comes back on the same child | Q&A |
| 4 | Accounts live only on the phone, password stored as a salted hash, no users table on a server | Say (step 1) |
| 5 | **Delete my data** from the phone, with a confirmation | Q&A |
| | **The student home** | |
| 6 | Five things only: Practice now, My starting point, My study plan, Make a lesson with AI, Share with my parent | Live (step 1) |
| 7 | The practice card shows the next skill to practice, and updates after each round | Live (step 4) |
| 8 | Every lesson, starting point and practice round ends with **Finish · back to home** | Live (steps 2–4) |
| | **Finding where to start** | |
| 9 | Starting point in math: 6 ungraded questions per grade band, tagged to the BNCC or ENEM | Live (step 2) |
| 10 | Starting point in science: the three BNCC science units | Q&A |
| 11 | "How sure were you?" rating, so a lucky guess isn't counted as mastery | Say (step 2) |
| 12 | Honest results: strong areas, areas that need help, skipped areas left out; math and science kept side by side | Live (step 2) |
| | **Learning** | |
| 13 | AI lessons for students, as cards: goal, numbered steps, home activity | Live (step 3) |
| 14 | AI lesson quick check: multiple choice, with "Your answer", the right answer and why | Live (step 3) |
| 15 | Study plan built by code from the starting point, with **· AI** days | Live (step 5) |
| 16 | My trail: the plan as a road; **Continue** opens today's lesson, and finishing it marks the day done | Live (step 5) |
| 17 | Built-in lessons: discounts, and "Where does the water go?" in science; they work offline | Q&A |
| 18 | ENEM practice: multiple choice made by code, a hint before the answer, answers in the right unit (R$, %, or a count) | Live (step 4) |
| 19 | Badges for effort, never ranked | Say (step 4) |
| 20 | Flag a question for the team | Q&A |
| | **Accessibility** | |
| 21 | Read aloud on questions, choices, hints, answers and whole lessons, in the phone's most natural offline voice | Live (steps 2 and 3) |
| 22 | Portuguese or English on every screen; an open AI lesson reloads in the new language | Live (step 7) |
| 23 | Three comic themes (Comic, Graffiti, Night), background drawn in code, reduced motion | Say (step 7) |
| | **Parents** | |
| 24 | Parent portal for each child: starting point, practice, plan progress | Live (step 6) |
| 25 | One phone, several children: "Who is studying" switcher, each child's work saved apart | Say (step 6) |
| 26 | AI home lessons for parents: one button, **Create the 15-minute lesson**, with the ready-made lesson if the AI can't answer | Say (step 6) |
| 27 | Progress by topic, including results from the child's own phone | Q&A |
| | **Share from the child's own phone** | |
| 28 | QR or text code with no name and no password, no server | Live (step 6) |
| 29 | The parent's page shows one picture of the child from the code: starting point, practice, plan | Live (step 6) |
| 30 | A new code replaces the last one; the date shows how old it is | Say (step 6) |
| 31 | A code from a different grade is checked before it's used | Q&A |
| | **Behind the scenes** | |
| 32 | AI checks: code recalculates the math, a second AI call checks the rules, one rewrite | Say (step 3) |
| 33 | Offline fallback when the AI can't answer | "If something goes wrong" |
| 34 | Lesson server and Supabase: curriculum skills and saved lessons, never names or results | Q&A |

**Not built yet:** Portuguese has no starting point or lessons, and the science lessons beyond the water lesson are missing. Say so if asked.

**In progress: generating exams.** We're working on letting students generate full practice exams. It isn't ready, so it isn't part of the demo. If asked, say: "Generating exams is in progress. Today, **Practice now** gives a round of ENEM-style questions with hints."

**Kept simple on purpose.** The question bank, the practice-set builder and the separate roadmaps page are no longer on the student home.

## Before the demo

**The setup**
- [ ] On `main`, up to date: `git pull`.
- [ ] Lesson server running, from the repo root:
  ```bash
  server/.venv/bin/python server/app.py --port 8787
  ```
- [ ] App on the emulator, with the server address:
  ```bash
  cd flutter_application_1
  flutter run --dart-define=LESSON_SERVER=http://10.0.2.2:8787
  ```
- [ ] The parent's phone: the web version of the app in your normal Chrome (not the window `flutter run` opens, which forgets its data). From the repo root, build it and serve it in one go, so the server starts in the right folder:
  ```bash
  cd flutter_application_1
  flutter build web --dart-define=LESSON_SERVER=http://localhost:8787
  python3 -m http.server 8765 --directory build/web
  ```
  Open http://localhost:8765. After a rebuild, press **Cmd+Shift+R**.
- [ ] Internet works, the Claude API account has credits, and the computer's sound is on.

**Two devices, two accounts.** The app keeps one account per phone.
- [ ] **Emulator = the student's phone:** a student account, for example **Davi · 7th grade**.
- [ ] **Chrome = the parent's phone:** a parent account with a child at the **same grade** (Davi · 7th grade).

**Make everything ahead of time.** A lesson already made loads instantly from the cache at no cost. A new one takes up to a minute and costs a little.
- [ ] As the student: do the **math starting point** once.
- [ ] As the student: **Make a lesson with AI → Fractions · 15 min · 7th grade**, open it once.
- [ ] As the student: build and save a **study plan**. Open today's lesson once if it's an **· AI** day.
- [ ] As the student: do one **Practice now** round, then **Share with my parent**, and paste the code on the parent's page in Chrome, so the parent page already has results.
- [ ] As the parent: open **Create a home lesson → Percentages · 15 min** once (only if you'll open it in Q&A).
- [ ] If you'll switch language with an AI lesson open, open it once in each language.

**Leave the screens ready:** the emulator on the student home, Chrome on Davi's page in the parent portal.

## The 5-minute demo

### 1. The home (0:00–0:30)

Emulator, student home.
- **Say:** "Augustos is a free study app for students from 6th grade to the ENEM year, and for the parents who help them. It started with Fernando, a barber in Perus, who told us only two or three of ten kids break through (paraphrased from our field notes)."
- Point at the five things on the home page.
- **Say:** "Sign-up is one question per screen, with a nickname, never a full name. The account stays on the phone."

### 2. Starting point (0:30–1:15)

**My starting point** → **Math** → **Start**.
1. On question 1, tap **Listen to question and answers** for two seconds.
2. Answer two questions, then tap **Not sure · skip question** for the rest.
3. Results: **Where you are strong** and **Where you need help**. Tap **Back to home**.
- **Say:** "No grade and no timer. Every question is tagged to Brazil's national curriculum."

### 3. AI lesson (1:15–2:30) ★

**Make a lesson with AI** → **Fractions**, **15 min**, **7th grade** → **Make my lesson**. It's cached, so it opens at once.
1. Tap **Listen to the whole lesson** for three seconds, then stop.
2. Scroll to the **Quick check**. Tap a wrong answer: it shows **Your answer**, the **Right answer** and why.
3. Point at the label and the **Based on:** BNCC codes. Tap **Finish · back to home**.
- **Say:** "Claude writes the lesson from the curriculum skills for this grade. Before anyone sees it, our code recalculates every number and a second AI call checks the rules. Only the topic, grade, minutes and language are sent, never a name."

### 4. Practice with hints (2:30–3:15)

**Practice now** → **Start**.
1. Pick a **wrong** answer, then **Check**: a hint comes first, and that choice says **Not this one**.
2. Pick the right one: **Right!** with the worked answer.
3. Tap the back arrow. The home card now says **Next practice: …**.
- **Say:** "Every question and every wrong choice is made by code from common mistakes. Badges reward effort, never rank."

### 5. Study plan and trail (3:15–3:45) ★

**My study plan**. It opens as the trail.
- Point at **You are here** and **Continue**. Don't open the lesson.
- **Say:** "The plan starts with what the starting point found. Code builds the days; the AI writes lessons the app doesn't have. Finishing today's lesson moves the student along."

### 6. The parent (3:45–4:40)

1. Emulator: **Share with my parent**. **Say:** "No name, no password, only numbers." Tap **Copy the code**.
2. Chrome, on Davi's page: **Update from Davi's phone** → paste → **Use this code**.
3. Davi's page: his starting point, his practice, his plan day, and the date.
- **Say:** "Nothing goes through a server. The child shares when they're together, without handing over their phone. On a shared phone, each child's work is saved apart, and parents get a 15-minute AI lesson to teach at home."

### 7. Close (4:40–5:00)

- Tap **PT / EN** once.
- **Say:** "Everything except the AI lessons works offline, and the city in the background is drawn in code, so it costs no data. Next, we want teachers to review the lessons and families in Perus to try it."

## Cut from the live demo

These took most of the time in the rehearsal. Mention them in one line, or keep them for questions:
- **Typing a sign-up live** (about 1:30). Accounts are made beforehand.
- **Building a study plan live** (about 1:30). The plan is made beforehand; show the trail.
- **Making an AI lesson that isn't cached**, or picking 30 minutes instead of 15 (about 1 minute of "Preparing the lesson…" each time).
- **Creating the parent account live** (about 1 minute).
- **The parent's home lesson.** Say it exists; open it in Q&A if asked (made beforehand).

## Extras, for questions

- **Science starting point:** **My starting point → Science**, then **Open suggested lesson**: "Where does the water go?", which works with no internet.
- **Home lesson:** in the parent portal, **Create a home lesson → Percentages · 15 min → Create the 15-minute lesson**.
- **Grade check:** paste a code from another grade; the parent is asked once before it's used.
- **Flag a question:** in practice, tap the flag at the top and pick a reason.
- **Delete my data:** at the bottom of the student home; show the confirmation, then cancel.

## If something goes wrong

| Problem | What to do |
|---|---|
| "Preparing the lesson…" takes long | It wasn't made beforehand. Go back and say: "A new lesson takes about a minute; this one is cached." Open a cached one. |
| The AI lesson fails | The app offers **Do the offline lesson**. Tap it and say: "Without internet, families still get a lesson." |
| "No … lesson yet" message | On purpose: the AI won't make up curriculum for a topic it has no source for. Pick another topic. |
| No sound on "Listen" | Turn up the computer's volume. The emulator's voice plays through it. |
| Asked for the password | Someone tapped Sign out. Sign in again. |
| The parent page shows 0 rounds | The code was made before any practice. Do a round, share again, paste the new code. |
| "This code is from someone in …" | The code's grade doesn't match the child's. Tap **Use this code** again if it's the right child. |
| Paste on the parent's page is empty | Tap **Copy the code** on the emulator again, then paste. |
| Chrome shows an old version, or "File not found" | Rebuild the web app, start the server from `flutter_application_1` as above, and press **Cmd+Shift+R**. |
| "This site can't be reached" | The web server or `flutter run` stopped. Start the server again (setup above). |
| Two circles joined by a line on the emulator | **Cmd** is held over the emulator window. Let go of Cmd. |

## Questions to be ready for

- **"Can the AI make mistakes?"** Yes. In our first pilot, all three scored lessons failed our review. That's why code now recalculates the math and a second AI call checks the rules. A teacher review is still to come.
- **"Where is the children's data?"** Only on the phone. The server stores the curriculum skills and the lessons already made, never names or results.
- **"What if the child won't share?"** Sharing is the child's choice, and it takes a QR scan, not the phone. Younger children can practice on the parent's phone, where the parent sees it directly.
- **"Does it replace teachers?"** No. It helps students practice and helps parents support them at home.
- **"How much does it cost?"** The app is free. Each new AI lesson has a small API cost. A lesson already made is cached and costs nothing to show again.
