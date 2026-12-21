// Parent portal: overview, progress by topic, plan a lesson and the
// 15-minute lesson. Figma section "Parent portal" (node 35:1207).
// With a parent account everything shown is the active child's real work on
// this phone: check-in, practice and study plan. Lia and her numbers are
// sample data, shown only when there is no parent account (demo mode).
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'account.dart';
import 'ai_plan.dart';
import 'checkins.dart';
import '../practice.dart';
import 'plan.dart';
import 'read_aloud.dart';
import 'share.dart';
import 'store.dart';
import 'student.dart';
import 'ui.dart';

/// The active child's nickname, or the sample child's.
String kidName() => currentKid()?.name ?? 'Lia';

/// What the child's own phone last shared with this phone, if anything.
ShareSummary? sharedOf(Kid kid) {
  try {
    return kid.shared == null ? null : ShareSummary.fromJson(kid.shared!);
  } catch (_) {
    return null;
  }
}

/// True when nothing for [kid] was done on this (the parent's) phone.
bool _nothingHere(Kid kid) => kid.progress.sessions.isEmpty && kid.plan == null && kid.results == null;

class ParentOverview extends StatelessWidget {
  const ParentOverview({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([account, activeKid]),
      builder: (context, _) => _overview(context));

  Widget _overview(BuildContext context) {
    final p = context.pal;
    final a = account.value;
    final kids = a?.role == Role.parent ? a!.kids : const <Kid>[];
    final kid = currentKid();
    final name = kidName();
    final isRoot = !Navigator.of(context).canPop();
    Widget topic(String icon, String title, String sub, Widget pill) => Container(
          padding: const EdgeInsets.all(9),
          decoration: cardBox(p, 12),
          child: Row(children: [
            Container(
              width: 31,
              height: 31,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: p.accentSoft, borderRadius: BorderRadius.circular(11), border: Border.all(color: p.ink, width: 2.5)),
              child: Fig(icon, 16),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: ts(12, 16, b, p.text)),
                const SizedBox(height: 2),
                Text(sub, style: ts(10, 13, md, p.muted)),
              ]),
            ),
            const SizedBox(width: 8),
            pill,
          ]),
        );
    return PortalPage(
      home: true,
      gap: 13,
      actions: [
        PButton(context.tr('Criar uma aula em casa', 'Create a home lesson'),
            key: const Key('parent-plan'),
            icon: Ic.clockButton,
            onTap: () => pushPortal(context, const PlanLesson())),
        PButton(context.tr('Portal do estudante', 'Student portal'),
            icon: Ic.bookMint,
            primary: false,
            onTap: () => isRoot
                ? pushPortal(context, const StudentHome(), settings: const RouteSettings(name: homeRoute))
                : Navigator.of(context).maybePop()),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('PORTAL DA FAMÍLIA', 'PARENT PORTAL'),
          title: context.tr('Aprendam juntos', 'Learn together'),
          subtitle: context.tr('Acompanhe o estudo e aproveite o tempo que vocês têm.',
              'See what your child is learning, then make time to learn together.'),
          eagle: Ic.eagleParent,
          avatar: myAvatar(91),
          eagleSize: 91,
        ),
        if (kids.length > 1)
          ChipRow<int>(
            key: const Key('parent-kids'),
            gap: 6,
            options: [for (var i = 0; i < kids.length; i++) i],
            value: activeKid.value.clamp(0, kids.length - 1),
            label: (i) => kids[i].name,
            onChanged: (i) => activeKid.value = i,
          ),
        FieldCard(
          label: context.tr('Perfil vinculado', 'Linked child profile'),
          value: kid == null
              ? context.tr('Lia · 7º ano', 'Lia · 7th grade')
              : '${kid.name} · ${gradeLabel(kid.grade, context.en)}',
          icon: Ic.rightParent,
        ),
        if (kid != null) _KidDiagnostic(kid: kid, index: kids.indexOf(kid)),
        // A child who studies on their own phone: one picture, from their code.
        if (kid != null && (sharedOf(kid) == null || !_nothingHere(kid))) ..._kidWork(context, kid, topic),
        if (kid != null) ..._fromOwnPhone(context, kid, kids.indexOf(kid), topic) else ...[
          Gap(6, [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: SectionTitle(context.tr('Últimos 7 dias', 'Last 7 days'))),
              Text(context.tr('Dados de exemplo', 'Sample data'),
                  style: ts(10, 13, b, p.muted)),
            ]),
            Row(children: [
              Expanded(child: Metric('3', context.tr('Sessões', 'Sessions'))),
              const SizedBox(width: 6),
              Expanded(child: Metric('12', context.tr('Questões', 'Questions'))),
              const SizedBox(width: 6),
              Expanded(child: Metric(context.tr('8 de 12', '8 of 12'), context.tr('Acertos', 'Correct'))),
            ]),
          ]),
          Gap(6, [
            SectionTitle(context.tr('O que $name está aprendendo', 'What $name is learning')),
            topic(Ic.trend, context.tr('Porcentagens', 'Percentages'),
                context.tr('Matemática · descontos', 'Math · discounts'),
                Pill(context.tr('Em prática', 'Practicing'), warn: true)),
            topic(Ic.bookParent, context.tr('Ideia principal', 'Main idea'),
                context.tr('Português · leitura', 'Portuguese · reading'),
                Pill(context.tr('Revisado', 'Reviewed'))),
          ]),
        ],
        PButton(context.tr('Ver progresso por tema', 'See progress by topic'),
            key: const Key('parent-progress'),
            icon: Ic.trendButton,
            primary: false,
            onTap: () => pushPortal(context, const ProgressByTopic())),
        Note(
            kid == null
                ? context.tr('Somente responsáveis vinculados podem ver o progresso.',
                    'Only linked caregivers can view progress.')
                : sharedOf(kid) != null
                    ? context.tr('Mostra o que ${kid.name} fez neste celular e o último código do celular de ${kid.name}. Nada vai para a internet.',
                        'Shows what ${kid.name} did on this phone and the last code from ${kid.name}’s phone. Nothing goes online.')
                    : context.tr('Mostra o que ${kid.name} fez neste celular. Nada sai do aparelho.',
                        'Shows what ${kid.name} did on this phone. Nothing leaves the device.'),
            icon: Ic.lock,
            small: true),
        if (isRoot) const SignOutLink(),
      ],
    );
  }
}

/// The study plan's topic, as the plan screen names it.
String planTopicLabel(BuildContext context, PlanTopic t) => switch (t) {
      PlanTopic.gaps => context.tr('Onde precisa de ajuda', 'Where help is needed'),
      PlanTopic.percentages => context.tr('Porcentagens', 'Percentages'),
      PlanTopic.water => context.tr('Água e evaporação', 'Water and evaporation'),
    };

/// The active child's real practice and plan, as saved on this phone.
List<Widget> _kidWork(BuildContext context, Kid kid,
    Widget Function(String icon, String title, String sub, Widget pill) topic) {
  final p = context.pal;
  final practice = kid.progress;
  final answers = [for (final s in practice.sessions) ...s];
  final firstTry = answers.where((a) => a.outcome == Outcome.firstTry).length;
  final weak = practice.weakest();
  StudyPlan? plan;
  try {
    plan = kid.plan == null ? null : planFromJson(kid.plan!);
  } catch (_) {
    plan = null;
  }
  final help = kid.results == null ? const <TopicResult>[] : strengths(kid.results!).help;
  String skill(Skill s) => context.en ? skillNamesEn[s]! : skillNamesPt[s]!;
  return [
    Gap(6, [
      SectionTitle(context.tr('Prática neste celular', 'Practice on this phone')),
      if (practice.sessions.isEmpty)
        Note(
            context.tr('${kid.name} ainda não praticou. Abra o portal do estudante com ${kid.name}.',
                '${kid.name} hasn’t practiced yet. Open the student portal with ${kid.name}.'),
            key: const Key('parent-no-practice'),
            icon: Ic.lock,
            small: true)
      else
        Row(key: const Key('parent-practice'), children: [
          Expanded(child: Metric('${practice.sessions.length}', context.tr('Rodadas', 'Rounds'))),
          const SizedBox(width: 6),
          Expanded(child: Metric('${answers.length}', context.tr('Questões', 'Questions'))),
          const SizedBox(width: 6),
          Expanded(
              child: Metric(context.tr('$firstTry de ${answers.length}', '$firstTry of ${answers.length}'),
                  context.tr('De primeira', 'First try'))),
        ]),
    ]),
    Gap(6, [
      SectionTitle(context.tr('O que ${kid.name} está aprendendo', 'What ${kid.name} is learning')),
      if (plan != null)
        topic(Ic.bookParent, planTopicLabel(context, plan.topic),
            context.tr('Plano de estudo · ${plan.minutesPerDay} min por dia',
                'Study plan · ${plan.minutesPerDay} min a day'),
            Pill(
                plan.done >= plan.sessions.length
                    ? context.tr('Concluído', 'Done')
                    : context.tr('Dia ${plan.done + 1} de ${plan.sessions.length}',
                        'Day ${plan.done + 1} of ${plan.sessions.length}'),
                warn: plan.done < plan.sessions.length)),
      if (weak != null)
        topic(Ic.trend, context.tr('Porcentagens', 'Percentages'),
            context.tr('Mais erros em: ${skill(weak).toLowerCase()}', 'Most misses: ${skill(weak).toLowerCase()}'),
            Pill(context.tr('Em prática', 'Practicing'), warn: true)),
      for (final r in help)
        topic(Ic.trend, topicName(context, r.topic), context.tr('Ponto de partida', 'Starting point'),
            Pill(context.tr('Precisa de ajuda', 'Needs help'), warn: true)),
      if (plan == null && weak == null && help.isEmpty)
        Text(
            context.tr('Ainda nada. Quando ${kid.name} descobrir o ponto de partida, praticar ou montar um plano, aparece aqui.',
                'Nothing yet. When ${kid.name} finds their starting point, practices or makes a plan, it shows here.'),
            key: const Key('parent-learning-empty'),
            style: ts(11, 15, md, p.muted)),
    ]),
  ];
}

/// The last summary scanned from the child's own phone, and the button to
/// scan a new one.
List<Widget> _fromOwnPhone(BuildContext context, Kid kid, int index,
    Widget Function(String icon, String title, String sub, Widget pill) topic) {
  final p = context.pal;
  ShareSummary? s;
  try {
    s = kid.shared == null ? null : ShareSummary.fromJson(kid.shared!);
  } catch (_) {
    s = null;
  }
  String skill(Skill k) => context.en ? skillNamesEn[k]! : skillNamesPt[k]!;
  final update = PButton(
      context.tr('Atualizar do celular de ${kid.name}', 'Update from ${kid.name}’s phone'),
      key: const Key('parent-update'),
      icon: Ic.arrow,
      primary: false,
      onTap: () => pushPortal(context, UpdateFromChild(kid: index)));
  if (s == null) {
    return [
      Gap(6, [
        SectionTitle(context.tr('Do celular de ${kid.name}', 'From ${kid.name}’s own phone')),
        Text(
            context.tr('Se ${kid.name} estuda no próprio celular, escaneie o código que aparece em “Mostrar ao meu responsável”.',
                'If ${kid.name} studies on their own phone, scan the code from “Share with my parent”.'),
            style: ts(11, 15, md, p.muted)),
        update,
      ]),
    ];
  }
  final weak = s.weakest;
  // With no starting point done here, the card at the top already shows this one.
  final help = kid.results == null ? const <TopicResult>[] : strengths(s.checkin).help;
  final plan = s.plan;
  return [
    Gap(6, [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: SectionTitle(context.tr('Do celular de ${kid.name}', 'From ${kid.name}’s own phone'))),
        Text(context.tr('em ${s.made}', 'as of ${s.made}'),
            key: const Key('parent-shared-date'), style: ts(10, 13, b, p.muted)),
      ]),
      Row(key: const Key('parent-shared'), children: [
        Expanded(child: Metric('${s.rounds}', context.tr('Rodadas', 'Rounds'))),
        const SizedBox(width: 6),
        Expanded(child: Metric('${s.questions}', context.tr('Questões', 'Questions'))),
        const SizedBox(width: 6),
        Expanded(
            child: Metric(context.tr('${s.firstTry} de ${s.questions}', '${s.firstTry} of ${s.questions}'),
                context.tr('De primeira', 'First try'))),
      ]),
      if (plan != null)
        topic(Ic.bookParent, planTopicLabel(context, plan.topic),
            context.tr('Plano de estudo · ${plan.minutes} min por dia', 'Study plan · ${plan.minutes} min a day'),
            Pill(
                plan.done >= plan.total
                    ? context.tr('Concluído', 'Done')
                    : context.tr('Dia ${plan.done + 1} de ${plan.total}', 'Day ${plan.done + 1} of ${plan.total}'),
                warn: plan.done < plan.total)),
      if (weak != null)
        topic(Ic.trend, context.tr('Porcentagens', 'Percentages'),
            context.tr('Mais erros em: ${skill(weak).toLowerCase()}', 'Most misses: ${skill(weak).toLowerCase()}'),
            Pill(context.tr('Em prática', 'Practicing'), warn: true)),
      for (final r in help)
        topic(Ic.trend, topicName(context, r.topic), context.tr('Ponto de partida', 'Starting point'),
            Pill(context.tr('Precisa de ajuda', 'Needs help'), warn: true)),
      update,
    ]),
  ];
}

/// The child's last diagnostic: strong areas and areas needing help.
class _KidDiagnostic extends StatelessWidget {
  const _KidDiagnostic({required this.kid, required this.index});
  final Kid kid;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final shared = sharedOf(kid)?.checkin.where((r) => r.answered > 0).toList();
    final fromPhone = kid.results == null && shared != null && shared.isNotEmpty;
    final results = fromPhone ? shared : kid.results;
    void take() => pushPortal(context, CheckinStart(kid: index));
    if (results == null) {
      return InfoCard(
        key: const Key('parent-diagnostic'),
        eyebrow: context.tr('PONTO DE PARTIDA', 'STARTING POINT'),
        radius: 13,
        children: [
          Text(context.tr('${kid.name} ainda não descobriu o ponto de partida.',
                  '${kid.name} hasn’t found their starting point yet.'),
              style: ts(13, 17, b, p.text)),
          PButton(context.tr('Descobrir o ponto de partida com ${kid.name}', 'Find the starting point with ${kid.name}'),
              key: const Key('parent-diagnostic-start'),
              icon: Ic.arrow,
              vertical: 9,
              onTap: take),
        ],
      );
    }
    final split = strengths(results);
    String list(List<TopicResult> rs) =>
        rs.isEmpty ? '—' : rs.map((r) => topicName(context, r.topic)).join(' · ');
    return InfoCard(
      key: const Key('parent-diagnostic'),
      eyebrow: fromPhone
          ? context.tr('PONTO DE PARTIDA · DO CELULAR DE ${kid.name.toUpperCase()}',
              'STARTING POINT · FROM ${kid.name.toUpperCase()}’S PHONE')
          : context.tr('PONTO DE PARTIDA DE ${kid.name.toUpperCase()}', '${kid.name.toUpperCase()}’S STARTING POINT'),
      radius: 13,
      children: [
        Text(context.tr('Forte em', 'Strong in'), style: ts(11, 15, b, p.mintText)),
        Text(list(split.strong), key: const Key('parent-strong'), style: ts(12, 16, b, p.text)),
        Text(context.tr('Precisa de ajuda em', 'Needs help with'), style: ts(11, 15, b, p.warnText)),
        Text(list(split.help), key: const Key('parent-help'), style: ts(12, 16, b, p.text)),
        Tap(
          label: context.tr('Refazer o ponto de partida', 'Redo the starting point'),
          onTap: take,
          child: Text(context.tr('Refazer o ponto de partida', 'Redo the starting point'),
              style: ts(11, 15, b, p.accentText).copyWith(decoration: TextDecoration.underline)),
        ),
      ],
    );
  }
}

class ProgressByTopic extends StatelessWidget {
  const ProgressByTopic({super.key});

  /// The active child's practice by skill and check-in by area.
  Widget _real(BuildContext context, Kid kid,
      Widget Function(String subject, String topic, int done, int total, String note) card) {
    final p = context.pal;
    final practice = kid.progress;
    final answers = [for (final s in practice.sessions) ...s];
    final weak = practice.weakest();
    String skill(Skill s) => context.en ? skillNamesEn[s]! : skillNamesPt[s]!;
    final cards = <Widget>[
      for (final sk in Skill.values)
        if (answers.any((a) => a.question.skill == sk))
          () {
            final mine = answers.where((a) => a.question.skill == sk);
            final first = mine.where((a) => a.outcome == Outcome.firstTry).length;
            final hint = mine.where((a) => a.outcome == Outcome.withHint).length;
            final not = mine.length - first - hint;
            return card(context.tr('MATEMÁTICA · PRÁTICA', 'MATH · PRACTICE'), skill(sk), first, mine.length,
                context.tr('$first de primeira · $hint com dica · $not ainda não',
                    '$first first try · $hint with a hint · $not not yet'));
          }(),
      for (final r in kid.results ?? const <TopicResult>[])
        if (r.answered > 0)
          card(context.tr('PONTO DE PARTIDA', 'STARTING POINT'), topicName(context, r.topic), r.right, r.answered,
              r.right == r.answered
                  ? context.tr('Acertou tudo o que respondeu.', 'Got everything answered right.')
                  : context.tr('Vale revisar este tema.', 'Worth reviewing this area.')),
      // What the child's own phone shared.
      if (sharedOf(kid) case final s?) ...[
        for (final e in s.skills.entries)
          card(context.tr('DO CELULAR DE ${kid.name.toUpperCase()} · PRÁTICA', 'FROM ${kid.name.toUpperCase()}’S PHONE · PRACTICE'),
              skill(e.key), e.value[0], e.value[0] + e.value[1] + e.value[2],
              context.tr('${e.value[0]} de primeira · ${e.value[1]} com dica · ${e.value[2]} ainda não',
                  '${e.value[0]} first try · ${e.value[1]} with a hint · ${e.value[2]} not yet')),
        if (kid.results == null)
          for (final r in s.checkin)
            if (r.answered > 0)
              card(context.tr('DO CELULAR DE ${kid.name.toUpperCase()} · PONTO DE PARTIDA', 'FROM ${kid.name.toUpperCase()}’S PHONE · STARTING POINT'),
                  topicName(context, r.topic), r.right, r.answered,
                  r.right == r.answered
                      ? context.tr('Acertou tudo o que respondeu.', 'Got everything answered right.')
                      : context.tr('Vale revisar este tema.', 'Worth reviewing this area.')),
      ],
    ];
    return PortalPage(
      gap: 13,
      actions: [
        PButton(context.tr('Criar uma aula em casa', 'Create a home lesson'),
            icon: Ic.clockButton,
            onTap: () => pushPortal(context, const PlanLesson())),
      ],
      children: [
        PageIntro(
          eyebrow: sharedOf(kid) == null
              ? context.tr('${kid.name.toUpperCase()} · NESTE CELULAR', '${kid.name.toUpperCase()} · ON THIS PHONE')
              : context.tr('${kid.name.toUpperCase()} · AQUI E NO CELULAR DE ${kid.name.toUpperCase()}', '${kid.name.toUpperCase()} · HERE AND ON ${kid.name.toUpperCase()}’S PHONE'),
          title: context.tr('Progresso por tema', 'Progress by topic'),
          subtitle: context.tr('O que ${kid.name} já praticou e o que vale revisar.',
              'What ${kid.name} practiced and what to review.'),
        ),
        if (cards.isEmpty)
          Note(
              context.tr('Ainda não há prática nem ponto de partida de ${kid.name} neste celular.',
                  'No practice or starting point from ${kid.name} on this phone yet.'),
              key: const Key('progress-empty'),
              icon: Ic.lock,
              small: true)
        else
          Gap(8, cards),
        if (weak != null)
          InfoCard(
            eyebrow: context.tr('PRÓXIMO PASSO', 'NEXT STEP'),
            padding: 12,
            radius: 14,
            gap: 6,
            children: [
              Text(context.tr('Pratiquem juntos: ${skill(weak).toLowerCase()}',
                      'Practice together: ${skill(weak).toLowerCase()}'),
                  style: ts(16, 21, b, p.text)),
              Text(context.tr('Use preços de verdade ou escreva etiquetas de papel.',
                      'Use real prices or make paper price tags.'),
                  style: ts(11, 15, md, p.muted)),
            ],
          ),
        Note(
            context.tr('Os resultados mostram a prática no app, não uma nota da escola.',
                'These results reflect app practice, not school grades.'),
            icon: Ic.lock,
            small: true),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget card(String subject, String topic, int done, int total, String note) =>
        Container(
          padding: const EdgeInsets.all(12),
          decoration: cardBox(p, 14),
          child: Gap(6, [
            Text(subject, style: ts(9, 12, xb, p.accentText)),
            Row(children: [
              Expanded(child: Text(topic, style: ts(15, 20, b, p.text))),
              Text(context.tr('$done de $total', '$done of $total'),
                  style: ts(12, 16, b, p.accentText)),
            ]),
            // At most 10 segments, so long practice still fits the bar.
            Segments(
                total: total.clamp(1, 10),
                done: total == 0 ? 0 : (done * total.clamp(1, 10) / total).round(),
                gap: 3,
                radius: 3),
            Text(note, style: ts(11, 15, md, p.muted)),
          ]),
        );
    final kid = currentKid();
    if (kid != null) return _real(context, kid, card);
    return PortalPage(
      gap: 13,
      actions: [
        PButton(context.tr('Criar aula sobre porcentagens', 'Create a lesson on percentages'),
            icon: Ic.clockButton,
            onTap: () => pushPortal(context, const PlanLesson())),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('LIA · ÚLTIMOS 7 DIAS', 'LIA · LAST 7 DAYS'),
          title: context.tr('Progresso por tema', 'Progress by topic'),
          subtitle: context.tr('Veja o que já foi praticado e o que vale revisar.',
              'See what your child practiced and what to review.'),
        ),
        Gap(8, [
          card(context.tr('MATEMÁTICA', 'MATH'), context.tr('Porcentagens', 'Percentages'), 4, 7,
              context.tr('Já calcula 10%. Ainda pratica combinar 10% e 5%.',
                  'Can find 10%. Still practicing how to combine 10% and 5%.')),
          card(context.tr('PORTUGUÊS', 'PORTUGUESE'), context.tr('Ideia principal', 'Main idea'), 4, 5,
              context.tr('Identifica a ideia central em textos curtos.',
                  'Identifies the main point in short texts.')),
        ]),
        InfoCard(
          eyebrow: context.tr('PRÓXIMO PASSO', 'NEXT STEP'),
          padding: 12,
          radius: 14,
          gap: 6,
          children: [
            Text(context.tr('Pratiquem descontos juntos', 'Practice discounts together'),
                style: ts(16, 21, b, p.text)),
            Text(context.tr('Use preços de verdade ou escreva etiquetas de papel.',
                    'Use real prices or make paper price tags.'),
                style: ts(11, 15, md, p.muted)),
          ],
        ),
        Note(
            context.tr('Os resultados mostram a prática no app, não uma nota da escola.',
                'These results reflect app practice, not school grades.'),
            icon: Ic.lock,
            small: true),
      ],
    );
  }
}

class PlanLesson extends StatefulWidget {
  const PlanLesson({super.key});

  @override
  State<PlanLesson> createState() => _PlanLessonState();
}

class _PlanLessonState extends State<PlanLesson> {
  int minutes = 15;
  int grade = currentGrade();
  LessonTopic topic = lessonTopics.first;
  String? open; // 'grade' or 'topic' while its choices are shown
  final field = TextEditingController(text: '15');
  final otherTopic = TextEditingController();

  @override
  void dispose() {
    field.dispose();
    otherTopic.dispose();
    super.dispose();
  }

  void _toggle(String which) => setState(() => open = open == which ? null : which);

  void _set(int m) => setState(() {
        minutes = m;
        field.text = '$m';
      });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    // One button. With the lesson server, the AI writes the lesson (and offers
    // the ready-made one if it can't). Without it, the ready-made lesson opens.
    final ai = lessonServer.isNotEmpty;
    return PortalPage(
      gap: 13,
      actions: [
        PButton(context.tr('Criar a aula de $minutes min', 'Create the $minutes-minute lesson'),
            key: Key(ai ? 'plan-ai' : 'plan-generate'),
            icon: Ic.arrow,
            onTap: () => pushPortal(
                context,
                ai
                    ? AiLesson(minutes: minutes, grade: grade, topic: topic)
                    : HomeLesson(minutes: minutes))),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('AULA EM CASA · 01 / 02', 'HOME LESSON · 01 / 02'),
          title: context.tr('Quanto tempo vocês têm?', 'How much time do you have?'),
          subtitle: context.tr('O $brandName sugere uma aula que cabe na sua rotina.',
              '$brandName suggests a lesson that fits your schedule.'),
        ),
        Gap(9, [
          SectionTitle(context.tr('Tempo disponível', 'Available time')),
          ChipRow<int>(
            gap: 6,
            options: const [5, 10, 15, 30],
            value: minutes,
            label: (v) => '$v min',
            onChanged: _set,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: cardBox(p, 11),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.tr('Ou digite outro tempo em minutos', 'Or enter another time in minutes'),
                      style: ts(10, 13, md, p.muted)),
                  const SizedBox(height: 2),
                  TextField(
                    key: const Key('plan-minutes'),
                    controller: field,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    style: ts(13, 17, b, p.text),
                    cursorColor: p.accent,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      suffixText: context.tr('minutos', 'minutes'),
                      suffixStyle: ts(13, 17, b, p.text),
                    ),
                    onChanged: (v) {
                      final m = int.tryParse(v);
                      if (m != null && m >= 3 && m <= 60) setState(() => minutes = m);
                    },
                  ),
                ]),
              ),
              const SizedBox(width: 7),
              const Fig(Ic.clockField, 16),
            ]),
          ),
          SectionTitle(context.tr('Para quem é a aula?', 'Who is the lesson for?')),
          FieldCard(
            key: const Key('plan-grade'),
            label: context.tr('Perfil e faixa etária', 'Profile and age band'),
            value: context.tr('${kidName()} · ${ageBand(grade)} anos · ${gradeLabel(grade, false)}',
                '${kidName()} · Ages ${ageBand(grade)} · ${gradeLabel(grade, true)}'),
            icon: Ic.rightParent,
            onTap: () => _toggle('grade'),
          ),
          if (open == 'grade')
            ChipRow<int>(
              gap: 6,
              options: lessonGrades,
              value: grade,
              label: (g) => gradeChip(g, context.en),
              onChanged: (g) => setState(() {
                grade = g;
                open = null;
              }),
            ),
          Text(context.tr('Do 6º ano à 3ª série do Ensino Médio (ano do ENEM).',
                  'From 6th grade to the last year of high school (the ENEM year).'),
              style: ts(10, 13, md, p.muted)),
          FieldCard(
            key: const Key('plan-topic'),
            label: context.tr('Assunto da aula', 'Lesson topic'),
            value: context.tr('Matemática · ${topic.pt}', 'Math · ${topic.en}'),
            icon: Ic.rightParent,
            onTap: () => _toggle('topic'),
          ),
          if (open == 'topic') ...[
            ChipRow<LessonTopic>(
              gap: 6,
              options: lessonTopics,
              value: topic,
              label: (t) => context.tr(t.pt, t.en),
              onChanged: (t) => setState(() {
                topic = t;
                otherTopic.clear();
                open = null;
              }),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: cardBox(p, 11),
              child: TextField(
                key: const Key('plan-topic-other'),
                controller: otherTopic,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(60)],
                style: ts(13, 17, b, p.text),
                cursorColor: p.accent,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintText: context.tr('Ou digite outro tema de matemática',
                      'Or type another math topic'),
                  hintStyle: ts(12, 16, md, p.muted),
                ),
                onSubmitted: (v) => setState(() {
                  final t = v.trim();
                  if (t.length >= 2) topic = LessonTopic(t, t);
                  open = null;
                }),
              ),
            ),
          ],
          FieldCard(
            label: context.tr('Materiais disponíveis · opcional', 'Materials on hand · optional'),
            value: context.tr('Papel e lápis', 'Paper and pencil'),
            icon: Ic.rightParent,
          ),
        ]),
        Note(
            context.tr('A sugestão inclui o objetivo, como ensinar e uma atividade juntos.',
                'You’ll get a learning goal, teaching steps and an activity to do together.'),
            icon: Ic.starSmall,
            small: true),
      ],
    );
  }
}

/// Splits the lesson time 3 : 5 : 7, as the 15-minute design does.
List<int> splitMinutes(int total) {
  final a = (total * 3 / 15).round().clamp(1, total);
  final b = (total * 5 / 15).round().clamp(1, total);
  final c = total - a - b;
  return c >= 1 ? [a, b, c] : [1, 1, (total - 2).clamp(1, total)];
}

/// One numbered step of a lesson plan, used by the built-in and AI lessons.
class LessonStep extends StatelessWidget {
  const LessonStep(
      {super.key, required this.n, required this.title, required this.minutes, required this.body});
  final int n, minutes;
  final String title, body;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final mins = minutes;
    return Container(
          padding: const EdgeInsets.all(10),
          decoration: cardBox(p, 13),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: p.accentSoft, borderRadius: BorderRadius.circular(9), border: Border.all(color: p.ink, width: 2.5)),
              child: Text('$n', style: ts(12, 16, xb, p.accentText)),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(title, style: ts(13, 17, b, p.text))),
                  Text('$mins min', style: ts(10, 13, b, p.accentText)),
                ]),
                const SizedBox(height: 4),
                Text(body, style: ts(11, 15, md, p.muted)),
                const SizedBox(height: 6),
                ReadAloud(context.tr('Passo $n: $title. $body', 'Step $n: $title. $body'),
                    key: Key('read-step-$n'),
                    label: context.tr('Ouvir este passo', 'Listen to this step')),
              ]),
            ),
          ]),
        );
  }
}

class HomeLesson extends StatelessWidget {
  const HomeLesson({super.key, this.minutes = 15});
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final parts = splitMinutes(minutes);
    Widget step(int n, String title, int mins, String body) =>
        LessonStep(n: n, title: title, minutes: mins, body: body);
    return PortalPage(
      gap: 13,
      actions: [
        PButton(context.tr('Terminar · voltar ao início', 'Finish · back to home'),
            key: const Key('home-lesson-finish'), icon: Ic.arrow, onTap: () => goHome(context)),
        PButton(context.tr('Ajustar tempo ou tema', 'Change time or topic'),
            icon: Ic.clockMint,
            primary: false,
            onTap: () => Navigator.of(context).maybePop()),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('AULA EM CASA · 02 / 02', 'HOME LESSON · 02 / 02'),
          title: context.tr('Desconto na lojinha', 'Discounts at the little shop'),
          subtitle: context.tr('Plano sugerido pelo $brandName · Revise antes de usar.',
              'Suggested by $brandName · Review before teaching.'),
        ),
        Wrap(spacing: 6, runSpacing: 6, children: [
          PChip('$minutes min', selected: true),
          PChip(context.tr('11–13 anos', 'Ages 11–13'), selected: false),
          PChip(context.tr('Papel e lápis', 'Paper and pencil'), selected: false),
        ]),
        Gap(7, [
          step(1, context.tr('O que vamos aprender', 'What they’ll learn'), parts[0],
              context.tr('Entender 10% como um décimo e aplicar essa ideia a um preço.',
                  'Understand 10% as one tenth and apply that idea to a price.')),
          step(2, context.tr('Como ensinar', 'How to teach it'), parts[1],
              context.tr('Escreva R\$ 40 em uma etiqueta. Mostre que dividir 40 em 10 partes dá R\$ 4: esse é o desconto.',
                  'Write R\$40 on a price tag. Show that dividing 40 into 10 equal parts gives R\$4: that’s the discount.')),
          step(3, context.tr('Façam juntos', 'Do it together'), parts[2],
              context.tr('Montem uma lojinha de papel. Lia escolhe um preço, calcula 10% de desconto e explica como encontrou o novo preço.',
                  'Set up a paper shop. Lia picks a price, calculates a 10% discount and explains how she found the new price.')),
        ]),
        Note(
            context.tr('Para conferir: pergunte o que mudaria com um preço de R\$ 50.',
                'Quick check: ask what would change if the price were R\$50.'),
            icon: Ic.check,
            small: true),
        ReadAloud(
            context.tr('Para conferir: pergunte o que mudaria com um preço de R\$ 50.',
                'Quick check: ask what would change if the price were R\$50.'),
            key: const Key('read-home-check')),
      ],
    );
  }
}

