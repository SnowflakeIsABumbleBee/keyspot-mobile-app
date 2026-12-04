import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:keyspot_voice/logic/app_state.dart';
import 'package:keyspot_voice/logic/auth.dart';
import 'package:keyspot_voice/main.dart';
import 'package:keyspot_voice/services/voice_service.dart';

/// Ohne Mikrofon und Lautsprecher, damit der Test nicht auf das Gerät wartet.
class FakeVoice extends VoiceService {
  @override
  Future<void> init() async => sttAvailable = false;
  @override
  Future<bool> speak(String text) async => false;
  @override
  Future<void> stopSpeaking() async {}
}

void main() {
  testWidgets('Beispielsatz zeigt Karten, Verteilen zeigt Plan und Senden landet in Verteilt', (tester) async {
    final state = AppState(FakeVoice(), auth: const AuthService(delay: Duration.zero));
    await tester.pumpWidget(KeyspotVoiceApp(state: state));
    await state.init();
    await tester.pump();

    // Erst der Login, ohne Anmeldung keine App.
    expect(find.text('Mit Microsoft anmelden'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'vika.test@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'egal');
    await tester.tap(find.text('Anmelden').last);
    await tester.pumpAndSettle();
    expect(state.session?.name, 'Vika Test');
    expect(find.text('Wie vertraut bist du mit Apps?'), findsOneWidget);
    state.finishOnboarding(Detail.profi);
    await tester.pumpAndSettle();

    state.handle('Bereite mich auf mein nächstes Meeting vor');
    await tester.pumpAndSettle();
    expect(find.text('SCHLAG AUF SCHLAG'), findsOneWidget);
    expect(find.text('1 von 6'), findsOneWidget);

    state.handle('Schick die Haftung an Recht und Los 2 an Jonas');
    await tester.pumpAndSettle();
    expect(find.text('Ja, senden'), findsOneWidget);

    await tester.tap(find.text('Ja, senden'));
    await tester.pumpAndSettle();
    expect(state.sent.length, 2);
    expect(find.text('2 Aufgaben in keyspot angelegt'), findsOneWidget);
  });

  testWidgets('Abmelden im Profil führt zurück zum Login und löscht die Sitzung', (tester) async {
    final state = AppState(FakeVoice(), auth: const AuthService(delay: Duration.zero));
    await tester.pumpWidget(KeyspotVoiceApp(state: state));
    await state.init();
    state.signInWithMicrosoft();
    await tester.pumpAndSettle();
    state.finishOnboarding(Detail.profi);
    await tester.pumpAndSettle();
    state.handle('Schick die Haftung an Recht');
    state.confirmSend();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profil und Abmelden'));
    await tester.pumpAndSettle();
    expect(find.text('Demo Nutzerin'), findsOneWidget);

    await tester.scrollUntilVisible(find.byIcon(Icons.logout_rounded), 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.logout_rounded));
    await tester.pumpAndSettle();
    expect(state.session, isNull);
    expect(state.sent, isEmpty);
    expect(find.text('Mit Microsoft anmelden'), findsOneWidget);
  });
}
