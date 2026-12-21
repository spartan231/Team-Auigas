import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/portal/ai_plan.dart';
import 'package:flutter_application_1/portal/parent.dart';
import 'package:flutter_application_1/portal/ui.dart';

Widget app(Widget page) => MaterialApp(home: PortalScope(child: page));

Future<void> phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const serverPlan = {
  'title': 'Desconto na lojinha',
  'objective': 'Calcular 10% de desconto.',
  'steps': [
    {'title': 'Aprender', 'minutes': 5, 'body': '10% é um décimo.'},
    {'title': 'Fazer juntos', 'minutes': 10, 'body': 'Lojinha de papel.'},
  ],
  'home_activity': 'Ache um preço em casa.',
  'check_questions': [
    {'question': '10% de R\$ 40?', 'answer': 'R\$ 4'},
  ],
  'sources': [
    {'code': 'EF07MA02', 'source': 'BNCC', 'year': 2017, 'url': '', 'text': ''},
  ],
  'sources_verified': false,
  'label': 'Gerado por IA a partir da BNCC. Revise antes de usar.',
  'minutes': 15,
  'cached': false,
};

void main() {
  setUp(() {
    portalEnglish.value = false;
    lessonServer = '';
  });

  test('fetchAiPlan sends only subject, topic, grade, time and language', () async {
    lessonServer = 'http://server';
    late Map<String, dynamic> sent;
    final client = MockClient((req) async {
      expect(req.url.toString(), 'http://server/lesson-plan');
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(jsonEncode(serverPlan), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });
    final plan = await fetchAiPlan(
        topic: 'porcentagens', grade: 7, minutes: 15, english: false, client: client);
    expect(sent.keys.toSet(), {'subject', 'topic', 'grade', 'minutes', 'audience', 'lang'});
    expect(plan.sources.single.code, 'EF07MA02');
    expect(plan.questions.single.answer, 'R\$ 4');
  });

  test('fetchAiPlan throws on a server error, so the app can fall back', () async {
    lessonServer = 'http://server';
    final client = MockClient((_) async =>
        http.Response(jsonEncode({'error': 'daily_limit', 'message': 'x'}), 429));
    expect(
        fetchAiPlan(topic: 'porcentagens', grade: 7, minutes: 15, english: false, client: client),
        throwsA(isA<AiPlanError>().having((e) => e.code, 'code', 'daily_limit')));
  });

  testWidgets('the AI button is hidden when no server is set', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(const PlanLesson()));
    expect(find.byKey(const Key('plan-ai')), findsNothing);
    lessonServer = 'http://server';
    await tester.pumpWidget(app(const PlanLesson(key: Key('again'))));
    expect(find.byKey(const Key('plan-ai')), findsOneWidget);
  });

  testWidgets('a plan from the server shows steps, the AI label and its sources', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(AiLesson(
        minutes: 15, load: (_) async => AiPlan.fromJson(jsonDecode(jsonEncode(serverPlan))))));
    await tester.pumpAndSettle();
    expect(find.text('Desconto na lojinha'), findsOneWidget);
    expect(find.byKey(const Key('ai-label')), findsOneWidget);
    expect(find.textContaining('BNCC EF07MA02 (2017)'), findsOneWidget);
    expect(find.textContaining('em revisão'), findsOneWidget);
  });

  testWidgets('when the server fails, the offline lesson is one tap away', (tester) async {
    await phone(tester);
    await tester.pumpWidget(
        app(AiLesson(minutes: 10, load: (_) async => throw AiPlanError('offline', ''))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-offline')));
    await tester.pumpAndSettle();
    expect(find.byType(HomeLesson), findsOneWidget);
    expect(find.text('10 min'), findsWidgets);
  });

  testWidgets('parent picks grade and topic; the AI screen gets them', (tester) async {
    await phone(tester);
    lessonServer = 'http://server';
    await tester.pumpWidget(app(const PlanLesson()));
    await tester.tap(find.byKey(const Key('plan-grade')));
    await tester.pumpAndSettle();
    expect(find.text('5º'), findsNothing); // the app starts at 6º ano
    await tester.tap(find.text('8º'));
    await tester.pumpAndSettle();
    expect(find.textContaining('11–13 anos · 8º ano'), findsOneWidget);

    await tester.tap(find.byKey(const Key('plan-topic')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frações'));
    await tester.pumpAndSettle();
    expect(find.text('Matemática · Frações'), findsOneWidget);
    // One button: with the lesson server, it asks the AI.
    expect(find.text('Aula pronta de porcentagens · 15 min'), findsNothing);
    expect(find.byKey(const Key('plan-generate')), findsNothing);

    await tester.tap(find.byKey(const Key('plan-ai')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400)); // page transition
    final screen = tester.widget<AiLesson>(find.byType(AiLesson));
    expect(screen.grade, 8);
    expect(screen.topic.pt, 'Frações');
  });

  testWidgets('a typed topic is used as is', (tester) async {
    await phone(tester);
    lessonServer = 'http://server';
    await tester.pumpWidget(app(const PlanLesson()));
    await tester.tap(find.byKey(const Key('plan-topic')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('plan-topic-other')), 'Desconto na loja');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Matemática · Desconto na loja'), findsOneWidget);
  });

  testWidgets('a topic the curriculum lacks gets a clear message, not "AI failed"', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(AiLesson(
        minutes: 15,
        grade: 6,
        topic: const LessonTopic('Frações', 'Fractions'),
        load: (_) async => throw AiPlanError('topic_not_covered', ''))));
    await tester.pumpAndSettle();
    expect(find.text('Ainda não temos aula de Frações.'), findsOneWidget);
    expect(find.textContaining('montando essas aulas para o 6º ano'), findsOneWidget);
    expect(find.text('Aula de porcentagens sem internet'), findsOneWidget);
    // Other topics are offered right here, not only by going back.
    expect(find.byKey(const Key('ai-other-Frações')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('ai-other-Porcentagens')));
    await tester.tap(find.byKey(const Key('ai-other-Porcentagens')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<AiLesson>(find.byType(AiLesson).last).topic.pt, 'Porcentagens');
  });

  test('grade labels and age bands', () {
    expect(gradeLabel(1, true), '1st grade');
    expect(gradeLabel(3, true), '3rd grade');
    expect(gradeLabel(7, false), '7º ano');
    expect(gradeLabel(12, false), '3ª série do Ensino Médio');
    expect(gradeLabel(12, true), '12th grade');
    expect([6, 9, 10, 12].map((g) => gradeChip(g, false)), ['6º', '9º', '1ª EM', '3ª EM']);
    expect([6, 8, 9, 12].map(ageBand), ['11–13', '11–13', '14–17', '14–17']);
  });

  testWidgets('grades go up to the 3ª série do Ensino Médio', (tester) async {
    await phone(tester);
    await tester.pumpWidget(app(const PlanLesson()));
    await tester.tap(find.byKey(const Key('plan-grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3ª EM'));
    await tester.pumpAndSettle();
    expect(find.textContaining('14–17 anos · 3ª série do Ensino Médio'), findsOneWidget);
  });
}
