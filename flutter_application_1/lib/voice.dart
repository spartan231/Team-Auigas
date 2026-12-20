import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Optional voice layer: speech-to-text for questions, text-to-speech for
/// answers, both in Brazilian Portuguese. Everything is created lazily and
/// every call fails soft, so the text chat always works without a microphone.
class VoiceService {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _sttReady = false;
  bool _ttsReady = false;

  /// Set once the person agrees to the microphone notice, for this run only.
  bool consented = false;

  bool get listening => _stt.isListening;

  Future<bool> _initStt() async {
    if (_sttReady) return true;
    try {
      _sttReady = await _stt.initialize();
    } catch (_) {
      _sttReady = false;
    }
    return _sttReady;
  }

  /// Starts listening. Calls [onText] with partial and final text.
  /// Returns false if speech recognition is unavailable or not allowed.
  Future<bool> listen(void Function(String text, bool isFinal) onText) async {
    if (!await _initStt()) return false;
    var localeId = 'pt_BR';
    try {
      final locales = await _stt.locales();
      final pt = locales.where((l) => l.localeId.replaceAll('-', '_') == 'pt_BR');
      if (pt.isNotEmpty) localeId = pt.first.localeId;
    } catch (_) {}
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        partialResults: true,
        localeId: localeId,
        pauseFor: const Duration(seconds: 3),
      ),
      onResult: (r) => onText(r.recognizedWords, r.finalResult),
    );
    return true;
  }

  Future<void> stopListening() async {
    if (_sttReady) await _stt.stop();
  }

  String? _ttsLanguage;

  /// Reads [text] aloud in Brazilian Portuguese, or in English when the app
  /// is in English. Uses the phone's own voice: the most natural one it has
  /// offline, at an everyday speaking speed.
  Future<void> speak(String text, {bool english = false}) async {
    try {
      final language = english ? 'en-US' : 'pt-BR';
      if (!_ttsReady) {
        await _tts.setSpeechRate(0.5); // Android's normal speed; slower sounded robotic
        await _tts.setPitch(1.0);
        await _tts.awaitSpeakCompletion(false);
        _ttsReady = true;
      }
      if (_ttsLanguage != language) {
        await _tts.setLanguage(language);
        final voice = bestVoice(await _tts.getVoices as List? ?? const [], language);
        if (voice != null) await _tts.setVoice(voice);
        _ttsLanguage = language;
      }
      await _tts.stop();
      await _tts.speak(spoken(text));
    } catch (_) {}
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}


/// The most natural voice for [language] from the phone's list: highest
/// quality first, then one that works offline (no mobile data). Returns the
/// {name, locale} map setVoice takes, or null to keep the phone's default.
Map<String, String>? bestVoice(List voices, String language) {
  String norm(Object? l) => '$l'.replaceAll('_', '-').toLowerCase();
  final want = language.toLowerCase();
  int score(Map v) {
    final q = '${v['quality'] ?? ''}'.toLowerCase();
    final name = '${v['name'] ?? ''}'.toLowerCase();
    var n = switch (q) {
      'premium' => 500,
      'enhanced' => 400,
      _ => int.tryParse(q) ?? 300, // Android: 100 very low … 500 very high
    };
    final online = '${v['network_required'] ?? ''}' == '1' || name.contains('network');
    if (!online) n += 50;
    if (name.contains('compact') || name.contains('eloquence')) n -= 200; // older, flatter voices
    return n;
  }

  final mine = [
    for (final v in voices)
      if (v is Map && norm(v['locale']) == want) v
  ]..sort((a, b) => score(b).compareTo(score(a)));
  if (mine.isEmpty) return null;
  return {'name': '${mine.first['name']}', 'locale': '${mine.first['locale']}'};
}

/// Text as a person would say it: "R$ 40" becomes "40 reais", symbols the
/// voice would spell out become pauses.
String spoken(String text) {
  var t = text.replaceAllMapped(RegExp(r'R\$\s?(\d[\d.]*(?:,\d+)?)'), (m) {
    final n = m[1]!;
    final one = n == '1' || n == '1,00';
    return '$n ${one ? 'real' : 'reais'}'; // the currency's name in both languages
  });
  t = t
      .replaceAll(RegExp(r'\s*[·→]\s*'), ', ')
      .replaceAll('•', '')
      .replaceAll(RegExp(r'\s*\n+\s*'), '. ')
      .replaceAll(RegExp(r'\s{2,}'), ' ');
  return t.trim();
}
