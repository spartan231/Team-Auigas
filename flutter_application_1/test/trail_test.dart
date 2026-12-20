// The trail shows the learner's own study plan, with real progress.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/portal/checkins.dart';
import 'package:flutter_application_1/portal/lessons.dart';
import 'package:flutter_application_1/portal/plan.dart';
import 'package:flutter_application_1/portal/ui.dart';

Widget app(Widget page) => MaterialApp(
    builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
    home: PortalScope(child: page));

Future<void> phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

StudyPlan percentPlan() => buildPlan(
    topic: PlanTopic.percentages, goal: PlanGoal.school, minutesPerDay: 15, daysPerWeek: 3);

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    portalEnglish.value = false;
    myPlan.value = null;
    lastCheckin.value = null;
  });

  testWidgets('no starting point yet: the first stop is finding it, nothing marked done', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(const MyTrail()));
    expect(find.text('Sua trilha começa aqui'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing); // no fake "done" stops
    await tapKey(tester, 'trail-stop-0');
    expect(find.byType(CheckinStart), findsOneWidget);
  });

  testWidgets('starting point done, no plan: building the plan is next', (tester) async {
    await phone(tester);
    lastCheckin.value = [TopicResult(Topic.percentages)..asked = 1..answered = 1..right = 0];
    await tester.pumpWidget(app(const MyTrail()));
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tapKey(tester, 'trail-build');
    expect(find.byType(PlanMaker), findsOneWidget);
  });

  testWidgets('one stop per plan day, with real progress', (tester) async {
    await phone(tester);
    final plan = percentPlan()..done = 1;
    myPlan.value = plan;
    await tester.pumpWidget(app(const MyTrail()));
    final days = plan.sessions.length;
    expect(find.text('Porcentagens'), findsOneWidget);
    expect(find.text('1 de $days dias'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget); // only day 1 is done
    expect(find.byKey(Key('trail-stop-$days')), findsOneWidget); // plus the finish line
    expect(find.text('VOCÊ ESTÁ AQUI'), findsOneWidget);

    // A later day is still locked; today's opens the plan.
    await tapKey(tester, 'trail-stop-3');
    expect(find.byType(PlanView), findsNothing);
    await tapKey(tester, 'trail-stop-1');
    expect(find.byType(PlanView), findsOneWidget);

    // The day can't be marked done before its lesson is opened.
    expect(find.textContaining(RegExp('abra a aula do dia 2 primeiro', caseSensitive: false)), findsOneWidget);
    await tapKey(tester, 'plan-done');
    expect(find.byType(PlanView), findsOneWidget);
    await tapKey(tester, 'plan-step-${plan.sessions[1].steps.first.titleEn}');
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    expect(plan.opened, 1);

    // Marking the day done moves the trail along.
    await tapKey(tester, 'plan-done');
    expect(find.text('2 de $days dias'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
  });

  testWidgets('a finished plan offers a new one', (tester) async {
    await phone(tester);
    final plan = percentPlan();
    plan.done = plan.sessions.length;
    myPlan.value = plan;
    await tester.pumpWidget(app(const MyTrail()));
    expect(find.byKey(const Key('trail-new-plan')), findsOneWidget);
    expect(find.byKey(const Key('trail-continue')), findsNothing);
  });

  testWidgets('roadmaps screen shows the real plan, not sample numbers', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(const RoadmapsScreen()));
    expect(find.text('Descubra seu ponto de partida e monte um plano.'), findsOneWidget);

    final plan = percentPlan();
    myPlan.value = plan;
    await tester.pump();
    final first = plan.sessions.first.steps.first;
    expect(find.text('${first.titlePt} · ${first.minutes} min'), findsOneWidget);
    expect(find.text('Porcentagens · 0 de ${plan.sessions.length} dias'), findsOneWidget);
  });
}
