import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:math';

import 'package:flutter_application_1/practice.dart';
import 'package:flutter_application_1/portal/account.dart';
import 'package:flutter_application_1/portal/checkins.dart';
import 'package:flutter_application_1/portal/lessons.dart';
import 'package:flutter_application_1/portal/plan.dart';
import 'package:flutter_application_1/portal/store.dart';
import 'package:flutter_application_1/portal/student.dart';
import 'package:flutter_application_1/portal/ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('plan, check-in, saved questions and settings survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    await loadPortalState(); // first launch: nothing saved yet
    expect(myPlan.value, isNull);

    // The learner does a check-in, makes a plan, marks two days done,
    // saves all three science questions and switches to English and dark mode.
    final pct = TopicResult(Topic.percentages)
      ..asked = 2
      ..answered = 2
      ..right = 2;
    pct.confidences.add(Confidence.very);
    lastCheckin.value = [pct];
    final plan = buildPlan(
      topic: PlanTopic.percentages,
      goal: PlanGoal.enem,
      minutesPerDay: 15,
      daysPerWeek: 3,
      checkin: lastCheckin.value,
    );
    myPlan.value = plan;
    for (var i = 0; i < 2; i++) {
      plan.done++;
      myPlan.value = null; // same blip the "mark done" button makes
      myPlan.value = plan;
    }
    savedQuestions.value = [...savedQuestions.value, ...waterQuestions];
    portalEnglish.value = true;
    portalDark.value = true;
    final sessions = plan.sessions.length;
    final savedBeforeRestart = List.of(savedQuestions.value);

    // "Restart": wipe memory, keep what is on the device, load again.
    final prefs = await SharedPreferences.getInstance();
    final onDevice = {for (final k in prefs.getKeys()) k: prefs.get(k)!};
    myPlan.value = null;
    lastCheckin.value = null;
    savedQuestions.value = [];
    portalEnglish.value = false;
    portalDark.value = false;
    SharedPreferences.setMockInitialValues(onDevice);
    await loadPortalState();

    final back = myPlan.value!;
    expect(back.topic, PlanTopic.percentages);
    expect(back.goal, PlanGoal.enem);
    expect(back.skippedIntro, isTrue);
    expect(back.sessions.length, sessions);
    expect(back.done, 2);
    expect(lastCheckin.value!.single.right, 2);
    expect(lastCheckin.value!.single.confidences, {Confidence.very});
    expect(savedQuestions.value, orderedEquals(savedBeforeRestart));
    expect(savedQuestions.value, containsAll(waterQuestions));
    expect(portalEnglish.value, isTrue);
    expect(portalDark.value, isTrue);
  });

  test('broken saved data is dropped instead of crashing', () async {
    SharedPreferences.setMockInitialValues({'portal.plan.v1': '{not json'});
    myPlan.value = null;
    await loadPortalState();
    expect(myPlan.value, isNull);
  });

  test('ENEM practice progress survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await loadPracticeProgress();
    expect(p.sessions, isEmpty);
    final maker = QuestionMaker(Random(3));
    final q1 = maker.make(Skill.discount), q2 = maker.make(Skill.increase);
    p.sessions.add([Answered(q1, Outcome.firstTry), Answered(q2, Outcome.withHint)]);
    p.changed();
    p.flags.add(Flag(q2, 'Está confusa'));
    p.changed();

    final prefs = await SharedPreferences.getInstance();
    SharedPreferences.setMockInitialValues({for (final k in prefs.getKeys()) k: prefs.get(k)!});
    final back = await loadPracticeProgress();
    expect(back.sessions.single.length, 2);
    expect(back.sessions.single.first.question.pt, q1.pt);
    expect(back.sessions.single.first.question.answer, q1.answer);
    expect(back.sessions.single.last.outcome, Outcome.withHint);
    expect(back.stars(back.sessions.single), 3);
    expect(back.flags.single.reason, 'Está confusa');
    expect(back.weakest(), Skill.increase);
    Progress.onChanged = null;
  });

  test('stays signed in after a restart, on the same child, until "Sign out"', () async {
    SharedPreferences.setMockInitialValues({});
    await loadPortalState();
    final a = Account.create(username: 'mae', password: 'segredo1', role: Role.parent);
    a.kids.addAll([Kid('Lia', 7), Kid('Davi', 9)]);
    account.value = a;
    signedIn.value = true;
    activeKid.value = 1;

    Future<void> restart() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload(); // earlier tests' listeners may have written through another instance
      final onDevice = {for (final k in prefs.getKeys()) k: prefs.get(k)!};
      account.value = null;
      signedIn.value = false;
      activeKid.value = 0;
      SharedPreferences.setMockInitialValues(onDevice);
      await loadPortalState();
    }

    await restart();
    expect(account.value!.username, 'mae');
    expect(signedIn.value, isTrue);
    expect(activeKid.value, 1);

    signOut();
    await restart();
    expect(account.value, isNotNull); // the account stays on the phone
    expect(signedIn.value, isFalse); // but the password is asked again
  });
}
