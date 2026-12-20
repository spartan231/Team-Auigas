import 'dart:io';
import 'dart:math';

import 'package:flutter_application_1/assistant.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/portal/ui.dart';
import 'package:flutter_application_1/practice.dart';
import 'package:flutter_application_1/safety_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

SafetyAssistant _assistant() => SafetyAssistant(
      SafetyData.fromJsonString(File('assets/ssp_perus.json').readAsStringSync()),
    );

/// Taps choice [i] of the practice question on screen.
Future<void> choose(WidgetTester tester, int i) async {
  await tester.ensureVisible(find.byKey(Key('option-$i')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('option-$i')));
  await tester.pump();
}

/// A wrong choice that hasn't been tried yet.
int wrongChoice(Question q, [Set<int> skip = const {}]) =>
    [for (var i = 0; i < q.options.length; i++) i].firstWhere((i) => i != q.answerIndex && !skip.contains(i));

void main() {
  test('every generated answer is a clean number and matches its solution', () {
    final maker = QuestionMaker(Random(1));
    for (var i = 0; i < 2000; i++) {
      for (final s in Skill.values) {
        final q = maker.make(s);
        expect(q.answer, greaterThan(0));
        // Whole numbers or cents only: no long decimals shown to students.
        expect((q.answer * 100).roundToDouble(), closeTo(q.answer * 100, 1e-9));
        expect(q.solutionPt, contains(fmt(q.answer)));
        expect(q.check(q.answerLabel), isTrue, reason: q.pt);
        expect(q.check(fmt(q.answer + 1)), isFalse);
      }
    }
  });

  test('known cases are computed correctly', () {
    final maker = QuestionMaker(Random(7));
    for (var i = 0; i < 500; i++) {
      final q = maker.make(Skill.discount);
      final m = RegExp(r'R\$ (\d+)\. .* (\d+)% de desconto').firstMatch(q.pt)!;
      final price = int.parse(m.group(1)!), p = int.parse(m.group(2)!);
      expect(q.answer, closeTo(price * (100 - p) / 100, 1e-9));
    }
  });

  test('answers parse in Brazilian and English formats', () {
    expect(parseNumber('30'), 30);
    expect(parseNumber('30%'), 30);
    expect(parseNumber('R\$ 30,50'), 30.5);
    expect(parseNumber('1.200,00'), 1200);
    expect(parseNumber('1.200'), 1200);
    expect(parseNumber('30.5'), 30.5);
    expect(parseNumber('é 45 reais'), 45);
    expect(parseNumber('não sei'), isNull);
  });

  test('a session covers all four skills plus one focus question', () {
    final qs = QuestionMaker(Random(3)).session(focus: Skill.increase);
    expect(qs.length, 5);
    expect(qs.map((q) => q.skill).toSet(), Skill.values.toSet());
    expect(qs.last.skill, Skill.increase);
  });

  test('weakest skill comes from misses', () {
    final p = Progress();
    final m = QuestionMaker(Random(2));
    p.sessions.add([
      Answered(m.make(Skill.discount), Outcome.notYet),
      Answered(m.make(Skill.discount), Outcome.withHint),
      Answered(m.make(Skill.increase), Outcome.withHint),
      Answered(m.make(Skill.percentOf), Outcome.firstTry),
    ]);
    expect(p.weakest(), Skill.discount);
    expect(p.stars(p.sessions.first), 4);
  });

  testWidgets('full journey: wrong -> hint -> right, then progress', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    final app = SafetyApp(requireAccount: false, assistant: _assistant(), maker: QuestionMaker(Random(5)));
    // Same seed, same questions: compute the expected answers.
    final expected = QuestionMaker(Random(5)).session();
    portalEnglish.value = false;
    await tester.pumpWidget(app);
    expect(find.text('Seu próximo passo'), findsOneWidget); // opens on the portal
    await tester.tap(find.byKey(const Key('student-build')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start-practice')), findsOneWidget); // on the practice start screen
    await tester.tap(find.byKey(const Key('start-practice')));
    await tester.pumpAndSettle();

    for (var i = 0; i < expected.length; i++) {
      final q = expected[i];
      expect(find.text(q.pt), findsOneWidget);
      if (i == 0) {
        // Wrong first: a hint, not the answer.
        await choose(tester, wrongChoice(q));
        await tester.tap(find.byKey(const Key('check')));
        await tester.pump();
        expect(find.textContaining('Dica:'), findsOneWidget);
        expect(find.textContaining('A resposta é'), findsNothing);
      }
      if (i == 1) {
        // Two wrong answers: then the worked solution.
        final tried = <int>{};
        for (var t = 0; t < 2; t++) {
          final w = wrongChoice(q, tried);
          tried.add(w);
          await choose(tester, w);
          await tester.tap(find.byKey(const Key('check')));
          await tester.pump();
        }
        expect(find.textContaining('A resposta é'), findsOneWidget);
      } else {
        await choose(tester, q.answerIndex);
        await tester.tap(find.byKey(const Key('check')));
        await tester.pump();
        expect(find.textContaining('Certo!'), findsOneWidget);
      }
      if (i == 2) {
        await tester.tap(find.byTooltip('Marcar problema'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Está confusa'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const Key('next')));
      await tester.pumpAndSettle();
    }
    expect(find.text('Você acertou 4 de 5.'), findsOneWidget);
    expect(find.textContaining('Questões marcadas para revisão: 1'), findsOneWidget);
    expect(find.textContaining('Próximo passo'), findsOneWidget);

    expect(find.byKey(const Key('badge-first')), findsOneWidget);

    // The PT/EN switch turns the screen into English.
    await tester.tap(find.byKey(const Key('portal-lang-EN')));
    await tester.pumpAndSettle();
    expect(find.text('You got 4 of 5.'), findsOneWidget);
    portalEnglish.value = false;
    await tester.pumpAndSettle();
  });

  test('badges reward effort and show what is left', () {
    final m = QuestionMaker(Random(4));
    final p = Progress();
    expect(badgesFor(p).where((b) => b.earned), isEmpty);
    p.sessions.add([
      for (final s in Skill.values) Answered(m.make(s), Outcome.firstTry),
      Answered(m.make(Skill.discount), Outcome.withHint),
    ]);
    final got = {for (final b in badgesFor(p)) b.id: b};
    expect(got['first']!.earned, isTrue);
    expect(got['hint']!.earned, isTrue);
    expect(got['skills']!.earned, isTrue);
    expect(got['perfect']!.earned, isFalse); // one answer needed the hint
    expect(got['three']!.left, 2);
    expect(got['ten']!.left, 6);
    expect(got['flag']!.earned, isFalse);
  });
}
