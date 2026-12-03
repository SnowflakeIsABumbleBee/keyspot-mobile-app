import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/logic/auth.dart';

void main() {
  const auth = AuthService(delay: Duration.zero);

  test('Name und Kürzel kommen aus der E-Mail', () async {
    final s = await auth.signIn('Vika.Schauder@example.com', 'x');
    expect(s.name, 'Vika Schauder');
    expect(s.initials, 'VS');
    expect(s.firstName, 'Vika');
    expect(s.email, 'vika.schauder@example.com');
  });

  test('ungültige E-Mail und leeres Passwort werden abgelehnt', () async {
    expect(() => auth.signIn('keine-mail', 'x'), throwsA(isA<AuthError>()));
    expect(() => auth.signIn('a@b.de', ''), throwsA(isA<AuthError>()));
  });

  test('Microsoft Anmeldung liefert ein Demo Profil', () async {
    final s = await auth.signInWithMicrosoft();
    expect(s.viaMicrosoft, isTrue);
    expect(s.roles, contains('User'));
  });
}
