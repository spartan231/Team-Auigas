import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'portal/ui.dart';
import 'practice.dart';
import 'voice.dart';
import 'portal/account.dart' show account, currentGrade, currentKid;
import 'portal/ai_plan.dart' show gradeLabel;
import 'portal/plan.dart' show finishLesson;
import 'portal/read_aloud.dart';

/// English on or off for the whole app. Shared with the portal's PT/EN
/// switch, so the safety chat follows the portal's choice.
ValueNotifier<bool> get englishCaptions => portalEnglish;

/// App bar button that turns the English captions on or off.
class CaptionToggle extends StatelessWidget {
  const CaptionToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final on = Captions.of(context);
    return TextButton(
      key: const Key('captions'),
      onPressed: () => englishCaptions.value = !on,
      child: Text(on ? 'EN: on' : 'EN: off'),
    );
  }
}

/// Shared caption switch: Portuguese always, English line underneath when on.
class Captions extends InheritedWidget {
  const Captions({super.key, required this.english, required super.child});
  final bool english;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Captions>()?.english ?? false;

  @override
  bool updateShouldNotify(Captions old) => old.english != english;
}

/// Portuguese text with an optional English caption below it.
class Bi extends StatelessWidget {
  const Bi(this.pt, this.en, {super.key, this.style});
  final String pt;
  final String en;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final showEn = Captions.of(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(pt, style: style),
        if (showEn)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(en,
                style: TextStyle(
                    fontSize: 13, fontStyle: FontStyle.italic, color: muted)),
          ),
      ],
    );
  }
}

/// Opens [page] inside the portal look and waits until it closes.
Future<void> _push(BuildContext context, Widget page) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => PortalScope(child: page)));

/// Start page: fictional profile, what the practice is, honest labels.
/// Progress, voice and the question maker come from [AppScope].
class PracticeStart extends StatefulWidget {
  const PracticeStart({super.key});

  @override
  State<PracticeStart> createState() => _PracticeStartState();
}

class _PracticeStartState extends State<PracticeStart> {
  Future<void> _open(Widget page) async {
    await _push(context, page);
    if (mounted) setState(() {}); // refresh focus and progress button
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final app = AppScope.of(context);
    final progress = app.progress;
    final focus = progress.weakest();
    return PortalPage(
      actions: [
        PButton(context.tr('Começar', 'Start'),
            key: const Key('start-practice'),
            icon: Ic.arrow,
            onTap: () => _open(PracticeSession(
                  progress: progress,
                  voice: app.voice,
                  questions: (app.maker ?? QuestionMaker()).session(focus: focus),
                ))),
        if (progress.sessions.isNotEmpty)
          PButton(context.tr('Ver meu progresso', 'See my progress'),
              key: const Key('see-progress'),
              icon: Ic.trend,
              primary: false,
              onTap: () => _open(ProgressScreen(progress: progress))),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('ENEM · PORCENTAGEM', 'ENEM · PERCENTAGES'),
          title: context.tr('5 questões de hoje', 'Today’s 5 questions'),
          subtitle: context.tr(
              'No estilo do ENEM. Errou? Primeiro vem uma dica. A resposta só aparece depois.',
              'ENEM style. Wrong? You get a hint first. The answer only comes after.'),
          eagle: Ic.eagleCheckin,
          eagleSize: 87,
        ),
        if (learnerName() case final name?)
          Container(
            key: const Key('practice-learner'),
            padding: const EdgeInsets.all(11),
            decoration: cardBox(p, 13),
            child: Row(children: [
              Container(
                width: 35,
                height: 35,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.mint, borderRadius: BorderRadius.circular(11), border: Border.all(color: p.ink, width: 2.5)),
                child: Text(name.characters.first.toUpperCase(), style: ts(15, 20, xb, p.mintText)),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$name · ${gradeLabel(currentGrade(), context.en)}', style: ts(13, 17, b, p.text)),
                  const SizedBox(height: 2),
                  Text(context.tr('Praticando agora', 'Practicing now'), style: ts(11, 15, md, p.muted)),
                ]),
              ),
            ]),
          ),
        if (focus != null)
          Note(
              context.tr('Vamos reforçar: ${skillNamesPt[focus]}.',
                  'Extra practice on: ${skillNamesEn[focus]}.'),
              icon: Ic.starSmall),
        const _Notes(),
      ],
    );
  }
}

class _Notes extends StatelessWidget {
  const _Notes();

  @override
  Widget build(BuildContext context) => Gap(7, [
        Note(
            context.tr(
                'As questões são criadas pelo app a partir de modelos da equipe, no estilo do ENEM. Não são questões oficiais do INEP. As respostas são calculadas pelo app. Ainda não revisado por um professor.',
                'Questions are built by the app from team templates, in ENEM style. They are not official INEP questions. Answers are calculated by the app. Not yet reviewed by a teacher.'),
            icon: Ic.infoNote,
            small: true,
            weight: md),
        Note(
            context.tr(
                'Funciona sem internet depois de aberto. A voz pode precisar de internet. O progresso fica salvo só neste aparelho, sem nome. Nada é enviado.',
                'Works offline once open. Voice may need internet. Progress is saved on this device only, with no name. Nothing is sent.'),
            icon: Ic.lock,
            small: true,
            weight: md),
      ]);
}

class PracticeSession extends StatefulWidget {
  const PracticeSession(
      {super.key, required this.progress, required this.questions, this.voice});

  final Progress progress;
  final List<Question> questions;
  final VoiceService? voice;

  @override
  State<PracticeSession> createState() => _PracticeSessionState();
}

enum _Stage { asking, hinted, done }

class _PracticeSessionState extends State<PracticeSession> {
  final _answers = <Answered>[];
  int _index = 0;
  _Stage _stage = _Stage.asking;
  Outcome? _outcome;

  /// The picked choice; cleared after a wrong first try.
  int? _choice;

  /// Choices already tried and wrong on this question.
  final _tried = <int>{};

  Question get _q => widget.questions[_index];

  void _submit() {
    if (_stage == _Stage.done) return;
    final choice = _choice;
    if (choice == null) {
      _snack('Escolha uma resposta primeiro.', 'Pick an answer first.');
      return;
    }
    final right = choice == _q.answerIndex;
    setState(() {
      if (right) {
        _outcome = _stage == _Stage.asking ? Outcome.firstTry : Outcome.withHint;
        _stage = _Stage.done;
      } else if (_stage == _Stage.asking) {
        _stage = _Stage.hinted;
        _tried.add(choice);
        _choice = null;
      } else {
        _outcome = Outcome.notYet;
        _stage = _Stage.done;
      }
    });
  }

  void _next() {
    _answers.add(Answered(_q, _outcome!));
    if (_index == widget.questions.length - 1) {
      widget.progress.sessions.add(List.of(_answers));
      widget.progress.changed();
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        settings: ModalRoute.of(context)?.settings, // keeps "today's plan day"
        builder: (_) => PortalScope(
            child: ProgressScreen(progress: widget.progress, justFinished: true)),
      ));
      return;
    }
    setState(() {
      _index++;
      _stage = _Stage.asking;
      _outcome = null;
      _choice = null;
      _tried.clear();
    });
  }

  Future<void> _flag() async {
    final reasons = [
      (context.tr('Está confusa', 'It is confusing'), 'Está confusa'),
      (context.tr('A resposta parece errada', 'The answer looks wrong'), 'A resposta parece errada'),
      (context.tr('Outro problema', 'Another problem'), 'Outro problema'),
    ];
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(context.tr('O que houve com esta questão?', 'What is wrong with this question?')),
        children: [
          for (final r in reasons)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, r.$2),
              child: Text(r.$1),
            ),
        ],
      ),
    );
    if (reason == null || !mounted) return;
    widget.progress.flags.add(Flag(_q, reason));
    widget.progress.changed();
    _snack('Obrigado! A equipe vai revisar esta questão.',
        'Thank you! The team will review this question.');
  }

  void _snack(String pt, String en) => portalNote(context, pt, en);

  @override
  void dispose() {
    widget.voice?.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final total = widget.questions.length;
    final done = _stage == _Stage.done;
    final last = _index == total - 1;
    return PortalPage(
      darkBack: true,
      actions: [
        if (!done)
          PButton(context.tr('Conferir', 'Check'),
              key: const Key('check'), icon: Ic.arrow, onTap: _submit)
        else
          PButton(
              last
                  ? context.tr('Ver resultado', 'See result')
                  : context.tr('Próxima', 'Next'),
              key: const Key('next'),
              icon: Ic.arrow,
              onTap: _next),
      ],
      children: [
        Gap(8, [
          Row(children: [
            Expanded(
              child: Text(
                  context.tr('QUESTÃO ${_index + 1} DE $total', 'QUESTION ${_index + 1} OF $total'),
                  style: ts(10, 13, xb, p.accentText)),
            ),
            IconButton(
              tooltip: 'Marcar problema',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.flag_outlined, color: p.muted, size: 20),
              onPressed: _flag,
            ),
          ]),
          Segments(total: total, done: _index + 1),
        ]),
        Gap(6, [
          Text(context.tr(skillNamesPt[_q.skill]!, skillNamesEn[_q.skill]!),
              style: ts(12, 16, b, p.accentText)),
          Text(context.tr(_q.pt, _q.en), style: ts(18, 25, b, p.text)),
          ReadAloud(
              readOptions(context, context.tr(_q.pt, _q.en), [for (final o in _q.options) _q.label(o)]),
              key: const Key('read-question'),
              label: context.tr('Ouvir pergunta e respostas', 'Listen to question and answers')),
        ]),
        Gap(6, [
          for (var i = 0; i < _q.options.length; i++)
            RadioCard(
              key: Key('option-$i'),
              title: _q.label(_q.options[i]),
              // After a wrong try, that choice is marked and can't be picked again.
              subtitle: _tried.contains(i) ? context.tr('Não é essa', 'Not this one') : null,
              selected: done ? i == _q.answerIndex : _choice == i,
              onTap: done || _tried.contains(i) ? () {} : () => setState(() => _choice = i),
            ),
        ]),
        if (_stage == _Stage.hinted) ...[
          Note(context.tr('Quase! Dica: ${_q.hintPt}', 'Almost! Hint: ${_q.hintEn}'),
              icon: Ic.info, warn: true),
          ReadAloud(context.tr('Quase! Dica: ${_q.hintPt}', 'Almost! Hint: ${_q.hintEn}'),
              label: context.tr('Ouvir a dica', 'Listen to the hint')),
        ],
        if (done)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: _outcome == Outcome.notYet ? p.warn : p.mint,
                borderRadius: BorderRadius.circular(13)),
            child: Text(
              _outcome == Outcome.notYet
                  ? context.tr('Ainda não. A resposta é ${_q.answerLabel}.\n${_q.solutionPt}',
                      'Not yet. The answer is ${_q.answerLabel}.\n${_q.solutionEn}')
                  : context.tr('Certo! ${_q.answerLabel}.\n${_q.solutionPt}',
                      'Right! ${_q.answerLabel}.\n${_q.solutionEn}'),
              style: ts(13, 19, sb, _outcome == Outcome.notYet ? p.warnText : p.mintText),
            ),
          ),
        if (done)
          ReadAloud(
              _outcome == Outcome.notYet
                  ? context.tr('Ainda não. A resposta é ${_q.answerLabel}. ${_q.solutionPt}',
                      'Not yet. The answer is ${_q.answerLabel}. ${_q.solutionEn}')
                  : context.tr('Certo! ${_q.answerLabel}. ${_q.solutionPt}',
                      'Right! ${_q.answerLabel}. ${_q.solutionEn}'),
              key: const Key('read-answer'),
              label: context.tr('Ouvir a resposta', 'Listen to the answer')),
      ],
    );
  }
}

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, required this.progress, this.justFinished = false});

  final Progress progress;
  final bool justFinished;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final last = progress.sessions.last;
    final right = last.where((a) => a.outcome != Outcome.notYet).length;
    final weak = progress.weakest();
    return PortalPage(
      actions: [
        if (justFinished) ...[
          PButton(context.tr('Terminar · voltar ao início', 'Finish · back to home'),
              key: const Key('practice-home'), icon: Ic.arrow, onTap: () => finishLesson(context)),
          PButton(context.tr('Praticar de novo', 'Practice again'),
              icon: Ic.arrow, primary: false, onTap: () => Navigator.of(context).pop()),
        ],
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('MEU PROGRESSO', 'MY PROGRESS'),
          title: context.tr('Você acertou $right de ${last.length}.', 'You got $right of ${last.length}.'),
          subtitle: context.tr('${progress.stars(last)} estrelas nesta rodada',
              '${progress.stars(last)} stars this round'),
          eagle: Ic.eagleHome,
          eagleSize: 80,
        ),
        Gap(7, [
          for (final a in last)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: cardBox(p, 12),
              child: Row(children: [
                Icon(
                  switch (a.outcome) {
                    Outcome.firstTry => Icons.check_circle,
                    Outcome.withHint => Icons.lightbulb,
                    Outcome.notYet => Icons.replay,
                  },
                  size: 20,
                  color: a.outcome == Outcome.notYet ? p.warnText : p.mintText,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(context.tr(skillNamesPt[a.question.skill]!, skillNamesEn[a.question.skill]!),
                      style: ts(13, 17, b, p.text)),
                ),
                Text(
                    switch (a.outcome) {
                      Outcome.firstTry => context.tr('De primeira', 'First try'),
                      Outcome.withHint => context.tr('Com dica', 'With a hint'),
                      Outcome.notYet => context.tr('Praticar de novo', 'Practice again'),
                    },
                    style: ts(11, 15, md, p.muted)),
              ]),
            ),
        ]),
        if (weak != null)
          Note(
              context.tr('Próximo passo: praticar ${skillNamesPt[weak]!.toLowerCase()}.',
                  'Next step: practice ${skillNamesEn[weak]!.toLowerCase()}.'),
              icon: Ic.starSmall),
        if (progress.sessions.length > 1)
          Gap(4, [
            SectionTitle(context.tr('Suas rodadas', 'Your rounds'), size: 14),
            for (var i = 0; i < progress.sessions.length; i++)
              Text(
                  context.tr(
                      'Rodada ${i + 1}: ${_right(progress.sessions[i])} de ${progress.sessions[i].length}',
                      'Round ${i + 1}: ${_right(progress.sessions[i])} of ${progress.sessions[i].length}'),
                  style: ts(12, 17, md, p.muted)),
          ]),
        if (progress.flags.isNotEmpty)
          Text(
              context.tr('Questões marcadas para revisão: ${progress.flags.length}',
                  'Questions flagged for review: ${progress.flags.length}'),
              style: ts(12, 17, md, p.muted)),
        _Badges(progress: progress),
      ],
    );
  }
}

int _right(List<Answered> round) => round.where((a) => a.outcome != Outcome.notYet).length;

/// Earned badges first, then the next ones to get with how many are left.
class _Badges extends StatelessWidget {
  const _Badges({required this.progress});
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final badges = badgesFor(progress);
    final earned = badges.where((x) => x.earned).toList();
    final next = badges.where((x) => !x.earned).toList()
      ..sort((x, y) => x.left.compareTo(y.left));
    return Gap(8, [
      SectionTitle(
          context.tr('Conquistas: ${earned.length} de ${badges.length}',
              'Badges: ${earned.length} of ${badges.length}'),
          size: 14),
      if (earned.isNotEmpty)
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final e in earned)
            Container(
              key: Key('badge-${e.id}'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(99), border: Border.all(color: p.ink, width: 2.5)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.emoji_events, size: 15, color: p.accentText),
                const SizedBox(width: 5),
                Text(context.tr(e.pt, e.en), style: ts(11, 15, b, p.accentText)),
              ]),
            ),
        ]),
      for (final n in next.take(2))
        Container(
          padding: const EdgeInsets.all(10),
          decoration: cardBox(p, 12),
          child: Row(children: [
            Icon(Icons.lock_outline, size: 18, color: p.muted),
            const SizedBox(width: 9),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr(n.pt, n.en), style: ts(12, 16, b, p.text)),
                Text(
                    n.goal > 1
                        ? context.tr('${n.howPt} Faltam ${n.left}.', '${n.howEn} ${n.left} to go.')
                        : context.tr(n.howPt, n.howEn),
                    style: ts(11, 15, md, p.muted)),
              ]),
            ),
          ]),
        ),
      Text(
          context.tr('Suas conquistas ficam só neste aparelho. Ninguém mais vê, e não há ranking.',
              'Your badges stay on this phone. No one else sees them, and there is no ranking.'),
          style: ts(10, 14, md, p.muted)),
    ]);
  }
}


/// Who is practicing: the active child on a parent's phone, or the student.
/// Null when no one is signed in (then no card is shown).
String? learnerName() => currentKid()?.name ?? account.value?.username;
