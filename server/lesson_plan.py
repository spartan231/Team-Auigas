"""Lesson plans written by Claude, grounded in curated curriculum skills.

Flow: check the request -> find matching curriculum items -> ask Claude for a
plan in a fixed JSON shape -> check the plan (codes, minutes, every worked
example and quick-check answer recomputed here) -> a second Claude call
reviews the plan for wrong math rules the arithmetic can't catch -> if either
check finds a problem, Claude rewrites the plan once with the problems listed,
and it is checked again; a plan that still fails is not shown or cached ->
add sources and the "made by AI" label.

The Claude client is passed in, so tests use a fake one and cost nothing.
"""

from __future__ import annotations

import ast
import json
import operator
import os
import re
import unicodedata
from dataclasses import dataclass
from pathlib import Path

import anthropic

DATA_FILE = Path(__file__).parent / "data" / "curriculum.json"

MIN_GRADE = 6  # Augustos starts at 6º ano

MODEL = os.environ.get("LESSON_MODEL", "claude-opus-5-5")
EFFORT = os.environ.get("LESSON_EFFORT", "medium")

AI_LABEL = {
    "pt": "Gerado e conferido por IA a partir da BNCC. Revise antes de usar.",
    "en": "Made and checked by AI from Brazil's national curriculum (BNCC). Review before teaching.",
}
# When a plan cites a source other than the BNCC.
AI_LABEL_SOURCES = {
    "pt": "Gerado e conferido por IA a partir de: {}. Revise antes de usar.",
    "en": "Made and checked by AI from: {}. Review before teaching.",
}

# Bump when the prompt or the checks change, so plans saved by an older
# version are not served again (they stay in the database, unused).
PLAN_VERSION = 4

# Topics the tool must not teach. It points to real services instead.
SENSITIVE = {
    "health": (
        ["saude", "doenca", "remedio", "febre", "gravidez", "health", "medicine", "sick"],
        {"pt": "Para saúde, procure a UBS (SUS). Emergência: 192.",
         "en": "For health questions, go to your local clinic (UBS, SUS). Emergency: 192."},
    ),
    "safety": (
        ["violencia", "policia", "arma", "abuso", "crime", "violence", "police", "abuse", "weapon"],
        {"pt": "Em perigo, ligue 190 (Polícia).",
         "en": "If you are in danger, call 190 (police)."},
    ),
    "emotional": (
        ["suicidio", "ansiedade", "depressao", "automutilacao", "suicide", "anxiety", "depression", "self-harm"],
        {"pt": "Para conversar, ligue 188 (CVV), de graça, a qualquer hora.",
         "en": "To talk to someone, call 188 (CVV), free, any time."},
    ),
}


class PlanError(Exception):
    """A request we answer without calling Claude, or a plan we can't use."""

    def __init__(self, status: int, code: str, message: str):
        super().__init__(message)
        self.status, self.code, self.message = status, code, message


@dataclass(frozen=True)
class Request:
    topic: str
    grade: int
    minutes: int
    audience: str  # "parent" or "student"
    lang: str = "pt"
    materials: str = ""
    subject: str = "matematica"

    @staticmethod
    def parse(body: dict) -> "Request":
        def bad(msg: str) -> PlanError:
            return PlanError(400, "bad_request", msg)

        topic = str(body.get("topic", "")).strip()
        if not 2 <= len(topic) <= 80:
            raise bad("topic must be 2 to 80 characters")
        try:
            grade, minutes = int(body.get("grade")), int(body.get("minutes"))
        except (TypeError, ValueError):
            raise bad("grade and minutes must be numbers")
        if not MIN_GRADE <= grade <= 12:
            raise bad(f"grade must be {MIN_GRADE} to 12")
        if not 3 <= minutes <= 60:
            raise bad("minutes must be 3 to 60")
        audience = body.get("audience", "parent")
        if audience not in ("parent", "student"):
            raise bad("audience must be parent or student")
        lang = body.get("lang", "pt")
        if lang not in ("pt", "en"):
            raise bad("lang must be pt or en")
        materials = str(body.get("materials", "")).strip()[:80]
        subject = fold(str(body.get("subject", "matematica")).strip())
        if not re.fullmatch(r"[a-z_]{2,30}", subject):
            raise bad("subject must be a plain word like matematica")
        return Request(topic, grade, minutes, audience, lang, materials, subject)

    def cache_key(self) -> str:
        return json.dumps([PLAN_VERSION, self.subject, fold(self.topic), self.grade, self.minutes,
                           self.audience, self.lang, fold(self.materials)])


def fold(text: str) -> str:
    """Lowercase without accents, so 'Porcentagens' matches 'porcentagens'."""
    t = unicodedata.normalize("NFKD", text.lower())
    return "".join(c for c in t if not unicodedata.combining(c))


def load_curriculum(path: Path = DATA_FILE) -> list[dict]:
    return json.loads(path.read_text(encoding="utf-8"))["items"]


def sensitive_referral(req: Request) -> str | None:
    words = set(re.findall(r"[a-z-]+", fold(req.topic)))
    for keywords, message in SENSITIVE.values():
        if words & set(keywords):
            return message[req.lang]
    return None


BAND = 1        # grades either side of the student's grade
MAX_SKILLS = 80  # keeps each request small; raise if a band ever holds more


def retrieve(req: Request, items: list[dict]) -> list[dict]:
    """Every skill in the subject within the grade band. Claude picks the ones
    that fit the topic; check_plan rejects any code not sent. Skills whose
    keywords appear in the topic come first, then the closest grades.

    When nothing in the band matches the topic, two more places are searched,
    keyword matches only: earlier grades (the student reviews a skill they
    missed, e.g. fractions in 9º ano), then any other official source in the
    curriculum file (e.g. the ENEM reference framework), at any grade."""
    words = set(re.findall(r"[a-z]+", fold(req.topic)))

    def matches(it: dict) -> bool:
        return bool(words & {fold(k) for k in it.get("keywords", [])})

    subject = [it for it in items if fold(it["subject"]) == req.subject]
    band = [it for it in subject if abs(it["grade"] - req.grade) <= BAND]
    band.sort(key=lambda it: (not matches(it), abs(it["grade"] - req.grade), it["code"]))
    if any(matches(it) for it in band):
        return band[:MAX_SKILLS]
    earlier = sorted((it for it in subject
                      if it["grade"] < req.grade - BAND and matches(it)),
                     key=lambda it: (-it["grade"], it["code"]))
    other = sorted((it for it in subject
                    if it["grade"] > req.grade + BAND and it["source"] != "BNCC" and matches(it)),
                   key=lambda it: (it["grade"], it["code"]))
    return (earlier + other + band)[:MAX_SKILLS]


# The fixed shape every plan comes back in (structured output).
PLAN_SCHEMA = {
    "type": "object",
    "properties": {
        "covered": {"type": "boolean"},
        "title": {"type": "string"},
        "codes": {"type": "array", "items": {"type": "string"}},
        "objective": {"type": "string"},
        "steps": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "title": {"type": "string"},
                    "minutes": {"type": "integer"},
                    "body": {"type": "string"},
                },
                "required": ["title", "minutes", "body"],
                "additionalProperties": False,
            },
        },
        "home_activity": {"type": "string"},
        "worked_examples": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "step": {"type": "integer"},
                    "claim": {"type": "string"},
                    "expression": {"type": "string"},
                    "answer": {"type": "string"},
                },
                "required": ["step", "claim", "expression", "answer"],
                "additionalProperties": False,
            },
        },
        "check_questions": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "question": {"type": "string"},
                    "options": {"type": "array", "items": {"type": "string"}},
                    "answer": {"type": "string"},
                    "why": {"type": "string"},
                    "expression": {"type": "string"},
                },
                "required": ["question", "options", "answer", "why", "expression"],
                "additionalProperties": False,
            },
        },
    },
    "required": ["covered", "title", "codes", "objective", "steps", "home_activity",
                 "worked_examples", "check_questions"],
    "additionalProperties": False,
}

SYSTEM = """You write short lesson plans for Augustos, a free study app for low-income families in Perus, São Paulo, Brazil.

Who reads the plan:
- "parent": a parent or carer with little time and maybe little schooling, teaching their child at home.
- "student": a student studying alone on a phone.

Rules:
- Ground the plan only in the curriculum skills given inside <curriculum>. Choose the one to three skills that fit the topic best, and list only their codes in "codes".
- If no skill in <curriculum> fits the topic, set "covered" to false, leave the other fields empty, and stop. Otherwise set "covered" to true.
- A skill from a grade below <grade> is a review: say in "objective" that the lesson reviews something from an earlier year, without making the student feel behind.
- Plain, warm, direct language. No jargon, no talking down. Short sentences.
- Use cheap things found at home (paper, pencil, coins, price tags, kitchen items). Prices in reais (R$) with simple numbers.
- Never use or ask for a child's name or any personal data.
- 3 or 4 steps; their minutes must add up exactly to the total time.
- Percentages: say once whether a percentage is written as a plain number (10) or as a percentage (10%), and keep that convention in every example, formula, homework and answer. In a spreadsheet, a cell showing 10% already holds 0.1: multiply by it directly (=B2*C2), never divide it by 100 again. Only a plain 10 is divided by 100.
- Successive changes: show the starting value, each new base, the product of the multipliers (e.g. 1.1 x 0.9 = 0.99) and the net change (0.99 - 1 = -0.01, so -1%). A multiplier is not the rate. Check the net rate by applying it to the starting value. Never give a rule of thumb such as "the result is close to the rates used".
- Offers: when the topic mentions the ENEM, offers, discounts, sales or prices (oferta, desconto, promoção, preço), compare two competing offers on the same price, for example "20% off, then 10% off the new price" against "30% off at once" on R$ 100 (R$ 72 against R$ 70). Say which is cheaper and why percentages applied one after another do not simply add. Put the comparison in a step, and make one check question ask the student to choose the better offer on a different price and say why (on R$ 200: R$ 144 against R$ 140). In that question, each choice names an offer and starts with its final price, for example "R$ 140: 30% off at once", and "expression" gives the cheaper final price ("200 - 200 * 30 / 100").
- Use exact fraction equivalents (20% is exactly one fifth). Make no claims about how often something appears on the ENEM or any exam.
- In "worked_examples", list every calculation whose result appears in the steps or the home activity: the step number (1-based), the sentence as written in the step, one arithmetic expression using only numbers, + - * / and parentheses, and its value as "answer". A percentage result is written as its number of percent: for a 1% drop, expression "(1.1 * 0.9 - 1) * 100", answer "-1%".
- 3 check questions, each multiple choice: exactly 3 short "options", one right and two wrong ones taken from common mistakes (for example, giving only the discount instead of the new price). Copy the right option exactly into "answer". Vary where the right option sits. In "why", one short sentence saying why it is right. For a question with a numeric answer, put in "expression" one arithmetic expression using only numbers, + - * / and parentheses whose value is the answer (for example "40 - 40 * 10 / 100"), and write that value in "answer". For a question without a numeric answer, leave "expression" empty.
- You do not replace the teacher. If the topic needs a doctor, the police or emotional support, say so and point to SUS (192), 190 or CVV (188).
- Write every field in the language given in <lang> (pt = Brazilian Portuguese, en = English)."""


def build_user_content(req: Request, skills: list[dict]) -> list[dict]:
    """Two blocks: the grade band (same for many requests, so it can be cached)
    and the request itself."""
    curriculum = json.dumps(
        [{"code": s["code"], "source": s["source"], "grade": s["grade"], "text": s["text"]}
         for s in skills],
        ensure_ascii=False, indent=1)
    request = (f"<lang>{req.lang}</lang>\n"
               f"<audience>{req.audience}</audience>\n"
               f"<grade>{req.grade}</grade>\n"
               f"<total_minutes>{req.minutes}</total_minutes>\n"
               f"<materials>{req.materials or 'paper and pencil'}</materials>\n"
               f"<topic>{req.topic}</topic>")
    return [
        {"type": "text", "text": f"<curriculum>\n{curriculum}\n</curriculum>",
         "cache_control": {"type": "ephemeral"}},
        {"type": "text", "text": request},
    ]


def call_claude(client: anthropic.Anthropic, req: Request, skills: list[dict],
                draft: dict | None = None, problems: list[str] | None = None) -> dict:
    """Write a plan. With a draft and problems, rewrite that draft to fix them.
    The rewrite is a new single-turn request, so nothing earlier is replayed."""
    content = build_user_content(req, skills)
    if draft is not None:
        content.append({"type": "text", "text": (
            "<previous_draft>\n" + json.dumps(draft, ensure_ascii=False) + "\n</previous_draft>\n"
            "<problems>\n" + "\n".join(f"- {p}" for p in problems or []) + "\n</problems>\n"
            "A checker found these problems in the previous draft. Write the whole plan again, "
            "fixing every problem and keeping everything else that was right.")})
    return _ask(client, SYSTEM, content, PLAN_SCHEMA)


def _ask(client: anthropic.Anthropic, system: str, content: list[dict], schema: dict) -> dict:
    response = client.beta.messages.create(
        model=MODEL,
        max_tokens=16000,
        betas=["server-side-fallback-2026-07-01"],
        fallbacks="default",  # if a safety check declines, retry on a fallback model
        thinking={"type": "adaptive"},
        output_config={"effort": EFFORT, "format": {"type": "json_schema", "schema": schema}},
        system=system,
        messages=[{"role": "user", "content": content}],
    )
    if response.stop_reason == "refusal":
        raise PlanError(422, "refused", "The AI declined this topic.")
    if response.stop_reason == "max_tokens":
        raise PlanError(502, "too_long", "The plan was cut off.")
    text = next((b.text for b in response.content if b.type == "text"), None)
    if text is None:
        raise PlanError(502, "empty", "The AI returned no plan.")
    try:
        return json.loads(text)
    except json.JSONDecodeError:
        raise PlanError(502, "bad_json", "The AI returned an unreadable plan.")


# --- Second opinion -----------------------------------------------------------

REVIEW_SCHEMA = {
    "type": "object",
    "properties": {
        "problems": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "where": {"type": "string"},
                    "problem": {"type": "string"},
                    "fix": {"type": "string"},
                },
                "required": ["where", "problem", "fix"],
                "additionalProperties": False,
            },
        },
    },
    "required": ["problems"],
    "additionalProperties": False,
}

REVIEW_SYSTEM = """You check short math lesson plans for Brazilian students (6º ano to 3ª série do Ensino Médio) before anyone sees them. A student or a parent with little schooling will trust every sentence, so a wrong rule does real harm.

Read every step, the home activity, the worked examples and the quick-check questions. Report only real problems:
- a wrong calculation or a wrong answer;
- a false or unreliable rule, even when the numbers shown happen to work (for example "the result is close to the rates used", or "20% is a bit more than one fifth");
- a multiplier presented as the rate (0.99 is the factor; the change is -1%);
- a percentage convention used inconsistently, or a spreadsheet formula that gives the wrong value for the input described (a cell showing 10% holds 0.1, so =B2*C2/100 is wrong for it);
- a claim the plan cannot support, such as how often a topic appears on the ENEM;
- an answer key that disagrees with its own question;
- when <topic> mentions the ENEM, offers, discounts, sales or prices: no step that compares two competing offers on the same price and says which is cheaper, or no check question asking the student to choose the better offer and justify it.

Do not report style, length or wording preferences. For each problem, say where it is, what is wrong, and the corrected sentence. If there are no problems, return an empty list."""


def review_plan(client: anthropic.Anthropic, req: Request, plan: dict) -> list[str]:
    """A second Claude call that looks for wrong math the arithmetic check can't
    see (rules and claims written in words). Returns the problems found."""
    shown = {k: plan.get(k) for k in
             ("title", "objective", "steps", "home_activity", "worked_examples", "check_questions")}
    content = [{"type": "text", "text": (
        f"<grade>{req.grade}</grade>\n<audience>{req.audience}</audience>\n<lang>{req.lang}</lang>\n"
        f"<topic>{req.topic}</topic>\n"
        f"<plan>\n{json.dumps(shown, ensure_ascii=False, indent=1)}\n</plan>")}]
    found = _ask(client, REVIEW_SYSTEM, content, REVIEW_SCHEMA)
    return [f"{p['where']}: {p['problem']} Fix: {p['fix']}" for p in found.get("problems", [])]


# --- Checks on the plan ------------------------------------------------------

_OPS = {ast.Add: operator.add, ast.Sub: operator.sub, ast.Mult: operator.mul,
        ast.Div: operator.truediv, ast.USub: operator.neg, ast.UAdd: operator.pos}


def safe_eval(expr: str) -> float | None:
    """Evaluate + - * / on numbers only. Anything else returns None."""
    if len(expr) > 100:
        return None
    try:
        tree = ast.parse(expr.replace(",", "."), mode="eval")
    except SyntaxError:
        return None

    def ev(node):
        if isinstance(node, ast.Expression):
            return ev(node.body)
        if isinstance(node, ast.Constant) and type(node.value) in (int, float):
            return float(node.value)
        if isinstance(node, ast.BinOp) and type(node.op) in _OPS:
            return _OPS[type(node.op)](ev(node.left), ev(node.right))
        if isinstance(node, ast.UnaryOp) and type(node.op) in _OPS:
            return _OPS[type(node.op)](ev(node.operand))
        raise ValueError(node)

    try:
        return ev(tree)
    except (ValueError, ZeroDivisionError):
        return None


def number_in(text: str) -> float | None:
    """The first number in an answer: 'R$ 36,00' -> 36.0, '1.250,50' -> 1250.5."""
    m = re.search(r"-?\d[\d.]*(?:,\d+)?", text)
    if not m:
        return None
    raw = m.group(0)
    if "," in raw:
        raw = raw.replace(".", "").replace(",", ".")
    elif raw.count(".") > 1 or re.fullmatch(r"-?\d{1,3}(\.\d{3})+", raw):
        raw = raw.replace(".", "")
    try:
        return float(raw.rstrip("."))
    except ValueError:
        return None


def _dropped(why: str, *args) -> None:
    print("Dropped check question " + why % args, flush=True)


def bare_amount(text: str) -> bool:
    """True when a choice is only an amount: 'R$ 4', '4 reais', '25%', '3/7'."""
    rest = re.sub(r"R\$|reais|real|[\d.,%/\s-]", "", text, flags=re.IGNORECASE)
    return rest == ""


def value_in(text: str) -> float | None:
    """The amount an answer or choice gives: its first price in reais when it
    has one ('30% de uma vez: R$ 140' -> 140.0), a fraction's value ('3/7'),
    otherwise its first number."""
    m = re.search(r"R\$\s?(-?\d[\d.]*(?:,\d+)?)", text)
    if m:
        return number_in(m.group(1))
    f = re.fullmatch(r"\s*(-?\d+)\s*/\s*(\d+)\s*", text)  # a fraction: "3/7"
    if f and int(f.group(2)):
        return int(f.group(1)) / int(f.group(2))
    return number_in(text)


def fit_minutes(steps: list[dict], total: int) -> None:
    """Make step minutes add up to the total (the model is asked to, but check)."""
    have = sum(max(0, s["minutes"]) for s in steps)
    if have == total:
        return
    if have <= 0:
        for s in steps:
            s["minutes"] = 0
    else:
        for s in steps:
            s["minutes"] = max(1, round(max(0, s["minutes"]) * total / have))
    steps[-1]["minutes"] = max(1, total - sum(s["minutes"] for s in steps[:-1]))


def wrong_examples(plan: dict) -> list[str]:
    """Worked examples whose stated answer is not what their expression gives."""
    problems = []
    for ex in plan.get("worked_examples", []):
        expr = ex["expression"].strip()
        want, got = safe_eval(expr), number_in(ex["answer"])
        if want is None or got is None or abs(want - got) > 0.005:
            shown = "cannot be computed" if want is None else f"equals {round(want, 4):g}"
            problems.append(f'Step {ex["step"]}: "{ex["claim"]}" says {ex["answer"]}, '
                            f'but {expr} {shown}.')
    return problems


def check_plan(plan: dict, req: Request, skills: list[dict]) -> dict:
    if not plan.get("covered"):
        raise PlanError(422, "topic_not_covered",
                        "This topic doesn't match the curriculum skills we have for this grade yet.")
    allowed = {s["code"] for s in skills}
    unknown = [c for c in plan["codes"] if c not in allowed]
    if unknown:
        raise PlanError(502, "unknown_code", f"The AI cited codes it was not given: {unknown}")
    if not plan["codes"]:
        raise PlanError(502, "no_code", "The AI cited no curriculum code.")
    if not plan["steps"]:
        raise PlanError(502, "no_steps", "The plan has no steps.")
    fit_minutes(plan["steps"], req.minutes)

    kept, dropped = [], 0
    for q in plan["check_questions"]:
        expr = q["expression"].strip()
        options = [o.strip() for o in q.get("options") or []]
        answer = q["answer"].strip()
        if expr:
            want, got = safe_eval(expr), value_in(answer)
            if want is None or got is None or abs(want - got) > 0.005:
                _dropped("(answer %r is not %r = %s): %r",
                         answer, expr, want, q["question"])
                dropped += 1
                continue
            # A wrong choice that is just the right amount ("4 reais" beside "R$ 4")
            # would mark a right answer wrong. Worded choices such as "Both give
            # R$ 140" can share the amount and still be wrong, so they're kept.
            if any(o != answer and bare_amount(o) and (v := value_in(o)) is not None
                   and abs(v - want) <= 0.005 for o in options):
                _dropped("(a wrong choice equals %s, choices %r): %r", want, options, q["question"])
                dropped += 1
                continue
        if options and (answer not in options or len(set(options)) != len(options)
                        or not 2 <= len(options) <= 4):
            _dropped("(choices %r, answer %r): %r", options, answer, q["question"])
            dropped += 1
            continue
        item = {"question": q["question"], "answer": answer}
        if options:
            item["options"] = options
            item["why"] = q.get("why", "").strip()
        kept.append(item)
    plan["check_questions"] = kept
    plan["dropped_questions"] = dropped
    return plan


# --- Whole flow --------------------------------------------------------------

def make_plan(client, body: dict, items: list[dict] | None = None) -> dict:
    req = Request.parse(body)
    referral = sensitive_referral(req)
    if referral:
        raise PlanError(422, "referral", referral)
    skills = retrieve(req, items if items is not None else load_curriculum())
    if not skills:
        raise PlanError(422, "topic_not_covered",
                        "We don't have curriculum skills for this subject and grade yet.")
    plan = check_plan(call_claude(client, req, skills), req, skills)
    problems = wrong_examples(plan) or review_plan(client, req, plan)
    rounds = 0
    if problems:
        rounds = 1
        draft = {k: v for k, v in plan.items() if k != "dropped_questions"}
        plan = check_plan(call_claude(client, req, skills, draft, problems), req, skills)
        problems = wrong_examples(plan) or review_plan(client, req, plan)
        if problems:
            raise PlanError(502, "math_error",
                            "The plan still had math problems after one fix: " + " | ".join(problems))
    cited = [s for s in skills if s["code"] in plan["codes"]]
    plan["sources"] = [{"code": s["code"], "source": s["source"], "year": s["year"],
                        "url": s["url"], "text": s["text"]} for s in cited]
    plan["sources_verified"] = all(s["verified"] for s in cited)
    names = sorted({s["source"] for s in cited})
    plan["label"] = (AI_LABEL[req.lang] if names == ["BNCC"]
                     else AI_LABEL_SOURCES[req.lang].format(", ".join(names)))
    plan["minutes"] = req.minutes
    plan["fix_rounds"] = rounds
    plan.pop("covered", None)
    plan.pop("worked_examples", None)
    return plan
