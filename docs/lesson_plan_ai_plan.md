# AI lesson-plan tool: work split (draft, 2026-12-19)

Goal: a small server that asks the Claude API to write a lesson plan (for a student or a parent). Every plan must be tied to real skills from open Brazilian curriculum documents, and must cite them. The app keeps working offline with the plans it builds today.

Status (2026-12-19): the owner approved the `anthropic` SDK and the paid API. Person A's server, checks, tests and app button are built (see `server/README.md`). Not done yet: a real API call, and Kyra's verified curriculum file. Items still marked **[Owner decision]** are open.

## How it works (one paragraph)

The app sends `{topic, grade, minutes, audience: student | parent}` to our server. The server takes every skill in the curated curriculum for that subject and grade band (one grade either side, for example BNCC code `EF07MA02`, percentages). It sends those to Claude, which picks the ones that fit the topic or says none fit and asks for a plan in a fixed JSON shape. The server then checks the answer: every cited code must be one we sent, math answers are recomputed, and the plan is labeled "Gerado por IA. Revise antes de usar." If the server is down or there is no internet, the app falls back to the plan it already builds in code.

## Person A: API and server (suggested: Howard)

- Create a `server/` folder with a small Python service using the official `anthropic` SDK. One endpoint: `POST /lesson-plan`.
- Model: `claude-opus-5-5` by default, set in one config line. Turn on server-side refusal fallbacks. Choosing a cheaper model is an owner decision.
- Use structured output (a JSON schema) so the plan always has the same fields: title, curriculum codes, objectives, steps with minutes, an activity to do at home, 3 multiple-choice check questions (3 choices, the answer and a one-line why), sources.
- Checks before returning a plan:
  - Reject any curriculum code that was not in the retrieved set.
  - Recompute the answers to number questions in Python and drop the ones that don't match. Also drop a question whose answer isn't among its choices, whose wrong choice has the right value, or whose choices repeat.
  - Refuse topics outside school subjects. For health, safety or emotional topics, point to real services (SUS, 190, 192, 188) instead.
  - Send no names or personal data of children to the API.
- Keys: never in the app, never in git. For local testing, sign in with `ant auth login` (or set `ANTHROPIC_API_KEY`). A hosted server keeps the key in that platform's secret settings. Add `.env` to `.gitignore`.
- Cost control: a limit on plans per device per day, and a cache so the same topic and grade aren't generated twice.
- Tests with a fake Claude client, so the tests cost nothing.
- Flutter: a "Gerar com IA" button on the parent lesson screen and the student plan. It calls a server URL from config and falls back to the current offline plan.

## Person B: curriculum data, quality and safety (suggested: Kyra)

- Build the curriculum list in the Supabase table `curriculum_items` (or `server/data/curriculum.json`, which is the offline backup; keep both in sync with `server/seed_curriculum.py`): the skills we use, each with code, official wording (in Portuguese), grade, subject, source document, link and year.
  - Start small: math, grades 6 to 9 and the ENEM topics already in the app (percentages, main idea, water and sanitation). The app goes up to the 3ª série do Ensino Médio (grade 12); store Ensino Médio skills (`EM13…` codes, which cover all three years) with `grade` 11.
- Confirm the license of each source and write down the evidence. Use only what is confirmed. Current status:
  - **BNCC (MEC):** license not confirmed. Brazil's copyright law (Lei 9.610/1998, art. 8, IV) excludes "demais atos oficiais" from copyright protection. The BNCC was instituted by an official CNE resolution, so it may fall under this. This is *unverified* until checked on the MEC site or with a teacher or lawyer.
  - **ENEM Matriz de Referência (INEP):** official public PDF. Same question as the BNCC. Check that the H-codes we use match the current edition.
  - **Currículo da Cidade (SME São Paulo):** no license found in a search. Don't copy its text until confirmed. Linking to it is fine.
  - Third-party sites that list the codes (lesson-plan sites, blogs) are not sources. Copy from the official documents only.
- Write 10 test requests (topic, grade, audience) and what a good plan must include. Use them to review every prompt change.
- Review 5 generated plans by hand, ideally with a teacher: is the math correct, is the language simple and not paternalistic, does it fit about 11–14-year-olds and parents with little time?
- Write the user-facing text in Portuguese and English: the AI label, the "check with your teacher" note, and the offline fallback message.

## Together, before building

- **[Owner decision]** Approve the new dependency (`anthropic`) and the paid API.
- **[Owner decision]** Where the server runs for the showcase: a laptop on local wifi (simplest) or a hosted service.
- **Decided 2026-12-19:** keep Claude Opus 5.5 for the showcase. The first real plan cost about $0.03, and $5 of credits were added. Revisit Sonnet 5.5 or Haiku 5.5 when real families use the app, after comparing plans on the same test requests (switch with `LESSON_MODEL` in `server/.env`).
- **[Owner decision]** Who can generate plans: parents only, students too, or teachers? Exams generated by students raise cheating concerns.
- Agree on the JSON shape first (one shared file), so A and B can work in parallel.

## Suggested order

1. Agree on the JSON shape and get the owner decisions (together).
2. B: 20–30 curriculum items with confirmed sources. A: server with a fake client and tests.
3. A: one real API call on a test topic, after the owner approves. B: review its output.
4. A: app button and offline fallback. B: test requests and hand review.
5. Rehearse the demo with the wifi off, to show the fallback works.

## Sources checked (2026-12-19)

- Lei 9.610/1998, art. 8: https://www.planalto.gov.br/ccivil_03/leis/l9610.htm
- INEP, ENEM Matriz de Referência: https://download.inep.gov.br/enem/outros_documentos/enem_matriz_de_referencia_v1.pdf
- EF07MA02 wording, quoted in a UFRGS teaching material (secondary; check against the official BNCC): https://www.ufrgs.br/pibid-mat2020/wp-content/uploads/2022/03/7_avaliar_e_tri_setimo_ano_EF_final.pdf
- Currículo da Cidade, Matemática (SME/COPED, 2017), copy hosted by USP, no license notice found: https://edisciplinas.usp.br/pluginfile.php/4192709/mod_resource/content/1/Curriculo%20SME_MATEMATICA_AF.indb.pdf
