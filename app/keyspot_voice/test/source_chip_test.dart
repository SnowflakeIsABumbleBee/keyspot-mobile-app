import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/logic/app_state.dart';
import 'package:keyspot_voice/logic/auth.dart';
import 'package:keyspot_voice/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'app_test.dart' show FakeVoice;

void main() {
  testWidgets('Quelle antippen öffnet ein Blatt mit der Fundstelle', (tester) async {
    final state = AppState(FakeVoice(), auth: const AuthService(delay: Duration.zero));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: SourceChip(label: 'VB S. 2', state: state))),
    ));
    await tester.tap(find.text('Quelle: VB S. 2'));
    await tester.pumpAndSettle();
    expect(find.text('Vergabebekanntmachung'), findsOneWidget);
    expect(find.text('Fundstelle: VB S. 2, Seite 2'), findsOneWidget);
  });
}
