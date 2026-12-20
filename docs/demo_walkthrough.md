# Demo walkthrough: every feature, in order

A step-by-step script for showing everything Augustos does, about 12–15 minutes. Do it once on your own before the real demo.

## What the AI makes, and what code makes

Be ready for this question.

| Feature | Made by | Notes |
|---|---|---|
| **Lessons** ("Make a lesson with AI", the parent's "Generate with AI (BNCC)", and AI days in a study plan) | **AI** (Claude, through our lesson server) | Grounded in BNCC skills for the grade. Checked twice before it shows. One rewrite if it fails, then not shown. |
| **Study plan** (the calendar of days) | **Code** | Built from the starting point results. Days the app has no lesson for are marked **· AI**, and the AI writes that day's lesson when you open it. |
| **My trail** (the winding road) | **Code**, from the study plan | One stop per plan day, with real progress. Its **· AI** days open AI-written lessons. |
| **Starting point, practice questions, answers, hints** | **Code** | No answer is written or guessed by AI. |
| **Read aloud** | The phone's own voice | No AI and no internet. |

**Short answer:** yes, the AI makes lessons. The learning path is a **study plan built by code** from what the student needs, drawn as the student's trail, and the AI fills in the lessons for the days the app doesn't already have. That's on purpose: the plan's order and the math answers stay predictable, and the AI does the part it's good at, explaining.

## Every feature, and where the demo shows it

Tick each one off as you rehearse. "Extra" means it's in the extras at the end, if there's time.

| # | Feature | Where |
|---|---|---|
| | **Accounts and privacy** | |
| 1 | Comic-style sign-up, one question per screen, with José, Maria or Augustos | Step 1 |
| 2 | Parent accounts with up to 5 children, nickname and grade only | Step 1 (made beforehand) |
| 3 | Stays signed in until **Sign out**, back on the same child | Step 1 |
| 4 | Accounts live only on the phone, password stored as a hash, no users table on a server | Step 1 (say it) |
| 5 | **Delete my data** | Extra |
| | **Finding where to start** | |
| 6 | Starting point in math: 6 ungraded questions per grade band, tagged to the BNCC or ENEM | Step 2 (optional) |
| 7 | Starting point in science: the three BNCC science areas | Step 2 |
| 8 | "How sure were you?" rating | Step 2 |
| 9 | Honest results, with math and science kept side by side | Step 2 |
| | **Learning** | |
| 10 | Study plan, built by code from the starting point | Step 5 |
| 11 | My trail: the plan as a road, with real progress | Step 5 |
| 12 | AI lessons for students | Step 4 |
| 13 | AI days in the plan | Step 5 |
| 14 | Built-in lessons: discounts and "Where does the water go?" | Extra (also the offline fallback) |
| 15 | ENEM practice: multiple choice made by code, hint first | Step 3 |
| 16 | Badges for effort, never ranked; **flag a question** | Step 3 (badges), Extra (flag) |
| 17 | Question bank and links to INEP exams | Extra |
| | **Accessibility** | |
| 18 | Read aloud on questions, choices, hints, answers and whole lessons, in the most natural offline voice | Steps 2, 3 and 4 |
| 19 | Portuguese or English, including AI lessons | Step 9 |
| 20 | Three comic themes, background drawn in code, reduced motion | Step 9 |
| | **Parents** | |
| 21 | Parent portal for each child | Step 6 |
| 22 | One phone, several children, "Who is studying" switcher | Steps 2 and 6 |
| 23 | AI home lessons for parents | Step 7 |
| 24 | Share by QR or text code, no name, no password, no server | Step 8 |
| | **Behind the scenes** | |
| 25 | AI checks: code recalculates the math, a second AI call checks the rules, one rewrite | Step 4 (say it) |
| 26 | Offline fallback when the AI can't answer | "If something goes wrong" |
| 27 | Lesson server and Supabase: curriculum skills and saved lessons, never names or results | "Questions to be ready for" |

**Not built yet:** Portuguese has no starting point or lessons, and the science lessons beyond the water lesson are missing. Say so if asked.

## Before the demo

**The setup**
- [ ] On `main`, up to date: `git pull`.
- [ ] Lesson server running, from the repo root:
  ```bash
  server/.venv/bin/python server/app.py --port 8787
  ```
- [ ] App running with the server address:
  ```bash
  cd flutter_application_1
  flutter run --dart-define=LESSON_SERVER=http://10.0.2.2:8787
  ```
- [ ] Internet works, and the Claude API account has credits.
- [ ] The computer's sound is on (the emulator's voice plays through it).

**Two accounts.** The app keeps one account per phone, so make both before the demo and sign out and in between them, or use two emulators.
- [ ] **Parent account:** "I'm a parent or caregiver", with two children: **Lia · 7th grade** and **Davi · 9th grade**.
- [ ] **Student account** (for the QR share): any nickname, 9th grade.

**Make the AI lessons ahead of time.** Each new AI lesson takes some seconds and costs a little. A lesson that was already made comes back instantly from the cache, at no cost. Lessons made before the multiple-choice quick check (December 19) are not reused, so make them again. Make the exact lessons you'll show once beforehand:
- [ ] Student: **Fractions · 7th grade · 15 min**.
- [ ] Parent: **Percentages · 7th grade · 15 min**.
- [ ] Study plan: open the first **· AI** day once.
- [ ] If you'll switch language on an AI lesson, open it once in each language.

**Leave something to show.** On the parent account, open the Student portal with **Lia** selected and do one practice round, so her page has results.

## The demo

### 1. Sign-up (1 min)

*Show it, or describe it if the accounts already exist.*
- One question per screen, comic style. Pick a character (José, Maria or Augustos). It reacts at each step.
- A parent adds children by **nickname and grade only**, never a full name.
- **Say:** "The account stays on the phone. Nothing about the child goes to a server."
- Close the app and open it again: you're **still signed in**.

### 2. Starting point: science (2 min)

Parent account → **Student portal**. Under **Who is studying**, pick **Lia**.
1. Tap **My starting point**. Choose **Science**, then **Start**.
2. On the first question, tap **Listen to question and answers**. The phone reads it aloud with every choice.
3. Answer the 6 questions. Get one wrong on purpose. Use the **How sure were you?** chips once.
4. Results: **Where you are strong**, **Where you need help** and the **suggested lesson**.
- **Say:** "No grade, no timer. A lucky guess isn't counted as mastery. The questions follow Brazil's national curriculum."

*Optional:* do the **Math** starting point too, to show both results are kept.

### 3. Practice with hints (2 min)

Student portal → **Practice now**, then **Start**.
1. Pick a **wrong** answer, then **Check**. A **hint** appears, and that choice is marked **Not this one**.
2. Pick the right one: **Right!** with the worked answer. Tap **Listen to the answer**.
3. Finish the round to see the stars and badges.
- **Say:** "Every question and every wrong choice is worked out by code, from common mistakes. No answer comes from AI. A hint comes before the answer. Badges reward effort and are never ranked."

### 4. AI lesson made by a student (2 min) ★

Student portal → **Make a lesson with AI**.
1. Pick **Fractions**, **15 min**, **7th grade**, then **Make my lesson**.
2. Tap **Listen to the whole lesson**, let it read a few seconds, then tap the stop button. Say: "For someone who finds reading hard, the whole lesson can be heard."
3. Scroll through the cards: **What you will learn**, the numbered steps (one idea per line, each with **Listen to this step**) and **To do at home**.
4. In the **Quick check**, tap a wrong answer on purpose: it shows **Your answer**, the **Right answer** and why. The choices are AI-written, and the server checks the right one before it's shown.
5. Show the **label** ("generated and checked by AI from the BNCC…") and the **Based on:** line with the BNCC codes.
- **Say:** "Claude writes the lesson from the skills in Brazil's curriculum for this grade. Before anyone sees it, our code recalculates every number, and a second AI call checks the rules written in words. If it fails twice, it isn't shown."
- **Say:** "The only things sent are the topic, grade, minutes and language. No name, no results."

### 5. Learning path: the study plan and the trail (2–3 min) ★

Student portal → **My study plan**.
1. Point out the note: **Your starting point is used in the plan.**
2. Choose a topic, minutes per day and days per week, then **Build my plan**.
3. Show the days. Days marked **· AI** have their lesson written by the AI.
4. Point out that **Mark day as done** is locked ("Open day 1's lesson first"). Open that day's lesson (an **· AI** day you made beforehand), go back, and tap **Mark day 1 as done**.
5. Student portal → **Roadmaps and lesson plans** → **Open my trail**. Each plan day is a stop on the road. Day 1 is green, today is yellow ("you are here"), and the progress bar says **1 of … days**.
- **Say:** "The plan starts with what the starting point found, and it becomes the student's trail. Code builds the calendar, so the order is predictable, and the AI fills in the lessons the app doesn't have yet."

### 6. Parent portal (2 min)

Go to the **Parent portal**, on **Lia's** page.
1. **Practice on this phone:** rounds, questions and first-try answers.
2. **What Lia is learning:** areas marked **Needs help** from her starting point, and her plan's progress ("Day 2 of …").
3. Switch to **Davi**. His page is empty, which shows each child's work is kept apart.
- **Say:** "Families often share one phone. Each child's work is saved separately."

### 7. AI lesson for the parent to teach (1–2 min) ★

On Lia's page → **Create a home lesson**.
1. Pick **Percentages** and **15 min**, then **Generate with AI (BNCC)**.
2. Show that it's written for a parent: step by step, with a home activity.
- **Say:** "A parent who didn't get far in school still gets a clear 15-minute lesson to do with their child."

### 8. Share from the child's own phone (2 min)

1. Sign in as the **student account**. Tap **Share with my parent**. A QR code and a text code appear. Point out what's shared: **no name, no password**. Tap **Copy**.
2. Sign in as the **parent**. Open **Davi's** page, then **Update from Davi's phone**. Paste the code and tap to use it.
3. A **From Davi's own phone** section appears with his results.
- **Say:** "Nothing goes through a server. The code carries the results from one phone to the other."
- Paste instead of scanning: the emulator has no real camera. On two real phones, scan the QR.

### 9. Finish (30 sec)

- Switch **PT / EN** and change the theme (**Comic, Graffiti, Night**).
- Optional: switch language with an AI lesson open. It reloads in the new language (the first time in each language costs one AI call, so do it once before the demo).
- **Say:** "Everything except the AI lessons works offline. The background is drawn in code, so it costs no data."

### 10. Extras, if there's time

- **Built-in lesson:** Student portal → **Roadmaps and lesson plans** → **Science** opens "Where does the water go?". It works with no internet.
- **Flag a question:** in practice, tap the flag at the top of a question and pick a reason.
- **Question bank:** Student portal → **Question bank**. Show the saved questions and the links to the official INEP exams.
- **Delete my data:** at the bottom of the Student portal, tap **Delete my data from this phone** to show the confirmation, then **cancel**. Confirming it erases the demo accounts on the phone.

## If something goes wrong

| Problem | What to do |
|---|---|
| The AI lesson takes long or fails | The app says "The AI didn’t answer right now" and offers **Do the offline lesson**. Tap it and say: "Without internet, families still get a lesson." Then show a lesson you made beforehand. |
| "No … lesson yet" message | That's on purpose: the AI won't make up curriculum for a topic it has no source for. Pick another topic below it, or do the offline lesson. |
| No sound on "Listen" | Turn up the computer's volume. The emulator's voice plays through it. |
| Asked for the password | Someone tapped Sign out, or it's the first launch after an update. Sign in again. |
| The camera won't scan | Use **Copy** and paste the text code. |

## Questions to be ready for

- **"Can the AI make mistakes?"** Yes. In our first pilot, all three scored lessons failed our review. That's why code now recalculates the math and a second AI call checks the rules. A teacher review is still to come.
- **"Where is the children's data?"** Only on the phone. The server stores the curriculum skills and the lessons already made, never names or results.
- **"Does it replace teachers?"** No. It helps students practice and helps parents support them at home.
- **"How much does it cost?"** The app is free. Each new AI lesson has a small API cost. A lesson that was already made is cached and costs nothing to show again.
