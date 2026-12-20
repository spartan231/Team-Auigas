// The AI lesson screen: easy-to-follow cards, audio for every part, and a
// multiple-choice quick check.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/app_scope.dart';
import 'package:flutter_application_1/practice.dart';
import 'package:flutter_application_1/portal/ai_plan.dart';
import 'package:flutter_application_1/portal/lessons.dart';
import 'package:flutter_application_1/portal/parent.dart';
import 'package:flutter_application_1/portal/ui.dart';
import 'package:flutter_application_1/voice.dart';

class FakeVoice extends VoiceService {
  final said = <String>[];
  int stops = 0;

  @override
  Future<void> speak(String text, {bool english = false}) async => said.add(text);

  @override
  Future<void> stopSpeaking() async => stops++;
}

final plan = AiPlan.fromJson({
  'title': 'Desconto na lojinha',
  'objective': 'Calcular 10% de desconto.',
  'steps': [
    {'title': 'Aprender', 'minutes': 5, 'body': '10% é um décimo. Divida o preço por 10.'},
    {'title': 'Fazer juntos', 'minutes': 10, 'body': 'Monte uma lojinha de papel.'},
  ],
  'home_activity': 'Ache um preço em casa.',
  'check_questions': [
    {
      'question': '10% de R\$ 40?',
      'options': ['R\$ 10', 'R\$ 4', 'R\$ 0,40'],
      'answer': 'R\$ 4',
      'why': '10% é dividir por 10.',
    },
    {'question': 'Por que 10% é fácil?', 'answer': 'É dividir por 10.'}, // older plan: no choices
  ],
  'sources': [
    {'code': 'EF07MA02', 'source': 'BNCC', 'year': 2017},
  ],
  'sources_verified': true,
  'label': 'Gerado por IA a partir da BNCC.',
});

Future<FakeVoice> open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final voice = FakeVoice();
  await tester.pumpWidget(MaterialApp(
      home: AppScope(
          progress: Progress(),
          voice: voice,
          child: PortalScope(child: AiLesson(minutes: 15, audience: 'student', load: (_) async => plan)))));
  await tester.pumpAndSettle();
  return voice;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final f = key.startsWith('read-')
      ? find.descendant(of: find.byKey(Key(key)), matching: find.byIcon(Icons.volume_up_rounded))
      : find.byKey(Key(key));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => portalEnglish.value = false);
  builtInLessons();
  languageReload();

  testWidgets('the lesson is laid out as goal, steps and home cards', (tester) async {
    await open(tester);
    expect(find.byKey(const Key('ai-goal')), findsOneWidget);
    expect(find.text('O QUE VOCÊ VAI APRENDER'), findsOneWidget);
    expect(find.byKey(const Key('ai-step-1')), findsOneWidget);
    expect(find.byKey(const Key('ai-step-2')), findsOneWidget);
    // A step's text is split into one idea per line.
    expect(find.text('10% é um décimo.'), findsOneWidget);
    expect(find.text('Divida o preço por 10.'), findsOneWidget);
    expect(find.byKey(const Key('ai-home')), findsOneWidget);
  });

  testWidgets('the whole lesson can be listened to, and stopped', (tester) async {
    final voice = await open(tester);
    await tapKey(tester, 'ai-listen-all');
    final script = voice.said.single;
    for (final part in ['Desconto na lojinha', 'Objetivo:', 'Passo 1: Aprender', 'Passo 2', 'Em casa:']) {
      expect(script, contains(part));
    }
    await tapKey(tester, 'ai-listen-stop');
    expect(voice.stops, 1);
  });

  testWidgets('each step, the home activity and each question can be heard', (tester) async {
    final voice = await open(tester);
    await tapKey(tester, 'read-step-2');
    expect(voice.said.last, startsWith('Passo 2: Fazer juntos.'));
    await tapKey(tester, 'read-home');
    expect(voice.said.last, contains('Ache um preço'));
    await tapKey(tester, 'read-check-0');
    for (final o in ['R\$ 10', 'R\$ 4', 'R\$ 0,40']) {
      expect(voice.said.last, contains(o));
    }
  });

  testWidgets('quick check: a wrong choice shows the right answer and why', (tester) async {
    await open(tester);
    await tapKey(tester, 'ai-check-0-0');
    final note = find.byKey(const Key('ai-check-0-feedback'));
    expect(find.descendant(of: note, matching: find.textContaining('Ainda não. A resposta é R\$ 4.')), findsOneWidget);
    expect(find.descendant(of: note, matching: find.textContaining('dividir por 10')), findsOneWidget);
    expect(find.text('Resposta certa'), findsOneWidget);
    expect(find.text('Sua resposta'), findsOneWidget);
    // One try per question: another tap changes nothing.
    await tapKey(tester, 'ai-check-0-1');
    expect(find.descendant(of: note, matching: find.textContaining('Ainda não')), findsOneWidget);
  });

  testWidgets('quick check: the right choice says so', (tester) async {
    await open(tester);
    await tapKey(tester, 'ai-check-0-1');
    expect(find.descendant(of: find.byKey(const Key('ai-check-0-feedback')), matching: find.textContaining('Isso!')),
        findsOneWidget);
  });

  testWidgets('an older lesson without choices shows the answer on request', (tester) async {
    await open(tester);
    expect(find.byKey(const Key('ai-check-1-0')), findsNothing);
    await tapKey(tester, 'ai-check-1-show');
    expect(find.descendant(of: find.byKey(const Key('ai-check-1-feedback')), matching: find.textContaining('Resposta: É dividir por 10.')),
        findsOneWidget);
  });

  test('a colon does not start a new line', () {
    expect(sentences('Veja assim: 10%. Outro exemplo: 10% de R\$ 50 é R\$ 5.'),
        ['Veja assim: 10%.', 'Outro exemplo: 10% de R\$ 50 é R\$ 5.']);
  });

  test('prices and symbols are read the way people say them', () {
    expect(spoken('Custa R\$ 40 · ou R\$ 1'), 'Custa 40 reais, ou 1 real');
    expect(spoken('R\$ 2,50 → pronto\n\nFim'), '2,50 reais, pronto. Fim');
  });

  test('the most natural offline voice is chosen', () {
    final voices = [
      {'name': 'pt-br-x-afs-network', 'locale': 'pt-BR', 'quality': '500', 'network_required': '1'},
      {'name': 'pt-br-x-afs-local', 'locale': 'pt-BR', 'quality': '500', 'network_required': '0'},
      {'name': 'pt-br-x-low', 'locale': 'pt-BR', 'quality': '300', 'network_required': '0'},
      {'name': 'en-us-x-best', 'locale': 'en-US', 'quality': '500', 'network_required': '0'},
    ];
    expect(bestVoice(voices, 'pt-BR'), {'name': 'pt-br-x-afs-local', 'locale': 'pt-BR'});
    expect(bestVoice([{'name': 'Luciana (Enhanced)', 'locale': 'pt-BR', 'quality': 'enhanced'},
                      {'name': 'Luciana', 'locale': 'pt-BR', 'quality': 'default'}], 'pt-BR')!['name'],
        'Luciana (Enhanced)');
    expect(bestVoice(voices, 'fr-FR'), isNull);
  });
}

Future<FakeVoice> openPage(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final voice = FakeVoice();
  await tester.pumpWidget(MaterialApp(
      home: AppScope(progress: Progress(), voice: voice, child: PortalScope(child: page))));
  await tester.pumpAndSettle();
  return voice;
}

void builtInLessons() {
  testWidgets('built-in lessons can be listened to', (tester) async {
    final voice = await openPage(tester, const WaterLesson());
    await tapKey(tester, 'read-lesson');
    expect(voice.said.last, contains('Para onde vai a água?'));
    await tapKey(tester, 'read-box');
    expect(voice.said.last, contains('dois pratos'));
  });

  testWidgets('each step of the parent home lesson can be heard', (tester) async {
    final voice = await openPage(tester, const HomeLesson());
    await tapKey(tester, 'read-step-2');
    expect(voice.said.last, startsWith('Passo 2: Como ensinar.'));
    await tapKey(tester, 'read-home-check');
    expect(voice.said.last, contains('R\$ 50'));
  });
}

void languageReload() {
  testWidgets('switching PT/EN loads the lesson in the new language, once', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final voice = FakeVoice();
    final asked = <bool>[];
    Future<AiPlan> load(bool en) async {
      asked.add(en);
      return AiPlan.fromJson({
        'title': en ? 'Fractions every day' : 'Frações no dia a dia',
        'objective': 'x', 'steps': [], 'home_activity': 'y', 'check_questions': [],
        'sources': [], 'label': 'z',
      });
    }
    await tester.pumpWidget(MaterialApp(
        home: AppScope(progress: Progress(), voice: voice,
            child: PortalScope(child: AiLesson(minutes: 15, load: load)))));
    await tester.pumpAndSettle();
    expect(find.text('Frações no dia a dia'), findsOneWidget);

    portalEnglish.value = true;
    await tester.pumpAndSettle();
    expect(find.text('Fractions every day'), findsOneWidget);
    expect(voice.stops, 1); // stops reading the Portuguese lesson

    portalEnglish.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Frações no dia a dia'), findsOneWidget);
    expect(asked, [false, true]); // switching back reuses the first lesson
  });
}
