import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/data/demo_data.dart';
import 'package:keyspot_voice/logic/intent.dart';

void main() {
  group('understand', () {
    test('neue Ausschreibungen ergeben eine Übersicht plus eine Karte je Treffer', () {
      final r = understand('Was gibt es Neues an Ausschreibungen?');
      expect(r, isA<CardsReply>());
      expect((r as CardsReply).cards.length, tenders.length + 1);
    });

    test('Meeting ergibt das Briefing', () {
      final r = understand('Bereite mich auf mein nächstes Meeting vor') as CardsReply;
      expect(r.kind, 'brief');
    });

    test('Vertragsstrafe ergibt die Kurzfassung', () {
      final r = understand('Lies mir die Vertragsstrafe vor') as CardsReply;
      expect(r.kind, 'penalty');
    });

    test('Unbekanntes wird nicht geraten', () {
      final r = understand('Wie wird das Wetter?') as CardsReply;
      expect(r.kind, 'unknown');
    });

    test('Ja sendet nur, wenn ein Plan wartet', () {
      expect(understand('Ja, senden', hasPending: true), isA<ConfirmReply>());
      expect(understand('Ja, senden', hasPending: false), isNot(isA<ConfirmReply>()));
    });

    test('Weiter blättert nur bei kurzen Befehlen', () {
      expect(understand('weiter', hasCards: true), isA<StepReply>());
      expect(understand('zurück', hasCards: true), isA<StepReply>());
    });
  });

  group('Verteilplan', () {
    test('zwei Teile an zwei Personen', () {
      final r = understand('Schick die Haftung an Recht und Los 2 an Jonas') as PlanReply;
      final p = r.plan;
      expect(p.suggested, isFalse);
      expect(p.items.length, 2);
      expect(p.items[0].person.team, 'Recht');
      expect(p.items[0].part, Parts.liability);
      expect(p.items[1].person.name, 'Jonas Brandt');
      expect(p.items[1].part, Parts.lot2);
    });

    test('ohne Empfänger schlägt die Rollen Weiche drei Zeilen vor', () {
      final p = (understand('Verteile die Ausschreibung') as PlanReply).plan;
      expect(p.suggested, isTrue);
      expect(p.items.map((i) => i.person.key), ['recht', 'technik', 'kalk']);
    });

    test('nur Empfänger genannt nimmt den üblichen Teil der Rolle', () {
      final p = (understand('Schick das an Kalkulation') as PlanReply).plan;
      expect(p.items.single.part, Parts.prices);
    });
  });

  group('Stimmtest', () {
    test('zählt erkannte Wörter', () {
      final r = compareTraining('Los 2 an Jonas Brandt', 'los zwei an jonas brand');
      expect(r.words, ['los', '2', 'an', 'jonas', 'brandt']);
      expect(r.missed, ['2', 'brandt']);
      expect(r.percent, 60);
    });
  });
}
