# Lesson-plan server

A small Python server that asks the Claude API for a home lesson plan. Every plan is grounded in curriculum skills from `data/curriculum.json`. The app's "Gerar com IA (BNCC)" button calls it. If the server is missing or fails, the app shows the offline lesson.

Plan and work split: [../docs/lesson_plan_ai_plan.md](../docs/lesson_plan_ai_plan.md)

## Set up (once)

```bash
python3 -m venv server/.venv
server/.venv/bin/pip install -r server/requirements.txt -r server/requirements-dev.txt
```

## Sign in to the Claude API

On your own computer, sign in through the browser with Anthropic's CLI. You need a Claude Console account, which is separate from claude.ai. Usage is billed to that Console organization.

```bash
brew install anthropics/tap/ant
ant auth login
```

Or set `ANTHROPIC_API_KEY` in your shell instead. Never put a key in the app, in this repo or in chat. A hosted server keeps its key in that platform's secret settings.

Set a monthly spending limit in the Claude Console before the showcase.

## Supabase (optional database)

Supabase holds the curriculum table (Kyra edits it in the browser) and the cache of generated plans, so a plan is paid for only once, even after a restart. Without Supabase, or when it can't be reached, the server uses `data/curriculum.json` and a cache in memory. The demo keeps working.

Only the server talks to Supabase. The app never does, and no student data is stored there.

1. Create a free account at supabase.com and a new project. Pick the São Paulo region if it's offered.
2. In the dashboard: **SQL Editor → New query**, paste [supabase/schema.sql](supabase/schema.sql), and click **Run**. This creates two tables with Row Level Security on and no policies, so the public key can read nothing.
3. Copy `server/.env.example` to `server/.env` and fill in the project URL and the **secret** key (Project Settings → API keys). Never use the secret key in the app, and never commit `server/.env`.
4. Load the curriculum: `server/.venv/bin/python server/seed_curriculum.py`
5. Start the server. `GET /health` shows `"curriculum": "supabase"` when it's connected.

Grades: 6 to 9 are 6º–9º ano; 10, 11 and 12 are the 1ª, 2ª and 3ª série do Ensino Médio (the ENEM year). BNCC skills for Ensino Médio (codes like `EM13MAT101`) cover all three years, so store them with `grade` 11: the ±1 band then reaches students in the 1ª, 2ª and 3ª série.

Which skills are sent for a request: every skill within one grade of the student. If none of those match the topic's keywords, the server also sends keyword matches from **earlier grades** (a review, e.g. fractions for a 9º ano student) and from **other official sources** in `curriculum.json` (any `source` that isn't `"BNCC"`, such as the ENEM reference framework), then lets Claude choose. A later grade's BNCC skill is never used. Plans citing a source other than the BNCC name it in their label. Add other sources the same way as BNCC skills, and record them in `docs/curriculum_licensing.md` first.

Kyra's edits in **Table Editor → curriculum_items** reach the server within 5 minutes. Set `verified` to true only after checking the official source and its license. If the table is ever empty, the server uses the JSON file instead.

Plans already in the cache are not regenerated when the curriculum changes. To refresh them, delete rows in `plan_cache`.

## Run

```bash
server/.venv/bin/python server/app.py                 # this computer only
server/.venv/bin/python server/app.py --host 0.0.0.0  # phones on the same wifi
```

Then build the app pointing at it (use your computer's wifi address):

```bash
flutter run --dart-define=LESSON_SERVER=http://192.168.0.10:8787
```

With no `LESSON_SERVER`, the AI button is hidden and the app works as before.

### On the Android emulator

The emulator reaches the laptop at `10.0.2.2`, not `localhost`.

```bash
flutter emulators --launch Medium_Phone_API_37.0
server/.venv/bin/python server/app.py --port 8787
cd flutter_application_1
../flutter/bin/flutter run -d emulator-5554 --dart-define=LESSON_SERVER=http://10.0.2.2:8787
```

Debug builds allow plain `http://` (set in `android/app/src/debug/AndroidManifest.xml`). Release builds keep Android's default and block it. A release build or a real phone at the showcase needs the server on `https://`, or a debug build.

## Test (free, uses a fake client)

```bash
server/.venv/bin/python -m pytest server -q
```

## Settings (environment variables)

| Variable | Default | What it does |
|---|---|---|
| `LESSON_MODEL` | `claude-opus-5-5` | Claude model. A cheaper model is the owner's call. |
| `LESSON_EFFORT` | `medium` | How much the model thinks (low, medium, high). |
| `LESSON_DAILY_LIMIT` | `20` | Plans per device (IP address) per day. Repeated requests come from the cache and don't count. |
| `SUPABASE_URL`, `SUPABASE_SECRET_KEY` | unset | Turn on Supabase. Put them in `server/.env`. |
| `LESSON_ALLOWED_ORIGIN` | `*` | Web origin allowed to call the server. Set it when hosted. |

## What the server checks

- The server sends Claude every skill for the subject within one grade of the student (up to 80), skills whose keywords match the topic first. Claude picks the one to three that fit. A subject and grade with no skills at all is refused before any API call.
- If no skill fits the topic, Claude says so (`covered: false`) and the app gets "topic not covered" instead of an invented plan. The server remembers that answer in memory for 10 minutes, so asking again doesn't pay again, and skills Kyra adds are picked up soon after.
- The curriculum block is marked for prompt caching. Once a band holds enough text to pass the API's minimum cacheable size, repeated requests for the same band read it from the cache at a lower price.
- Health, safety and emotional topics get a referral (SUS/192, 190, CVV 188) and no plan.
- Plans come back in a fixed JSON shape (structured output).
- A plan that cites a curriculum code it wasn't given is rejected.
- Step minutes are corrected to add up to the chosen time.
- The quick check is multiple choice: 3 questions, each with 3 choices (one right, two common mistakes) and a one-line "why". Each answer is recomputed from its arithmetic expression. The check reads a choice's price in reais when it has one ("R$ 140: 30% off at once" is 140) and a fraction by its value ("3/7"). A question is dropped if its answer is wrong, if the answer isn't one of the choices, if a wrong choice is just the same amount ("4 reais" beside "R$ 4"), or if choices repeat. A worded wrong choice that shares the amount ("Both give R$ 140") is kept. Each drop is printed in the server log with the reason.
- Every calculation in the lesson steps comes back as a worked example with its own expression, and the server recomputes it too (added after Kyra's pilot review, `docs/pilot_quality_review.md`).
- A second Claude call then reviews the plan for wrong math written in words, which arithmetic can't catch: false rules, a multiplier shown as the rate, a spreadsheet formula that doesn't fit its input, unsupported claims about the ENEM.
- If either check finds a problem, Claude rewrites the plan once with the problems listed, and both checks run again. A plan that still fails is not shown or cached; the app offers the offline lesson. A new plan therefore costs about two Claude calls, and up to four when a fix is needed. Cached plans cost nothing.
- Saved plans are keyed with `PLAN_VERSION` (now 4, since the multiple-choice quick check). Raising it makes the server ignore plans saved under older prompts and checks, without deleting them, so each lesson is paid for once more.
- The language is part of the cache key. When the app switches PT/EN on an open lesson, it asks for that language once; after that, both come from the cache.
- Server-side refusal fallbacks are on (`fallbacks: "default"`). If a safety check declines a request, the API retries it on a fallback model.
- Every plan carries the label "Gerado e conferido por IA a partir da BNCC. Revise antes de usar." While `verified` is false, the app shows "texto ainda em revisão".
- The app sends only topic, grade, minutes, audience and language. No names.
