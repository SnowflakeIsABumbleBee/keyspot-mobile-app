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

  /// Microsoft Entra ID für „Mit Microsoft anmelden“ und Outlook (Microsoft Graph).
  /// Leer heißt: simuliert. Die Client ID kommt aus einer App Registrierung im
  /// Azure Portal des keyspot Tenants und wird beim Bauen mitgegeben:
  /// flutter run --dart-define=KEYSPOT_MS_CLIENT_ID=...
  /// Sie ist kein Geheimnis, ein Schlüssel wird für Apps nicht gebraucht.
  static const String msClientId = String.fromEnvironment('KEYSPOT_MS_CLIENT_ID');
  static const String msTenant = String.fromEnvironment('KEYSPOT_MS_TENANT', defaultValue: 'organizations');
  static const List<String> msScopes = ['openid', 'profile', 'email', 'offline_access', 'User.Read', 'Calendars.Read'];
  static bool get microsoftReady => msClientId.isNotEmpty;

  /// Google Sprachausgabe, im Emulator Image mit Play Store vorhanden.
  static const String ttsEngine = 'com.google.android.tts';
}
