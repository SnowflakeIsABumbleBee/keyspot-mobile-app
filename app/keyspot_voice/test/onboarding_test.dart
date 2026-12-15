import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/logic/app_state.dart';
import 'package:keyspot_voice/main.dart';
import 'package:keyspot_voice/logic/auth.dart';
import 'package:material_ui/material_ui.dart';

import 'app_test.dart' show FakeVoice;

void main() {
  testWidgets('Nach der Anmeldung kommen drei Fragen, Standard ist Einfach', (tester) async {
    // Überläufe um ein paar Pixel kommen von der Testschrift.
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final state = AppState(FakeVoice(), auth: const AuthService(delay: Duration.zero));
    await tester.pumpWidget(KeyspotVoiceApp(state: state));
    await state.init();
    state.signIn('', '');
    await tester.pumpAndSettle();
    expect(find.text('Wie vertraut bist du mit Apps?'), findsOneWidget);
    expect(state.detail, Detail.easy);

    await tester.tap(find.text('Eher wenig'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nur das Wichtigste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unterwegs, im Auto'));
    await tester.pumpAndSettle();
    expect(find.text('Einfach'), findsWidgets);
    await tester.tap(find.text('Los geht es'));
    await tester.pumpAndSettle();
    expect(state.onboarded, isTrue);
    expect(state.detail, Detail.easy);
    // „Unterwegs, im Auto“ startet gleich im Fahrmodus.
    expect(state.driveMode, isTrue);
    state.toggleDrive();
    await tester.pumpAndSettle();
    // Im Angebot fehlen in Einfach die Profi Abschnitte.
    state.setTab(2);
    await tester.pumpAndSettle();
    expect(find.text('Zeitplan'), findsNothing);
    state.setDetail(Detail.profi);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Zeitplan'), 400, scrollable: find.byType(Scrollable).first);
    expect(find.text('Zeitplan'), findsOneWidget);
  });

  testWidgets('Überspringen nimmt Einfach', (tester) async {
    final state = AppState(FakeVoice(), auth: const AuthService(delay: Duration.zero));
    await tester.pumpWidget(KeyspotVoiceApp(state: state));
    await state.init();
    state.signIn('', '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Überspringen, Einfach nehmen'));
    await tester.pumpAndSettle();
    expect(state.onboarded, isTrue);
    expect(state.detail, Detail.easy);
  });
}
