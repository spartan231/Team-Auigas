// "Meu plano de estudo": a learner builds their own study plan.
// The calendar is put together by code from the roadmap lessons and practice
// already in the app, starting with what the check-in said needs help. It
// stays on this device. Lessons the app doesn't have are written by the AI
// lesson server when the learner opens that day (only topic, grade and time
// are sent). The AI never builds the calendar itself.
import 'package:material_ui/material_ui.dart';

import 'account.dart';
import 'ai_plan.dart';
import 'checkins.dart';
import 'lessons.dart';
import 'questions.dart';
import 'student.dart';
import 'ui.dart';

enum PlanTopic { gaps, percentages, water }

enum PlanGoal { school, enem, own }

/// One activity in a plan, with how long it takes.
class PlanStep {
  const PlanStep({
    required this.titlePt,
    required this.titleEn,
    required this.kindPt,
    required this.kindEn,
    required this.minutes,
    required this.open,
    this.inApp = true,
    this.ai,
  });

  final String titlePt, titleEn, kindPt, kindEn;
  final int minutes;

  /// Which screen opens this step.
  final PlanOpen open;

  /// False when the material is not in the app yet.
  final bool inApp;

  /// When set, the AI lesson server can write this lesson if it isn't in the app.
  final LessonTopic? ai;

  /// True when the AI writes this step (not in the app, and a server is set).
  bool get byAi => !inApp && ai != null && lessonServer.isNotEmpty;
}

enum PlanOpen { discountLesson, waterLesson, discountPractice, waterPractice, notReady, enemLink }

/// The lessons a plan can use, in roadmap order.
/// [PlanTopic.gaps] has no fixed list: see [gapSteps].
List<PlanStep> catalog(PlanTopic topic) => switch (topic) {
      PlanTopic.gaps => const [],
      PlanTopic.percentages => const [
          PlanStep(
              titlePt: 'O que significa 10%?',
              titleEn: 'What does 10% mean?',
              kindPt: 'Aula',
              kindEn: 'Lesson',
              minutes: 8,
              open: PlanOpen.notReady,
              inApp: false,
              ai: LessonTopic('Porcentagens: o que significa 10%', 'Percentages: what 10% means')),
          PlanStep(
              titlePt: 'Descontos e preços',
              titleEn: 'Discounts and prices',
              kindPt: 'Aula',
              kindEn: 'Lesson',
              minutes: 15,
              open: PlanOpen.discountLesson),
          PlanStep(
              titlePt: 'Calcule descontos · 5 questões',
              titleEn: 'Work out discounts · 5 questions',
              kindPt: 'Prática',
              kindEn: 'Practice',
              minutes: 5,
              open: PlanOpen.discountPractice),
          PlanStep(
              titlePt: 'Compare duas ofertas',
              titleEn: 'Compare two offers',
              kindPt: 'Aula',
              kindEn: 'Lesson',
              minutes: 12,
              open: PlanOpen.notReady,
              inApp: false,
              ai: LessonTopic('Porcentagens: comparar duas ofertas', 'Percentages: comparing two offers')),
          PlanStep(
              titlePt: 'Revisão: 5 questões',
              titleEn: 'Review: 5 questions',
              kindPt: 'Prática',
              kindEn: 'Practice',
              minutes: 10,
              open: PlanOpen.discountPractice),
        ],
      PlanTopic.water => const [
          PlanStep(
              titlePt: 'Para onde vai a água?',
              titleEn: 'Where does the water go?',
              kindPt: 'Aula',
              kindEn: 'Lesson',
              minutes: 15,
              open: PlanOpen.waterLesson),
          PlanStep(
              titlePt: 'Compare duas observações · 3 perguntas',
              titleEn: 'Compare two observations · 3 questions',
              kindPt: 'Prática',
              kindEn: 'Practice',
              minutes: 4,
              open: PlanOpen.waterPractice),
        ],
    };

/// Lessons for the areas the check-in said need help, worst first.
/// Percentages use the lesson and practice in the app; other areas get a
/// lesson the AI writes when the learner opens it.
List<PlanStep> gapSteps(List<Topic> gaps) {
  final steps = <PlanStep>[];
  var discount = false;
  for (final t in gaps) {
    if (t == Topic.percentages || t == Topic.offers) {
      if (discount) continue;
      discount = true;
      steps.addAll(catalog(PlanTopic.percentages).where((s) => s.inApp && s.open != PlanOpen.enemLink).take(2));
      continue;
    }
    final (pt, en) = switch (t) {
      Topic.fractions => ('Frações e proporção', 'Fractions and ratios'),
      Topic.numbers => ('Números e operações', 'Numbers and operations'),
      Topic.algebra => ('Álgebra e equações', 'Algebra and equations'),
      Topic.geometry => ('Geometria e medidas', 'Geometry and measures'),
      Topic.data => ('Estatística e probabilidade', 'Statistics and probability'),
      Topic.matter => ('Ciências: matéria e energia', 'Science: matter and energy'),
      Topic.life => ('Ciências: vida e evolução', 'Science: life and evolution'),
      Topic.earth => ('Ciências: Terra e Universo', 'Science: Earth and the universe'),
      _ => ('', ''),
    };
    steps.add(PlanStep(
        titlePt: pt,
        titleEn: en,
        kindPt: 'Aula',
        kindEn: 'Lesson',
        minutes: 15,
        open: PlanOpen.notReady,
        inApp: false,
        ai: aiTopicFor(t)));
  }
  return steps;
}

const _enemStep = PlanStep(
  titlePt: 'Provas anteriores do ENEM (site do Inep)',
  titleEn: 'Past ENEM exams (INEP website)',
  kindPt: 'Prova pública',
  kindEn: 'Public exam',
  minutes: 15,
  open: PlanOpen.enemLink,
);

/// A day's session: a few steps that fit the time the learner chose.
class PlanSession {
  PlanSession(this.steps);
  final List<PlanStep> steps;
  int get minutes => steps.fold(0, (a, s) => a + s.minutes);
}

class StudyPlan {
  StudyPlan({
    required this.topic,
    required this.goal,
    required this.minutesPerDay,
    required this.daysPerWeek,
    required this.sessions,
    required this.skippedIntro,
    this.gaps = const [],
  });

  final PlanTopic topic;

  /// For a [PlanTopic.gaps] plan: the areas it covers, in order.
  final List<Topic> gaps;
  final PlanGoal goal;
  final int minutesPerDay, daysPerWeek;
  final List<PlanSession> sessions;

  /// True when the check-in showed the learner already knows the first lesson.
  final bool skippedIntro;

  int get weeks => (sessions.length / daysPerWeek).ceil();
  int done = 0;

  /// The last day (0-based) whose lesson was opened. A day can be marked done
  /// only after its lesson was opened.
  int opened = -1;
  bool get todayOpened => opened >= done;
}

/// Packs the lessons into sessions of at most [minutesPerDay]. A step longer
/// than a session gets a session of its own. Pure code, no AI.
StudyPlan buildPlan({
  required PlanTopic topic,
  required PlanGoal goal,
  required int minutesPerDay,
  required int daysPerWeek,
  List<TopicResult>? checkin,

  /// Set when restoring a saved plan, so it is rebuilt exactly as it was.
  bool? skipIntro,

  /// For [PlanTopic.gaps]: the areas that need help, worst first.
  List<Topic> gaps = const [],
}) {
  var steps = topic == PlanTopic.gaps ? gapSteps(gaps) : catalog(topic);
  var skipped = false;
  if (skipIntro != null) {
    if (skipIntro && topic == PlanTopic.percentages) {
      steps = steps.skip(1).toList();
      skipped = true;
    }
  } else if (topic == PlanTopic.percentages && checkin != null) {
    final pct = checkin.where((r) => r.topic == Topic.percentages);
    if (pct.isNotEmpty && pct.first.answered > 0 && pct.first.right == pct.first.answered) {
      steps = steps.skip(1).toList();
      skipped = true;
    }
  }
  if (goal == PlanGoal.enem && topic != PlanTopic.water) {
    steps = [...steps, _enemStep];
  }
  final sessions = <PlanSession>[];
  var current = <PlanStep>[];
  var used = 0;
  for (final s in steps) {
    if (current.isNotEmpty && used + s.minutes > minutesPerDay) {
      sessions.add(PlanSession(current));
      current = [];
      used = 0;
    }
    current.add(s);
    used += s.minutes;
  }
  if (current.isNotEmpty) sessions.add(PlanSession(current));
  return StudyPlan(
    topic: topic,
    goal: goal,
    minutesPerDay: minutesPerDay,
    daysPerWeek: daysPerWeek,
    sessions: sessions,
    skippedIntro: skipped,
    gaps: topic == PlanTopic.gaps ? gaps : const [],
  );
}

/// Areas the last check-in said need help, most wrong answers first.
List<Topic> helpTopics(List<TopicResult>? results) {
  if (results == null) return const [];
  final help = strengths(results).help.toList()
    ..sort((a, b) => (b.answered - b.right).compareTo(a.answered - a.right));
  return [for (final r in help) r.topic];
}

/// The learner's saved plan. Kept on this device across restarts (store.dart).
final ValueNotifier<StudyPlan?> myPlan = ValueNotifier<StudyPlan?>(null);

/// Last check-in results, so a new plan can skip what the learner knows.
final ValueNotifier<List<TopicResult>?> lastCheckin = ValueNotifier<List<TopicResult>?>(null);

/// Route name of a lesson opened as today's plan day; its arguments are the day.
const planDayRoute = 'plan-day';

/// Opens a plan step. With [day] set to today's day, finishing it marks the day done.
void openPlanStep(BuildContext context, PlanStep s, {int? day}) {
  final settings = day == null ? null : RouteSettings(name: planDayRoute, arguments: day);
  void push(Widget page) => pushPortal(context, page, settings: settings);
  if (s.byAi) {
    push(AiLesson(minutes: s.minutes, grade: currentGrade(), topic: s.ai!, audience: 'student'));
    return;
  }
  switch (s.open) {
    case PlanOpen.discountLesson:
      push(const DiscountLesson());
    case PlanOpen.waterLesson:
      push(const WaterLesson());
    case PlanOpen.discountPractice:
      push(
          PracticeQuestionScreen(
            questions: discountSet(5),
            titlePt: 'Meu plano · prática',
            titleEn: 'My plan · practice',
            subtitlePt: 'Descontos e preços',
            subtitleEn: 'Discounts and prices',
          ));
    case PlanOpen.waterPractice:
      push(
          PracticeQuestionScreen(
            questions: waterQuestions,
            titlePt: 'Meu plano · prática',
            titleEn: 'My plan · practice',
            subtitlePt: 'Para onde vai a água?',
            subtitleEn: 'Where does the water go?',
          ));
    case PlanOpen.enemLink:
      copyLink(context, enemUrl);
    case PlanOpen.notReady:
      portalNote(context, 'Esta aula ainda não está no app. Siga para a próxima etapa.',
          'This lesson is not in the app yet. Move on to the next step.');
  }
}

/// "Finish": a lesson or practice opened as today's plan day marks that day
/// done, then the student goes back to the main page.
void finishLesson(BuildContext context) {
  final route = ModalRoute.of(context)?.settings;
  final plan = myPlan.value;
  if (route?.name == planDayRoute && plan != null && route!.arguments == plan.done &&
      plan.done < plan.sessions.length) {
    plan.done++;
    myPlan.value = null; // save it
    myPlan.value = plan;
  }
  goHome(context);
}

class PlanMaker extends StatefulWidget {
  const PlanMaker({super.key});

  @override
  State<PlanMaker> createState() => _PlanMakerState();
}

class _PlanMakerState extends State<PlanMaker> {
  late PlanTopic topic = helpTopics(lastCheckin.value).isNotEmpty ? PlanTopic.gaps : PlanTopic.percentages;
  PlanGoal goal = PlanGoal.school;
  int minutes = 15;
  int days = 3;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final checkin = lastCheckin.value;
    final gaps = helpTopics(checkin);
    final ai = lessonServer.isNotEmpty;
    return PortalPage(
      gap: 13,
      actions: [
        PButton(context.tr('Montar meu plano', 'Build my plan'),
            key: const Key('plan-build'),
            icon: Ic.arrow,
            onTap: () => pushPortal(
                context,
                PlanView(
                    plan: buildPlan(
                  topic: topic,
                  goal: goal,
                  minutesPerDay: minutes,
                  daysPerWeek: days,
                  checkin: checkin,
                  gaps: gaps,
                )))),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('MEU PLANO · 01 / 02', 'MY PLAN · 01 / 02'),
          title: context.tr('Monte seu plano de estudo', 'Build your study plan'),
          subtitle: context.tr('Você escolhe o tema, o tempo e os dias. O app organiza as aulas.',
              'You choose the topic, the time and the days. The app puts the lessons in order.'),
        ),
        Gap(9, [
          SectionTitle(context.tr('O que você quer estudar?', 'What do you want to study?')),
          ChipRow<PlanTopic>(
            gap: 6,
            options: [
              for (final t in PlanTopic.values)
                if (t != PlanTopic.gaps || gaps.isNotEmpty) t
            ],
            value: topic,
            label: (t) => switch (t) {
              PlanTopic.gaps => context.tr('Onde preciso de ajuda', 'Where I need help'),
              PlanTopic.percentages => context.tr('Matemática · Porcentagens', 'Math · Percentages'),
              PlanTopic.water => context.tr('Ciências · Água', 'Science · Water'),
            },
            onChanged: (v) => setState(() => topic = v),
          ),
          SectionTitle(context.tr('Para quê?', 'What for?')),
          ChipRow<PlanGoal>(
            gap: 6,
            options: PlanGoal.values,
            value: goal,
            label: (g) => switch (g) {
              PlanGoal.school => context.tr('Prova da escola', 'School test'),
              PlanGoal.enem => 'ENEM',
              PlanGoal.own => context.tr('Aprender por conta', 'Learn on my own'),
            },
            onChanged: (v) => setState(() => goal = v),
          ),
          SectionTitle(context.tr('Quanto tempo por dia?', 'How much time a day?')),
          ChipRow<int>(
            gap: 6,
            options: const [10, 15, 20, 30],
            value: minutes,
            label: (v) => '$v min',
            onChanged: (v) => setState(() => minutes = v),
          ),
          SectionTitle(context.tr('Quantos dias por semana?', 'How many days a week?')),
          ChipRow<int>(
            gap: 6,
            options: const [2, 3, 5],
            value: days,
            label: (v) => context.tr('$v dias', '$v days'),
            onChanged: (v) => setState(() => days = v),
          ),
        ]),
        if (topic == PlanTopic.gaps)
          Note(
              context.tr(
                  'Começa pelo que seu ponto de partida mostrou: ${gaps.map((t) => topicName(context, t)).join(', ')}.',
                  'Starts with what your starting point showed: ${gaps.map((t) => topicName(context, t)).join(', ')}.'),
              key: const Key('plan-gaps-note'),
              icon: Ic.check,
              small: true)
        else if (checkin != null && topic == PlanTopic.percentages)
          Note(
              context.tr('Seu ponto de partida entra no plano.', 'Your starting point is used in the plan.'),
              icon: Ic.check,
              small: true)
        else
          Tap(
            label: context.tr('Descobrir meu ponto de partida antes', 'Find my starting point first'),
            onTap: () => pushPortal(context, const CheckinStart()),
            child: Text(
                context.tr('Quer pular o que já sabe? Descubra seu ponto de partida antes.',
                    'Want to skip what you already know? Find your starting point first.'),
                style: ts(11, 15, b, p.accentText).copyWith(
                    decoration: TextDecoration.underline, decorationColor: p.accentText)),
          ),
        Note(
            ai
                ? context.tr(
                    'O app monta o calendário, que fica só neste aparelho. Aulas que o app ainda não tem são escritas pela IA quando você abre o dia. Só o tema, a série e o tempo são enviados.',
                    'The app builds the calendar, which stays on this phone. Lessons the app doesn\'t have yet are written by the AI when you open that day. Only the topic, grade and time are sent.')
                : context.tr('Seu plano é feito com as aulas deste app, sem IA. Fica salvo só neste aparelho.',
                    'Your plan is made from the lessons in this app, not by AI. It is saved only on this phone.'),
            key: const Key('plan-note'),
            icon: Ic.lock,
            small: true),
      ],
    );
  }
}

/// The plan's name, as shown on the plan and the trail.
String planTitle(BuildContext context, StudyPlan plan) => switch (plan.topic) {
      PlanTopic.gaps => context.tr('Onde preciso de ajuda', 'Where I need help'),
      PlanTopic.percentages => context.tr('Porcentagens', 'Percentages'),
      PlanTopic.water => context.tr('Água e evaporação', 'Water and evaporation'),
    };

class PlanView extends StatelessWidget {
  const PlanView({super.key, required this.plan, this.saved = false});
  final StudyPlan plan;
  final bool saved;

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: myPlan, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final p = context.pal;
    final total = plan.sessions.fold(0, (a, s) => a + s.minutes);
    final topic = planTitle(context, plan);
    Widget session(int i, PlanSession s) {
      final done = saved && i < plan.done;
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: cardBox(p, 13, selected: saved && i == plan.done),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: done ? p.mint : p.accentSoft, borderRadius: BorderRadius.circular(9), border: Border.all(color: p.ink, width: 2.5)),
            child: done
                ? const Fig(Ic.check, 15)
                : Text('${i + 1}', style: ts(12, 16, xb, p.accentText)),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(
                        context.tr('Semana ${i ~/ plan.daysPerWeek + 1} · Dia ${i % plan.daysPerWeek + 1}',
                            'Week ${i ~/ plan.daysPerWeek + 1} · Day ${i % plan.daysPerWeek + 1}'),
                        style: ts(13, 17, b, p.text))),
                Text('${s.minutes} min', style: ts(10, 13, b, p.accentText)),
              ]),
              const SizedBox(height: 4),
              for (final step in s.steps)
                Tap(
                  key: Key('plan-step-${step.titleEn}'),
                  label: context.tr(step.titlePt, step.titleEn),
                  // Today's lesson, once finished, marks the day done.
                  onTap: () => openPlanStep(context, step, day: saved && i == plan.done ? i : null),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                        '${context.tr(step.kindPt, step.kindEn)} · ${context.tr(step.titlePt, step.titleEn)} · ${step.minutes} min'
                        '${step.inApp ? '' : step.byAi ? context.tr(' · IA', ' · AI') : context.tr(' (em breve)', ' (coming soon)')}',
                        style: ts(11, 15, md,
                            step.inApp ? p.muted : step.byAi ? p.accentText : p.muted.withValues(alpha: 0.6))),
                  ),
                ),
            ]),
          ),
        ]),
      );
    }

    return PortalPage(
      gap: 13,
      actions: [
        if (!saved)
          PButton(context.tr('Salvar meu plano', 'Save my plan'),
              key: const Key('plan-save'),
              icon: Ic.arrow,
              onTap: () {
                myPlan.value = plan;
                portalNote(context, 'Plano salvo neste aparelho.', 'Plan saved on this device.');
                goHome(context);
              })
        else ...[
          PButton(
              plan.done >= plan.sessions.length
                  ? context.tr('Plano concluído!', 'Plan complete!')
                  : context.tr('Começar a aula do dia ${plan.done + 1}', 'Start day ${plan.done + 1}’s lesson'),
              key: const Key('plan-done'),
              icon: Ic.arrow,
              onTap: plan.done < plan.sessions.length
                  ? () => openPlanStep(context, plan.sessions[plan.done].steps.first, day: plan.done)
                  : null),
          PButton(context.tr('Fazer um plano novo', 'Make a new plan'),
              icon: Ic.routeMint,
              primary: false,
              onTap: () => Navigator.of(context)
                  .pushReplacement(MaterialPageRoute(builder: (_) => const PortalScope(child: PlanMaker())))),
        ],
      ],
      children: [
        PageIntro(
          eyebrow: saved
              ? context.tr('MEU PLANO', 'MY PLAN')
              : context.tr('MEU PLANO · 02 / 02', 'MY PLAN · 02 / 02'),
          title: topic,
          subtitle: context.tr(
              '${plan.sessions.length} dias de estudo · cerca de ${plan.weeks} semana${plan.weeks == 1 ? '' : 's'} · $total min no total',
              '${plan.sessions.length} study days · about ${plan.weeks} week${plan.weeks == 1 ? '' : 's'} · $total min in all'),
        ),
        if (saved) Segments(total: plan.sessions.length, done: plan.done),
        if (plan.skippedIntro)
          Note(
              context.tr('Você acertou porcentagens no seu ponto de partida, então o plano começa pelos descontos.',
                  'You got percentages right in your starting point, so the plan starts with discounts.'),
              icon: Ic.check,
              small: true),
        Gap(7, [for (var i = 0; i < plan.sessions.length; i++) session(i, plan.sessions[i])]),
        Note(
            lessonServer.isNotEmpty
                ? context.tr('Toque numa atividade para abrir. Aulas marcadas "IA" são escritas pela IA quando você abre; confira com seu professor. Mostre a alguém da família se quiser ajuda.',
                    'Tap an activity to open it. Lessons marked "AI" are written by the AI when you open them; check with your teacher. Show it to someone in your family if you want help.')
                : context.tr('Toque numa atividade para abrir. Montado pelo app a partir das trilhas, sem IA. Mostre a alguém da família se quiser ajuda.',
                    'Tap an activity to open it. Built by the app from the roadmaps, without AI. Show it to someone in your family if you want help.'),
            icon: Ic.infoNote,
            weight: md),
      ],
    );
  }
}
