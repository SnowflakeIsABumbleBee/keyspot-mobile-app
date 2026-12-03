/// Anmeldung wie in der keyspot Software, im Prototyp nur simuliert.
///
/// Die echte keyspot Plattform meldet mit E-Mail und Passwort (JWT) oder über
/// Microsoft Entra an. Diese App tut nur so: Es wird nichts an einen Server
/// geschickt und kein Passwort gespeichert (Annahme A7).
library;

class Session {
  const Session({
    required this.name,
    required this.email,
    required this.company,
    required this.roles,
    required this.features,
    required this.viaMicrosoft,
  });

  final String name;
  final String email;
  final String company;
  final List<String> roles;
  final List<String> features;
  final bool viaMicrosoft;

  String get firstName => name.split(' ').first;

  String get initials {
    final parts = name.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

class AuthError implements Exception {
  const AuthError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Prüft die Eingaben so, wie es das Formular der Plattform tut.
/// Gibt null zurück, wenn alles passt, sonst den Hinweis für das Feld.
String? validateEmail(String email) {
  final e = email.trim();
  if (e.isEmpty) return 'Bitte E-Mail Adresse eingeben.';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) return 'Das ist keine gültige E-Mail Adresse.';
  return null;
}

String? validatePassword(String password) =>
    password.isEmpty ? 'Bitte Passwort eingeben.' : null;

/// Macht aus "vika.schauder@firma.de" den Namen "Vika Schauder".
String nameFromEmail(String email) {
  final local = email.trim().split('@').first;
  final parts = local.split(RegExp(r'[._\-]+')).where((p) => p.isNotEmpty);
  return parts.map((p) => p[0].toUpperCase() + p.substring(1).toLowerCase()).join(' ');
}

/// Simulierte Anmeldung. Jede Eingabe klappt, es wird nichts geprüft oder verschickt.
class AuthService {
  const AuthService({this.delay = const Duration(milliseconds: 900)});
  final Duration delay;

  static const _demoCompany = 'Demo Energietechnik GmbH';
  static const _demoRoles = ['User', 'RagUser'];
  static const _demoFeatures = ['Tender Feed', 'Screening', 'Revision', 'Verteilen'];

  /// Vikas Vorgabe: Egal was eingetragen wird, die Anmeldung klappt.
  Future<Session> signIn(String email, String password) async {
    await Future<void>.delayed(delay);
    final e = email.trim().isEmpty ? 'demo.nutzerin@keyspot.demo' : email.trim();
    final name = nameFromEmail(e);
    return Session(
      name: name.isEmpty ? 'Demo Nutzerin' : name,
      email: e.toLowerCase(),
      company: _demoCompany,
      roles: _demoRoles,
      features: _demoFeatures,
      viaMicrosoft: false,
    );
  }

  Future<Session> signInWithMicrosoft() async {
    await Future<void>.delayed(delay);
    return const Session(
      name: 'Demo Nutzerin',
      email: 'demo.nutzerin@demo-energietechnik.de',
      company: _demoCompany,
      roles: _demoRoles,
      features: _demoFeatures,
      viaMicrosoft: true,
    );
  }
}
