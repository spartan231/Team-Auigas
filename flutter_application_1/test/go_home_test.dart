// Finishing a lesson or the starting point always brings the student back to
// the main page, and a plan's lesson finishes that day.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/app_scope.dart';
import 'package:flutter_application_1/practice.dart';
import 'package:flutter_application_1/portal/checkins.dart';
import 'package:flutter_application_1/portal/lessons.dart';
import 'package:flutter_application_1/portal/plan.dart';
import 'package:flutter_application_1/portal/student.dart';
import 'package:flutter_application_1/portal/ui.dart';

Widget app(Widget page) => MaterialApp(home: PortalScope(child: page));

Future<void> phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Opens [page] on top of the student home, as a screen of the app would.
Future<void> openFromHome(WidgetTester tester, Widget page, {RouteSettings? settings}) async {
  await tester.pumpWidget(app(const StudentHome()));
  pushPortal(tester.element(find.byType(StudentHome)), page, settings: settings);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    portalEnglish.value = false;
    myPlan.value = null;
    lastCheckin.value = null;
  });

  testWidgets('finishing a lesson goes back to the main page', (tester) async {
    await phone(tester);
    await openFromHome(tester, const DiscountLesson());
    await tapKey(tester, 'lesson-finish');
    expect(find.text('Seu próximo passo'), findsOneWidget);
  });

  testWidgets('the starting point ends with a way back to the main page', (tester) async {
    await phone(tester);
    await openFromHome(tester, const CheckinStart());
    await tapKey(tester, 'checkin-start');
    while (find.byKey(const Key('checkin-skip')).evaluate().isNotEmpty) {
      await tapKey(tester, 'checkin-skip');
    }
    expect(find.byType(CheckinResults), findsOneWidget);
    await tapKey(tester, 'checkin-home');
    expect(find.text('Seu próximo passo'), findsOneWidget);
  });

  testWidgets("a practice inside today's plan lesson finishes the day too", (tester) async {
    await phone(tester);
    final plan = buildPlan(
        topic: PlanTopic.percentages, goal: PlanGoal.school, minutesPerDay: 15, daysPerWeek: 3, checkin: null, gaps: const []);
    myPlan.value = plan;
    await openFromHome(tester, const DiscountLesson(),
        settings: const RouteSettings(name: planDayRoute, arguments: 0));
    await tapKey(tester, 'lesson-primary'); // its 5 practice questions
    expect(find.byType(PracticeQuestionScreen), findsOneWidget);
    finishLesson(tester.element(find.byType(PracticeQuestionScreen)));
    await tester.pumpAndSettle();
    expect(plan.done, 1);
    expect(find.text('Seu próximo passo'), findsOneWidget);
  });

  testWidgets('back on the main page, the practice card shows the next step', (tester) async {
    await phone(tester);
    final progress = Progress();
    await tester.pumpWidget(MaterialApp(
        home: AppScope(progress: progress, child: const PortalScope(child: StudentHome()))));
    expect(find.textContaining('Próxima prática'), findsNothing);
    final q = QuestionMaker(Random(1)).make(Skill.increase);
    progress.sessions.add([Answered(q, Outcome.withHint)]);
    progress.changed(); // as a finished round does
    await tester.pump();
    expect(find.text('Próxima prática: aumento.'), findsOneWidget);
  });
}
