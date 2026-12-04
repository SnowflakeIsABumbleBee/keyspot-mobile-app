import 'package:flutter/services.dart';
import 'package:keyspot_voice/logic/offer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/data/demo_data.dart';
import 'package:keyspot_voice/logic/app_state.dart';
import 'package:keyspot_voice/logic/auth.dart';

import 'app_test.dart' show FakeVoice;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Kein Mikrofon im Test: der Aufnahme Kanal antwortet einfach leer.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('com.llfbandit.record/messages'), (_) async => null);
  test('Trichter und Blasen zählen dieselben Ausschreibungen', () {
    final s = AppState(FakeVoice(), auth: const AuthService(delay: Duration.zero));
    final b1 = allTenders.firstWhere((t) => t.id == 'b1');
    final e2 = allTenders.firstWhere((t) => t.id == 'e2');
    s.toggleSaved(e2.id);
    s.distributeTender(b1.id);
    s.confirmSend();

    expect(s.stageOf(e2), TenderStage.gemerkt);
    expect(s.stageOf(b1), TenderStage.verteilt);
    expect(s.stageOf(allTenders.firstWhere((t) => t.id == s.offer.tenderId)), TenderStage.angebot);

    // Jede Ausschreibung hat genau eine Farbe, die Summe ist die Zahl ganz oben im Trichter.
    final perStage = {for (final st in TenderStage.values) st: allTenders.where((t) => s.stageOf(t) == st).length};
    expect(perStage.values.fold<int>(0, (a, b) => a + b), s.reached(TenderStage.gefunden).length);
    expect(s.reached(TenderStage.gemerkt).length, perStage[TenderStage.gemerkt]! + perStage[TenderStage.verteilt]! + perStage[TenderStage.angebot]!);
    // Verteilt landet bei der richtigen Ausschreibung.
    expect(s.sent.every((e) => e.tender == AppState.shortTitle(b1)), isTrue);
  });

  test('Was ist heute dringend nennt die kritischen Posten und die nächste Frist', () {
    final o = Offer.nordheide();
    final r = offerCommand('Was ist heute dringend?', o)!;
    expect(r.cards.first.kicker, startsWith('Dringend'));
    final soon = [...allTenders]..sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    expect(r.cards[1].big, contains(soon.first.title.split(',').first));
  });
}
