// Lesson plan written by the AI server (server/app.py). If the server is not
// set, slow or down, the parent gets the built-in offline lesson instead.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import 'account.dart' show currentKid;
import 'checkins.dart' show aiTopicFor;
import 'lessons.dart' show DiscountLesson;
import 'parent.dart';
import 'plan.dart' show finishLesson, helpTopics, lastCheckin;
import 'read_aloud.dart';
import 'ui.dart';

/// Address of the lesson-plan server, set at build time:
/// flutter run --dart-define=LESSON_SERVER=http://192.168.0.10:8787
/// Empty means the AI button is hidden. Not const, so tests can set it.
String lessonServer = const String.fromEnvironment('LESSON_SERVER');

/// A lesson topic the parent can pick. [pt] is also what the server receives.
class LessonTopic {
  const LessonTopic(this.pt, this.en);
  final String pt, en;
  bool get isPercentages => pt.toLowerCase() == 'porcentagens';
  @override
  bool operator ==(Object other) => other is LessonTopic && other.pt == pt;
  @override
  int get hashCode => pt.hashCode;
}

/// Math topics offered as chips. Any other topic can be typed. A topic only
/// gets a plan if the curriculum table has a skill for it in that grade band.
const lessonTopics = [
  LessonTopic('Porcentagens', 'Percentages'),
  LessonTopic('Frações', 'Fractions'),
  LessonTopic('Números decimais', 'Decimals'),
  LessonTopic('Área e perímetro', 'Area and perimeter'),
  LessonTopic('Equações', 'Equations'),
  LessonTopic('Medidas', 'Measurement'),
];

/// Augustos covers 6º ano to the 3ª série do Ensino Médio (the ENEM year).
/// Grades 10–12 are the 1ª, 2ª and 3ª série do Ensino Médio.
const lessonGrades = [6, 7, 8, 9, 10, 11, 12];

String gradeLabel(int g, bool english) {
  if (!english) return g <= 9 ? '$gº ano' : '${g - 9}ª série do Ensino Médio';
  final suffix = switch (g) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' };
  return '$g$suffix grade';
}

/// Short chip label: 6º … 9º, then 1ª EM … 3ª EM (6th … 12th in English).
String gradeChip(int g, bool english) {
  if (english) return gradeLabel(g, true).split(' ').first;
  return g <= 9 ? '$gº' : '${g - 9}ª EM';
}

/// Usual age band for a school year in Brazil (1º ano starts at about 6).
String ageBand(int grade) {
  final age = grade + 5;
  if (age <= 6) return '4–6';
  if (age <= 10) return '7–10';
  if (age <= 13) return '11–13';
  return '14–17';
}

class AiStep {
  const AiStep(this.title, this.minutes, this.body);
  final String title, body;
  final int minutes;
}

class AiSource {
  const AiSource(this.code, this.source, this.year);
  final String code, source;
  final int year;
}

/// A quick-check question. Plans made before version 4 have no [options]:
/// those show a "see the answer" button instead of choices.
class AiCheck {
  const AiCheck(this.question, this.answer, {this.options = const [], this.why = ''});
  final String question, answer, why;
  final List<String> options;
  int get answerIndex => options.indexOf(answer);
}

/// The whole lesson as one script to read aloud.
String lessonScript(BuildContext context, AiPlan plan) => [
      plan.title,
      context.tr('Objetivo: ${plan.objective}', 'Goal: ${plan.objective}'),
      for (final (i, s) in plan.steps.indexed)
        context.tr('Passo ${i + 1}: ${s.title}. ${s.minutes} minutos. ${s.body}',
            'Step ${i + 1}: ${s.title}. ${s.minutes} minutes. ${s.body}'),
      context.tr('Em casa: ${plan.homeActivity}', 'At home: ${plan.homeActivity}'),
    ].join('\n');

/// A step's text as short lines, one idea each, so it's easier to follow.
List<String> sentences(String body) => [
      for (final para in body.split(RegExp(r'\n+')))
        for (final line in para.split(RegExp(r'(?<=[.!?])\s+(?=[A-ZÁÉÍÓÚÂÊÔÃÕÇ0-9"“(])')))
          if (line.trim().isNotEmpty) line.trim()
    ];

class AiPlan {
  const AiPlan({
    required this.title,
    required this.objective,
    required this.steps,
    required this.homeActivity,
    required this.questions,
    required this.sources,
    required this.sourcesVerified,
    required this.label,
  });
  final String title, objective, homeActivity, label;
  final List<AiStep> steps;
  final List<AiCheck> questions;
  final List<AiSource> sources;
  final bool sourcesVerified;

  factory AiPlan.fromJson(Map<String, dynamic> j) => AiPlan(
        title: j['title'] as String,
        objective: j['objective'] as String,
        homeActivity: j['home_activity'] as String,
        label: j['label'] as String,
        sourcesVerified: j['sources_verified'] == true,
        steps: [
          for (final s in j['steps'] as List)
            AiStep(s['title'] as String, (s['minutes'] as num).toInt(), s['body'] as String)
        ],
        questions: [
          for (final q in j['check_questions'] as List)
            AiCheck(
              q['question'] as String,
              q['answer'] as String,
              options: [for (final o in (q['options'] as List?) ?? const []) o as String],
              why: q['why'] as String? ?? '',
            )
        ],
        sources: [
          for (final s in j['sources'] as List)
            AiSource(s['code'] as String, s['source'] as String, (s['year'] as num).toInt())
        ],
      );
}

/// Asks the server for a plan. Throws on any failure; the caller falls back.
/// Sends no name or personal data: only subject, topic, grade, time and language.
Future<AiPlan> fetchAiPlan({
  required String topic,
  required int grade,
  String subject = 'matematica',
  required int minutes,
  required bool english,
  String audience = 'parent',
  http.Client? client,
}) async {
  final c = client ?? http.Client();
  try {
    final res = await c
        .post(
          Uri.parse('$lessonServer/lesson-plan'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'subject': subject,
            'topic': topic,
            'grade': grade,
            'minutes': minutes,
            'audience': audience,
            'lang': english ? 'en' : 'pt',
          }),
        )
        .timeout(const Duration(seconds: 90));
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw AiPlanError(body['error'] as String? ?? 'http_${res.statusCode}',
          body['message'] as String? ?? '');
    }
    return AiPlan.fromJson(body);
  } finally {
    if (client == null) c.close();
  }
}

class AiPlanError implements Exception {
  AiPlanError(this.code, this.message);
  final String code, message;
  @override
  String toString() => 'AiPlanError($code): $message';
}

class AiLesson extends StatefulWidget {
  const AiLesson({
    super.key,
    required this.minutes,
    this.grade = 7,
    this.topic = const LessonTopic('Porcentagens', 'Percentages'),
    this.audience = 'parent',
    this.load,
  });
  final int minutes, grade;
  final LessonTopic topic;

  /// 'parent' (teach at home) or 'student' (study alone).
  final String audience;

  /// For tests: replaces the network call.
  final Future<AiPlan> Function(bool english)? load;

  @override
  State<AiLesson> createState() => _AiLessonState();
}

class _AiLessonState extends State<AiLesson> {
  Future<AiPlan>? plan;

  /// One lesson per language: switching PT/EN asks for the lesson in the new
  /// language once, and switching back shows the one already loaded.
  final _byLanguage = <bool, Future<AiPlan>>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final en = context.en;
    final next = _byLanguage.putIfAbsent(
        en,
        () => (widget.load ??
            (en) => fetchAiPlan(
                topic: widget.topic.pt.toLowerCase(),
                grade: widget.grade,
                minutes: widget.minutes,
                audience: widget.audience,
                english: en))(en)
          // A failed load isn't kept: switching back to this language retries it.
          ..then((_) {}, onError: (_) {
            _byLanguage.remove(en);
          }));
    if (plan != null && !identical(plan, next)) {
      AppScope.of(context).voice?.stopSpeaking(); // don't keep reading the old language
    }
    plan = next;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AiPlan>(
      future: plan,
      builder: (context, snap) {
        if (snap.hasData) return _planView(context, snap.data!);
        if (snap.hasError) return _fallback(context, snap.error);
        return _loading(context);
      },
    );
  }

  Widget _loading(BuildContext context) => PortalPage(
        gap: 13,
        children: [
          PageIntro(
            eyebrow: context.tr('AULA COM IA', 'AI LESSON'),
            title: context.tr('Preparando a aula…', 'Preparing the lesson…'),
            subtitle: context.tr('Isso pode levar até um minuto.', 'This can take up to a minute.'),
          ),
          const Center(child: CircularProgressIndicator(key: Key('ai-loading'))),
        ],
      );

  /// Other topics to offer: the check-in's weak areas first, then the rest.
  List<(LessonTopic, bool)> _otherTopics() {
    final weak = <LessonTopic>[];
    for (final area in helpTopics(currentKid()?.results ?? lastCheckin.value)) {
      final t = aiTopicFor(area);
      if (t != null && t != widget.topic && !weak.contains(t)) weak.add(t);
    }
    return [
      for (final t in weak) (t, true),
      for (final t in lessonTopics)
        if (t != widget.topic && !weak.contains(t)) (t, false),
    ];
  }

  Widget _fallback(BuildContext context, Object? error) {
    final notCovered = error is AiPlanError && error.code == 'topic_not_covered';
    final topic = context.tr(widget.topic.pt, widget.topic.en);
    final grade = gradeLabel(widget.grade, context.en);
    final student = widget.audience == 'student';
    return PortalPage(
      gap: 13,
      actions: [
        PButton(
            widget.topic.isPercentages || student
                ? context.tr('Fazer a aula sem internet', 'Do the offline lesson')
                : context.tr('Aula de porcentagens sem internet', 'Offline percentages lesson'),
            key: const Key('ai-offline'),
            icon: notCovered ? Ic.clockMint : Ic.arrow,
            primary: !notCovered,
            onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(
                builder: (_) => PortalScope(
                    child: student ? const DiscountLesson() : HomeLesson(minutes: widget.minutes))))),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('AULA COM IA', 'AI LESSON'),
          title: notCovered
              ? context.tr('Ainda não temos aula de $topic.', 'No $topic lesson yet.')
              : context.tr('A IA não respondeu agora.', 'The AI didn’t answer right now.'),
          subtitle: notCovered
              ? context.tr('Ainda estamos montando essas aulas para o $grade. Escolha outro tema abaixo ou faça a aula sem internet.',
                  'We’re still building these lessons for $grade. Pick another topic below, or do the offline lesson.')
              : context.tr('Tente de novo mais tarde. A aula sem internet funciona agora.',
                  'Try again later. The offline lesson works right now.'),
        ),
        if (notCovered)
          Gap(7, [
            SectionTitle(context.tr('Escolha outro tema', 'Pick another topic')),
            for (final (t, weak) in _otherTopics())
              ListCard(
                key: Key('ai-other-${t.pt}'),
                icon: weak ? Ic.starSmall : Ic.book19,
                iconSize: weak ? 15 : 19,
                title: context.tr(t.pt, t.en),
                subtitle: weak
                    ? context.tr('Seu ponto de partida mostrou que vale treinar', 'Your starting point shows this needs practice')
                    : context.tr('Aula com IA · ${widget.minutes} min', 'AI lesson · ${widget.minutes} min'),
                onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(
                    builder: (_) => PortalScope(
                        child: AiLesson(
                            minutes: widget.minutes,
                            grade: widget.grade,
                            topic: t,
                            audience: widget.audience)))),
              ),
          ]),
      ],
    );
  }

  Widget _planView(BuildContext context, AiPlan plan) {
    final p = context.pal;
    final parent = widget.audience == 'parent';
    return PortalPage(
      gap: 13,
      actions: [
        PButton(context.tr('Terminar · voltar ao início', 'Finish · back to home'),
            key: const Key('ai-finish'), icon: Ic.arrow, onTap: () => finishLesson(context)),
        PButton(context.tr('Ajustar tempo ou tema', 'Change time or topic'),
            icon: Ic.clockMint, primary: false, onTap: () => Navigator.of(context).maybePop()),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('AULA COM IA · ${widget.minutes} MIN', 'AI LESSON · ${widget.minutes} MIN'),
          title: plan.title,
          subtitle: context.tr('Leia ou ouça, um passo de cada vez.', 'Read or listen, one step at a time.'),
        ),
        _ListenAll(script: lessonScript(context, plan)),
        _Panel(
          key: const Key('ai-goal'),
          icon: Icons.flag_rounded,
          eyebrow: parent
              ? context.tr('O QUE SEU FILHO VAI APRENDER', 'WHAT YOUR CHILD WILL LEARN')
              : context.tr('O QUE VOCÊ VAI APRENDER', 'WHAT YOU WILL LEARN'),
          fill: p.accentSoft,
          children: [Text(plan.objective, style: ts(14, 19, b, p.text))],
        ),
        Wrap(spacing: 6, runSpacing: 6, children: [
          Pill(context.tr('${plan.steps.length} passos', '${plan.steps.length} steps')),
          Pill('${widget.minutes} min'),
          if (plan.questions.isNotEmpty)
            Pill(context.tr('${plan.questions.length} perguntas', '${plan.questions.length} questions')),
        ]),
        SectionTitle(context.tr('Passo a passo', 'Step by step')),
        for (final (i, s) in plan.steps.indexed) _StepCard(n: i + 1, step: s),
        _Panel(
          key: const Key('ai-home'),
          icon: Icons.home_rounded,
          eyebrow: context.tr('PARA FAZER EM CASA', 'TO DO AT HOME'),
          fill: p.mint,
          children: [
            for (final line in sentences(plan.homeActivity)) _Line(line),
            ReadAloud(context.tr('Em casa: ${plan.homeActivity}', 'At home: ${plan.homeActivity}'),
                key: const Key('read-home')),
          ],
        ),
        if (plan.questions.isNotEmpty) ...[
          SectionTitle(context.tr('Teste rápido', 'Quick check')),
          Text(context.tr('Toque na resposta. Não vale nota.', 'Tap an answer. It isn’t graded.'),
              style: ts(11, 15, md, p.muted)),
          for (final (i, q) in plan.questions.indexed) _QuickCheck(key: Key('ai-check-$i'), n: i, q: q),
        ],
        Note(plan.label, key: const Key('ai-label'), icon: Ic.infoNote, warn: true, small: true),
        Text(
          context.tr('Base: ', 'Based on: ') +
              plan.sources.map((s) => '${s.source} ${s.code} (${s.year})').join(', ') +
              (plan.sourcesVerified
                  ? ''
                  : context.tr(' · texto ainda em revisão', ' · wording still being checked')),
          key: const Key('ai-sources'),
          style: ts(10, 13, md, p.muted),
        ),
      ],
    );
  }
}


/// A big "listen to the whole lesson" button, with stop.
class _ListenAll extends StatelessWidget {
  const _ListenAll({required this.script});
  final String script;

  @override
  Widget build(BuildContext context) {
    final voice = AppScope.of(context).voice;
    if (voice == null) return const SizedBox.shrink();
    final p = context.pal;
    return Row(children: [
      Expanded(
        child: Tap(
          key: const Key('ai-listen-all'),
          label: context.tr('Ouvir a aula inteira', 'Listen to the whole lesson'),
          onTap: () => voice.speak(script, english: context.en),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: comicPanel(p, fill: p.comic.pick, radius: 14, shadow: 4),
            child: Row(children: [
              const Icon(Icons.headphones_rounded, size: 24, color: Color(0xFF16130F)),
              const SizedBox(width: 9),
              Expanded(
                child: Text(context.tr('Ouvir a aula inteira', 'Listen to the whole lesson'),
                    style: ts(15, 19, xb, const Color(0xFF16130F))),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Tap(
        key: const Key('ai-listen-stop'),
        label: context.tr('Parar', 'Stop'),
        onTap: voice.stopSpeaking,
        child: Container(
          width: 46,
          height: 46,
          decoration: comicPanel(p, fill: p.card, radius: 14, shadow: 4),
          child: Icon(Icons.stop_rounded, color: p.text, size: 24),
        ),
      ),
    ]);
  }
}

/// A coloured comic panel with an icon and a small heading.
class _Panel extends StatelessWidget {
  const _Panel({super.key, required this.icon, required this.eyebrow, required this.fill, required this.children});
  final IconData icon;
  final String eyebrow;
  final Color fill;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: comicPanel(p, fill: fill, radius: 15, shadow: 4),
      child: Gap(6, [
        Row(children: [
          Icon(icon, size: 17, color: p.text),
          const SizedBox(width: 6),
          Expanded(child: Text(eyebrow, style: ts(10, 13, xb, p.text))),
        ]),
        ...children,
      ]),
    );
  }
}

/// One idea per line, with a dot in front.
class _Line extends StatelessWidget {
  const _Line(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 6, right: 7),
        child: Container(width: 6, height: 6, decoration: BoxDecoration(color: p.text, shape: BoxShape.circle)),
      ),
      Expanded(child: Text(text, style: ts(13, 18, md, p.text))),
    ]);
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.n, required this.step});
  final int n;
  final AiStep step;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      key: Key('ai-step-$n'),
      padding: const EdgeInsets.all(11),
      decoration: comicPanel(p, fill: p.card, radius: 15, shadow: 4),
      child: Gap(7, [
        Row(children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: p.comic.pick, shape: BoxShape.circle, border: Border.all(color: p.ink, width: 2.5)),
            child: Text('$n', style: ts(15, 18, xb, const Color(0xFF16130F))),
          ),
          const SizedBox(width: 9),
          Expanded(child: Text(step.title, style: ts(15, 19, xb, p.text))),
          const SizedBox(width: 6),
          Pill('${step.minutes} min'),
        ]),
        for (final line in sentences(step.body)) _Line(line),
        ReadAloud(
            context.tr('Passo $n: ${step.title}. ${step.body}', 'Step $n: ${step.title}. ${step.body}'),
            key: Key('read-step-$n'),
            label: context.tr('Ouvir este passo', 'Listen to this step')),
      ]),
    );
  }
}

/// A quick-check question as multiple choice: tap an answer to see if it's
/// right and why. Older plans without choices show the answer on request.
class _QuickCheck extends StatefulWidget {
  const _QuickCheck({super.key, required this.n, required this.q});
  final int n;
  final AiCheck q;

  @override
  State<_QuickCheck> createState() => _QuickCheckState();
}

class _QuickCheckState extends State<_QuickCheck> {
  int? picked;
  bool shown = false;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final q = widget.q;
    final choices = q.options.isNotEmpty && q.answerIndex >= 0;
    final done = choices ? picked != null : shown;
    final right = choices && picked == q.answerIndex;
    final why = q.why.isEmpty ? '' : ' ${q.why}';
    final feedback = !choices
        ? context.tr('Resposta: ${q.answer}', 'Answer: ${q.answer}')
        : right
            ? context.tr('Isso!$why', 'That’s it!$why')
            : context.tr('Ainda não. A resposta é ${q.answer}.$why', 'Not yet. The answer is ${q.answer}.$why');
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: comicPanel(p, fill: p.accentSoft, radius: 15, shadow: 4),
      child: Gap(7, [
        Text(context.tr('PERGUNTA ${widget.n + 1}', 'QUESTION ${widget.n + 1}'), style: ts(9, 12, xb, p.accentText)),
        Text(q.question, style: ts(15, 20, xb, p.text)),
        ReadAloud(choices ? readOptions(context, q.question, q.options) : q.question,
            key: Key('read-check-${widget.n}'),
            label: choices
                ? context.tr('Ouvir pergunta e respostas', 'Listen to question and answers')
                : context.tr('Ouvir a pergunta', 'Listen to the question')),
        if (choices)
          for (final (j, o) in q.options.indexed)
            RadioCard(
              key: Key('ai-check-${widget.n}-$j'),
              title: o,
              size: 14,
              subtitle: !done
                  ? null
                  : j == q.answerIndex
                      ? context.tr('Resposta certa', 'Right answer')
                      : j == picked
                          ? context.tr('Sua resposta', 'Your answer')
                          : null,
              selected: done && j == q.answerIndex,
              onTap: done ? () {} : () => setState(() => picked = j),
            )
        else if (!shown)
          PButton(context.tr('Ver a resposta', 'See the answer'),
              key: Key('ai-check-${widget.n}-show'),
              icon: Ic.arrow,
              primary: false,
              vertical: 9,
              onTap: () => setState(() => shown = true)),
        if (done) ...[
          Note(feedback,
              key: Key('ai-check-${widget.n}-feedback'),
              icon: !choices || right ? Ic.check : Ic.bookWarn,
              warn: choices && !right),
          ReadAloud(feedback, label: context.tr('Ouvir a resposta', 'Listen to the answer')),
        ],
      ]),
    );
  }
}
