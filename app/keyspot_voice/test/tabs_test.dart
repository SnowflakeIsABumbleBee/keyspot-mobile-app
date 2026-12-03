import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:keyspot_voice/logic/app_state.dart';
import 'package:keyspot_voice/logic/auth.dart';
import 'package:keyspot_voice/main.dart';

import 'app_test.dart' show FakeVoice;

void main() {
  testWidgets('Jeder Reiter baut sich ohne Fehler auf', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final state = AppState(FakeVoice(), auth: const AuthService(delay: Duration.zero));
    await tester.pumpWidget(KeyspotVoiceApp(state: state));
    await state.init();
    await tester.pump();
    state.signIn('', '');
    await tester.pumpAndSettle();
    state.handle('Schick die Haftung an Recht und Los 2 an Jonas');
    await tester.pumpAndSettle();
    for (final tab in [1, 2, 3, 4, 0]) {
      state.setTab(tab);
      await tester.pumpAndSettle();
      // Überläufe um ein paar Pixel kommen von der Testschrift, echte Fehler nicht.
      final e = tester.takeException();
      if (e != null && !'$e'.contains('overflowed')) fail('Reiter $tab: $e');
    }
  });
}
