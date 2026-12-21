// Ungraded subject check-in: choose a subject, answer up to 5 questions
// with an optional confidence rating, then see where to start.
// Figma section "Subject check-ins" (node 37:2).
import 'package:material_ui/material_ui.dart';

import 'account.dart';
import 'ai_plan.dart';
import 'lessons.dart';
import 'plan.dart';
import 'read_aloud.dart';
import 'ui.dart';

/// Skill areas. The first three came first; keep their names, saved data uses them.
enum Topic {
  fractions, percentages, offers, numbers, algebra, geometry, data,
  // Science, by BNCC thematic unit.
  matter, life, earth;

  bool get science => this == matter || this == life || this == earth;
}

enum Confidence { guessed, somewhat, very }

class CheckinItem {
  const CheckinItem(this.topic, this.askPt, this.askEn, this.options, this.answer,
      {this.source = ''});
  final Topic topic;
  final String askPt, askEn;
  final List<String> options;
  final int answer;

  /// What the question is based on: a BNCC skill code or unit, or an ENEM
  /// competency. The questions are our own words, not official items.
  final String source;
}

String topicName(BuildContext context, Topic t) => switch (t) {
      Topic.fractions => context.tr('Frações e proporção', 'Fractions and ratios'),
      Topic.percentages => context.tr('Porcentagens', 'Percentages'),
      Topic.offers => context.tr('Comparar ofertas', 'Comparing offers'),
      Topic.numbers => context.tr('Números e operações', 'Numbers and operations'),
      Topic.algebra => context.tr('Álgebra e equações', 'Algebra and equations'),
      Topic.geometry => context.tr('Geometria e medidas', 'Geometry and measures'),
      Topic.data => context.tr('Estatística e probabilidade', 'Statistics and probability'),
      Topic.matter => context.tr('Matéria e energia', 'Matter and energy'),
      Topic.life => context.tr('Vida e evolução', 'Life and evolution'),
      Topic.earth => context.tr('Terra e Universo', 'Earth and the universe'),
    };

// Sources (official, checked by the team; skill codes and competency numbers
// still marked "em revisão" until Kyra verifies them against the documents):
// - BNCC, Base Nacional Comum Curricular, MEC (Ensino Fundamental 2017,
//   Ensino Médio 2018): https://basenacionalcomum.mec.gov.br/
// - Matriz de Referência do ENEM, Matemática e suas Tecnologias, INEP.
const _bnccUnit = 'BNCC · unidade';

/// 6º–7º ano. Uses the two BNCC skills already in the lesson server's data.
const diagnostic67 = [
  CheckinItem(Topic.percentages, 'Quanto é 10% de R\$ 40?', 'What is 10% of R\$40?',
      ['R\$ 2', 'R\$ 4', 'R\$ 10'], 1,
      source: 'BNCC EF06MA13'),
  CheckinItem(Topic.fractions, 'Qual fração é a maior?', 'Which fraction is the largest?',
      ['1/4', '1/3', '1/2'], 2,
      source: '$_bnccUnit Números · 6º ano'),
  CheckinItem(Topic.percentages, 'Uma camiseta de R\$ 50 tem 20% de desconto. Quanto fica?',
      'A R\$50 T-shirt is 20% off. What does it cost?', ['R\$ 30', 'R\$ 40', 'R\$ 45'], 1,
      source: 'BNCC EF07MA02'),
  CheckinItem(Topic.algebra, 'Se x + 7 = 15, quanto vale x?', 'If x + 7 = 15, what is x?',
      ['7', '8', '22'], 1,
      source: '$_bnccUnit Álgebra · 7º ano'),
  CheckinItem(Topic.geometry, 'Qual é o perímetro de um retângulo de 5 cm por 3 cm?',
      'What is the perimeter of a 5 cm by 3 cm rectangle?', ['8 cm', '15 cm', '16 cm'], 2,
      source: '$_bnccUnit Grandezas e medidas'),
  CheckinItem(Topic.data, 'Qual é a média de 4, 6 e 8?', 'What is the mean of 4, 6 and 8?',
      ['5', '6', '18'], 1,
      source: '$_bnccUnit Probabilidade e estatística'),
];

/// 8º–9º ano.
const diagnostic89 = [
  CheckinItem(Topic.percentages, 'Um produto de R\$ 80 aumentou 25%. Qual o novo preço?',
      'An R\$80 item went up 25%. What is the new price?', ['R\$ 90', 'R\$ 100', 'R\$ 105'], 1,
      source: 'BNCC EF07MA02 · revisão'),
  CheckinItem(Topic.numbers, 'Quanto é 2³?', 'What is 2³?', ['6', '8', '9'], 1,
      source: '$_bnccUnit Números · 8º ano'),
  CheckinItem(Topic.algebra, 'Se 3x − 5 = 10, quanto vale x?', 'If 3x − 5 = 10, what is x?',
      ['3', '5', '15'], 1,
      source: 'BNCC EF07MA18 · revisão'),
  CheckinItem(Topic.geometry, 'Qual é a área de um triângulo com base 10 cm e altura 6 cm?',
      'What is the area of a triangle with base 10 cm and height 6 cm?',
      ['16 cm²', '30 cm²', '60 cm²'], 1,
      source: '$_bnccUnit Grandezas e medidas'),
  CheckinItem(Topic.data, 'Num dado comum, qual a chance de sair número par?',
      'On a normal die, what is the chance of an even number?', ['1/6', '1/3', '1/2'], 2,
      source: '$_bnccUnit Probabilidade e estatística'),
  CheckinItem(Topic.algebra, 'Com 2 xícaras de farinha saem 6 pães. Quantas xícaras para 9 pães?',
      '2 cups of flour make 6 rolls. How many cups for 9 rolls?', ['3', '4', '5'], 0,
      source: 'BNCC EF08MA13 · Álgebra'),
];

/// 1ª–3ª série do Ensino Médio, in the style of ENEM questions.
const diagnosticEM = [
  CheckinItem(Topic.percentages, 'Uma conta de luz de R\$ 120 subiu 15%. Qual o novo valor?',
      'A R\$120 power bill went up 15%. What is the new amount?',
      ['R\$ 135', 'R\$ 138', 'R\$ 150'], 1,
      source: 'ENEM Matriz · Matemática · conhecimentos numéricos'),
  CheckinItem(Topic.algebra, 'Um táxi cobra R\$ 5 fixos mais R\$ 2 por km. Quanto custa uma corrida de 8 km?',
      'A taxi charges R\$5 plus R\$2 per km. How much is an 8 km ride?',
      ['R\$ 16', 'R\$ 21', 'R\$ 40'], 1,
      source: 'ENEM Matriz · Matemática · álgebra'),
  CheckinItem(Topic.geometry, 'Uma caixa-d’água em forma de cubo tem 2 m de lado. Qual é o volume?',
      'A cube-shaped water tank has 2 m sides. What is its volume?', ['6 m³', '8 m³', '12 m³'], 1,
      source: 'ENEM Matriz · Matemática · grandezas e medidas'),
  CheckinItem(Topic.numbers, 'Num mapa na escala 1:100.000, 3 cm valem quantos km na realidade?',
      'On a 1:100,000 map, 3 cm is how many km in real life?', ['0,3 km', '3 km', '30 km'], 1,
      source: 'ENEM Matriz · Matemática · grandezas e medidas'),
  CheckinItem(Topic.data, 'Notas: 5, 7, 7 e 9. Qual é a mediana?', 'Scores: 5, 7, 7 and 9. What is the median?',
      ['6', '7', '8'], 1,
      source: 'ENEM Matriz · Matemática · estatística'),
  CheckinItem(Topic.data, 'Uma urna tem 3 bolas azuis e 2 vermelhas. Qual a chance de tirar azul?',
      'A bag has 3 blue and 2 red balls. What is the chance of blue?', ['2/5', '3/5', '3/2'], 1,
      source: 'ENEM Matriz · Matemática · probabilidade'),
];

/// The diagnostic for a grade (6–12).
List<CheckinItem> diagnosticFor(int grade) =>
    grade <= 7 ? diagnostic67 : (grade <= 9 ? diagnostic89 : diagnosticEM);

// Science check-ins. Grouped by the three BNCC science units ("unidades
// temáticas" of Ciências). Our own questions, labeled by unit only; the team
// still checks each against the documents.
const _sci = 'BNCC Ciências · unidade';
const _enemSci = 'ENEM Matriz · Ciências da Natureza';

/// Science, 6º–7º ano.
const science67 = [
  CheckinItem(Topic.matter, 'Quando o gelo derrete e vira água líquida, como se chama essa mudança?',
      'When ice melts into liquid water, what is that change called?',
      ['Fusão · Melting', 'Evaporação · Evaporation', 'Condensação · Condensation'], 0,
      source: '$_sci Matéria e energia'),
  CheckinItem(Topic.matter, 'Água com areia é que tipo de mistura?', 'Water with sand is what kind of mixture?',
      ['Homogênea: parece uma coisa só', 'Heterogênea: dá para ver as partes', 'Não é mistura'], 1,
      source: '$_sci Matéria e energia · 6º ano'),
  CheckinItem(Topic.life, 'Qual é a menor parte viva que forma o corpo dos seres vivos?',
      'What is the smallest living part that makes up living things?',
      ['O átomo · The atom', 'A célula · The cell', 'O órgão · The organ'], 1,
      source: '$_sci Vida e evolução · 6º ano'),
  CheckinItem(Topic.life, 'Numa cadeia alimentar, quem produz o próprio alimento usando a luz do Sol?',
      'In a food chain, who makes their own food using sunlight?',
      ['As plantas · Plants', 'Os fungos · Fungi', 'Os animais carnívoros · Meat-eating animals'], 0,
      source: '$_sci Vida e evolução'),
  CheckinItem(Topic.earth, 'O que causa o dia e a noite?', 'What causes day and night?',
      ['A Terra girando em torno de si mesma', 'A Terra girando em volta do Sol', 'A Lua tampando o Sol'], 0,
      source: '$_sci Terra e Universo · 6º ano'),
  CheckinItem(Topic.life, 'Para que serve uma vacina?', 'What is a vaccine for?',
      ['Curar qualquer doença na hora', 'Ensinar o corpo a se defender de uma doença', 'Substituir a consulta médica'], 1,
      source: '$_sci Vida e evolução · 7º ano'),
];

/// Science, 8º–9º ano.
const science89 = [
  CheckinItem(Topic.matter, 'Qual destas é uma fonte de energia renovável?', 'Which of these is a renewable energy source?',
      ['Petróleo · Oil', 'Carvão mineral · Coal', 'Energia solar · Solar power'], 2,
      source: '$_sci Matéria e energia · 8º ano'),
  CheckinItem(Topic.matter, 'Num circuito com pilha e lâmpada, o que acontece se um fio se soltar?',
      'In a circuit with a battery and a bulb, what happens if a wire comes loose?',
      ['A lâmpada brilha mais', 'A lâmpada apaga', 'Nada muda'], 1,
      source: '$_sci Matéria e energia · 8º ano'),
  CheckinItem(Topic.earth, 'Por que existem as estações do ano?', 'Why are there seasons?',
      ['A Terra chega mais perto do Sol no verão', 'O eixo da Terra é inclinado', 'A Lua tampa o Sol no inverno'], 1,
      source: '$_sci Terra e Universo · 8º ano'),
  CheckinItem(Topic.matter, 'Do que é formada toda a matéria?', 'What is all matter made of?',
      ['Átomos · Atoms', 'Células · Cells', 'Luz · Light'], 0,
      source: '$_sci Matéria e energia · 9º ano'),
  CheckinItem(Topic.life, 'Por que um neto pode ter a mesma cor de olhos da avó?',
      'Why can a grandchild have the same eye color as their grandmother?',
      ['Pelos genes passados de pais para filhos', 'Porque moram na mesma casa', 'Por causa da comida'], 0,
      source: '$_sci Vida e evolução · 9º ano'),
  CheckinItem(Topic.earth, 'Qual planeta fica mais perto do Sol?', 'Which planet is closest to the Sun?',
      ['Terra · Earth', 'Mercúrio · Mercury', 'Marte · Mars'], 1,
      source: '$_sci Terra e Universo · 9º ano'),
];

/// Science, Ensino Médio, in the style of ENEM questions.
const scienceEM = [
  CheckinItem(Topic.matter, 'Por que o sal “some” quando é misturado na água?', 'Why does salt “disappear” when mixed into water?',
      ['Ele se dissolve e se espalha na água', 'Ele evapora', 'Ele vira água'], 0,
      source: '$_enemSci · química'),
  CheckinItem(Topic.matter, 'Um ônibus anda 120 km em 2 horas. Qual foi a velocidade média?',
      'A bus travels 120 km in 2 hours. What was its average speed?', ['60 km/h', '120 km/h', '240 km/h'], 0,
      source: '$_enemSci · física'),
  CheckinItem(Topic.life, 'Que gás as plantas tiram do ar para fazer a fotossíntese?',
      'Which gas do plants take from the air for photosynthesis?',
      ['Oxigênio · Oxygen', 'Gás carbônico · Carbon dioxide', 'Nitrogênio · Nitrogen'], 1,
      source: '$_enemSci · biologia'),
  CheckinItem(Topic.earth, 'Qual destas ações mais aumenta o efeito estufa?', 'Which of these adds most to the greenhouse effect?',
      ['Queimar gasolina e carvão', 'Plantar árvores', 'Usar energia solar'], 0,
      source: '$_enemSci · meio ambiente'),
  CheckinItem(Topic.life, 'O mosquito Aedes aegypti transmite qual destas doenças?', 'The Aedes aegypti mosquito spreads which of these diseases?',
      ['Dengue', 'Tuberculose · Tuberculosis', 'Gripe · Flu'], 0,
      source: '$_enemSci · saúde'),
  CheckinItem(Topic.matter, 'Por que levar choque com a pele molhada é mais perigoso?',
      'Why is an electric shock more dangerous with wet skin?',
      ['A pele molhada deixa a corrente passar mais fácil', 'A água bloqueia a corrente', 'Não faz diferença'], 0,
      source: '$_enemSci · física'),
];

/// The science check-in for a grade (6–12).
List<CheckinItem> scienceFor(int grade) =>
    grade <= 7 ? science67 : (grade <= 9 ? science89 : scienceEM);

/// Puts a new check-in's areas into the saved results, keeping the other
/// subject's areas, so a science check-in doesn't erase math (and back).
List<TopicResult> mergeCheckin(List<TopicResult>? old, List<TopicResult> fresh) {
  final science = fresh.isNotEmpty && fresh.first.topic.science;
  return [
    for (final r in old ?? const <TopicResult>[])
      if (r.topic.science != science) r,
    ...fresh,
  ];
}

/// Math check-in. The first question is the one in the design.
const mathCheckin = [
  CheckinItem(Topic.percentages, 'Quanto é 10% de R\$ 40?', 'What is 10% of R\$40?',
      ['R\$ 2', 'R\$ 4', 'R\$ 10'], 1),
  CheckinItem(Topic.fractions, 'Quanto é 1/2 de 30?', 'What is 1/2 of 30?',
      ['10', '15', '20'], 1),
  CheckinItem(Topic.percentages, 'Quanto é 25% de R\$ 80?', 'What is 25% of R\$80?',
      ['R\$ 20', 'R\$ 25', 'R\$ 40'], 0),
  CheckinItem(Topic.fractions, 'Qual fração é a maior?', 'Which fraction is the largest?',
      ['1/4', '1/3', '1/2'], 2),
  CheckinItem(
      Topic.offers,
      'Oferta A: R\$ 50 com 10% de desconto. Oferta B: R\$ 48. Qual sai mais barato?',
      'Offer A: R\$50 with 10% off. Offer B: R\$48. Which costs less?',
      ['A', 'B', 'Iguais · Same'],
      0),
];

class CheckinAnswer {
  const CheckinAnswer({this.choice, this.confidence});
  final int? choice; // null means skipped
  final Confidence? confidence;
}

class CheckinStart extends StatefulWidget {
  const CheckinStart({super.key, this.kid});

  /// Which of the parent's children takes it; null for the signed-in student.
  final int? kid;

  @override
  State<CheckinStart> createState() => _CheckinStartState();
}

class _CheckinStartState extends State<CheckinStart> {
  int subject = 0;
  bool pickGrade = false;

  List<CheckinItem> get items => subject == 1 ? scienceFor(grade) : diagnosticFor(grade);
  late int grade = widget.kid != null
      ? account.value!.kids[widget.kid!].grade
      : currentGrade();

  void _setGrade(int g) => setState(() {
        grade = g;
        pickGrade = false;
        final a = account.value;
        if (a == null) return;
        if (widget.kid != null) {
          a.kids[widget.kid!].grade = g;
        } else if (a.role == Role.student) {
          a.grade = g;
        }
        account.changed();
      });

  @override
  Widget build(BuildContext context) {
    final subjects = [
      (context.tr('Matemática', 'Math'),
          context.tr('Frações, porcentagens e problemas com preços', 'Fractions, percentages and price problems')),
      (context.tr('Ciências', 'Science'),
          context.tr('Matéria e energia, vida, Terra e Universo', 'Matter and energy, life, Earth and the universe')),
    ];
    return PortalPage(
      darkBack: true,
      gap: 14,
      actions: [
        PButton(context.tr('Começar', 'Start'),
            key: const Key('checkin-start'),
            icon: Ic.arrow,
            vertical: 11,
            onTap: () => pushPortal(context,
                CheckinQuestion(grade: grade, kid: widget.kid, science: subject == 1))),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('PONTO DE PARTIDA · SEM NOTA', 'STARTING POINT · NO GRADE'),
          title: context.tr('Encontre seu ponto de partida', 'Find your starting point'),
          subtitle: context.tr('Mostre o que já sabe e como se sente na matéria.',
              'Show what you know and how comfortable you feel.'),
          eagle: Ic.eagleCheckin,
          eagleSize: 87,
          titleSize: 26,
        ),
        Tap(
          key: const Key('checkin-grade'),
          label: context.tr('Mudar a série', 'Change grade'),
          onTap: () => setState(() => pickGrade = !pickGrade),
          child: LevelRow(
            label: context.tr('Série', 'Grade'),
            value: gradeLabel(grade, context.en),
            padding: 10,
            radius: 12,
          ),
        ),
        if (pickGrade)
          ChipRow<int>(
            gap: 6,
            options: lessonGrades,
            value: grade,
            label: (g) => gradeChip(g, context.en),
            onChanged: _setGrade,
          ),
        Gap(6, [
          SectionTitle(context.tr('Escolha a matéria', 'Choose a subject')),
          for (var i = 0; i < subjects.length; i++)
            RadioCard(
              key: Key('checkin-subject-$i'),
              title: subjects[i].$1,
              subtitle: subjects[i].$2,
              selected: subject == i,
              onTap: () => setState(() => subject = i),
            ),
        ]),
        Note(
            context.tr('${items.length} questões rápidas, cerca de 5 min, sem cronômetro. Você pode pular qualquer questão. Baseado na BNCC e na Matriz do ENEM.',
                '${items.length} quick questions, about 5 min, no timer. You can skip any question. Based on the BNCC and the ENEM framework.'),
            icon: Ic.clockNote,
            weight: md),
      ],
    );
  }
}

class CheckinQuestion extends StatefulWidget {
  const CheckinQuestion({super.key, this.custom, this.grade = 7, this.kid, this.science = false});

  /// Overrides the grade's diagnostic (tests).
  final List<CheckinItem>? custom;
  final int grade;
  final int? kid;

  /// Science instead of math.
  final bool science;

  List<CheckinItem> get items => custom ?? (science ? scienceFor(grade) : diagnosticFor(grade));

  @override
  State<CheckinQuestion> createState() => _CheckinQuestionState();
}

class _CheckinQuestionState extends State<CheckinQuestion> {
  final answers = <CheckinAnswer>[];
  int? choice;
  Confidence? confidence;

  int get index => answers.length;
  CheckinItem get item => widget.items[index];

  void _advance({required bool skip}) {
    if (!skip && choice == null) {
      portalNote(context, 'Escolha uma resposta ou pule a questão.',
          'Pick an answer or skip the question.');
      return;
    }
    answers.add(skip
        ? const CheckinAnswer()
        : CheckinAnswer(choice: choice, confidence: confidence));
    if (answers.length == widget.items.length) {
      final summary = summarize(widget.items, answers);
      final a = account.value;
      if (widget.kid != null && a != null) {
        final kid = a.kids[widget.kid!];
        kid.results = mergeCheckin(kid.results, summary);
        account.changed();
      } else {
        lastCheckin.value = mergeCheckin(lastCheckin.value, summary);
      }
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => PortalScope(
              child: CheckinResults(
                  items: widget.items, answers: List.of(answers), grade: widget.grade))));
      return;
    }
    setState(() {
      choice = null;
      confidence = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final total = widget.items.length;
    final levels = {
      Confidence.guessed: context.tr('Chutei', 'I guessed'),
      Confidence.somewhat: context.tr('Um pouco', 'Somewhat sure'),
      Confidence.very: context.tr('Bem segura', 'Very sure'),
    };
    return PortalPage(
      darkBack: true,
      gap: 14,
      actions: [
        PButton(
            index + 1 == total
                ? context.tr('Ver meu ponto de partida', 'See my starting point')
                : context.tr('Próxima questão', 'Next question'),
            key: const Key('checkin-next'),
            icon: Ic.arrow,
            vertical: 11,
            onTap: () => _advance(skip: false)),
        PButton(context.tr('Não sei · pular questão', 'Not sure · skip question'),
            key: const Key('checkin-skip'),
            icon: Ic.skip,
            primary: false,
            vertical: 11,
            onTap: () => _advance(skip: true)),
      ],
      children: [
        PageIntro(
          eyebrow: widget.science
              ? context.tr('PONTO DE PARTIDA · CIÊNCIAS', 'STARTING POINT · SCIENCE')
              : context.tr('PONTO DE PARTIDA · MATEMÁTICA', 'STARTING POINT · MATH'),
          title: context.tr('O que você já sabe?', 'What do you know so far?'),
          subtitle: context.tr('Responda do seu jeito. Não vale nota.',
              'Do your best. This isn’t graded.'),
          titleSize: 26,
        ),
        Row(children: [
          Expanded(
              child: Text(
                  context.tr('Questão ${index + 1} de $total', 'Question ${index + 1} of $total'),
                  style: ts(12, 16, b, p.accentText))),
          Text(gradeLabel(widget.grade, context.en), style: ts(11, 15, b, p.accentText)),
        ]),
        Segments(total: total, done: index + 1),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: comicPanel(p, fill: p.accentSoft, radius: 15, shadow: 4),
          child: Gap(5, [
            Text(topicName(context, item.topic).toUpperCase(), style: ts(9, 12, xb, p.accentText)),
            Text(context.tr(item.askPt, item.askEn), style: ts(19, 25, xb, p.text)),
            ReadAloud(readOptions(context, context.tr(item.askPt, item.askEn), item.options),
                key: const Key('read-question'),
                label: context.tr('Ouvir pergunta e respostas', 'Listen to question and answers')),
            if (item.source.isNotEmpty)
              Text(context.tr('Base: ${item.source}', 'Based on: ${item.source}'),
                  key: const Key('checkin-source'), style: ts(10, 13, md, p.muted)),
          ]),
        ),
        Gap(6, [
          for (var i = 0; i < item.options.length; i++)
            RadioCard(
              key: Key('checkin-choice-$i'),
              title: item.options[i],
              selected: choice == i,
              onTap: () => setState(() => choice = i),
            ),
        ]),
        Gap(6, [
          SectionTitle(context.tr('Quão segura foi sua resposta?', 'How sure were you?')),
          Text(
              context.tr('Opcional · uma resposta certa ainda pode parecer difícil.',
                  'Optional · a correct answer can still feel hard.'),
              style: ts(11, 15, md, p.muted)),
          Wrap(spacing: 5, runSpacing: 5, children: [
            for (final c in Confidence.values)
              _ConfidenceChip(
                label: levels[c]!,
                selected: confidence == c,
                onTap: () => setState(() => confidence = confidence == c ? null : c),
              ),
          ]),
        ]),
      ],
    );
  }
}

class _ConfidenceChip extends StatelessWidget {
  const _ConfidenceChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tap(
      label: label,
      selected: selected,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.comic.pick : p.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.ink, width: 3),
          boxShadow: [BoxShadow(color: p.ink, offset: Offset(selected ? 1 : 3, selected ? 1 : 3))],
        ),
        child: Text(label, style: ts(12, 15, xb, p.comic.onChoice(selected))),
      ),
    );
  }
}

/// What the answers show for one topic.
class TopicResult {
  TopicResult(this.topic);
  final Topic topic;
  int asked = 0, answered = 0, right = 0;
  final confidences = <Confidence>{};

  bool get skippedAll => answered == 0;
}

List<TopicResult> summarize(List<CheckinItem> items, List<CheckinAnswer> answers) {
  final byTopic = {for (final t in Topic.values) t: TopicResult(t)};
  for (var i = 0; i < answers.length; i++) {
    final r = byTopic[items[i].topic]!;
    final a = answers[i];
    r.asked++;
    if (a.choice == null) continue;
    r.answered++;
    if (a.choice == items[i].answer) r.right++;
    if (a.confidence != null) r.confidences.add(a.confidence!);
  }
  return byTopic.values.where((r) => r.asked > 0).toList();
}

/// Areas where every answered question was right, and areas with a miss.
/// Areas the student skipped entirely are in neither list.
({List<TopicResult> strong, List<TopicResult> help}) strengths(List<TopicResult> results) => (
      strong: [for (final r in results) if (!r.skippedAll && r.right == r.answered) r],
      help: [for (final r in results) if (!r.skippedAll && r.right < r.answered) r],
    );

/// The AI lesson topic for an area, when the lesson server covers one.
LessonTopic? lessonTopicFor(Topic t) => switch (t) {
      Topic.fractions => const LessonTopic('Frações', 'Fractions'),
      Topic.algebra => const LessonTopic('Equações', 'Equations'),
      Topic.geometry => const LessonTopic('Área e perímetro', 'Area and perimeter'),
      _ => null,
    };

/// The lesson topic a student or a study plan asks the AI for, per area.
/// Statistics has no matching lesson topic yet.
LessonTopic? aiTopicFor(Topic t) => switch (t) {
      Topic.percentages || Topic.offers => const LessonTopic('Porcentagens', 'Percentages'),
      Topic.numbers => const LessonTopic('Números decimais', 'Decimals'),
      _ => lessonTopicFor(t),
    };

class CheckinResults extends StatelessWidget {
  const CheckinResults({super.key, required this.items, required this.answers, this.grade = 7});
  final List<CheckinItem> items;
  final List<CheckinAnswer> answers;
  final int grade;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final results = summarize(items, answers);
    final split = strengths(results);
    final skippedAreas = [for (final r in results) if (r.skippedAll) r];
    final answered = answers.where((a) => a.choice != null).length;
    final right = [
      for (var i = 0; i < answers.length; i++)
        if (answers[i].choice == items[i].answer) i
    ].length;
    final skipped = answers.length - answered;

    String feeling(TopicResult r) {
      if (r.confidences.isEmpty) return context.tr('sem resposta de confiança.', 'no confidence given.');
      if (r.confidences.length > 1) return context.tr('confiança variou.', 'confidence varied.');
      return switch (r.confidences.first) {
        Confidence.very => context.tr('você se sentiu segura.', 'you felt sure.'),
        Confidence.somewhat => context.tr('você se sentiu um pouco segura.', 'you felt somewhat sure.'),
        Confidence.guessed => context.tr('você chutou.', 'you guessed.'),
      };
    }

    Widget row(TopicResult r) {
      final String icon;
      final Color tile;
      final String line;
      if (r.skippedAll) {
        icon = Ic.info;
        tile = p.warn;
        line = context.tr('Questão pulada · ainda sem indicação.',
            'Question skipped · not enough evidence yet.');
      } else {
        final all = r.right == r.answered;
        icon = all ? Ic.check16 : Ic.signal16;
        tile = all ? p.mint : p.accentSoft;
        line = context.tr('${r.right} de ${r.answered} certas · ${feeling(r)}',
            '${r.right} of ${r.answered} correct · ${feeling(r)}');
      }
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: cardBox(p, 12),
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: tile, borderRadius: BorderRadius.circular(10), border: Border.all(color: p.ink, width: 2.5)),
            child: Fig(icon, 16),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(topicName(context, r.topic), style: ts(12, 16, b, p.text)),
              const SizedBox(height: 2),
              Text(line, style: ts(10, 13, md, p.muted)),
            ]),
          ),
        ]),
      );
    }

    // Suggest the first area that needs help; else percentages.
    final focus = split.help.isNotEmpty
        ? split.help.first.topic
        : (skippedAreas.isNotEmpty ? skippedAreas.first.topic : Topic.percentages);
    final aiTopic = lessonTopicFor(focus);
    final String suggestion;
    final Widget lesson;
    final science = items.isNotEmpty && items.first.topic.science;
    if (science) {
      suggestion = context.tr('Para onde vai a água? · 15 min', 'Where does the water go? · 15 min');
      lesson = const WaterLesson();
    } else if (focus == Topic.percentages || focus == Topic.offers) {
      suggestion = context.tr('Descontos e preços · 15 min', 'Discounts and prices · 15 min');
      lesson = const DiscountLesson();
    } else if (aiTopic != null && lessonServer.isNotEmpty) {
      suggestion = context.tr('Aula com IA: ${aiTopic.pt} · 15 min', 'AI lesson: ${aiTopic.en} · 15 min');
      lesson = AiLesson(minutes: 15, grade: grade, topic: aiTopic, audience: 'student');
    } else {
      suggestion = context.tr('Sua trilha: ${topicName(context, focus)}',
          'Your trail: ${topicName(context, focus)}');
      lesson = const MyTrail();
    }

    return PortalPage(
      darkBack: true,
      gap: 14,
      actions: [
        PButton(context.tr('Abrir aula sugerida', 'Open suggested lesson'),
            key: const Key('checkin-lesson'),
            icon: Ic.arrow,
            vertical: 11,
            onTap: () => pushPortal(context, lesson)),
        PButton(context.tr('Voltar ao início', 'Back to home'),
            key: const Key('checkin-home'),
            icon: Ic.bookMint,
            primary: false,
            vertical: 11,
            onTap: () => goHome(context)),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('SEU PONTO DE PARTIDA', 'YOUR STARTING POINT'),
          title: context.tr('Vamos pelo próximo passo', 'Here’s where to start'),
          subtitle: context.tr('Uma amostra do seu momento, não uma nota ou uma avaliação completa.',
              'A snapshot of where you are, not a grade or a full assessment.'),
          titleSize: 26,
        ),
        Row(children: [
          Expanded(
              child: Metric(context.tr('$right de $answered', '$right of $answered'),
                  context.tr('Acertos nas respondidas', 'Correct among answered'),
                  padding: const EdgeInsets.all(9))),
          const SizedBox(width: 7),
          Expanded(
              child: Metric('$skipped',
                  skipped == 1
                      ? context.tr('Questão pulada', 'Question skipped')
                      : context.tr('Questões puladas', 'Questions skipped'),
                  padding: const EdgeInsets.all(9))),
        ]),
        if (split.strong.isNotEmpty)
          Gap(6, [
            SectionTitle(context.tr('Onde você está forte', 'Where you are strong')),
            for (final r in split.strong) row(r),
          ]),
        if (split.help.isNotEmpty)
          Gap(6, [
            SectionTitle(context.tr('Onde precisa de ajuda', 'Where you need help')),
            for (final r in split.help) row(r),
          ]),
        if (skippedAreas.isNotEmpty)
          Gap(6, [
            SectionTitle(context.tr('Ainda sem indicação', 'Not enough evidence yet')),
            for (final r in skippedAreas) row(r),
          ]),
        InfoCard(
          eyebrow: context.tr('AULA SUGERIDA', 'SUGGESTED NEXT LESSON'),
          padding: 11,
          radius: 14,
          children: [
            Text(suggestion, style: ts(15, 20, xb, p.text)),
            Text(
                context.tr('Comece com um exemplo guiado e depois tente sozinho.',
                    'Start with a worked example, then try on your own.'),
                style: ts(11, 15, md, p.muted)),
          ],
        ),
        Note(
            context.tr('Nossa equipe escreveu estas questões usando o currículo das escolas do Brasil (BNCC) e os temas do ENEM. Ainda estamos conferindo as etiquetas.',
                'Our team wrote these questions using Brazil\'s school curriculum (BNCC) and the ENEM topics. We\'re still double-checking the labels.'),
            icon: Ic.infoNote,
            weight: md),
        Note(
            context.tr('Questões puladas não contam como erro. Você pode escolher outra aula.',
                'Skipped questions aren’t counted as wrong. You can choose a different lesson.'),
            icon: Ic.infoNote,
            weight: md),
      ],
    );
  }
}
