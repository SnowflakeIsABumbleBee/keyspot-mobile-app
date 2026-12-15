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
  DateTime? _started;
  bool _heardSpeech = false;

  /// Lautester Wert dieser Aufnahme in dBFS, für die Rückmeldung.
  double peakDb = -100;

  /// Wie lange schon aufgenommen wird.
  Duration get elapsed => _started == null ? Duration.zero : DateTime.now().difference(_started!);

  /// true, wenn das Mikrofon bisher nur digitale Stille liefert.
  bool get micSilent => peakDb < -90;

  Future<bool> hasPermission() => _rec.hasPermission();

  static Future<Directory> folder() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/aufnahmen');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  /// Ab dieser Lautstärke zählt es als Sprechen. Leise Stimmen über das
  /// Emulator Mikrofon liegen bei etwa -45 dBFS.
  static const double speechDb = -48;

  /// Im Fahrmodus etwas strenger: dann zählt vor allem die nahe Stimme am Handy,
  /// leisere Gespräche im Raum oder im Auto lösen seltener etwas aus.
  static const double driveSpeechDb = -42;

  /// Gerade gültige Schwelle, siehe [speechDb] und [driveSpeechDb].
  double threshold = speechDb;

  /// Beendet die Aufnahme: im Weckwort Modus das Segment, sonst [onSilence].
  void _end() {
    final c = _segment;
    if (c != null) {
      _segment = null;
      stop().then((f) => c.complete(heardSpeech ? f : null));
    } else {
      onSilence?.call();
    }
  }

  Completer<File?>? _segment;
  bool get inSegment => _segment != null;

  /// true, wenn in dieser Aufnahme jemand gesprochen hat.
  bool get heardSpeech => _heardSpeech;

  /// Weckwort Modus: lauscht, bis jemand einen kurzen Satz sagt, und gibt
  /// diesen Abschnitt zurück. null, wenn nichts gesagt wurde.
  Future<File?> segment() async {
    final c = Completer<File?>();
    _segment = c;
    try {
      await start(
        maxLength: const Duration(seconds: 7),
        pause: const Duration(milliseconds: 900),
        noSpeech: const Duration(seconds: 15),
      );
    } catch (e) {
      _segment = null;
      rethrow;
    }
    return c.future;
  }

  /// Bricht das Lauschen ab, zum Beispiel weil der Sprechknopf gedrückt wurde.
  Future<void> cancelSegment() async {
    final c = _segment;
    if (c == null) return;
    _segment = null;
    final f = await stop();
    if (f != null && f.existsSync()) f.deleteSync();
    if (!c.isCompleted) c.complete(null);
  }

  Future<void> start({
    Duration maxLength = const Duration(seconds: 30),
    Duration pause = const Duration(milliseconds: 2500),
    Duration noSpeech = const Duration(seconds: 10),
  }) async {
    final dir = await folder();
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    final path = '${dir.path}/$stamp.wav';
    await _rec.start(
      const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1),
      path: path,
    );
    recording = true;
    _heardSpeech = false;
    peakDb = -100;
    _lastLoud = DateTime.now();
    final started = DateTime.now();
    _started = started;
    DateTime? dropoutSince;
    _ampSub = _rec.onAmplitudeChanged(const Duration(milliseconds: 120)).listen((a) {
      // current ist dBFS, etwa -60 (still) bis 0 (laut).
      final now = DateTime.now();
      final db = a.current.isFinite ? a.current : -160.0;
      // Das Emulator Mikrofon liefert manchmal kurz reine Nullen (Aussetzer).
      // Das ist keine Sprechpause, deshalb zählt es nicht als Stille.
      if (db < -90) {
        dropoutSince ??= now;
        _lastLoud = now;
        onLevel?.call(0);
        // Liefert das Mikrofon lange gar nichts mehr, hören wir auf.
        if (now.difference(dropoutSince!) > const Duration(seconds: 6)) _end();
        return;
      }
      dropoutSince = null;
      if (db > peakDb) peakDb = db;
      onLevel?.call(((db + 62) / 3.5).clamp(0, 10).toDouble());
      if (db > threshold) {
        _lastLoud = now;
        if (now.difference(started) > const Duration(milliseconds: 300)) _heardSpeech = true;
      }
      final quietFor = now.difference(_lastLoud ?? now);
      if (_heardSpeech && quietFor > pause) {
        _end();
      } else if (!_heardSpeech && now.difference(started) > noSpeech) {
        // Lange nichts gesagt: aufhören.
        _end();
      }
    });
    _maxTimer = Timer(maxLength, _end);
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
