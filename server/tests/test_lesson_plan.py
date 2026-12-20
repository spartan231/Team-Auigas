"""Tests with a fake Claude client: no network, no cost."""

import json
import sys
import threading
import urllib.request
from http.server import ThreadingHTTPServer
from pathlib import Path
from types import SimpleNamespace

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import app  # noqa: E402
import lesson_plan as lp  # noqa: E402
import store  # noqa: E402

GOOD_PLAN = {
    "covered": True,
    "title": "Desconto na lojinha",
    "codes": ["EF07MA02"],
    "objective": "Calcular 10% de desconto em um preço.",
    "steps": [
        {"title": "O que vamos aprender", "minutes": 3, "body": "10% é um décimo."},
        {"title": "Como ensinar", "minutes": 5, "body": "Divida R$ 40 em 10 partes."},
        {"title": "Façam juntos", "minutes": 7, "body": "Montem uma lojinha de papel."},
    ],
    "home_activity": "Procure um preço em casa e calcule 10% dele.",
    "worked_examples": [
        {"step": 2, "claim": "Divida R$ 40 em 10 partes.", "expression": "40 / 10", "answer": "R$ 4"},
    ],
    "check_questions": [
        {"question": "Quanto é 10% de R$ 40?", "options": ["R$ 10,00", "R$ 4,00", "R$ 0,40"],
         "answer": "R$ 4,00", "why": "10% é dividir por 10.", "expression": "40 * 10 / 100"},
        {"question": "Qual o novo preço?", "options": ["R$ 36", "R$ 4", "R$ 44"],
         "answer": "R$ 36", "why": "Tira R$ 4 de R$ 40.", "expression": "40 - 40 * 10 / 100"},
        {"question": "Por que 10% é fácil?", "options": ["É dividir por 10.", "É somar 10.", "É dividir por 100."],
         "answer": "É dividir por 10.", "why": "10% é 10 de cada 100.", "expression": ""},
    ],
}

BODY = {"topic": "Porcentagens", "grade": 7, "minutes": 15, "audience": "parent"}


class FakeClient:
    """Mimics client.beta.messages.create. Plan-writing calls go to .calls,
    review calls to .reviews. `plans` and `reviews_say` give one answer per
    call in order (the last one repeats); by default the review finds nothing."""

    def __init__(self, plan=None, stop_reason="end_turn", text=None, plans=None, reviews_say=None):
        self.calls, self.reviews = [], []
        self.plans = plans or [plan or GOOD_PLAN]
        self.reviews_say = reviews_say or [[]]
        self.stop_reason, self.text = stop_reason, text
        self.beta = SimpleNamespace(messages=SimpleNamespace(create=self._create))

    def _create(self, **kwargs):
        if kwargs["system"] == lp.REVIEW_SYSTEM:
            self.reviews.append(kwargs)
            said = self.reviews_say[min(len(self.reviews), len(self.reviews_say)) - 1]
            text = json.dumps({"problems": [{"where": "Passo 2", "problem": p, "fix": "x"} for p in said]})
            return SimpleNamespace(stop_reason="end_turn",
                                   content=[SimpleNamespace(type="text", text=text)])
        self.calls.append(kwargs)
        plan = self.plans[min(len(self.calls), len(self.plans)) - 1]
        text = self.text if self.text is not None else json.dumps(plan, ensure_ascii=False)
        return SimpleNamespace(stop_reason=self.stop_reason,
                               content=[SimpleNamespace(type="thinking", thinking=""),
                                        SimpleNamespace(type="text", text=text)])


def plan_with(**changes):
    return {**json.loads(json.dumps(GOOD_PLAN)), **changes}


def test_good_plan_gets_sources_and_label():
    client = FakeClient()
    plan = lp.make_plan(client, BODY)
    assert plan["codes"] == ["EF07MA02"]
    assert plan["sources"][0]["source"] == "BNCC"
    assert plan["sources_verified"] is False  # until Kyra checks the wording
    assert "Revise" in plan["label"]
    assert len(plan["check_questions"]) == 3 and plan["dropped_questions"] == 0


def test_request_settings_and_grounding():
    client = FakeClient()
    lp.make_plan(client, BODY)
    call = client.calls[0]
    assert call["model"] == "claude-opus-5-5"
    assert call["fallbacks"] == "default"
    assert "server-side-fallback-2026-07-01" in call["betas"]
    assert call["thinking"] == {"type": "adaptive"}
    assert call["output_config"]["format"]["type"] == "json_schema"
    band, request = call["messages"][0]["content"]
    assert "EF07MA02" in band["text"] and "EF06MA13" in band["text"]  # grades 6-8 for grade 7
    assert band["cache_control"] == {"type": "ephemeral"}
    assert "<topic>Porcentagens</topic>" in request["text"] and "EF07MA02" not in request["text"]


def test_no_child_name_is_sent():
    client = FakeClient()
    lp.make_plan(client, {**BODY, "name": "Lia"})
    assert "Lia" not in json.dumps(client.calls[0], ensure_ascii=False)


def test_invented_code_is_rejected():
    with pytest.raises(lp.PlanError) as e:
        lp.make_plan(FakeClient(plan_with(codes=["EF07MA99"])), BODY)
    assert e.value.code == "unknown_code"


def test_wrong_math_answer_is_dropped():
    qs = [{"question": "10% de 40?", "answer": "5", "expression": "40 * 10 / 100"},
          {"question": "Novo preço?", "answer": "R$ 36,00", "expression": "40 - 4"}]
    plan = lp.make_plan(FakeClient(plan_with(check_questions=qs)), BODY)
    assert [q["answer"] for q in plan["check_questions"]] == ["R$ 36,00"]
    assert plan["dropped_questions"] == 1


def test_unsafe_expression_is_dropped():
    qs = [{"question": "x", "answer": "1", "expression": "__import__('os').system('ls')"}]
    plan = lp.make_plan(FakeClient(plan_with(check_questions=qs)), BODY)
    assert plan["check_questions"] == []


def test_minutes_are_fixed_to_the_total():
    steps = [{"title": "a", "minutes": 5, "body": ""}, {"title": "b", "minutes": 5, "body": ""},
             {"title": "c", "minutes": 10, "body": ""}]
    plan = lp.make_plan(FakeClient(plan_with(steps=steps)), BODY)
    assert sum(s["minutes"] for s in plan["steps"]) == 15


def test_subject_or_grade_without_skills_does_not_call_claude():
    for body in ({**BODY, "subject": "ciencias"}, {**BODY, "grade": 12, "topic": "trigonometria"}):
        client = FakeClient()
        with pytest.raises(lp.PlanError) as e:
            lp.make_plan(client, body)
        assert e.value.code == "topic_not_covered" and client.calls == []


def test_whole_band_is_sent_even_when_no_keyword_matches():
    client = FakeClient()
    lp.make_plan(client, {**BODY, "topic": "desconto na loja da esquina"})
    band = client.calls[0]["messages"][0]["content"][0]["text"]
    assert "EF07MA02" in band and "EF06MA13" in band


def test_claude_can_say_the_topic_does_not_fit():
    with pytest.raises(lp.PlanError) as e:
        lp.make_plan(FakeClient(plan_with(covered=False)), {**BODY, "topic": "frações"})
    assert e.value.code == "topic_not_covered"


def skill(code, grade, source="BNCC", keywords=("fracoes",)):
    return {"code": code, "source": source, "subject": "matematica", "grade": grade, "text": "x",
            "keywords": list(keywords), "url": "", "year": 2017, "verified": False}


def test_earlier_grade_is_used_as_review_when_the_band_has_no_match():
    items = [skill("EF06MA07", 6), skill("EF09MA05", 9, keywords=("porcentagens",))]
    got = lp.retrieve(lp.Request.parse({**BODY, "grade": 9, "topic": "Frações"}), items)
    assert [s["code"] for s in got] == ["EF06MA07", "EF09MA05"]


def test_other_official_source_is_used_when_bncc_has_no_match():
    items = [skill("H3", 12, source="ENEM Matriz (INEP)"), skill("EF08MA01", 8, keywords=())]
    got = lp.retrieve(lp.Request.parse({**BODY, "grade": 7, "topic": "Frações"}), items)
    assert [s["code"] for s in got] == ["H3", "EF08MA01"]
    # A BNCC skill from a later grade is never pulled in.
    later = [skill("EF09MA01", 9)]
    assert lp.retrieve(lp.Request.parse({**BODY, "grade": 6, "topic": "Frações"}), later) == []


def test_band_match_wins_over_fallbacks():
    items = [skill("EF06MA07", 6), skill("EF09MA02", 9), skill("H3", 12, source="ENEM Matriz (INEP)")]
    got = lp.retrieve(lp.Request.parse({**BODY, "grade": 9, "topic": "Frações"}), items)
    assert [s["code"] for s in got] == ["EF09MA02"]


def test_label_names_a_source_other_than_bncc():
    items = [skill("H3", 12, source="ENEM Matriz (INEP)")]
    plan = lp.make_plan(FakeClient(plan_with(codes=["H3"])), {**BODY, "topic": "Frações"}, items)
    assert plan["label"] == "Gerado e conferido por IA a partir de: ENEM Matriz (INEP). Revise antes de usar."


def test_band_keeps_keyword_matches_first_and_stays_small():
    items = [{"code": f"EF07MA{i:02d}", "source": "BNCC", "subject": "matematica", "grade": 7,
              "text": "x", "keywords": ["porcentagens"] if i == 50 else [], "url": "", "year": 2017,
              "verified": False} for i in range(1, 100)]
    req = lp.Request.parse(BODY)
    band = lp.retrieve(req, items)
    assert band[0]["code"] == "EF07MA50" and len(band) == lp.MAX_SKILLS


def test_sensitive_topic_refers_to_real_services():
    client = FakeClient()
    with pytest.raises(lp.PlanError) as e:
        lp.make_plan(client, {**BODY, "topic": "violência na escola"})
    assert e.value.code == "referral" and "190" in e.value.message and client.calls == []


def test_refusal_and_cutoff():
    with pytest.raises(lp.PlanError) as e:
        lp.make_plan(FakeClient(stop_reason="refusal"), BODY)
    assert e.value.code == "refused"
    with pytest.raises(lp.PlanError) as e:
        lp.make_plan(FakeClient(stop_reason="max_tokens"), BODY)
    assert e.value.code == "too_long"


@pytest.mark.parametrize("body", [
    {**BODY, "grade": "x"}, {**BODY, "grade": 5}, {**BODY, "minutes": 2}, {**BODY, "subject": "math; drop"}, {**BODY, "audience": "teacher"}, {**BODY, "topic": ""},
])
def test_bad_requests(body):
    with pytest.raises(lp.PlanError) as e:
        lp.make_plan(FakeClient(), body)
    assert e.value.status == 400


@pytest.mark.parametrize("text,value", [
    ("R$ 36,00", 36.0), ("4", 4.0), ("1.250,50", 1250.5), ("1.5 kg", 1.5), ("sem número", None),
])
def test_number_in(text, value):
    assert lp.number_in(text) == value


def test_server_caches_and_limits(monkeypatch):
    monkeypatch.setattr(app, "DAILY_LIMIT", 1)
    client = FakeClient()
    state = app.State(client, store.Store())
    server = ThreadingHTTPServer(("127.0.0.1", 0), app.make_handler(state))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}/lesson-plan"

    def post(body):
        req = urllib.request.Request(url, json.dumps(body).encode(), {"X-Device": "d1"})
        try:
            with urllib.request.urlopen(req) as r:
                return r.status, json.loads(r.read())
        except urllib.error.HTTPError as e:
            return e.code, json.loads(e.read())

    try:
        assert post(BODY)[0] == 200
        status, again = post(BODY)
        assert status == 200 and again["cached"] is True and len(client.calls) == 1
        status, err = post({**BODY, "minutes": 10})
        assert status == 429 and err["error"] == "daily_limit"
    finally:
        server.shutdown()


def test_missing_credentials_give_a_clean_503():
    class NoCreds(FakeClient):
        def _create(self, **kwargs):
            raise TypeError('"Could not resolve authentication method. Expected one of api_key"')
    state = app.State(NoCreds(), store.Store())
    status, body = app.handle_plan(state, BODY, "d1")
    assert status == 503 and body["error"] == "auth"


def test_not_covered_is_remembered_for_a_while(monkeypatch):
    client = FakeClient(plan_with(covered=False))
    state = app.State(client, store.Store())
    body = {**BODY, "topic": "frações"}
    assert app.handle_plan(state, body, "d1")[0] == 422
    status, err = app.handle_plan(state, body, "d1")
    assert status == 422 and err["error"] == "topic_not_covered"
    assert len(client.calls) == 1  # the second answer cost nothing
    monkeypatch.setattr(app, "NOT_COVERED_TTL", 0)
    app.handle_plan(state, body, "d1")
    assert len(client.calls) == 2  # after it expires, Claude is asked again


# --- Kyra's pilot review (docs/pilot_quality_review.md): the three failures ---

def example(step, claim, expression, answer):
    return {"step": step, "claim": claim, "expression": expression, "answer": answer}


def test_good_plan_is_reviewed_once_and_labelled_as_checked():
    client = FakeClient()
    plan = lp.make_plan(client, BODY)
    assert len(client.calls) == 1 and len(client.reviews) == 1
    assert plan["fix_rounds"] == 0 and "worked_examples" not in plan
    assert plan["label"].startswith("Gerado e conferido por IA")
    review = client.reviews[0]
    assert review["model"] == "claude-opus-5-5"
    assert "Divida R$ 40 em 10 partes." in review["messages"][0]["content"][0]["text"]


def test_t06_spreadsheet_formula_divided_by_100_twice_is_caught_and_fixed():
    bad = plan_with(worked_examples=[
        example(2, "Com R$ 30 em B2 e 10% em C2, =B2*C2/100 dá R$ 3.", "30 * 0.1 / 100", "R$ 3")])
    good = plan_with(worked_examples=[
        example(2, "Com R$ 30 em B2 e 10% em C2, =B2*C2 dá R$ 3.", "30 * 0.1", "R$ 3")])
    client = FakeClient(plans=[bad, good])
    plan = lp.make_plan(client, BODY)
    assert plan["fix_rounds"] == 1 and len(client.calls) == 2
    # The rewrite request carries the draft and the exact problem; no review was spent on the bad draft.
    fix = client.calls[1]["messages"][0]["content"][-1]["text"]
    assert "<previous_draft>" in fix and "30 * 0.1 / 100 equals 0.03" in fix
    assert len(client.reviews) == 1


def test_t09_proximity_rule_is_caught_by_the_review():
    rule = 'Passo 4 diz que "o resultado precisa ficar perto das taxas usadas"; +50% e -50% dão -25%.'
    client = FakeClient(reviews_say=[[rule], []])
    plan = lp.make_plan(client, BODY)
    assert plan["fix_rounds"] == 1 and len(client.reviews) == 2
    assert "perto das taxas usadas" in client.calls[1]["messages"][0]["content"][-1]["text"]


def test_t09_successive_changes_check_numbers():
    # 100 +50% then -50% is 75: a net change of -25%, not 0%.
    wrong = plan_with(worked_examples=[example(4, "+50% e -50% se cancelam.", "(1.5 * 0.5 - 1) * 100", "0%")])
    assert lp.wrong_examples(wrong)
    right = plan_with(worked_examples=[
        example(4, "R$ 200 com +8% dá R$ 216.", "200 * 1.08", "R$ 216"),
        example(4, "+50% e -50% dão -25%.", "(1.5 * 0.5 - 1) * 100", "-25%")])
    assert lp.wrong_examples(right) == []


def test_t10_factor_shown_as_rate_is_caught():
    # 1.1 x 0.9 = 0.99 is the factor; the net change is -1%, not 0.99%.
    wrong = plan_with(worked_examples=[example(4, "A taxa é 0,99.", "(1.1 * 0.9 - 1) * 100", "0,99")])
    assert lp.wrong_examples(wrong)
    right = plan_with(worked_examples=[example(4, "A taxa é -1%.", "(1.1 * 0.9 - 1) * 100", "-1%")])
    assert lp.wrong_examples(right) == []


def test_t10_one_fifth_rule_in_words_still_wrong_after_a_fix_is_not_shown():
    rule = 'Passo 2 diz que 20% é "um pouco mais que um quinto"; é exatamente um quinto.'
    client = FakeClient(reviews_say=[[rule]])
    with pytest.raises(lp.PlanError) as e:
        lp.make_plan(client, BODY)
    assert e.value.code == "math_error" and "um quinto" in e.value.message
    assert len(client.calls) == 2 and len(client.reviews) == 2  # never more than one fix


def test_prompt_carries_the_pilot_rules():
    for rule in ("=B2*C2", "never divide it by 100 again", "0.99 - 1 = -0.01",
                 "20% is exactly one fifth", "how often something appears on the ENEM"):
        assert rule in lp.SYSTEM


def test_old_cached_plans_are_not_served():
    assert json.loads(lp.Request.parse(BODY).cache_key())[0] == lp.PLAN_VERSION == 4


def test_offer_topics_must_compare_two_offers():
    # Kyra's T10 rerun: the ENEM lesson never compared two offers.
    assert "compare two competing offers" in lp.SYSTEM
    assert "R$ 72 against R$ 70" in lp.SYSTEM and "R$ 144 against R$ 140" in lp.SYSTEM
    assert "compares two competing offers" in lp.REVIEW_SYSTEM


def test_reviewer_sees_the_topic():
    client = FakeClient()
    lp.make_plan(client, {**BODY, "topic": "ENEM: descontos e ofertas"})
    sent = client.reviews[0]["messages"][0]["content"][0]["text"]
    assert "<topic>ENEM: descontos e ofertas</topic>" in sent


def test_a_missing_offer_comparison_gets_one_fix_round():
    client = FakeClient(reviews_say=[["Falta comparar duas ofertas."], []])
    plan = lp.make_plan(client, {**BODY, "topic": "ENEM: descontos e ofertas"})
    assert plan["title"]
    assert len(client.calls) == 2 and len(client.reviews) == 2
    assert "Falta comparar duas ofertas" in json.dumps(client.calls[1]["messages"], ensure_ascii=False)


def test_check_questions_are_multiple_choice_and_keep_why():
    plan = lp.make_plan(FakeClient(plan_with()), BODY)
    q = plan["check_questions"][0]
    assert q["options"] == ["R$ 10,00", "R$ 4,00", "R$ 0,40"]
    assert q["answer"] == "R$ 4,00" and q["why"]


def test_choice_question_dropped_when_answer_is_not_an_option():
    qs = [{"question": "10% de 40?", "options": ["R$ 3", "R$ 5", "R$ 6"], "answer": "R$ 4",
           "why": "", "expression": "40 * 10 / 100"}]
    plan = lp.make_plan(FakeClient(plan_with(check_questions=qs)), BODY)
    assert plan["check_questions"] == [] and plan["dropped_questions"] == 1


def test_choice_question_dropped_when_a_wrong_option_is_also_right():
    qs = [{"question": "10% de 40?", "options": ["R$ 4", "4 reais", "R$ 6"], "answer": "R$ 4",
           "why": "", "expression": "40 * 10 / 100"}]
    plan = lp.make_plan(FakeClient(plan_with(check_questions=qs)), BODY)
    assert plan["check_questions"] == []


def test_choice_question_dropped_with_repeated_options():
    qs = [{"question": "Por quê?", "options": ["A", "A", "B"], "answer": "A", "why": "", "expression": ""}]
    plan = lp.make_plan(FakeClient(plan_with(check_questions=qs)), BODY)
    assert plan["check_questions"] == []


def test_offer_question_is_checked_by_its_price_not_its_percent():
    qs = [{"question": "Em R$ 200, qual oferta é melhor?",
           "options": ["R$ 144: 20% e depois 10%", "R$ 140: 30% de uma vez"],
           "answer": "R$ 140: 30% de uma vez", "why": "R$ 140 é menos que R$ 144.",
           "expression": "200 - 200 * 30 / 100"}]
    plan = lp.make_plan(FakeClient(plan_with(check_questions=qs)), BODY)
    assert [q["answer"] for q in plan["check_questions"]] == ["R$ 140: 30% de uma vez"]


def test_offer_answer_with_percent_first_still_reads_the_price():
    qs = [{"question": "Qual é melhor?", "options": ["20% e depois 10% (R$ 144)", "30% de uma vez (R$ 140)"],
           "answer": "30% de uma vez (R$ 140)", "why": "", "expression": "200 * 0.7"}]
    plan = lp.make_plan(FakeClient(plan_with(check_questions=qs)), BODY)
    assert len(plan["check_questions"]) == 1


def test_value_in_prefers_the_price():
    assert lp.value_in("30% de uma vez: R$ 140,00") == 140.0
    assert lp.value_in("1/2") == 0.5 and lp.value_in("25%") == 25.0


def test_prompt_asks_for_the_price_first_in_offer_choices():
    assert "starts with its final price" in lp.SYSTEM


def test_fraction_answer_is_checked_by_its_value():
    qs = [{"question": "3 azuis e 4 vermelhos: que fração é azul?", "options": ["3/4", "4/7", "3/7"],
           "answer": "3/7", "why": "", "expression": "3 / 7"}]
    plan = lp.make_plan(FakeClient(plan_with(check_questions=qs)), BODY)
    assert len(plan["check_questions"]) == 1


def test_worded_wrong_choice_with_the_same_amount_is_kept():
    qs = [{"question": "Em R$ 200, qual oferta é mais barata?",
           "options": ["R$ 140: 30% de uma vez", "R$ 144: 20% e depois 10%", "Tanto faz: as duas dão R$ 140"],
           "answer": "R$ 140: 30% de uma vez", "why": "", "expression": "200 - 200 * 30 / 100"}]
    plan = lp.make_plan(FakeClient(plan_with(check_questions=qs)), BODY)
    assert len(plan["check_questions"]) == 1


def test_bare_amount():
    assert lp.bare_amount("4 reais") and lp.bare_amount("R$ 4,00") and lp.bare_amount("3/7")
    assert not lp.bare_amount("Tanto faz: as duas dão R$ 140")
