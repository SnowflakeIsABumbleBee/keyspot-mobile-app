import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../config.dart';

/// Mikrofon und Vorlesen an einer Stelle.
///
/// Die App bekommt vom Betriebssystem nur den erkannten Text. Es wird kein Ton
/// gespeichert. Ist keine Spracherkennung da (zum Beispiel im Emulator ohne
/// Google App), meldet [sttAvailable] false und die App spielt Beispielsätze ab.
class VoiceService {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool sttAvailable = false;

  /// true, solange vorgelesen wird. Das Weckwort lauscht dann nicht,
  /// sonst hört die App sich selbst.
  bool speaking = false;

  /// Zählt jedes Vorlesen, damit das Weckwort eigene Sätze verwerfen kann.
  int speakCount = 0;

  /// Wann zuletzt vorgelesen wurde. Das Emulator Mikrofon liefert direkt
  /// danach einige Zeit nur Stille, deshalb wartet die Aufnahme kurz.
  DateTime lastSpokeEnd = DateTime.fromMillisecondsSinceEpoch(0);

  /// Wartet, bis seit dem letzten Vorlesen genug Zeit vergangen ist.
  Future<void> micReady({Duration gap = const Duration(milliseconds: 1500)}) async {
    final wait = lastSpokeEnd.add(gap).difference(DateTime.now());
    if (wait > Duration.zero) await Future<void>.delayed(wait);
  }
  String? lastError;

  /// Wird bei jeder Statusänderung der Erkennung aufgerufen
  /// ("listening", "notListening", "done").
  void Function(String status)? onStatus;
  void Function(String error)? onError;

  Future<void> init() async {
    try {
      sttAvailable = await _stt.initialize(
        onStatus: (s) => onStatus?.call(s),
        onError: (e) {
          lastError = e.errorMsg;
          onError?.call(e.errorMsg);
        },
      );
    } catch (e) {
      sttAvailable = false;
      lastError = e.toString();
    }
    try {
      // Ohne feste Engine bleibt das Vorlesen im Emulator manchmal stumm.
      final engines = await _tts.getEngines;
      if (engines is List && engines.contains(AppConfig.ttsEngine)) {
        await _tts.setEngine(AppConfig.ttsEngine);
      }
      await _tts.setVolume(1.0);
      await _tts.setLanguage(AppConfig.ttsLanguage);
      await _offlineVoice();
      await _tts.setSpeechRate(AppConfig.defaultSpeechRate);
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {
      // Vorlesen ist optional, die Karten stehen immer auch auf dem Schirm.
    }
  }

  bool get isListening => _stt.isListening;

  /// Wählt eine deutsche Stimme, die ohne Internet auskommt. Netzstimmen
  /// würden den vorgelesenen Text an einen Server schicken.
  Future<void> _offlineVoice() async {
    try {
      final voices = (await _tts.getVoices as List?) ?? const [];
      for (final v in voices) {
        final m = Map<String, dynamic>.from(v as Map);
        final locale = '${m['locale']}'.toLowerCase();
        final network = '${m['network_required']}' == '1' || '${m['name']}'.contains('network');
        if (locale.startsWith('de') && !network) {
          await _tts.setVoice({'name': '${m['name']}', 'locale': '${m['locale']}'});
          return;
        }
      }
    } catch (_) {}
  }

  Future<void> listen({
    required void Function(String words, bool isFinal) onResult,
    void Function(double level)? onLevel,
  }) async {
    await _tts.stop();
    await _stt.listen(
      onResult: (r) => onResult(r.recognizedWords, r.finalResult),
      onSoundLevelChange: onLevel,
      listenOptions: SpeechListenOptions(
        localeId: AppConfig.sttLocale,
        listenFor: AppConfig.listenFor,
        pauseFor: AppConfig.pauseFor,
        partialResults: true,
        listenMode: ListenMode.dictation,
        // Nur Erkennung auf dem Gerät, nichts geht an Google Server.
        onDevice: true,
        cancelOnError: true,
      ),
    );
  }

  Future<void> stopListening() => _stt.stop();

  Future<void> setRate(double rate) async {
    try {
      await _tts.setSpeechRate(rate);
    } catch (_) {}
  }

  /// Spricht den Text und kommt zurück, wenn er fertig gesprochen ist.
  /// false heißt: kein Vorlesen möglich, die App blättert dann nicht selbst weiter.
  Future<bool> speak(String text) async {
    speaking = true;
    speakCount++;
    try {
      final r = await _tts.speak(text);
      return r == 1 || r == true;
    } catch (_) {
      return false;
    } finally {
      speaking = false;
      lastSpokeEnd = DateTime.now();
    }
  }

  Future<void> stopSpeaking() async {
    try {
      if (speaking) lastSpokeEnd = DateTime.now();
      await _tts.stop();
    } catch (_) {}
  }
}
