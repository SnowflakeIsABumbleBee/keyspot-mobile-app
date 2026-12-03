/// Einstellungen der App an einer Stelle.
///
/// Alles hier ist für den Prototyp gedacht. Eine echte keyspot Verbindung
/// gibt es noch nicht (Annahme A1), deshalb arbeitet die App mit erfundenen
/// Beispieldaten aus `data/demo_data.dart`.
class AppConfig {
  /// Sprache für Spracherkennung und Vorlesen.
  static const String sttLocale = 'de_DE';
  static const String ttsLanguage = 'de-DE';

  /// Vorlesetempo, 0.5 ist bei flutter_tts auf Android normales Tempo.
  static const double defaultSpeechRate = 0.5;

  /// Wie lange die Erkennung nach einer Sprechpause weiter zuhört.
  static const Duration pauseFor = Duration(seconds: 3);

  /// Längste Aufnahme pro Knopfdruck.
  static const Duration listenFor = Duration(seconds: 30);

  /// Name in der Begrüßung.
  static const String userName = 'Vika';

  /// Nur Demo: es gibt keine echte Verbindung und es wird nichts versendet.
  static const bool demoMode = true;

  /// Lokaler keyspot Dienst auf dem PC (Whisper, Gemma, Abgleich, siehe server/).
  /// 127.0.0.1 ist das Handy selbst. Nur wenn das USB Kabel steckt, leitet
  /// der PC diese Adresse per `adb reverse` auf sich um. Kein WLAN, keine Cloud.
  static const String serverUrl =
      String.fromEnvironment('KEYSPOT_SERVER', defaultValue: 'http://127.0.0.1:8765');

  /// Google Sprachausgabe, im Emulator Image mit Play Store vorhanden.
  static const String ttsEngine = 'com.google.android.tts';
}
