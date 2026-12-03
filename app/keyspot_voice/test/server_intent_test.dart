import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/logic/intent.dart';

void main() {
  test('Gemma tenders mit Branche Bau zeigt Bau Ausschreibungen', () {
    final r = fromServer(intent: 'tenders', text: 'Hol mir neue Ausschreibungen für die Bauindustrie', industry: 'bau');
    expect(r, isA<CardsReply>());
    final cards = (r as CardsReply).cards;
    expect(cards.first.kicker, contains('Bauindustrie'));
    expect(cards.length, 4);
  });

  test('Gemma distribute nutzt den Verteilplan aus dem Satz', () {
    final r = fromServer(intent: 'distribute', text: 'Schick die Haftung an Recht');
    expect(r, isA<PlanReply>());
    expect((r as PlanReply).plan.items.single.person.key, 'recht');
  });

  test('confirm ohne wartenden Plan fällt auf Regeln zurück', () {
    final r = fromServer(intent: 'confirm', text: 'ja');
    expect(r, isNot(isA<ConfirmReply>()));
  });

  test('smalltalk zeigt die Antwort von Gemma', () {
    final r = fromServer(intent: 'smalltalk', text: 'Danke', answer: 'Gern geschehen!');
    expect((r as CardsReply).cards.single.big, 'Gern geschehen!');
  });
}
