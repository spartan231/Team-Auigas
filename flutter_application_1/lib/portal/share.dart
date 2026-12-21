// Share with a parent, with no internet: the child's phone shows a QR code
// (and the same text code) holding a short summary of their work, and the
// parent's phone scans or pastes it. Nothing goes online.
//
// The summary has no name, nickname or password: only the grade, check-in
// counts by area, practice counts by skill and where the study plan is.
// The parent decides which of their children it belongs to.
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../app_scope.dart';
import '../practice.dart';
import 'account.dart';
import 'ai_plan.dart' show gradeLabel;
import 'checkins.dart';
import 'plan.dart';
import 'ui.dart';

const _prefix = 'AUG1.';

/// What a child's phone shares. Counts only, never names or answers.
class ShareSummary {
  ShareSummary({
    required this.grade,
    required this.made,
    required this.checkin,
    required this.skills,
    required this.rounds,
    this.plan,
  });

  final int grade;

  /// The day the code was made, as the child's phone says (yyyy-mm-dd).
  final String made;

  /// Check-in by area: answered and right.
  final List<TopicResult> checkin;

  /// Practice by skill: first try, with a hint, not yet.
  final Map<Skill, List<int>> skills;
  final int rounds;

  /// The study plan: topic, minutes a day, days done, days in all.
  final ({PlanTopic topic, int minutes, int done, int total})? plan;

  int get questions => skills.values.fold(0, (a, s) => a + s[0] + s[1] + s[2]);
  int get firstTry => skills.values.fold(0, (a, s) => a + s[0]);

  /// The skill with the most misses, if any.
  Skill? get weakest {
    Skill? worst;
    var most = 0;
    for (final e in skills.entries) {
      final misses = e.value[1] + e.value[2];
      if (misses > most) {
        most = misses;
        worst = e.key;
      }
    }
    return worst;
  }

  Map<String, Object?> toJson() => {
        'g': grade,
        'd': made,
        'c': [for (final r in checkin) [r.topic.name, r.asked, r.answered, r.right]],
        's': {for (final e in skills.entries) e.key.name: e.value},
        'r': rounds,
        if (plan != null) 'p': [plan!.topic.name, plan!.minutes, plan!.done, plan!.total],
      };

  static ShareSummary fromJson(Map<String, dynamic> j) {
    final p = j['p'] as List?;
    return ShareSummary(
      grade: j['g'] as int,
      made: j['d'] as String,
      checkin: [
        for (final c in (j['c'] as List))
          TopicResult(Topic.values.byName((c as List)[0] as String))
            ..asked = c[1] as int
            ..answered = c[2] as int
            ..right = c[3] as int
      ],
      skills: {
        for (final e in (j['s'] as Map).entries)
          Skill.values.byName(e.key as String): [for (final n in e.value as List) n as int]
      },
      rounds: j['r'] as int,
      plan: p == null
          ? null
          : (
              topic: PlanTopic.values.byName(p[0] as String),
              minutes: p[1] as int,
              done: p[2] as int,
              total: p[3] as int
            ),
    );
  }

  /// The summary of what is on this phone now.
  static ShareSummary fromPhone(Progress progress, {DateTime? now}) {
    final skills = <Skill, List<int>>{};
    for (final s in progress.sessions) {
      for (final a in s) {
        final c = skills.putIfAbsent(a.question.skill, () => [0, 0, 0]);
        c[a.outcome.index]++;
      }
    }
    final p = myPlan.value;
    final d = (now ?? DateTime.now()).toIso8601String().substring(0, 10);
    return ShareSummary(
      grade: currentGrade(),
      made: d,
      checkin: lastCheckin.value ?? const [],
      skills: skills,
      rounds: progress.sessions.length,
      plan: p == null
          ? null
          : (topic: p.topic, minutes: p.minutesPerDay, done: p.done, total: p.sessions.length),
    );
  }
}

/// The text in the QR code.
String shareCode(ShareSummary s) =>
    _prefix + base64Url.encode(utf8.encode(jsonEncode(s.toJson()))).replaceAll('=', '');

/// Reads a code from a QR or pasted text. Null if it isn't one of ours.
ShareSummary? readShareCode(String text) {
  final t = text.trim();
  if (!t.startsWith(_prefix) || t.length > 4000) return null;
  try {
    final body = base64Url.normalize(t.substring(_prefix.length));
    return ShareSummary.fromJson(jsonDecode(utf8.decode(base64Url.decode(body))) as Map<String, dynamic>);
  } catch (_) {
    return null;
  }
}

// ---------------------------------------------------------------- child

/// On the child's phone: the QR code and the same code as text.
class ShareWithParent extends StatelessWidget {
  const ShareWithParent({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final summary = ShareSummary.fromPhone(AppScope.of(context).progress);
    final code = shareCode(summary);
    return PortalPage(
      gap: 13,
      actions: [
        PButton(context.tr('Copiar o código', 'Copy the code'),
            key: const Key('share-copy'),
            icon: Ic.arrow,
            primary: false,
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (context.mounted) {
                portalNote(context, 'Código copiado. Envie para o seu responsável.',
                    'Code copied. Send it to your parent.');
              }
            }),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('MOSTRAR AO RESPONSÁVEL', 'SHARE WITH A PARENT'),
          title: context.tr('Mostre seu progresso', 'Show your progress'),
          subtitle: context.tr(
              'No celular do responsável: Portal da família → Atualizar do celular da criança → escanear ou colar o código.',
              'On your parent’s phone: Parent portal → Update from the child’s phone → scan or paste the code.'),
        ),
        Center(
          child: Container(
            key: const Key('share-qr'),
            padding: const EdgeInsets.all(12),
            decoration: comicPanel(p, fill: Colors.white, radius: 16, shadow: 4),
            child: Semantics(
              label: context.tr('Código QR com o seu resumo', 'QR code with your summary'),
              child: QrImageView(data: code, size: 230, backgroundColor: Colors.white),
            ),
          ),
        ),
        InfoCard(
          eyebrow: context.tr('O QUE VAI NO CÓDIGO', 'WHAT THE CODE HOLDS'),
          mint: true,
          children: [
            Text(
                context.tr(
                    'Só números: seu ano, quantas questões você acertou por tema, quantas rodadas fez e em que dia do plano está. Sem nome, apelido ou senha.',
                    'Only numbers: your grade, how many you got right by area, how many rounds you did and which day of your plan you’re on. No name, nickname or password.'),
                style: ts(12, 16, md, p.text)),
            Text(
                context.tr('Nada vai para a internet: o código passa de um celular para o outro.',
                    'Nothing goes online: the code goes from one phone to the other.'),
                style: ts(12, 16, b, p.text)),
          ],
        ),
        SelectableText(code,
            key: const Key('share-text'), maxLines: 3, style: ts(10, 13, md, p.muted)),
      ],
    );
  }
}

// ---------------------------------------------------------------- parent

/// The camera works on phones only; elsewhere (and in tests) the parent pastes.
bool get _canScan => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// On the parent's phone: scan or paste a child's code, for child [kid].
class UpdateFromChild extends StatefulWidget {
  const UpdateFromChild({super.key, required this.kid});
  final int kid;

  @override
  State<UpdateFromChild> createState() => _UpdateFromChildState();
}

class _UpdateFromChildState extends State<UpdateFromChild> {
  final text = TextEditingController();
  bool camera = false, done = false;
  String? problem;

  /// A code whose grade differs from the profile's, waiting for a second tap.
  String? gradeCheck;

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  void _use(String raw) {
    if (done) return;
    final s = readShareCode(raw);
    if (s == null) {
      setState(() => problem = context.tr(
          'Esse não é um código do $brandName. Peça para a criança abrir “Mostrar ao meu responsável”.',
          'That isn’t an $brandName code. Ask your child to open “Share with my parent”.'));
      return;
    }
    final a = account.value!;
    final kid = a.kids[widget.kid];
    // A different grade may mean another child's code: ask once before using it.
    if (s.grade != kid.grade && gradeCheck != raw.trim()) {
      setState(() {
        gradeCheck = raw.trim();
        problem = context.tr(
            'Este código é de alguém do ${gradeLabel(s.grade, false)}, mas ${kid.name} está no ${gradeLabel(kid.grade, false)}. Se for mesmo de ${kid.name}, toque em “Usar este código” de novo: a série de ${kid.name} passa a ser ${gradeLabel(s.grade, false)}.',
            'This code is from someone in ${gradeLabel(s.grade, true)}, but ${kid.name} is in ${gradeLabel(kid.grade, true)}. If it really is ${kid.name}’s, tap “Use this code” again: ${kid.name}’s grade becomes ${gradeLabel(s.grade, true)}.');
      });
      return;
    }
    done = true;
    kid.grade = s.grade; // the child's own phone knows their grade
    kid.shared = s.toJson();
    account.changed();
    portalNote(context, 'Atualizado com o celular de ${kid.name}.', 'Updated from ${kid.name}’s phone.');
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final kid = account.value!.kids[widget.kid];
    return PortalPage(
      gap: 13,
      actions: [
        PButton(context.tr('Usar este código', 'Use this code'),
            key: const Key('update-use'), icon: Ic.arrow, onTap: () => _use(text.text)),
      ],
      children: [
        PageIntro(
          eyebrow: context.tr('DO CELULAR DE ${kid.name.toUpperCase()}', 'FROM ${kid.name.toUpperCase()}’S PHONE'),
          title: context.tr('Atualizar o progresso', 'Update progress'),
          subtitle: context.tr(
              'No celular de ${kid.name}: Portal do estudante → Mostrar ao meu responsável.',
              'On ${kid.name}’s phone: Student portal → Share with my parent.'),
        ),
        if (_canScan)
          camera
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 280,
                    child: MobileScanner(
                      onDetect: (found) {
                        for (final c in found.barcodes) {
                          final v = c.rawValue;
                          if (v != null && v.startsWith(_prefix)) return _use(v);
                        }
                      },
                    ),
                  ),
                )
              : PButton(context.tr('Escanear o código QR', 'Scan the QR code'),
                  key: const Key('update-scan'),
                  icon: Ic.arrow,
                  onTap: () => setState(() => camera = true)),
        PortalField(
          key: const Key('update-code'),
          label: context.tr('Ou cole o código', 'Or paste the code'),
          controller: text,
          maxLength: 4000,
        ),
        if (problem != null) Note(problem!, key: const Key('update-problem'), icon: Ic.info, warn: true),
        Note(
            context.tr('Só números passam de um celular para o outro. Nada vai para a internet.',
                'Only numbers pass from one phone to the other. Nothing goes online.'),
            icon: Ic.lock,
            small: true),
        Text(
            context.tr('Você escolhe de quem é: este código vai para ${kid.name}.',
                'You choose whose it is: this code goes to ${kid.name}.'),
            style: ts(11, 15, md, p.muted)),
      ],
    );
  }
}
