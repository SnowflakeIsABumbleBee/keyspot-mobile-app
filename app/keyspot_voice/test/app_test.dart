import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/logic/app_state.dart';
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
    final state = AppState(FakeVoice());
    await tester.pumpWidget(KeyspotVoiceApp(state: state));
    await state.init();
    await tester.pump();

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
}
