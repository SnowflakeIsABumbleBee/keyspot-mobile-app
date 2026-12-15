import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/logic/offer.dart';

void main() {
  test('Stand des Angebots nennt fertige und kritische Posten', () {
    final o = Offer.nordheide();
    final r = offerCommand('Wie weit ist das Angebot?', o)!;
    expect(r.cards.first.big, '${o.done} von ${o.items.length} Posten fertig, 2 kritisch');
  });

  test('Marge per Sprache ändert die Angebotssumme', () {
    final o = Offer.nordheide();
    final before = o.calc.total;
    final r = offerCommand('Rechne mit 4 Prozent Marge', o)!;
    expect(o.calc.marginPct, 4);
    expect(o.calc.total, lessThan(before));
    expect(r.cards.first.big, contains('4 % Marge'));
  });

  test('Posten per Sprache abhaken', () {
    final o = Offer.nordheide();
    final before = o.done;
    offerCommand('Der Bauzeitenplan ist fertig', o);
    expect(o.done, before + 1);
  });

  test('Bieterfrage wird als Entwurf angelegt', () {
    final o = Offer.nordheide();
    offerCommand('Bieterfrage: Gilt der Deckel der Vertragsstrafe auch für Los 2?', o);
    expect(o.questions.single, 'Gilt der Deckel der Vertragsstrafe auch für Los 2?');
  });

  test('Bieterfrage nur mit Thema hat das Thema als Überschrift', () {
    final o = Offer.nordheide();
    final r = offerCommand('Stell eine Bieterfrage zur Vertragsstrafe', o)!;
    expect(r.cards.single.big, 'Bieterfrage zur Vertragsstrafe');
    expect(r.cards.single.small, contains('Deckel der Vertragsstrafe'));
    expect(o.questions.single, endsWith('?'));
  });

  test('Andere Themen gehen nicht an die Angebotssteuerung', () {
    final o = Offer.nordheide();
    expect(offerCommand('Hol mir neue Ausschreibungen für die Bauindustrie', o), isNull);
    expect(offerCommand('Schick die Haftung an Recht und Los 2 an Jonas', o), isNull);
    expect(offerCommand('Bereite mich auf mein nächstes Meeting vor', o), isNull);
    expect(offerCommand('Ich bin fertig', o), isNull);
  });

  test('Posten mit Frist in der Vergangenheit ist überfällig und zählt als kritisch', () {
    final o = Offer.nordheide();
    final y = DateTime.now().subtract(const Duration(days: 1));
    final late = OfferItem(
      id: 'alt',
      group: 'Entscheidung',
      title: 'Alter Posten',
      owner: 'gf',
      due: '${y.day.toString().padLeft(2, '0')}.${y.month.toString().padLeft(2, '0')}.${y.year}',
      status: ItemStatus.inArbeit,
    );
    o.items.add(late);
    expect(late.overdue, isTrue);
    expect(o.critical, contains(late));
    late.status = ItemStatus.fertig;
    expect(late.overdue, isFalse);
  });
}
