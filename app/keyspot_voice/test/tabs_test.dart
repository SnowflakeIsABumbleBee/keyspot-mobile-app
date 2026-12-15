import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:keyspot_voice/logic/app_state.dart';
import 'package:keyspot_voice/logic/auth.dart';
import 'package:keyspot_voice/logic/package_qa.dart';
import 'package:keyspot_voice/main.dart';

import 'app_test.dart' show FakeVoice;

void main() {
  for (final (vomPc, gross) in [(false, false), (true, false), (false, true)]) {
    testWidgets('Jeder Reiter baut sich ohne Fehler auf${vomPc ? ', Paket vom PC' : ''}${gross ? ', Große Schrift' : ''}', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      final state = AppState(FakeVoice(), auth: const AuthService(delay: Duration.zero));
      await tester.pumpWidget(KeyspotVoiceApp(state: state));
      await state.init();
      await tester.pump();
      state.signIn('', '');
      await tester.pumpAndSettle();
      state.finishOnboarding(Detail.profi);
      if (gross) state.setBigText(true);
      await tester.pumpAndSettle();
      if (vomPc) {
        // Erfundenes Paket, ein Termin ohne Datum wie „nach Vereinbarung“.
        state.package = PcPackage.fromPc({
          'titel': 'Stadtwerke Elbtal',
          'dokumente': 1,
          'felder': [
            {'id': 'abgabe', 'bereich': 'Termine', 'name': 'Abgabefrist', 'wert': '2027-01-29 10:00', 'quelle': 'D1 S. 1', 'datum': '2027-01-29'},
            {'id': 'ortstermin', 'bereich': 'Termine', 'name': 'Ortstermin', 'wert': 'nach Vereinbarung', 'quelle': 'D1 S. 1'},
            {'id': 'ld_deckel', 'bereich': 'Vertrag', 'name': 'Obergrenze Vertragsstrafe', 'wert': 'höchstens 5 % der Auftragssumme', 'quelle': 'D1 S. 2'},
          ],
        })!;
      }
      state.handle('Schick die Haftung an Recht und Los 2 an Jonas');
      await tester.pumpAndSettle();
      for (final tab in [1, 2, 3, 4, 0]) {
        state.setTab(tab);
        await tester.pumpAndSettle();
        // Auch Überläufe zählen als Fehler (Fehlerliste vom 15.12.2026).
        final e = tester.takeException();
        if (e != null) fail('Reiter $tab: $e');
      }
    });
  }
}
