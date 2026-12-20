// Practice shows answers in the right unit, and the real learner, not a sample.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/app_scope.dart';
import 'package:flutter_application_1/practice.dart';
import 'package:flutter_application_1/practice_screen.dart';
import 'package:flutter_application_1/portal/account.dart';
import 'package:flutter_application_1/portal/ui.dart';

Widget app(Widget page) =>
    MaterialApp(home: AppScope(progress: Progress(), child: PortalScope(child: page)));

void main() {
  setUp(() {
    portalEnglish.value = false;
    account.value = null;
    activeKid.value = 0;
  });

  test('"percent of a number" choices are counts, not percents', () {
    final maker = QuestionMaker(Random(3));
    for (var i = 0; i < 30; i++) {
      final q = maker.make(Skill.percentOf);
      for (final o in q.options) {
        expect(q.label(o), isNot(contains('%')), reason: q.pt);
      }
    }
    expect(maker.make(Skill.whatPercent).answerLabel, endsWith('%'));
    expect(maker.make(Skill.discount).answerLabel, startsWith('R\$'));
  });

  testWidgets('practice shows the active child, not a sample profile', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    account.value = Account.create(
        username: 'mae', password: 'segredo1', role: Role.parent, kids: [Kid('Lia', 7), Kid('Davi', 9)]);
    await tester.pumpWidget(app(const PracticeStart()));
    await tester.pumpAndSettle();
    expect(find.text('Lia · 7º ano'), findsOneWidget);
    expect(find.textContaining('Ana, 17'), findsNothing);
    expect(find.textContaining('fictício'), findsNothing);
  });

  testWidgets('a student sees their own name; no one signed in shows no card', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(const PracticeStart()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('practice-learner')), findsNothing);

    account.value = Account.create(username: 'joao', password: 'segredo1', role: Role.student, grade: 10);
    await tester.pumpWidget(app(const PracticeStart(key: Key('again'))));
    await tester.pumpAndSettle();
    expect(find.text('joao · 1ª série do Ensino Médio'), findsOneWidget);
  });
}
