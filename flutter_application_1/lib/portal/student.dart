// Student portal: home, set up practice, question bank, saved questions and
// practice question. Figma section "Student portal" (node 35:2).
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../assistant.dart';
import '../practice.dart' show Progress, skillNamesPt, skillNamesEn;
import '../practice_screen.dart';
import 'account.dart';
import 'ai_plan.dart' show gradeLabel, lessonServer;
import 'checkins.dart';
import 'lessons.dart';
import 'parent.dart';
import 'plan.dart';
import 'questions.dart';
import 'read_aloud.dart';
import 'share.dart';
import 'store.dart';
import 'student_ai.dart';
import 'ui.dart';

/// Questions the student saved. Starts with the two from the design.
final ValueNotifier<List<McQuestion>> savedQuestions =
    ValueNotifier<List<McQuestion>>([discountQuestion(0), mainIdeaQuestion]);

class StudentHome extends StatelessWidget {
  const StudentHome({super.key});

  // Rebuilds when a parent switches child (the practice shown is that child's)
  // and after a practice round, so the next step is up to date.
  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(
          listenable: Listenable.merge([activeKid, Progress.saved]), builder: (context, _) => _home(context));

  Widget _home(BuildContext context) {
    final p = context.pal;
    final app = AppScope.of(context);
    final focus = app.progress.weakest();
    final a = account.value;
    final kids = a?.role == Role.parent ? a!.kids : const <Kid>[];
    final kid = currentKid();
    return PortalPage(
      home: true,
      actions: [
        if (account.value?.role != Role.student)
          PButton(context.tr('Sou responsável', 'I’m a parent or caregiver'),
              key: const Key('student-parent'),
              icon: Ic.users,
              primary: false,
              onTap: () => pushPortal(context, const ParentOverview(),
                  settings: const RouteSettings(name: homeRoute))),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('PORTAL DO ESTUDANTE', 'STUDENT PORTAL'),
          title: context.tr('Seu próximo passo', 'Your next step'),
          subtitle: account.value?.role == Role.student
              ? context.tr('Oi, ${account.value!.username}! ${gradeLabel(account.value!.grade, false)} · pratique no seu ritmo.',
                  'Hi, ${account.value!.username}! ${gradeLabel(account.value!.grade, true)} · practice at your own pace.')
              : context.tr('Pratique no seu ritmo com o $brandName.',
                  'Practice at your own pace with $brandName.'),
          eagle: Ic.eagleHome,
          eagleSize: 102,
          avatar: myAvatar(102),
          heroPadding: 14,
          heroRadius: 20,
          heroGap: 9,
        ),
        if (kid != null)
          InfoCard(
            key: const Key('student-learner'),
            eyebrow: context.tr('QUEM ESTÁ ESTUDANDO', 'WHO IS STUDYING'),
            mint: true,
            children: [
              Text(
                  context.tr('${kid.name} · a prática e o plano ficam salvos só para ${kid.name}.',
                      '${kid.name} · practice and plan are saved for ${kid.name} only.'),
                  style: ts(12, 16, b, p.text)),
              if (kids.length > 1)
                ChipRow<int>(
                  key: const Key('student-kids'),
                  gap: 6,
                  options: [for (var i = 0; i < kids.length; i++) i],
                  value: activeKid.value.clamp(0, kids.length - 1),
                  label: (i) => kids[i].name,
                  onChanged: (i) => activeKid.value = i,
                ),
            ],
          ),
        Gap(7, [
          SectionTitle(context.tr('Continue aprendendo', 'Keep learning'), size: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
            decoration: comicPanel(p, fill: p.accentSoft, radius: 14, shadow: 4),
            child: Gap(7, [
              Text(context.tr('ENEM · MATEMÁTICA', 'ENEM · MATH'),
                  style: ts(10, 13, xb, p.accentText)),
              Text(context.tr('Porcentagens no ENEM', 'Percentages for ENEM'),
                  style: ts(16, 21, b, p.text)),
              Text(
                  focus == null
                      ? context.tr('5 questões, com dica antes da resposta.',
                          '5 questions, with a hint before the answer.')
                      : context.tr('Próxima prática: ${skillNamesPt[focus]!.toLowerCase()}.',
                          'Next practice: ${skillNamesEn[focus]!.toLowerCase()}.'),
                  style: ts(11, 15, md, p.muted)),
              PButton(context.tr('Praticar agora', 'Practice now'),
                  key: const Key('student-build'),
                  icon: Ic.arrow,
                  onTap: () => pushPortal(context, const PracticeStart())),
            ]),
          ),
        ]),
        Gap(12, [
          SectionTitle(context.tr('Mais jeitos de estudar', 'More ways to study'), size: 15),
          ListCard(
            key: const Key('student-checkin'),
            icon: Ic.signal,
            title: context.tr('Meu ponto de partida', 'My starting point'),
            subtitle: context.tr('Descubra por onde começar, sem nota',
                'Find where to start, without a grade'),
            onTap: () => pushPortal(context, const CheckinStart()),
          ),
          ValueListenableBuilder<StudyPlan?>(
            valueListenable: myPlan,
            builder: (context, plan, _) => ListCard(
              key: const Key('student-plan'),
              icon: Ic.route,
              title: context.tr('Meu plano de estudo', 'My study plan'),
              subtitle: plan == null
                  ? context.tr('Monte o seu: tema, tempo e dias', 'Make your own: topic, time and days')
                  : plan.done >= plan.sessions.length
                      ? context.tr('Plano concluído · monte outro', 'Plan complete · make another')
                      : context.tr('Dia ${plan.done + 1} de ${plan.sessions.length} · continue',
                          'Day ${plan.done + 1} of ${plan.sessions.length} · keep going'),
              // With a plan, it opens as the trail: one stop per day.
              onTap: () => pushPortal(context, plan == null ? const PlanMaker() : const MyTrail()),
            ),
          ),
          if (lessonServer.isNotEmpty)
            ListCard(
              key: const Key('student-ai'),
              icon: Ic.starSmall,
              iconSize: 17,
              title: context.tr('Crie sua aula com IA', 'Make a lesson with AI'),
              subtitle: context.tr('Escolha o tema e o tempo; a IA escreve com base na BNCC',
                  'Pick the topic and time; the AI writes it from the BNCC'),
              onTap: () => pushPortal(context, const StudentAiLesson()),
            ),
          if (a?.role == Role.student)
            ListCard(
              key: const Key('student-share'),
              icon: Ic.users,
              title: context.tr('Mostrar ao meu responsável', 'Share with my parent'),
              subtitle: context.tr('Um código QR com seu progresso, sem internet',
                  'A QR code with your progress, no internet needed'),
              onTap: () => pushPortal(context, const ShareWithParent()),
            ),
        ]),
        Gap(10, [
          Text(SafetyAssistant.emergencyLine, key: const Key('home-emergency'), style: ts(10, 14, md, p.muted)),
          Align(
            alignment: Alignment.centerLeft,
            child: Tap(
              key: const Key('home-delete-data'),
              label: context.tr('Apagar meus dados deste aparelho', 'Delete my data from this phone'),
              onTap: () => confirmDeleteMyData(context, app.progress),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.delete_outline, size: 18, color: p.muted),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                        context.tr('Apagar meus dados deste aparelho', 'Delete my data from this phone'),
                        style: ts(12, 16, b, p.muted).copyWith(
                            decoration: TextDecoration.underline, decorationColor: p.muted)),
                  ),
                ]),
              ),
            ),
          ),
          if (account.value?.role == Role.student) const SignOutLink(),
        ]),
      ],
    );
  }
}

enum Subject { math, portuguese, science, more }

class PracticeSetup extends StatefulWidget {
  const PracticeSetup({super.key});

  @override
  State<PracticeSetup> createState() => _PracticeSetupState();
}

class _PracticeSetupState extends State<PracticeSetup> {
  Subject subject = Subject.math;
  int count = 5;
  int level = 1;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    String subjectName(Subject s) => switch (s) {
          Subject.math => context.tr('Matemática', 'Math'),
          Subject.portuguese => context.tr('Português', 'Portuguese'),
          Subject.science => context.tr('Ciências', 'Science'),
          Subject.more => context.tr('Mais', 'More'),
        };
    final levels = [
      context.tr('Fácil', 'Easy'),
      context.tr('Intermediária', 'Medium'),
      context.tr('Desafio', 'Challenge'),
    ];
    return PortalPage(
      actions: [
        PButton(
          context.tr('Começar · $count questões', 'Start · $count questions'),
          key: const Key('setup-start'),
          icon: Ic.arrow,
          onTap: () {
            if (subject != Subject.math) {
              portalNote(context,
                  'Nesta versão, só Matemática tem questões prontas.',
                  'In this version, only Math has questions ready.');
              return;
            }
            pushPortal(
                context,
                PracticeQuestionScreen(
                  questions: discountSet(count),
                  titlePt: 'Descontos e preços',
                  titleEn: 'Discounts and prices',
                  subtitlePt: 'Prática por tema · ${['Fácil', 'Intermediária', 'Desafio'][level]}',
                  subtitleEn: 'Topic-based practice · ${['Easy', 'Medium', 'Challenge'][level]}',
                ));
          },
        ),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('01 / 03 · CONFIGURAR', '01 / 03 · SETUP'),
          title: context.tr('Monte sua prática', 'Build your practice'),
          subtitle: context.tr('Escolha o que estudar e como quer praticar.',
              'Choose what to study and how you want to practice.'),
        ),
        const Segments(total: 3, done: 1),
        Gap(11, [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: cardBox(p, 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.tr('Faixa ou ano escolar', 'Age band or grade'),
                      style: ts(10, 13, md, p.muted)),
                  const SizedBox(height: 2),
                  Text(context.tr('7º ano · Fundamental', '7th grade · Middle school'),
                      style: ts(13, 17, b, p.text)),
                ]),
              ),
              const SizedBox(width: 8),
              const Fig(Ic.right16, 16),
            ]),
          ),
          Text(
              context.tr('Disponível: 4–6 anos, 7–10, 11–13 e 14–17.',
                  'Available for ages 4–6, 7–10, 11–13 and 14–17.'),
              style: ts(10, 13, md, p.muted)),
          Gap(6, [
            SectionTitle(context.tr('Matéria', 'Subject'), size: 14),
            ChipRow<Subject>(
              options: Subject.values,
              value: subject,
              label: subjectName,
              onChanged: (v) => setState(() => subject = v),
            ),
          ]),
          Gap(6, [
            SectionTitle(context.tr('Quantas questões?', 'How many questions?'), size: 14),
            ChipRow<int>(
              options: const [3, 5, 10, 15],
              value: count,
              label: (v) => '$v',
              onChanged: (v) => setState(() => count = v),
            ),
          ]),
          Gap(6, [
            SectionTitle(context.tr('Dificuldade', 'Difficulty'), size: 14),
            ChipRow<int>(
              options: const [0, 1, 2],
              value: level,
              label: (v) => levels[v],
              onChanged: (v) => setState(() => level = v),
            ),
          ]),
          SectionTitle(context.tr('Fonte das questões', 'Question source'), size: 14),
          ListCard(
            icon: Ic.list19,
            iconSize: 19,
            tile: 36,
            radius: 14,
            copyGap: 3,
            title: context.tr('Prática por tema', 'Topic-based practice'),
            subtitle: context.tr('Selecionada · questões de porcentagem',
                'Selected · percentage questions'),
          ),
          ListCard(
            icon: Ic.book19,
            iconSize: 19,
            tile: 36,
            radius: 14,
            copyGap: 3,
            title: context.tr('Provas públicas anteriores', 'Past public exams'),
            subtitle: context.tr('Escolha prova e ano no banco de questões',
                'Pick an exam and year in the question bank'),
            onTap: () => pushPortal(context, const QuestionBank()),
          ),
        ]),
      ],
    );
  }
}

const enemUrl =
    'https://www.gov.br/inep/pt-br/areas-de-atuacao/avaliacao-e-exames-educacionais/enem/provas-e-gabaritos';

class QuestionBank extends StatefulWidget {
  const QuestionBank({super.key, this.saved = false});
  final bool saved;

  @override
  State<QuestionBank> createState() => _QuestionBankState();
}

class _QuestionBankState extends State<QuestionBank> {
  late bool saved = widget.saved;
  String exam = 'ENEM';
  int year = 2024;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<McQuestion>>(
      valueListenable: savedQuestions,
      builder: (context, list, _) => saved ? _saved(list) : _archive(list),
    );
  }

  Widget _tabs(List<McQuestion> list) => Wrap(spacing: 6, children: [
        PChip(context.tr('Provas anteriores', 'Past exams'),
            key: const Key('bank-tab-exams'),
            selected: !saved,
            onTap: () => setState(() => saved = false)),
        PChip(context.tr('Minhas questões · ${list.length}', 'My saved questions · ${list.length}'),
            key: const Key('bank-tab-saved'),
            selected: saved,
            onTap: () => setState(() => saved = true)),
      ]);

  Widget _archive(List<McQuestion> list) {
    final p = context.pal;
    final enem = exam == 'ENEM';
    return PortalPage(
      actions: [
        PButton(context.tr('Ajustar nível e usar fonte', 'Change level and use source'),
            icon: Ic.arrow,
            onTap: () => portalNote(
                context,
                'As questões de provas públicas ainda não estão no app. Use o link para ver as provas.',
                'Public exam questions are not in the app yet. Use the link to see the exams.')),
        PButton(context.tr('Ver minhas questões salvas', 'View my saved questions'),
            icon: Ic.listMint,
            primary: false,
            onTap: () => setState(() => saved = true)),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('BANCO DE QUESTÕES', 'QUESTION BANK'),
          title: context.tr('Provas públicas', 'Past public exams'),
          subtitle: context.tr('Escolha uma fonte e guarde questões para depois.',
              'Pick a source and save questions for later.'),
        ),
        _tabs(list),
        Gap(8, [
          SectionTitle(context.tr('Escolha a prova', 'Choose an exam'), size: 14),
          ChipRow<String>(
            gap: 6,
            options: const ['ENEM', 'OBMEP'],
            value: exam,
            label: (v) => v,
            onChanged: (v) => setState(() => exam = v),
          ),
          SectionTitle(context.tr('Ano da prova', 'Exam year'), size: 14),
          ChipRow<int>(
            options: const [2024, 2023, 2022, 2021],
            value: year,
            label: (v) => '$v',
            onChanged: (v) => setState(() => year = v),
          ),
        ]),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: comicPanel(p, fill: p.accentSoft, radius: 15, shadow: 4),
          child: Gap(7, [
            Text(
                enem
                    ? context.tr('FONTE PÚBLICA · INEP', 'PUBLIC SOURCE · INEP')
                    : context.tr('FONTE PÚBLICA · OBMEP', 'PUBLIC SOURCE · OBMEP'),
                style: ts(9, 12, xb, p.accentText)),
            Text('$exam $year', style: ts(19, 25, xb, p.text)),
            Text(
                enem
                    ? context.tr('Matemática e suas Tecnologias · Ensino médio',
                        'Mathematics and related technologies · High school')
                    : context.tr('Olimpíada Brasileira de Matemática das Escolas Públicas',
                        'Brazilian Math Olympiad for Public Schools'),
                style: ts(11, 15, md, p.muted)),
            if (enem)
              Tap(
                label: 'Inep',
                onTap: () => copyLink(context, enemUrl),
                child: Text(
                    context.tr('Consultar provas e gabaritos do Inep',
                        'View INEP exams and answer keys'),
                    style: ts(11, 15, b, p.accentText).copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: p.accentText)),
              ),
          ]),
        ),
        if (enem)
          Note(
              context.tr('Para o ENEM, mude o nível para Ensino médio.',
                  'To use ENEM, switch the level to High school.'),
              icon: Ic.bookWarn,
              warn: true),
        Text(
            context.tr(
                'Questões originais mantêm a fonte. Questões novas são marcadas como inspiradas, não oficiais.',
                'Original questions retain their source. New questions are labeled as inspired, not official.'),
            style: ts(11, 15, md, p.muted)),
      ],
    );
  }

  Widget _saved(List<McQuestion> list) {
    final p = context.pal;
    final n = list.length;
    return PortalPage(
      actions: [
        PButton(
          n == 2
              ? context.tr('Praticar as 2 questões', 'Practice both questions')
              : context.tr('Praticar as $n questões', 'Practice $n questions'),
          key: const Key('saved-practice'),
          icon: Ic.arrow,
          vertical: 11,
          onTap: n == 0
              ? null
              : () => pushPortal(
                  context,
                  PracticeQuestionScreen(
                    questions: List.of(list),
                    titlePt: 'Minhas questões',
                    titleEn: 'My saved questions',
                    subtitlePt: 'Questões salvas · não oficiais',
                    subtitleEn: 'Saved questions · unofficial',
                  )),
        ),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('BANCO DE QUESTÕES', 'QUESTION BANK'),
          title: context.tr('Minhas questões', 'My saved questions'),
          subtitle: context.tr('Revise suas questões favoritas ou monte uma nova rodada.',
              'Review your saved questions or build another practice set.'),
        ),
        _tabs(list),
        Gap(8, [
          SectionTitle(n == 1
              ? context.tr('1 questão salva', '1 saved question')
              : context.tr('$n questões salvas', '$n saved questions')),
          for (final q in list)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: cardBox(p, 13),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(context.tr(q.eyebrowPt, q.eyebrowEn),
                        style: ts(9, 12, xb, p.accentText)),
                    const SizedBox(height: 3),
                    Text(context.tr(q.savedTitlePt, q.savedTitleEn),
                        style: ts(13, 17, b, p.text)),
                    const SizedBox(height: 3),
                    Text(context.tr(q.savedSubPt, q.savedSubEn),
                        style: ts(11, 15, md, p.muted)),
                  ]),
                ),
                const SizedBox(width: 8),
                Tap(
                  label: context.tr('Remover do banco', 'Remove from bank'),
                  onTap: () => savedQuestions.value =
                      savedQuestions.value.where((x) => x != q).toList(),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                        color: p.accentSoft, borderRadius: BorderRadius.circular(8), border: Border.all(color: p.ink, width: 2.5)),
                    child: const Fig(Ic.bookmark, 17),
                  ),
                ),
              ]),
            ),
        ]),
        Text(
            context.tr('A fonte aparece em cada questão, inclusive ao praticar de novo.',
                'Each question keeps its source label when you practice again.'),
            style: ts(11, 15, md, p.muted)),
      ],
    );
  }
}

/// One multiple-choice question at a time, with a hint and a code check.
class PracticeQuestionScreen extends StatefulWidget {
  const PracticeQuestionScreen({
    super.key,
    required this.questions,
    required this.titlePt,
    required this.titleEn,
    required this.subtitlePt,
    required this.subtitleEn,
  });

  final List<McQuestion> questions;
  final String titlePt, titleEn, subtitlePt, subtitleEn;

  @override
  State<PracticeQuestionScreen> createState() => _PracticeQuestionScreenState();
}

class _PracticeQuestionScreenState extends State<PracticeQuestionScreen> {
  int index = 0;
  int? choice;
  bool checked = false;
  int right = 0;

  McQuestion get q => widget.questions[index];
  int get total => widget.questions.length;
  String two(int n) => n.toString().padLeft(2, '0');

  void _check() {
    if (choice == null) {
      portalNote(context, 'Escolha uma resposta primeiro.', 'Pick an answer first.');
      return;
    }
    setState(() {
      checked = true;
      if (q.isRight(choice!)) right++;
    });
  }

  void _next() {
    if (index + 1 < total) {
      setState(() {
        index++;
        choice = null;
        checked = false;
      });
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => PortalScope(
        child: Builder(
          builder: (context) => AlertDialog(
            title: Text(context.tr('Rodada concluída', 'Round complete')),
            content: Text(context.tr('Você acertou $right de $total.',
                'You got $right of $total right.')),
            actions: [
              TextButton(
                key: const Key('question-home'),
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  finishLesson(this.context);
                },
                child: Text(context.tr('Voltar ao início', 'Back to home')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final options = context.en ? (q.optionsEn ?? q.options) : q.options;
    final ok = checked && q.isRight(choice!);
    return PortalPage(
      actions: [
        PButton(
          checked
              ? (index + 1 < total
                  ? context.tr('Próxima questão', 'Next question')
                  : context.tr('Ver resultado', 'See result'))
              : context.tr('Conferir resposta', 'Check answer'),
          key: const Key('question-check'),
          icon: Ic.arrow,
          onTap: checked ? _next : _check,
        ),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr(q.eyebrowPt, q.eyebrowEn),
          title: context.tr(widget.titlePt, widget.titleEn),
          subtitle: context.tr(widget.subtitlePt, widget.subtitleEn),
        ),
        Gap(8, [
          Row(children: [
            Expanded(
                child: Text(
                    context.tr('Questão ${index + 1} de $total',
                        'Question ${index + 1} of $total'),
                    style: ts(13, 17, b, p.accentText))),
            Text('${two(index + 1)} / ${two(total)}', style: ts(11, 15, b, p.accentText)),
          ]),
          Segments(total: total, done: index + 1, gap: total > 10 ? 2 : 4),
        ]),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: comicPanel(p, fill: p.accentSoft, radius: 16, shadow: 4),
          child: Gap(7, [
            Text(context.tr('QUESTÃO DE PRÁTICA · NÃO OFICIAL', 'PRACTICE QUESTION · NOT OFFICIAL'),
                style: ts(9, 12, xb, p.accentText)),
            Text(context.tr(q.leadPt, q.leadEn), style: ts(19, 25, xb, p.text)),
            Text(context.tr(q.askPt, q.askEn), style: ts(13, 17, md, p.text)),
            ReadAloud(
                readOptions(context, '${context.tr(q.leadPt, q.leadEn)} ${context.tr(q.askPt, q.askEn)}',
                    options),
                key: const Key('read-question'),
                label: context.tr('Ouvir pergunta e respostas', 'Listen to question and answers')),
          ]),
        ),
        Gap(6, [
          for (var i = 0; i < options.length; i++)
            RadioCard(
              key: Key('choice-$i'),
              title: options[i],
              size: 14,
              radius: 11,
              gap: 8,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              selected: choice == i,
              onTap: checked ? () {} : () => setState(() => choice = i),
            ),
        ]),
        if (!checked)
          Note(context.tr(q.hintPt, q.hintEn), icon: Ic.starSmall)
        else ...[
          Note(
            key: const Key('question-feedback'),
            ok
                ? context.tr('Isso! ${q.whyPt}', 'That’s it! ${q.whyEn}')
                : context.tr('Ainda não. ${q.whyPt} A resposta é ${options[q.answer]}.',
                    'Not yet. ${q.whyEn} The answer is ${options[q.answer]}.'),
            icon: ok ? Ic.check : Ic.bookWarn,
            warn: !ok,
          ),
          ReadAloud(
              ok
                  ? context.tr('Isso! ${q.whyPt}', 'That’s it! ${q.whyEn}')
                  : context.tr('Ainda não. ${q.whyPt} A resposta é ${options[q.answer]}.',
                      'Not yet. ${q.whyEn} The answer is ${options[q.answer]}.'),
              key: const Key('read-answer'),
              label: context.tr('Ouvir a resposta', 'Listen to the answer')),
        ],
      ],
    );
  }
}
