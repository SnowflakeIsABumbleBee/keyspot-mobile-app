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

  test('Jede Eingabe wird akzeptiert', () async {
    expect((await auth.signIn('keine-mail', 'x')).name, 'Keine Mail');
    expect((await auth.signIn('', '')).name, 'Demo Nutzerin');
  });

  test('Microsoft Anmeldung liefert ein Demo Profil', () async {
    final s = await auth.signInWithMicrosoft();
    expect(s.viaMicrosoft, isTrue);
    expect(s.roles, contains('User'));
  });
}
