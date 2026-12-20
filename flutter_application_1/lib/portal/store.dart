// Keeps the portal's state on this device across restarts: the study plan,
// the last check-in, saved questions, and the language and theme choices.
// Uses shared_preferences (local storage only; nothing leaves the device).
// A plan is stored as the choices that made it, and rebuilt by code.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../practice.dart';
import 'account.dart';
import 'checkins.dart';
import 'comic.dart';
import 'lessons.dart';
import 'plan.dart';
import 'questions.dart';
import 'student.dart';
import 'ui.dart';

const _kPlan = 'portal.plan.v1';
const _kCheckin = 'portal.checkin.v1';
const _kSaved = 'portal.saved.v1';
const _kEnglish = 'portal.english.v1';
const _kDark = 'portal.dark.v1';
const _kComic = 'portal.comic.v1';
const _kPractice = 'practice.progress.v1';
const _kAccount = 'portal.account.v1';
const _kSignedIn = 'portal.signedIn.v1';
const _kActiveKid = 'portal.activeKid.v1';

/// Every question that can be saved, with a stable id.
Map<String, McQuestion> _catalog() => {
      for (var i = 0; i < 15; i++) 'discount:$i': discountQuestion(i),
      'mainIdea': mainIdeaQuestion,
      for (var i = 0; i < waterQuestions.length; i++) 'water:$i': waterQuestions[i],
    };

String? questionId(McQuestion q) {
  for (final e in _catalog().entries) {
    if (e.value == q) return e.key;
  }
  return null;
}

Map<String, Object?> planToJson(StudyPlan p) => {
      'topic': p.topic.name,
      'goal': p.goal.name,
      'minutes': p.minutesPerDay,
      'days': p.daysPerWeek,
      'skipIntro': p.skippedIntro,
      'gaps': [for (final t in p.gaps) t.name],
      'done': p.done,
      'opened': p.opened,
    };

StudyPlan planFromJson(Map<String, dynamic> j) {
  final plan = buildPlan(
    topic: PlanTopic.values.byName(j['topic'] as String),
    goal: PlanGoal.values.byName(j['goal'] as String),
    minutesPerDay: j['minutes'] as int,
    daysPerWeek: j['days'] as int,
    skipIntro: j['skipIntro'] as bool,
    gaps: [for (final t in (j['gaps'] as List?) ?? const []) Topic.values.byName(t as String)],
  );
  plan.done = (j['done'] as int).clamp(0, plan.sessions.length);
  plan.opened = (j['opened'] as int? ?? plan.done - 1).clamp(-1, plan.sessions.length);
  return plan;
}

Map<String, Object?> checkinToJson(TopicResult r) => {
      'topic': r.topic.name,
      'asked': r.asked,
      'answered': r.answered,
      'right': r.right,
      'confidences': [for (final c in r.confidences) c.name],
    };

TopicResult checkinFromJson(Map<String, dynamic> j) {
  final r = TopicResult(Topic.values.byName(j['topic'] as String))
    ..asked = j['asked'] as int
    ..answered = j['answered'] as int
    ..right = j['right'] as int;
  r.confidences.addAll([
    for (final c in j['confidences'] as List) Confidence.values.byName(c as String)
  ]);
  return r;
}

bool _listening = false;

/// Loads what was saved, then saves every later change. Call once before
/// runApp. If storage fails, the app still runs; it just forgets on restart.
Future<void> loadPortalState() async {
  final SharedPreferences prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (e) {
    debugPrint('Portal storage unavailable: $e');
    return;
  }

  T? read<T>(String key, T Function(dynamic) parse) {
    final raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      return parse(jsonDecode(raw));
    } catch (e) {
      // Saved by an older or broken version: drop it rather than crash.
      debugPrint('Ignoring saved $key: $e');
      prefs.remove(key);
      return null;
    }
  }

  portalEnglish.value = prefs.getBool(_kEnglish) ?? portalEnglish.value;
  portalDark.value = prefs.getBool(_kDark) ?? portalDark.value;
  final comic = prefs.getString(_kComic);
  if (comic != null && ComicTheme.values.any((t) => t.name == comic)) {
    portalComic.value = ComicTheme.values.byName(comic);
  }
  lastCheckin.value = read(_kCheckin,
      (j) => [for (final r in j as List) checkinFromJson(r as Map<String, dynamic>)]);
  account.value = read(_kAccount, (j) => Account.fromJson(j as Map<String, dynamic>));
  // Stay signed in across restarts until the person taps "Sign out".
  signedIn.value = account.value != null && (prefs.getBool(_kSignedIn) ?? false);
  final kids = account.value?.kids.length ?? 0;
  activeKid.value = kids == 0 ? 0 : (prefs.getInt(_kActiveKid) ?? 0).clamp(0, kids - 1);
  myPlan.value = read(_kPlan, (j) => planFromJson(j as Map<String, dynamic>));
  final saved = read(_kSaved, (j) {
    final all = _catalog();
    return [
      for (final id in j as List)
        if (all[id] != null) all[id]!
    ];
  });
  if (saved != null) savedQuestions.value = saved;

  if (_listening) return;
  _listening = true;
  void save(String key, Object? value) {
    if (value == null) {
      prefs.remove(key);
    } else {
      prefs.setString(key, jsonEncode(value));
    }
  }

  myPlan.addListener(() {
    final p = myPlan.value;
    // Marking a day done sets the plan to null and back; skip the null blip.
    if (p != null) save(_kPlan, planToJson(p));
  });
  lastCheckin.addListener(() {
    final c = lastCheckin.value;
    save(_kCheckin, c == null ? null : [for (final r in c) checkinToJson(r)]);
  });
  account.addListener(() => save(_kAccount, account.value?.toJson()));
  savedQuestions.addListener(() => save(_kSaved, [
        for (final q in savedQuestions.value)
          if (questionId(q) != null) questionId(q)
      ]));
  signedIn.addListener(() => prefs.setBool(_kSignedIn, signedIn.value));
  activeKid.addListener(() => prefs.setInt(_kActiveKid, activeKid.value));
  portalEnglish.addListener(() => prefs.setBool(_kEnglish, portalEnglish.value));
  portalDark.addListener(() => prefs.setBool(_kDark, portalDark.value));
  portalComic.addListener(() => prefs.setString(_kComic, portalComic.value.name));
}

/// Loads the ENEM practice progress saved on this device, and saves it
/// again after every round or flag. Starts empty if storage fails.
Future<Progress> loadPracticeProgress() async {
  final SharedPreferences prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (e) {
    debugPrint('Practice storage unavailable: $e');
    return Progress();
  }
  var progress = Progress();
  final raw = prefs.getString(_kPractice);
  if (raw != null) {
    try {
      progress = Progress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Ignoring saved practice progress: $e');
      prefs.remove(_kPractice);
    }
  }
  Progress.onChanged = (p) => prefs.setString(_kPractice, jsonEncode(p.toJson()));
  return progress;
}

// ---------------------------------------------------------------- children

// On a parent's phone the student side belongs to one child at a time: the
// active child. Their practice, study plan and check-in are moved into the
// shared slots (the app's Progress, [myPlan], [lastCheckin]) when the parent
// picks that child, and written back to the child after every change. So two
// children sharing one phone never mix their work. A student's own account
// keeps using the shared slots directly.

Progress? _shared;
int? _learner; // which child's work is in the shared slots
bool _moving = false;

/// Starts keeping each child's work apart. Call once after loading, with
/// the app's practice progress. Calling again only swaps in [progress].
void followLearner(Progress progress) {
  final first = _shared == null;
  _shared = progress;
  _learner = null;
  if (first) {
    account.addListener(_follow);
    activeKid.addListener(_follow);
    myPlan.addListener(_keepPlan);
    lastCheckin.addListener(_keepCheckin);
    final save = Progress.onChanged;
    Progress.onChanged = (p) {
      save?.call(p);
      _keepPractice(p);
    };
  }
  _follow();
}

/// The child whose work is in the shared slots, if any.
Kid? _learnerKid() {
  final a = account.value, i = _learner;
  if (a == null || a.role != Role.parent || i == null || i >= a.kids.length) return null;
  return a.kids[i];
}

void _quietly(void Function() change) {
  _moving = true;
  try {
    change();
  } finally {
    _moving = false;
  }
}

void _follow() {
  if (_moving) return;
  final a = account.value;
  final progress = _shared;
  if (progress == null) return;
  if (a == null || a.role != Role.parent || a.kids.isEmpty) {
    _learner = null;
    return;
  }
  final index = activeKid.value.clamp(0, a.kids.length - 1);
  final kid = a.kids[index];
  if (index == _learner) {
    // Same child: only a check-in taken from the parent side can be new.
    if (!identical(lastCheckin.value, kid.results)) {
      _quietly(() => lastCheckin.value = kid.results);
    }
    return;
  }
  _quietly(() {
    if (a.kids.any((k) => k.legacy)) {
      // Saved before children had their own slots: what the phone has
      // belongs to the child who is active now.
      if (progress.sessions.isNotEmpty || progress.flags.isNotEmpty) {
        kid.practice = progress.toJson();
      }
      final p = myPlan.value;
      if (p != null) kid.plan = planToJson(p);
      kid.results ??= lastCheckin.value;
      for (final k in a.kids) {
        k.legacy = false;
      }
      account.changed();
    }
    final saved = kid.progress;
    progress.sessions
      ..clear()
      ..addAll(saved.sessions);
    progress.flags
      ..clear()
      ..addAll(saved.flags);
    StudyPlan? plan;
    try {
      plan = kid.plan == null ? null : planFromJson(kid.plan!);
    } catch (_) {
      plan = null;
    }
    myPlan.value = plan;
    lastCheckin.value = kid.results;
  });
  _learner = index;
}

void _keepPlan() {
  final kid = _learnerKid(), p = myPlan.value;
  // Marking a day done sets the plan to null and back; skip the null blip.
  if (_moving || kid == null || p == null) return;
  kid.plan = planToJson(p);
  _quietly(account.changed);
}

void _keepCheckin() {
  final kid = _learnerKid();
  if (_moving || kid == null) return;
  kid.results = lastCheckin.value;
  _quietly(account.changed);
}

void _keepPractice(Progress p) {
  final kid = _learnerKid();
  if (_moving || kid == null || !identical(p, _shared)) return;
  kid.practice = p.toJson();
  _quietly(account.changed);
}

/// The "delete my data" button: empties [progress] and the portal's state
/// in memory, then removes everything saved on this device.
Future<void> deleteMyData(Progress progress) async {
  progress.sessions.clear();
  progress.flags.clear();
  myPlan.value = null;
  lastCheckin.value = null;
  account.value = null;
  signedIn.value = false;
  welcoming.value = false;
  activeKid.value = 0;
  savedQuestions.value = [discountQuestion(0), mainIdeaQuestion];
  portalEnglish.value = false;
  portalDark.value = false;
  portalComic.value = ComicTheme.gibi;
  await clearPortalState();
}

/// Deletes everything the portal and the practice saved on this device.
Future<void> clearPortalState() async {
  final prefs = await SharedPreferences.getInstance();
  for (final k in [_kPlan, _kCheckin, _kSaved, _kEnglish, _kDark, _kComic, _kPractice, _kAccount, _kSignedIn, _kActiveKid]) {
    await prefs.remove(k);
  }
}

/// The "delete my data" button: asks first, then deletes everything.
Future<void> confirmDeleteMyData(BuildContext context, Progress progress) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(context.tr('Apagar seus dados?', 'Delete your data?')),
      content: Text(context.tr(
          'Isto apaga deste aparelho: sua conta, suas rodadas de prática e estrelas, as questões marcadas, seu plano de estudo, seu ponto de partida, as questões salvas e as escolhas de idioma e tema. Não dá para desfazer.',
          'This deletes from this phone: your account, your practice rounds and stars, flagged questions, your study plan, your starting point, saved questions and the language and theme choices. It cannot be undone.')),
      actions: [
        TextButton(
          key: const Key('delete-cancel'),
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(context.tr('Cancelar', 'Cancel')),
        ),
        FilledButton(
          key: const Key('delete-confirm'),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB3261E)),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(context.tr('Apagar', 'Delete')),
        ),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final done = context.tr('Pronto. Seus dados foram apagados deste aparelho.',
      'Done. Your data was deleted from this phone.');
  await deleteMyData(progress);
  messenger.showSnackBar(SnackBar(content: Text(done)));
}
