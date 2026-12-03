import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Nimmt Sprache als WAV auf (16 kHz mono, so wie Whisper es mag).
///
/// Jede Aufnahme bleibt im App Ordner "aufnahmen" liegen und wird zusätzlich
/// vom Sprachserver auf dem PC im Aufnahmeordner gespeichert.
class Recorder {
  final AudioRecorder _rec = AudioRecorder();
  StreamSubscription<Amplitude>? _ampSub;
  Timer? _maxTimer;

  bool recording = false;

  /// Lautstärke 0 bis 10 für die Balken.
  void Function(double level)? onLevel;

  /// Wird gerufen, wenn nach dem Sprechen eine Pause kommt.
  void Function()? onSilence;

  DateTime? _lastLoud;
  bool _heardSpeech = false;

  Future<bool> hasPermission() => _rec.hasPermission();

  static Future<Directory> folder() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/aufnahmen');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Future<void> start({Duration maxLength = const Duration(seconds: 30), Duration pause = const Duration(milliseconds: 1600)}) async {
    final dir = await folder();
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    final path = '${dir.path}/$stamp.wav';
    await _rec.start(
      const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1),
      path: path,
    );
    recording = true;
    _heardSpeech = false;
    _lastLoud = DateTime.now();
    final started = DateTime.now();
    _ampSub = _rec.onAmplitudeChanged(const Duration(milliseconds: 120)).listen((a) {
      // current ist dBFS, etwa -60 (still) bis 0 (laut).
      final db = a.current.isFinite ? a.current : -60.0;
      final level = ((db + 55) / 5).clamp(0, 10).toDouble();
      onLevel?.call(level);
      final now = DateTime.now();
      if (db > -38) {
        _lastLoud = now;
        if (now.difference(started) > const Duration(milliseconds: 300)) _heardSpeech = true;
      }
      final quietFor = now.difference(_lastLoud ?? now);
      if (_heardSpeech && quietFor > pause) {
        onSilence?.call();
      } else if (!_heardSpeech && now.difference(started) > const Duration(seconds: 8)) {
        // Acht Sekunden nichts gesagt: aufhören.
        onSilence?.call();
      }
    });
    _maxTimer = Timer(maxLength, () => onSilence?.call());
  }

  /// Hört auf und gibt die Datei zurück.
  Future<File?> stop() async {
    if (!recording) return null;
    recording = false;
    _maxTimer?.cancel();
    await _ampSub?.cancel();
    _ampSub = null;
    final path = await _rec.stop();
    onLevel?.call(0);
    if (path == null) return null;
    final f = File(path);
    return f.existsSync() && f.lengthSync() > 2000 ? f : null;
  }

  Future<void> dispose() async {
    await _ampSub?.cancel();
    await _rec.dispose();
  }
}
