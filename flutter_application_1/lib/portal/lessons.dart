// Learning roadmaps, the learner's trail (from their study plan) and two lessons. Figma section
// "Student lessons & roadmaps" (node 35:2784).
import 'package:material_ui/material_ui.dart';

import 'account.dart';
import 'ai_plan.dart';
import 'checkins.dart';
import 'plan.dart';
import 'questions.dart';
import 'read_aloud.dart';
import 'student.dart';
import 'ui.dart';

class RoadmapsScreen extends StatelessWidget {
  const RoadmapsScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([myPlan, activeKid]), builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final p = context.pal;
    final plan = myPlan.value;
    final days = plan?.sessions.length ?? 0;
    final next = plan != null && plan.done < days ? plan.sessions[plan.done].steps.first : null;
    return PortalPage(
      darkBack: true,
      gap: 13,
      actions: [
        PButton(context.tr('Abrir minha trilha', 'Open my trail'),
            key: const Key('roadmaps-continue'),
            icon: Ic.arrow,
            vertical: 11,
            onTap: () => pushPortal(context, const MyTrail())),
        PButton(context.tr('Descobrir meu ponto de partida', 'Find my starting point'),
            icon: Ic.signalMint,
            primary: false,
            vertical: 11,
            onTap: () => pushPortal(context, const CheckinStart())),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('TRILHAS DE ESTUDO', 'LEARNING ROADMAPS'),
          title: context.tr('O que você quer aprender?', 'What would you like to learn?'),
          subtitle: context.tr('Siga uma sequência curta e veja o que vem depois.',
              'Follow a short sequence and see what comes next.'),
          eagle: Ic.eagleRoadmap,
          eagleSize: 92,
          titleSize: 26,
        ),
        LevelRow(
          label: context.tr('Seu nível', 'Your level'),
          value: gradeLabel(currentGrade(), context.en),
        ),
        Gap(7, [
          SectionTitle(context.tr('Sua trilha', 'Your trail')),
          ListCard(
            key: const Key('roadmap-math'),
            icon: Ic.math,
            title: context.tr('Minha trilha', 'My trail'),
            subtitle: plan == null
                ? context.tr('Monte um plano e ele vira sua trilha', 'Build a plan and it becomes your trail')
                : context.tr('${planTitle(context, plan)} · ${plan.done.clamp(0, days)} de $days dias',
                    '${planTitle(context, plan)} · ${plan.done.clamp(0, days)} of $days days'),
            onTap: () => pushPortal(context, const MyTrail()),
          ),
        ]),
        Gap(7, [
          SectionTitle(context.tr('Outras matérias', 'Other subjects')),
          ListCard(
            icon: Ic.science,
            tileColor: p.mint,
            title: context.tr('Ciências', 'Science'),
            subtitle: context.tr('Para onde vai a água? · 15 min', 'Where does the water go? · 15 min'),
            onTap: () => pushPortal(context, const WaterLesson()),
          ),
          ListCard(
            icon: Ic.bookRoadmap,
            tileColor: p.warn,
            title: context.tr('Português', 'Portuguese'),
            subtitle: context.tr('Ideia principal e evidências · 3 aulas',
                'Main idea and evidence · 3 lessons'),
            onTap: () => portalNote(context, 'As aulas de Português ainda não estão prontas.',
                'The Portuguese lessons are not built yet.'),
          ),
        ]),
        InfoCard(
          eyebrow: context.tr('SUA PRÓXIMA AULA', 'YOUR NEXT LESSON'),
          children: [
            Text(
                next != null
                    ? context.tr('${next.titlePt} · ${next.minutes} min', '${next.titleEn} · ${next.minutes} min')
                    : plan == null
                        ? context.tr('Descubra seu ponto de partida e monte um plano.',
                            'Find your starting point and build a plan.')
                        : context.tr('Plano concluído! Monte outro.', 'Plan complete! Build another one.'),
                key: const Key('roadmaps-next'),
                style: ts(13, 17, b, p.text)),
          ],
        ),
      ],
    );
  }
}

enum StopState { done, current, locked }

class TrailStop {
  const TrailStop(this.title, this.sub, this.state, {this.onTap});
  final String title, sub;
  final StopState state;
  final VoidCallback? onTap;
}

/// Lessons drawn as a winding trail: stops zig-zag down the screen, joined
/// by a road. The walked part is solid; the road ahead is dashed.
class Trail extends StatelessWidget {
  const Trail({super.key, required this.stops});
  final List<TrailStop> stops;

  static const rowH = 112.0, node = 56.0;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      Offset at(int i) => Offset(i.isEven ? w * 0.22 : w * 0.78, rowH * i + rowH / 2);
      final walked = stops.indexWhere((s) => s.state != StopState.done);
      return SizedBox(
        height: rowH * stops.length,
        child: Stack(children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _TrailPainter(
                points: [for (var i = 0; i < stops.length; i++) at(i)],
                walked: walked < 0 ? stops.length - 1 : walked,
                road: p.mint,
                done: p.accent,
                ahead: p.muted.withValues(alpha: 0.45),
              ),
            ),
          ),
          for (var i = 0; i < stops.length; i++) ...[
            Positioned(
              left: at(i).dx - node / 2,
              top: at(i).dy - node / 2,
              child: _StopNode(i, stops[i]),
            ),
            Positioned(
              left: i.isEven ? at(i).dx + node / 2 + 10 : 0,
              right: i.isEven ? 0 : w - at(i).dx + node / 2 + 10,
              top: at(i).dy - 30,
              child: Tap(
                label: stops[i].title,
                onTap: stops[i].onTap,
                child: Column(
                  crossAxisAlignment: i.isEven ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                  children: [
                    if (stops[i].state == StopState.current)
                      Container(
                        margin: const EdgeInsets.only(bottom: 3),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                            color: p.comic.pick,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: p.ink, width: 2)),
                        child: Text(context.tr('VOCÊ ESTÁ AQUI', 'YOU ARE HERE'),
                            style: ts(8, 11, xb, const Color(0xFF16130F))),
                      ),
                    Text(stops[i].title,
                        textAlign: i.isEven ? TextAlign.start : TextAlign.end,
                        style: ts(13, 17, xb,
                            stops[i].state == StopState.locked ? p.muted : p.text)),
                    const SizedBox(height: 2),
                    Text(stops[i].sub,
                        textAlign: i.isEven ? TextAlign.start : TextAlign.end,
                        style: ts(10, 13, md, p.muted)),
                  ],
                ),
              ),
            ),
          ],
        ]),
      );
    });
  }
}

class _StopNode extends StatelessWidget {
  const _StopNode(this.index, this.stop);
  final int index;
  final TrailStop stop;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (Color fill, Color ink, Color edge) = switch (stop.state) {
      StopState.done => (p.comic.done, const Color(0xFF16130F), p.ink),
      StopState.current => (p.comic.pick, const Color(0xFF16130F), p.ink),
      StopState.locked => (p.card, p.muted, p.ink),
    };
    return Tap(
      key: Key('trail-stop-$index'),
      label: stop.title,
      onTap: stop.onTap,
      child: Container(
        width: Trail.node,
        height: Trail.node,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          border: Border.all(color: edge, width: stop.state == StopState.current ? 5 : 3),
          boxShadow: [BoxShadow(color: p.ink, offset: const Offset(3, 3))],
        ),
        child: switch (stop.state) {
          StopState.done => Icon(Icons.check_rounded, color: ink, size: 26),
          StopState.locked => Icon(Icons.lock_outline_rounded, color: ink, size: 20),
          StopState.current => Text('${index + 1}', style: ts(20, 24, xb, ink)),
        },
      ),
    );
  }
}

class _TrailPainter extends CustomPainter {
  _TrailPainter({
    required this.points,
    required this.walked,
    required this.road,
    required this.done,
    required this.ahead,
  });
  final List<Offset> points;
  final int walked; // index of the first stop not done
  final Color road, done, ahead;

  Path _segment(Offset a, Offset b) {
    final bend = (b.dy - a.dy) * 0.6;
    return Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(a.dx, a.dy + bend, b.dx, b.dy - bend, b.dx, b.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()
      ..color = road
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round;
    final walkedPaint = Paint()
      ..color = done
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final dash = Paint()
      ..color = ahead
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i + 1 < points.length; i++) {
      final seg = _segment(points[i], points[i + 1]);
      canvas.drawPath(seg, base);
      if (i < walked) {
        canvas.drawPath(seg, walkedPaint);
      } else {
        for (final m in seg.computeMetrics()) {
          for (double d = 0; d < m.length; d += 16) {
            canvas.drawPath(m.extractPath(d, d + 8), dash);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) =>
      old.points != points || old.walked != walked || old.done != done || old.road != road;
}

/// The learner's trail: one stop per day of their own study plan, with real
/// progress. With no plan yet, it shows the two steps that make one.
class MyTrail extends StatelessWidget {
  const MyTrail({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([myPlan, lastCheckin, activeKid]),
        builder: (context, _) {
          final plan = myPlan.value;
          return plan == null ? const _NoPlanTrail() : _PlanTrail(plan: plan);
        },
      );
}

class _PlanTrail extends StatelessWidget {
  const _PlanTrail({required this.plan});
  final StudyPlan plan;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final days = plan.sessions;
    final finished = plan.done >= days.length;
    final current = finished ? null : days[plan.done];
    final segments = days.length.clamp(1, 10); // one bar piece per day, at most 10

    String dayTitle(PlanSession s) {
      final first = context.tr(s.steps.first.titlePt, s.steps.first.titleEn);
      return s.steps.length == 1 ? first : '$first + ${s.steps.length - 1}';
    }

    String daySub(int i, PlanSession s) {
      final ai = s.steps.any((st) => st.byAi) ? context.tr(' · IA', ' · AI') : '';
      final when = context.tr('Semana ${i ~/ plan.daysPerWeek + 1} · Dia ${i % plan.daysPerWeek + 1}',
          'Week ${i ~/ plan.daysPerWeek + 1} · Day ${i % plan.daysPerWeek + 1}');
      final state = i < plan.done
          ? context.tr('Feito', 'Done')
          : i == plan.done
              ? context.tr('Hoje', 'Today')
              : '';
      return [when, '${s.minutes} min$ai', if (state.isNotEmpty) state].join(' · ');
    }

    void openPlan() => pushPortal(context, PlanView(plan: plan, saved: true));

    final stops = [
      for (final (i, s) in days.indexed)
        TrailStop(
          dayTitle(s),
          daySub(i, s),
          i < plan.done
              ? StopState.done
              : i == plan.done
                  ? StopState.current
                  : StopState.locked,
          onTap: i <= plan.done ? openPlan : null,
        ),
      TrailStop(context.tr('Chegada!', 'Finish line!'),
          context.tr('Plano completo', 'Plan complete'), finished ? StopState.done : StopState.locked),
    ];

    return PortalPage(
      darkBack: true,
      gap: 13,
      actions: [
        if (current != null)
          PButton(context.tr('Continuar: ${dayTitle(current)}', 'Continue: ${dayTitle(current)}'),
              key: const Key('trail-continue'),
              icon: Ic.arrow,
              vertical: 11,
              onTap: () => openPlanStep(context, current.steps.first, day: plan.done))
        else
          PButton(context.tr('Fazer um plano novo', 'Make a new plan'),
              key: const Key('trail-new-plan'),
              icon: Ic.arrow,
              vertical: 11,
              onTap: () => pushPortal(context, const PlanMaker())),
        PButton(context.tr('Ver meu plano', 'See my plan'),
            key: const Key('trail-plan'),
            icon: Ic.routeMint,
            primary: false,
            vertical: 11,
            onTap: openPlan),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('MINHA TRILHA · ${gradeLabel(currentGrade(), false).toUpperCase()}',
              'MY TRAIL · ${gradeLabel(currentGrade(), true).toUpperCase()}'),
          title: planTitle(context, plan),
          subtitle: plan.topic == PlanTopic.gaps
              ? context.tr('Feita do seu plano de estudo, começando pelo que seu ponto de partida mostrou.',
                  'Made from your study plan, starting with what your starting point showed.')
              : context.tr('Feita do seu plano de estudo: um passo por dia.',
                  'Made from your study plan: one stop per day.'),
          titleSize: 26,
        ),
        Container(
          padding: const EdgeInsets.all(11),
          decoration: comicPanel(p, fill: p.accentSoft, radius: 14, shadow: 4),
          child: Gap(7, [
            Row(children: [
              Expanded(child: Text(context.tr('Seu caminho', 'Your path'), style: ts(13, 17, b, p.text))),
              Text(context.tr('${plan.done.clamp(0, days.length)} de ${days.length} dias',
                      '${plan.done.clamp(0, days.length)} of ${days.length} days'),
                  key: const Key('trail-progress'), style: ts(11, 15, b, p.accentText)),
            ]),
            Segments(total: segments, done: segments * plan.done.clamp(0, days.length) ~/ days.length, rest: p.card),
          ]),
        ),
        Trail(key: const Key('my-trail'), stops: stops),
        if (days.any((s) => s.steps.any((st) => st.byAi)))
          Note(
              context.tr('Dias com “IA”: a aula é escrita pela IA a partir da BNCC quando você abre o dia.',
                  'Days marked “AI”: the lesson is written by AI from the BNCC when you open that day.'),
              icon: Ic.infoNote,
              small: true),
      ],
    );
  }
}

class _NoPlanTrail extends StatelessWidget {
  const _NoPlanTrail();

  @override
  Widget build(BuildContext context) {
    final knows = (lastCheckin.value ?? const []).isNotEmpty;
    final stops = [
      TrailStop(context.tr('Descobrir seu ponto de partida', 'Find your starting point'),
          context.tr('6 questões · sem nota', '6 questions · no grade'),
          knows ? StopState.done : StopState.current,
          onTap: () => pushPortal(context, const CheckinStart())),
      TrailStop(context.tr('Montar seu plano de estudo', 'Build your study plan'),
          context.tr('Tema, tempo e dias', 'Topic, time and days'),
          knows ? StopState.current : StopState.locked,
          onTap: knows ? () => pushPortal(context, const PlanMaker()) : null),
      TrailStop(context.tr('Seguir um dia de cada vez', 'Follow it one day at a time'),
          context.tr('Sua trilha aparece aqui', 'Your trail shows up here'), StopState.locked),
    ];
    return PortalPage(
      darkBack: true,
      gap: 13,
      actions: [
        if (!knows)
          PButton(context.tr('Descobrir meu ponto de partida', 'Find my starting point'),
              key: const Key('trail-start'),
              icon: Ic.arrow,
              vertical: 11,
              onTap: () => pushPortal(context, const CheckinStart())),
        PButton(context.tr('Montar meu plano', 'Build my plan'),
            key: const Key('trail-build'),
            icon: knows ? Ic.arrow : Ic.routeMint,
            primary: knows,
            vertical: 11,
            onTap: () => pushPortal(context, const PlanMaker())),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('MINHA TRILHA · ${gradeLabel(currentGrade(), false).toUpperCase()}',
              'MY TRAIL · ${gradeLabel(currentGrade(), true).toUpperCase()}'),
          title: context.tr('Sua trilha começa aqui', 'Your trail starts here'),
          subtitle: context.tr('Descubra seu ponto de partida e monte um plano. Cada dia do plano vira uma parada da trilha.',
              'Find your starting point and build a plan. Each day of the plan becomes a stop on your trail.'),
          titleSize: 26,
        ),
        Trail(key: const Key('my-trail'), stops: stops),
      ],
    );
  }
}

class _Resource {
  const _Resource(this.icon, this.tile, this.eyebrowPt, this.eyebrowEn, this.titlePt,
      this.titleEn, this.subPt, this.subEn, this.kind);
  final String icon;
  final int tile; // 0 purple, 1 warning, 2 mint
  final String eyebrowPt, eyebrowEn, titlePt, titleEn, subPt, subEn;
  final int kind; // 0 read, 1 watch, 2 try, 3 practice
}

/// Shared layout of the two lesson screens.
class _Lesson extends StatelessWidget {
  const _Lesson({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.goal,
    required this.resources,
    required this.boxTitle,
    required this.boxText,
    required this.primary,
    required this.onPrimary,
    required this.onResource,
  });

  final String eyebrow, title, subtitle, time, goal, boxTitle, boxText, primary;
  final List<_Resource> resources;
  final VoidCallback onPrimary;
  final void Function(_Resource) onResource;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final tiles = [p.accentSoft, p.warn, p.mint];
    final eyebrowColors = [p.accentText, p.warnText, p.mintText];
    return PortalPage(
      darkBack: true,
      gap: 13,
      actions: [
        PButton(primary, key: const Key('lesson-primary'), icon: Ic.arrow, vertical: 11, onTap: onPrimary),
        PButton(context.tr('Terminar · voltar ao início', 'Finish · back to home'),
            key: const Key('lesson-finish'),
            icon: Ic.routeMint,
            primary: false,
            vertical: 11,
            onTap: () => finishLesson(context)),
      ],
      children: [
        PageIntro(eyebrow: eyebrow, title: title, subtitle: subtitle, titleSize: 26),
        ReadAloud(
            [
              title,
              subtitle,
              '${context.tr('Ao final, você consegue', 'By the end, you can')}: $goal',
              for (final r in resources) context.tr(r.titlePt, r.titleEn),
              '$boxTitle: $boxText',
            ].join('\n'),
            key: const Key('read-lesson'),
            label: context.tr('Ouvir a aula', 'Listen to the lesson')),
        Wrap(spacing: 6, children: [
          PChip(time, selected: true, small: true),
          PChip(context.tr('No seu ritmo', 'Self-paced'), selected: false, small: true),
        ]),
        InfoCard(
          eyebrow: context.tr('AO FINAL, VOCÊ CONSEGUE…', 'BY THE END, YOU CAN…'),
          gap: 4,
          children: [Text(goal, style: ts(12, 16, sb, p.text))],
        ),
        Gap(6, [
          SectionTitle(context.tr('Seu plano de aula', 'Your lesson plan')),
          for (final r in resources)
            ListCard(
              icon: r.icon,
              iconSize: 17,
              tile: 33,
              tileColor: tiles[r.tile],
              radius: 12,
              padding: 8,
              gap: 8,
              eyebrow: context.tr(r.eyebrowPt, r.eyebrowEn),
              eyebrowColor: eyebrowColors[r.tile],
              title: context.tr(r.titlePt, r.titleEn),
              subtitle: context.tr(r.subPt, r.subEn),
              titleSize: 12,
              subtitleSize: 10,
              chevron: Ic.right13,
              chevronSize: 13,
              onTap: () => onResource(r),
            ),
        ]),
        InfoCard(
          eyebrow: boxTitle,
          mint: true,
          gap: 4,
          children: [
            Text(boxText, style: ts(11, 15, md, p.text)),
            ReadAloud(boxText, key: const Key('read-box')),
          ],
        ),
      ],
    );
  }
}

void _notReady(BuildContext context) => portalNote(
    context,
    'Este material ainda não está no app. O resumo em texto está abaixo.',
    'This material is not in the app yet. The text summary is below.');

class DiscountLesson extends StatelessWidget {
  const DiscountLesson({super.key});

  @override
  Widget build(BuildContext context) {
    void practice() => pushPortal(
        context,
        PracticeQuestionScreen(
          questions: discountSet(5),
          titlePt: 'Descontos e preços',
          titleEn: 'Discounts and prices',
          subtitlePt: 'Aula 2 de 4 · prática',
          subtitleEn: 'Lesson 2 of 4 · practice',
        ),
        settings: ModalRoute.of(context)?.settings); // finishing it can finish today's plan day
    return _Lesson(
      eyebrow: context.tr('MATEMÁTICA · 7º ANO · AULA 2 DE 4', 'MATH · 7TH GRADE · LESSON 2 OF 4'),
      title: context.tr('Descontos e preços', 'Discounts and prices'),
      subtitle: context.tr('Descubra quanto você economiza e quanto vai pagar.',
          'Find how much you save and how much you pay.'),
      time: '15 min',
      goal: context.tr('Calcule 10% e 5% de um preço e use os dois para encontrar 15%.',
          'Work out 10% and 5% of a price, then combine them to find 15%.'),
      resources: const [
        _Resource(Ic.bookLesson, 0, '01 · LER', '01 · READ', 'Quando 15% vira desconto',
            'What does 15% off mean?', '3 min · texto curto · opção sem vídeo',
            '3 min · short reading · no video needed', 0),
        _Resource(Ic.play, 1, '02 · ASSISTIR', '02 · WATCH', 'Compare duas etiquetas de preço',
            'Compare two price tags', '4 min · vídeo sugerido · resumo em texto',
            '4 min · suggested video · text summary', 1),
        _Resource(Ic.file, 2, '03 · EXPERIMENTAR', '03 · TRY IT', 'Etiquetas para uma lojinha',
            'Make price tags for a paper shop', '3 min · atividade em papel',
            '3 min · pen-and-paper activity', 2),
        _Resource(Ic.mathLesson, 0, '04 · PRATICAR', '04 · PRACTICE', 'Calcule descontos em 5 questões',
            'Work out discounts in five questions', '5 min · com dicas do $brandName',
            '5 min · with hints from $brandName', 3),
      ],
      boxTitle: context.tr('RESUMO EM TEXTO', 'TEXT SUMMARY'),
      boxText: context.tr(
          'Exemplo: 10% de R\$ 40 é R\$ 4; 5% é a metade disso. Some as duas partes para achar 15%.',
          'Example: 10% of R\$40 is R\$4; 5% is half of that. Add the two parts to find 15%.'),
      primary: context.tr('Praticar 5 questões', 'Practice 5 questions'),
      onPrimary: practice,
      onResource: (r) => r.kind == 3 ? practice() : _notReady(context),
    );
  }
}

class WaterLesson extends StatelessWidget {
  const WaterLesson({super.key});

  @override
  Widget build(BuildContext context) {
    void questions() => pushPortal(
        context,
        PracticeQuestionScreen(
          questions: waterQuestions,
          titlePt: 'Para onde vai a água?',
          titleEn: 'Where does the water go?',
          subtitlePt: 'Aula 2 de 3 · 3 perguntas',
          subtitleEn: 'Lesson 2 of 3 · 3 questions',
        ),
        settings: ModalRoute.of(context)?.settings);
    return _Lesson(
      eyebrow: context.tr('CIÊNCIAS · 7º ANO · AULA 2 DE 3', 'SCIENCE · 7TH GRADE · LESSON 2 OF 3'),
      title: context.tr('Para onde vai a água?', 'Where does the water go?'),
      subtitle: context.tr('Investigue como a água líquida se transforma em vapor.',
          'Explore how liquid water changes into water vapor.'),
      time: context.tr('15 min ativos', '15 min active'),
      goal: context.tr('Explique a evaporação usando um exemplo observado em casa.',
          'Explain evaporation using something you observed at home.'),
      resources: const [
        _Resource(Ic.bookLesson, 0, '01 · LER', '01 · READ', 'O que é evaporação?',
            'What is evaporation?', '3 min · texto curto · opção sem vídeo',
            '3 min · short reading · no video needed', 0),
        _Resource(Ic.play, 1, '02 · ASSISTIR', '02 · WATCH', 'O que acontece com uma poça?',
            'What happens to a puddle?', '3 min · vídeo sugerido · resumo em texto',
            '3 min · suggested video · text summary', 1),
        _Resource(Ic.file, 2, '03 · EXPERIMENTAR', '03 · TRY IT', 'Observe duas gotas de água',
            'Watch two drops of water', '5 min ativos · revisão mais tarde',
            '5 min active · check back later', 2),
        _Resource(Ic.scienceLesson, 0, '04 · PRATICAR', '04 · PRACTICE', 'Compare duas observações',
            'Compare two observations', '4 min · 3 perguntas', '4 min · 3 questions', 3),
      ],
      boxTitle: context.tr('ATIVIDADE EM CASA', 'AT-HOME ACTIVITY'),
      boxText: context.tr(
          'Coloque uma gota em dois pratos, um ao sol e outro à sombra. Mais tarde, compare os dois e anote o que mudou.',
          'Put one drop on each of two plates: one in sunlight and one in shade. Check both later and write down what changed.'),
      primary: context.tr('Responder 3 perguntas', 'Answer 3 questions'),
      onPrimary: questions,
      onResource: (r) => r.kind == 3 ? questions() : _notReady(context),
    );
  }
}

/// Three questions for the water lesson.
const waterQuestions = [
  McQuestion(
    eyebrowPt: 'CIÊNCIAS · 7º ANO',
    eyebrowEn: 'SCIENCE · 7TH GRADE',
    leadPt: 'Duas gotas de água.',
    leadEn: 'Two drops of water.',
    askPt: 'Uma gota ficou ao sol e outra à sombra. Qual deve sumir primeiro?',
    askEn: 'One drop sat in the sun and one in the shade. Which should disappear first?',
    options: ['A gota ao sol', 'A gota à sombra', 'As duas juntas'],
    optionsEn: ['The drop in the sun', 'The drop in the shade', 'Both at the same time'],
    answer: 0,
    hintPt: 'Dica do Augustos: o calor ajuda a água a virar vapor.',
    hintEn: "Augustos' hint: heat helps water turn into vapor.",
    whyPt: 'Com mais calor, a água evapora mais rápido.',
    whyEn: 'With more heat, water evaporates faster.',
  ),
  McQuestion(
    eyebrowPt: 'CIÊNCIAS · 7º ANO',
    eyebrowEn: 'SCIENCE · 7TH GRADE',
    leadPt: 'A poça sumiu.',
    leadEn: 'The puddle is gone.',
    askPt: 'Depois de um dia de sol, a poça da rua sumiu. Para onde foi a água?',
    askEn: 'After a sunny day, the puddle on the street is gone. Where did the water go?',
    options: ['Virou vapor e foi para o ar', 'Desapareceu para sempre', 'Virou gelo'],
    optionsEn: ['It turned into vapor in the air', 'It vanished forever', 'It turned into ice'],
    answer: 0,
    hintPt: 'Dica do Augustos: a água não some, ela muda de estado.',
    hintEn: "Augustos' hint: water does not vanish, it changes state.",
    whyPt: 'A água evaporou: passou de líquido para vapor.',
    whyEn: 'The water evaporated: it went from liquid to vapor.',
  ),
  McQuestion(
    eyebrowPt: 'CIÊNCIAS · 7º ANO',
    eyebrowEn: 'SCIENCE · 7TH GRADE',
    leadPt: 'Roupa no varal.',
    leadEn: 'Clothes on the line.',
    askPt: 'Em qual dia a roupa no varal seca mais rápido?',
    askEn: 'On which day do clothes on the line dry fastest?',
    options: ['Dia frio e úmido', 'Dia quente e com vento', 'Dia de chuva'],
    optionsEn: ['A cold, damp day', 'A warm, windy day', 'A rainy day'],
    answer: 1,
    hintPt: 'Dica do Augustos: pense no que ajuda a água a evaporar.',
    hintEn: "Augustos' hint: think about what helps water evaporate.",
    whyPt: 'Calor e vento fazem a água evaporar mais rápido.',
    whyEn: 'Heat and wind make water evaporate faster.',
  ),
];
