import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/data/demo_data.dart';
import 'package:keyspot_voice/logic/package_qa.dart';

void main() {
  final p = Package.nordheide();

  test('Frist nennt den gültigen Wert aus dem Nachtrag und den alten', () {
    final r = packageQuestion('Wann ist die Angebotsfrist?', p, QaMemory())!;
    expect(r.cards.single.big, startsWith(demoDate('15.01.2027')));
    expect(r.cards.single.small, contains('bisher ${demoDate('08.01.2027')}'));
    expect(r.cards.single.source, 'NT2 S. 1');
  });

  test('Rückfrage bezieht sich auf die vorige Frage', () {
    final m = QaMemory();
    packageQuestion('Wie ist die Haftung geregelt?', p, m);
    final r = packageQuestion('Und die Obergrenze?', p, m)!;
    expect(r.cards.single.kicker, 'Haftung');
    expect(r.cards.single.small, contains('vorige Frage'));
  });

  test('Obergrenze nach der Vertragsstrafe ist über eurer Grenze', () {
    final m = QaMemory();
    packageQuestion('Wie hoch ist die Vertragsstrafe?', p, m);
    final r = packageQuestion('Und die Obergrenze?', p, m)!;
    expect(r.cards.single.big, '10 % des Auftragswerts');
    expect(r.cards.single.tone, Tone.red);
  });

  test('Fehlendes Thema wird ehrlich benannt', () {
    final r = packageQuestion('Gibt es eine Tariftreue Pflicht?', p, QaMemory())!;
    expect(r.cards.single.big, 'Steht nicht im Paket');
  });

  test('Gedichte werden abgelehnt', () {
    final r = packageQuestion('Schreib mir ein Gedicht über die Vertragsstrafe', p, QaMemory())!;
    expect(r.cards.single.kicker, 'Dafür bin ich nicht da');
  });

  test('Fehlende Unterlagen', () {
    final r = packageQuestion('Fehlt etwas im Paket?', p, QaMemory())!;
    expect(r.cards.single.big, '2 Unterlagen fehlen');
  });

  test('Andere Befehle bleiben bei ihren Teilen der App', () {
    final m = QaMemory();
    for (final s in [
      'Welche Ausschreibungen laufen bis Mitte Januar ab?',
      'Welche Fristen laufen bald ab?',
      'Lies mir die Vertragsstrafe vor',
      'Schick die Haftung an Recht und Los 2 an Jonas',
      'Bereite mich auf mein nächstes Meeting vor',
      'Hol mir neue Ausschreibungen für die Bauindustrie',
      'Merk dir Nordheide',
    ]) {
      expect(packageQuestion(s, p, m), isNull, reason: s);
    }
  });

  test('Paket vom PC wird zu Rahmendaten mit Grenzen', () {
    final pc = PcPackage.fromPc({
      'titel': 'Stadtwerke Elbtal',
      'dokumente': 1,
      'felder': [
        {'id': 'abgabe', 'bereich': 'Termine', 'name': 'Abgabefrist', 'wert': '2027-01-29 10:00', 'quelle': 'D1 S. 1', 'datum': '2027-01-29'},
        {'id': 'ld_deckel', 'bereich': 'Vertrag', 'name': 'Obergrenze Vertragsstrafe', 'wert': 'höchstens 5 % der Auftragssumme', 'quelle': 'D1 S. 2'},
        {'id': 'zahlungsziel', 'bereich': 'Vertrag', 'name': 'Zahlungsziel', 'wert': '45 Tage', 'quelle': 'D1 S. 2'},
      ],
    })!;
    expect(pc.fromPc, isTrue);
    final r = packageQuestion('Wann ist die Angebotsfrist?', pc, QaMemory())!;
    expect(r.cards.single.big, '29.01.2027, 10:00 Uhr');
    expect(pc.fact('strafe_deckel')!.ampel, Ampel.ok);
    expect(pc.fact('zahlungsziel')!.ampel, Ampel.ueber);
    expect(packageQuestion('Fehlt etwas im Paket?', pc, QaMemory())!.cards.single.big, 'Es fehlt nichts');
  });

  test('Termine stehen in der richtigen Reihenfolge', () {
    expect(p.zeitfolge(), isEmpty);
  });
}
