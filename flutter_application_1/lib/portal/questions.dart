// Multiple-choice practice questions for the portal. The math is computed
// here, never typed by hand, so the answer key cannot drift from the text.

class McQuestion {
  const McQuestion({
    required this.eyebrowPt,
    required this.eyebrowEn,
    required this.leadPt,
    required this.leadEn,
    required this.askPt,
    required this.askEn,
    required this.options,
    this.optionsEn,
    required this.answer,
    required this.hintPt,
    required this.hintEn,
    required this.whyPt,
    required this.whyEn,
    String? savedTitlePt,
    String? savedTitleEn,
    String? savedSubPt,
    String? savedSubEn,
  })  : savedTitlePt = savedTitlePt ?? leadPt,
        savedTitleEn = savedTitleEn ?? leadEn,
        savedSubPt = savedSubPt ?? askPt,
        savedSubEn = savedSubEn ?? askEn;

  /// Subject and grade, such as "MATEMÁTICA · 7º ANO".
  final String eyebrowPt, eyebrowEn;

  /// Big first line of the prompt, then the question itself.
  final String leadPt, leadEn, askPt, askEn;
  final List<String> options;

  /// English choices when they differ from [options] (money does not).
  final List<String>? optionsEn;
  final int answer;
  final String hintPt, hintEn;

  /// Worked explanation shown after "check".
  final String whyPt, whyEn;

  /// How the question appears in "My saved questions".
  final String savedTitlePt, savedTitleEn, savedSubPt, savedSubEn;

  bool isRight(int choice) => choice == answer;

  // Two copies of the same question count as one in the saved list.
  @override
  bool operator ==(Object other) =>
      other is McQuestion && other.leadPt == leadPt && other.askPt == askPt;

  @override
  int get hashCode => Object.hash(leadPt, askPt);
}

String brl(num v) =>
    'R\$ ${v == v.roundToDouble() ? v.toInt() : v.toStringAsFixed(2).replaceAll('.', ',')}';

class _Item {
  const _Item(this.pt, this.en, this.price, this.pct, this.askPay);
  final String pt, en;
  final int price, pct;
  final bool askPay;
}

const _items = [
  _Item('Um caderno', 'A notebook', 40, 15, false),
  _Item('Uma mochila', 'A backpack', 80, 10, true),
  _Item('Um tênis', 'A pair of sneakers', 120, 25, false),
  _Item('Uma camiseta', 'A T-shirt', 50, 20, true),
  _Item('Um estojo', 'A pencil case', 20, 5, false),
  _Item('Um boné', 'A cap', 60, 15, true),
  _Item('Um livro', 'A book', 30, 10, false),
  _Item('Uma garrafa', 'A water bottle', 24, 25, true),
  _Item('Um fone', 'A pair of headphones', 90, 20, false),
  _Item('Uma bola', 'A ball', 70, 10, true),
  _Item('Um guarda-chuva', 'An umbrella', 36, 25, false),
  _Item('Uma lancheira', 'A lunch box', 40, 5, true),
  _Item('Um jogo', 'A board game', 100, 15, false),
  _Item('Uma blusa', 'A sweater', 60, 20, true),
  _Item('Uma calculadora', 'A calculator', 80, 5, false),
];

String _hintPt(int pct, int price) => switch (pct) {
      5 => 'Dica do Augustos: 5% é a metade de 10% de $price.',
      10 => 'Dica do Augustos: 10% é dividir $price por 10.',
      15 => 'Dica do Augustos: some 10% e 5% de $price.',
      20 => 'Dica do Augustos: 20% é o dobro de 10% de $price.',
      _ => 'Dica do Augustos: 25% é um quarto de $price.',
    };

String _hintEn(int pct, int price) => switch (pct) {
      5 => "Augustos' hint: 5% is half of 10% of $price.",
      10 => "Augustos' hint: 10% means dividing $price by 10.",
      15 => "Augustos' hint: add 10% and 5% of $price.",
      20 => "Augustos' hint: 20% is double 10% of $price.",
      _ => "Augustos' hint: 25% is one quarter of $price.",
    };

McQuestion discountQuestion(int i) {
  final it = _items[i % _items.length];
  num save(int pct) => it.price * pct / 100;
  num value(int pct) => it.askPay ? it.price - save(pct) : save(pct);
  // Wrong choices use the percentage 5 points below and above.
  final pcts = [it.pct - 5, it.pct, it.pct + 5].where((p) => p > 0).toList();
  if (pcts.length < 3) pcts.add(it.pct + 10);
  final values = pcts.map(value).toList()..sort();
  final right = value(it.pct);
  final s = save(it.pct);
  return McQuestion(
    eyebrowPt: 'MATEMÁTICA · 7º ANO',
    eyebrowEn: 'MATH · 7TH GRADE',
    leadPt: '${it.pt} custa ${brl(it.price)}.',
    leadEn: '${it.en} costs ${brl(it.price)}.',
    askPt: it.askPay
        ? 'Com ${it.pct}% de desconto, quanto você paga?'
        : 'Com ${it.pct}% de desconto, quanto você economiza?',
    askEn: it.askPay
        ? 'With a ${it.pct}% discount, how much do you pay?'
        : 'With a ${it.pct}% discount, how much do you save?',
    options: values.map(brl).toList(),
    answer: values.indexOf(right),
    hintPt: _hintPt(it.pct, it.price),
    hintEn: _hintEn(it.pct, it.price),
    whyPt: it.askPay
        ? '${it.pct}% de ${brl(it.price)} é ${brl(s)}. ${brl(it.price)} − ${brl(s)} = ${brl(right)}.'
        : '${it.pct}% de ${brl(it.price)} é ${brl(s)}.',
    whyEn: it.askPay
        ? '${it.pct}% of ${brl(it.price)} is ${brl(s)}. ${brl(it.price)} − ${brl(s)} = ${brl(right)}.'
        : '${it.pct}% of ${brl(it.price)} is ${brl(s)}.',
    savedTitlePt: 'Desconto em ${it.pt.toLowerCase()}',
    savedTitleEn: 'A discount on ${it.en.toLowerCase().replaceFirst(RegExp(r'^an? '), 'a ')}',
    savedSubPt: 'Porcentagens · prática não oficial',
    savedSubEn: 'Percentages · unofficial practice',
  );
}

List<McQuestion> discountSet(int n) => [for (var i = 0; i < n; i++) discountQuestion(i)];

/// The reading question that starts in the saved list, as in the design.
const mainIdeaQuestion = McQuestion(
  eyebrowPt: 'PORTUGUÊS · 7º ANO',
  eyebrowEn: 'PORTUGUESE · 7TH GRADE',
  leadPt: 'Leia o parágrafo.',
  leadEn: 'Read the paragraph.',
  askPt: '“Na feira de domingo, Dona Rita vende frutas desde cedo. Ela conhece '
      'cada cliente pelo nome e separa as melhores mangas para quem pede.” '
      'Qual frase resume a ideia principal?',
  askEn: '“At the Sunday market, Dona Rita sells fruit from early morning. She '
      'knows every customer by name and saves the best mangoes for anyone who '
      'asks.” Which sentence sums up the main idea?',
  options: [
    'Dona Rita cuida bem dos clientes da feira.',
    'A feira só abre no domingo.',
    'Manga é a fruta mais cara.',
  ],
  optionsEn: [
    'Dona Rita takes good care of her customers.',
    'The market only opens on Sunday.',
    'Mangoes are the most expensive fruit.',
  ],
  answer: 0,
  hintPt: 'Dica do Augustos: procure o que o parágrafo inteiro mostra, não um detalhe.',
  hintEn: "Augustos' hint: look for what the whole paragraph shows, not one detail.",
  whyPt: 'As duas frases mostram como Dona Rita trata os clientes.',
  whyEn: 'Both sentences show how Dona Rita treats her customers.',
  savedTitlePt: 'A ideia de um parágrafo',
  savedTitleEn: 'The main idea of a paragraph',
  savedSubPt: 'Leitura · prática não oficial',
  savedSubEn: 'Reading · unofficial practice',
);
