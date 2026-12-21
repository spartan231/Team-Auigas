import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/portal/checkins.dart';
import 'package:flutter_application_1/portal/lessons.dart' show waterQuestions;
import 'package:flutter_application_1/portal/parent.dart';
import 'package:flutter_application_1/portal/plan.dart';
import 'package:flutter_application_1/portal/questions.dart';
import 'package:flutter_application_1/portal/student.dart';
import 'package:flutter_application_1/portal/ui.dart';

Widget app(Widget page) => MaterialApp(home: PortalScope(child: page));

Future<void> phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() {
    portalEnglish.value = false;
    portalDark.value = false;
    myPlan.value = null;
    lastCheckin.value = null;
  });

  testWidgets('color control labels and changes the theme in both languages', (tester) async {
    await phone(tester);
    tester.view.physicalSize = const Size(320, 640);
    final original = portalComic.value;
    addTearDown(() {
      portalComic.value = original;
      portalEnglish.value = false;
    });
    await tester.pumpWidget(app(const PortalPage(home: true, children: [])));
    await tester.tap(find.text('Mudar cores'));
    await tester.pump();
    final changed = portalComic.value;
    expect(changed, isNot(original));
    await tester.tap(find.byKey(const Key('portal-lang-EN')));
    await tester.pump();
    await tester.tap(find.text('Change colors'));
    await tester.pump();
    expect(portalComic.value, isNot(changed));
    expect(tester.takeException(), isNull);
  });

  test('plan: sessions fit the chosen time and keep roadmap order', () {
    final plan = buildPlan(
        topic: PlanTopic.percentages, goal: PlanGoal.school, minutesPerDay: 15, daysPerWeek: 3);
    final steps = [for (final s in plan.sessions) ...s.steps];
    expect(steps.map((s) => s.titleEn), catalog(PlanTopic.percentages).map((s) => s.titleEn));
    for (final s in plan.sessions) {
      expect(s.minutes <= 15 || s.steps.length == 1, isTrue);
    }
    expect(plan.sessions.length, 5); // 8, 15, 5, 12 and 10 min: none pair up within 15
    expect(plan.weeks, 2);
  });

  test('plan: a perfect percentages check-in skips the first lesson; ENEM adds the Inep exams', () {
    final checkin = summarize(mathCheckin, [
      for (final q in mathCheckin) CheckinAnswer(choice: q.answer),
    ]);
    final plan = buildPlan(
        topic: PlanTopic.percentages,
        goal: PlanGoal.enem,
        minutesPerDay: 30,
        daysPerWeek: 2,
        checkin: checkin);
    final steps = [for (final s in plan.sessions) ...s.steps];
    expect(plan.skippedIntro, isTrue);
    expect(steps.first.titleEn, 'Discounts and prices');
    expect(steps.last.open, PlanOpen.enemLink);
  });

  test('first discount question matches the design and its key is right', () {
    final q = discountQuestion(0);
    expect(q.leadPt, 'Um caderno custa R\$ 40.');
    expect(q.options, ['R\$ 4', 'R\$ 6', 'R\$ 8']);
    expect(q.options[q.answer], 'R\$ 6');
  });

  test('every generated question has one correct, distinct option', () {
    for (var i = 0; i < 15; i++) {
      final q = discountQuestion(i);
      expect(q.options.toSet().length, q.options.length, reason: q.leadPt);
      expect(q.answer, inInclusiveRange(0, q.options.length - 1));
      final price = int.parse(RegExp(r'R\$ (\d+)').firstMatch(q.leadPt)!.group(1)!);
      final pct = int.parse(RegExp(r'(\d+)%').firstMatch(q.askPt)!.group(1)!);
      final save = price * pct / 100;
      final expected = q.askPt.contains('paga') ? price - save : save;
      expect(q.options[q.answer], brl(expected), reason: q.leadPt);
    }
  });

  test('check-in answer key', () {
    expect(mathCheckin[0].options[mathCheckin[0].answer], 'R\$ 4');
    expect(mathCheckin[1].options[mathCheckin[1].answer], '15');
    expect(mathCheckin[2].options[mathCheckin[2].answer], 'R\$ 20');
    expect(mathCheckin[3].options[mathCheckin[3].answer], '1/2');
    expect(mathCheckin[4].options[mathCheckin[4].answer], 'A'); // 45 < 48
  });

  test('lesson time splits add up', () {
    for (final m in [5, 10, 15, 30, 7]) {
      expect(splitMinutes(m).reduce((a, b) => a + b), m);
    }
    expect(splitMinutes(15), [3, 5, 7]);
  });

  testWidgets('check-in: answers and skips lead to an honest summary', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(const CheckinStart()));
    await tester.tap(find.byKey(const Key('checkin-start')));
    await tester.pumpAndSettle();

    Future<void> answer(int i) async {
      await tester.tap(find.byKey(Key('checkin-choice-$i')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('checkin-next')));
      await tester.pumpAndSettle();
    }

    expect(find.text('Base: BNCC EF06MA13'), findsOneWidget); // 7º ano by default
    await answer(1); // 10% of 40: right
    await answer(2); // largest fraction: right
    await answer(0); // 20% off 50: wrong
    await answer(1); // x + 7 = 15: right
    await answer(2); // perimeter: right
    await tester.tap(find.byKey(const Key('checkin-skip'))); // mean: skipped
    await tester.pumpAndSettle();

    expect(find.text('4 de 5'), findsOneWidget);
    expect(find.text('Questão pulada'), findsOneWidget);
    expect(find.text('Onde você está forte'), findsOneWidget);
    expect(find.text('Onde precisa de ajuda'), findsOneWidget);
    expect(find.text('Questão pulada · ainda sem indicação.'), findsOneWidget);
    expect(find.text('Descontos e preços · 15 min'), findsOneWidget); // percentages need help
  });

  testWidgets('practice: checking the right answer says so', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(PracticeQuestionScreen(
      questions: discountSet(1),
      titlePt: 'Descontos e preços',
      titleEn: 'Discounts and prices',
      subtitlePt: '',
      subtitleEn: '',
    )));
    await tester.tap(find.byKey(const Key('choice-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('question-check')));
    await tester.pump();
    expect(find.textContaining('Isso!'), findsOneWidget);
  });

  testWidgets('language toggle switches the copy to English', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(const StudentHome()));
    expect(find.text('Seu próximo passo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('portal-lang-EN')));
    await tester.pumpAndSettle();
    expect(find.text('Your next step'), findsOneWidget);
  });

  testWidgets('saved science cards show prompts in both languages alongside custom titles', (tester) async {
    await phone(tester);
    tester.view.physicalSize = const Size(320, 640);
    final previous = savedQuestions.value;
    addTearDown(() {
      savedQuestions.value = previous;
      portalEnglish.value = false;
    });
    final math = discountQuestion(0);
    savedQuestions.value = [math, mainIdeaQuestion, ...waterQuestions];
    await tester.pumpWidget(app(const QuestionBank(saved: true)));
    for (final en in [false, true]) {
      portalEnglish.value = en;
      await tester.pump();
      expect(find.text(en ? math.savedTitleEn : math.savedTitlePt), findsOneWidget);
      expect(find.text(en ? mainIdeaQuestion.savedTitleEn : mainIdeaQuestion.savedTitlePt), findsOneWidget);
      for (final question in waterQuestions) {
        expect(find.text(en ? question.leadEn : question.leadPt), findsOneWidget);
        expect(find.text(en ? question.askEn : question.askPt), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('home reaches every section without overflow', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(const StudentHome()));
    // Only the essentials are on the home page.
    for (final gone in ['student-setup', 'student-roadmaps', 'student-bank']) {
      expect(find.byKey(Key(gone)), findsNothing, reason: gone);
    }
    expect(find.text('Biblioteca'), findsNothing);
    for (final key in ['student-build', 'student-checkin', 'student-plan']) {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('portal-back')), findsOneWidget, reason: key);
      await tester.tap(find.byKey(const Key('portal-back')));
      await tester.pumpAndSettle();
    }
    // The parent overview is a home screen: it goes back by its own button.
    await tester.tap(find.byKey(const Key('student-parent')));
    await tester.pumpAndSettle();
    expect(find.text('Aprendam juntos'), findsOneWidget);
    await tester.tap(find.text('Portal do estudante'));
    await tester.pumpAndSettle();
    expect(find.text('Seu próximo passo'), findsOneWidget);
  });

  testWidgets('a learner makes and saves a plan, and home shows it', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(const StudentHome()));
    await tester.ensureVisible(find.byKey(const Key('student-plan')));
    await tester.tap(find.byKey(const Key('student-plan')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 min'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('plan-build')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Semana 1 · Dia 1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('plan-save')));
    await tester.pumpAndSettle();
    expect(find.text('Seu próximo passo'), findsOneWidget);
    expect(find.textContaining('Dia 1 de ${myPlan.value!.sessions.length}'), findsOneWidget);
  });
}
