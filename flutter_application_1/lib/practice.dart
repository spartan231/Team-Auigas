import 'dart:math';

import 'package:flutter/foundation.dart' show ValueNotifier;

/// ENEM-style percentage practice. Every question is built by code from a
/// template and every answer is computed here, so no shown answer is guessed
/// or AI-written. Works fully offline.
enum Skill { percentOf, discount, increase, whatPercent }

class Question {
  Question({
    required this.skill,
    required this.pt,
    required this.en,
    required this.answer,
    required this.money,
    required this.hintPt,
    required this.hintEn,
    required this.solutionPt,
    required this.solutionEn,
    this.options = const [],
  });

  final Skill skill;

  /// Four choices in display order: the answer and three common mistakes,
  /// all computed by code. Empty for rounds saved before practice had choices.
  final List<double> options;
  final String pt;
  final String en;
  final double answer;

  /// True if the answer is in reais (R$), false if it is a percent.
  final bool money;
  final String hintPt;
  final String hintEn;
  final String solutionPt;
  final String solutionEn;

  Map<String, Object?> toJson() => {
        'skill': skill.name,
        'pt': pt,
        'en': en,
        'answer': answer,
        'money': money,
        'hintPt': hintPt,
        'hintEn': hintEn,
        'solutionPt': solutionPt,
        'solutionEn': solutionEn,
        'options': options,
      };

  static Question fromJson(Map<String, dynamic> j) => Question(
        skill: Skill.values.byName(j['skill'] as String),
        pt: j['pt'] as String,
        en: j['en'] as String,
        answer: (j['answer'] as num).toDouble(),
        money: j['money'] as bool,
        hintPt: j['hintPt'] as String,
        hintEn: j['hintEn'] as String,
        solutionPt: j['solutionPt'] as String,
        solutionEn: j['solutionEn'] as String,
        options: [for (final o in (j['options'] as List?) ?? const []) (o as num).toDouble()],
      );

  String get answerLabel => label(answer);

  /// A value as shown on a choice: "R$ 36", "25%", or a plain count ("50")
  /// for "percent of a number", whose answer is students, customers or points.
  String label(double v) => money
      ? 'R\$ ${fmt(v)}'
      : skill == Skill.percentOf
          ? fmt(v)
          : '${fmt(v)}%';

  /// Index of the right choice in [options].
  int get answerIndex => options.indexWhere((o) => (o - answer).abs() < 0.01);

  /// Accepts "30", "30%", "R$ 30", "30,00", "30.5" or "R$ 1.200,00".
  bool check(String input) {
    final value = parseNumber(input);
    return value != null && (value - answer).abs() < 0.01;
  }
}

/// Reads the first number in [input], Brazilian or English style.
double? parseNumber(String input) {
  final match = RegExp(r'\d[\d.,]*').firstMatch(input);
  if (match == null) return null;
  var s = match.group(0)!;
  if (s.endsWith(',') || s.endsWith('.')) s = s.substring(0, s.length - 1);
  final lastComma = s.lastIndexOf(',');
  final lastDot = s.lastIndexOf('.');
  if (lastComma > lastDot) {
    // 1.200,50 -> 1200.50
    s = s.replaceAll('.', '').replaceAll(',', '.');
  } else if (lastDot > lastComma && lastComma >= 0) {
    // 1,200.50 -> 1200.50
    s = s.replaceAll(',', '');
  } else if (lastDot >= 0 && s.length - lastDot - 1 == 3 && lastComma < 0) {
    // 1.200 is a thousands separator in Brazil
    s = s.replaceAll('.', '');
  }
  return double.tryParse(s);
}

String fmt(double v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(2).replaceAll('.', ',');
}

const skillNamesPt = {
  Skill.percentOf: 'Porcentagem de um valor',
  Skill.discount: 'Desconto',
  Skill.increase: 'Aumento',
  Skill.whatPercent: 'Qual é a porcentagem?',
};

const skillNamesEn = {
  Skill.percentOf: 'Percent of a number',
  Skill.discount: 'Discount',
  Skill.increase: 'Increase',
  Skill.whatPercent: 'What percent is it?',
};

class QuestionMaker {
  QuestionMaker([Random? random]) : _r = random ?? Random();

  final Random _r;

  static const _percents = [10, 20, 25, 30, 40, 50, 75];

  T _pick<T>(List<T> list) => list[_r.nextInt(list.length)];

  /// A multiple of 20, so every percent above gives a whole number.
  int _base(int min, int max) {
    final steps = (max - min) ~/ 20;
    return min + 20 * _r.nextInt(steps + 1);
  }

  /// The answer plus three wrong choices from [mistakes] (common slips),
  /// topped up with nearby values if two slips give the same number.
  List<double> _choices(double answer, List<double> mistakes, double step) {
    bool same(double a, double b) => (a - b).abs() < 0.01;
    final wrong = <double>[];
    for (final m in [...mistakes, for (var k = 1; k <= 6; k++) ...[answer + k * step, answer - k * step]]) {
      if (wrong.length == 3) break;
      if (m > 0 && !same(m, answer) && !wrong.any((w) => same(w, m))) wrong.add(m);
    }
    return [answer, ...wrong]..shuffle(_r);
  }

  Question make(Skill skill) {
    switch (skill) {
      case Skill.percentOf:
        final p = _pick(_percents);
        final n = _base(40, 400);
        final a = p * n / 100;
        final ctx = _pick([
          ('Numa escola com $n alunos, $p% vão de ônibus. Quantos alunos vão de ônibus?',
              'In a school with $n students, $p% take the bus. How many take the bus?'),
          ('Uma barbearia atendeu $n clientes no mês. $p% voltaram na semana seguinte. Quantos clientes voltaram?',
              'A barbershop served $n customers this month. $p% came back the next week. How many came back?'),
          ('Uma prova tem $n pontos. Ana fez $p% dos pontos. Quantos pontos ela fez?',
              'A test is worth $n points. Ana got $p% of the points. How many points did she get?'),
        ]);
        return Question(
          skill: skill,
          pt: ctx.$1,
          en: ctx.$2,
          answer: a,
          money: false,
          hintPt: '$p% quer dizer $p de cada 100. Faça $n × $p ÷ 100.',
          hintEn: '$p% means $p out of every 100. Work out $n × $p ÷ 100.',
          solutionPt: '$n × $p ÷ 100 = ${fmt(a)}',
          solutionEn: '$n × $p ÷ 100 = ${fmt(a)}',
          // Slips: the part that is left, ÷10 instead of ÷100, the percent itself.
          options: _choices(a, [n - a, n * p / 10, p.toDouble()], 10),
        );
      case Skill.discount:
        final p = _pick(_percents.where((p) => p <= 50).toList());
        final price = _base(40, 400);
        final off = p * price / 100;
        final a = price - off;
        final item = _pick([('um tênis', 'a pair of sneakers'),
          ('uma mochila', 'a backpack'), ('um celular usado', 'a used phone')]);
        return Question(
          skill: skill,
          pt: '${_cap(item.$1)} custa R\$ $price. Na promoção, tem $p% de desconto. Quanto fica o preço?',
          en: '${_cap(item.$2)} costs R\$ $price. On sale, it is $p% off. What is the new price?',
          answer: a,
          money: true,
          hintPt: 'Primeiro ache o desconto: $price × $p ÷ 100. Depois tire do preço.',
          hintEn: 'First find the discount: $price × $p ÷ 100. Then take it off the price.',
          solutionPt: 'Desconto: $price × $p ÷ 100 = ${fmt(off)}. Preço: $price − ${fmt(off)} = ${fmt(a)}',
          solutionEn: 'Discount: $price × $p ÷ 100 = ${fmt(off)}. Price: $price − ${fmt(off)} = ${fmt(a)}',
          // Slips: only the discount, the percent taken off as reais, discount added.
          options: _choices(a, [off, (price - p).toDouble(), price + off], 10),
        );
      case Skill.increase:
        final p = _pick([10, 20, 25, 50]);
        final price = _base(20, 200);
        final up = p * price / 100;
        final a = price + up;
        final item = _pick([('O corte de cabelo', 'A haircut'),
          ('A conta de luz', 'The electricity bill'), ('O lanche da cantina', 'The school snack')]);
        return Question(
          skill: skill,
          pt: '${item.$1} custava R\$ $price e subiu $p%. Quanto custa agora?',
          en: '${item.$2} cost R\$ $price and went up $p%. How much is it now?',
          answer: a,
          money: true,
          hintPt: 'Ache o aumento: $price × $p ÷ 100. Depois some ao preço antigo.',
          hintEn: 'Find the increase: $price × $p ÷ 100. Then add it to the old price.',
          solutionPt: 'Aumento: $price × $p ÷ 100 = ${fmt(up)}. Novo preço: $price + ${fmt(up)} = ${fmt(a)}',
          solutionEn: 'Increase: $price × $p ÷ 100 = ${fmt(up)}. New price: $price + ${fmt(up)} = ${fmt(a)}',
          // Slips: only the increase, the percent added as reais, increase taken off.
          options: _choices(a, [up, (price + p).toDouble(), price - up], 10),
        );
      case Skill.whatPercent:
        final p = _pick(_percents);
        final total = _pick([20, 40, 80, 200]);
        final part = p * total ~/ 100;
        return Question(
          skill: skill,
          pt: 'Uma turma fez um simulado com $total questões. Pedro acertou $part. Que porcentagem ele acertou?',
          en: 'A class took a practice test with $total questions. Pedro got $part right. What percent did he get right?',
          answer: p.toDouble(),
          money: false,
          hintPt: 'Divida o que ele acertou pelo total e multiplique por 100: $part ÷ $total × 100.',
          hintEn: 'Divide what he got right by the total, then multiply by 100: $part ÷ $total × 100.',
          solutionPt: '$part ÷ $total × 100 = $p%',
          solutionEn: '$part ÷ $total × 100 = $p%',
          // Slips: the count itself, the part missed, ÷ the other way round.
          options: _choices(p.toDouble(), [part.toDouble(), (100 - p).toDouble(), total * 100 / part], 5),
        );
    }
  }

  /// One question per skill, then one more for the weakest skill so far
  /// (or a random one), in a mixed order.
  List<Question> session({Skill? focus}) {
    final skills = [...Skill.values]..shuffle(_r);
    skills.add(focus ?? _pick(Skill.values));
    return [for (final s in skills) make(s)];
  }

  static String _cap(String s) => s[0].toUpperCase() + s.substring(1);
}

enum Outcome { firstTry, withHint, notYet }

class Answered {
  Answered(this.question, this.outcome);
  final Question question;
  final Outcome outcome;
}

class Flag {
  Flag(this.question, this.reason);
  final Question question;
  final String reason;
}

/// Practice progress. Saved on this device only (see portal/store.dart);
/// nothing is sent. Holds questions and outcomes, no names.
class Progress {
  final sessions = <List<Answered>>[];
  final flags = <Flag>[];

  /// Set by the app to save progress after each change. Null in tests.
  static void Function(Progress)? onChanged;

  /// Ticks after any change, so screens that show practice (the home page)
  /// refresh when the student comes back to them.
  static final saved = ValueNotifier<int>(0);

  /// Call after adding a round or a flag.
  void changed() {
    onChanged?.call(this);
    saved.value++;
  }

  Map<String, Object?> toJson() => {
        'sessions': [
          for (final s in sessions)
            [
              for (final a in s) {'q': a.question.toJson(), 'outcome': a.outcome.name}
            ]
        ],
        'flags': [
          for (final f in flags) {'q': f.question.toJson(), 'reason': f.reason}
        ],
      };

  static Progress fromJson(Map<String, dynamic> j) {
    final p = Progress();
    for (final s in j['sessions'] as List) {
      p.sessions.add([
        for (final a in s as List)
          Answered(Question.fromJson(a['q'] as Map<String, dynamic>),
              Outcome.values.byName(a['outcome'] as String))
      ]);
    }
    for (final f in j['flags'] as List) {
      p.flags.add(Flag(Question.fromJson(f['q'] as Map<String, dynamic>), f['reason'] as String));
    }
    return p;
  }

  int stars(List<Answered> s) =>
      s.where((a) => a.outcome == Outcome.firstTry).length * 2 +
      s.where((a) => a.outcome == Outcome.withHint).length;

  /// The skill with the most misses across all sessions, if any.
  Skill? weakest() {
    final misses = <Skill, int>{};
    for (final s in sessions) {
      for (final a in s) {
        if (a.outcome != Outcome.firstTry) {
          misses[a.question.skill] = (misses[a.question.skill] ?? 0) + 1;
        }
      }
    }
    if (misses.isEmpty) return null;
    return misses.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }
}

/// A badge earned from saved practice. Badges reward effort as well as
/// right answers, are only shown to the learner, and are never ranked.
class PracticeBadge {
  const PracticeBadge(this.id, this.pt, this.en, this.howPt, this.howEn, this.goal, this.count);
  final String id, pt, en, howPt, howEn;

  /// How many are needed, and how many the learner has so far.
  final int goal, count;
  bool get earned => count >= goal;
  int get left => earned ? 0 : goal - count;
}

/// Works out every badge from [p]. Pure code; nothing is stored beyond
/// the rounds themselves.
List<PracticeBadge> badgesFor(Progress p) {
  final all = [for (final s in p.sessions) ...s];
  final firstTry = all.where((a) => a.outcome == Outcome.firstTry);
  final skills = {for (final a in firstTry) a.question.skill};
  final perfect = p.sessions.any((s) => s.isNotEmpty && s.every((a) => a.outcome == Outcome.firstTry));
  return [
    PracticeBadge('first', 'Primeira rodada', 'First round', 'Termine uma rodada.', 'Finish a round.', 1,
        p.sessions.length),
    PracticeBadge('hint', 'Não desistiu', 'Kept going', 'Acerte uma questão depois da dica.',
        'Get one right after the hint.', 1,
        all.where((a) => a.outcome == Outcome.withHint).length),
    PracticeBadge('three', 'Três rodadas', 'Three rounds', 'Termine 3 rodadas.', 'Finish 3 rounds.', 3,
        p.sessions.length),
    PracticeBadge('ten', '10 de primeira', '10 first try', 'Acerte 10 questões de primeira.',
        'Get 10 right on the first try.', 10, firstTry.length),
    PracticeBadge('skills', 'As 4 habilidades', 'All 4 skills',
        'Acerte de primeira uma questão de cada tipo.', 'Get each type right on the first try.',
        Skill.values.length, skills.length),
    PracticeBadge('perfect', 'Rodada perfeita', 'Perfect round', 'Acerte tudo de primeira numa rodada.',
        'Get a whole round right on the first try.', 1, perfect ? 1 : 0),
    PracticeBadge('flag', 'Olho atento', 'Sharp eye', 'Marque uma questão para a equipe revisar.',
        'Flag a question for the team to review.', 1, p.flags.length),
  ];
}
