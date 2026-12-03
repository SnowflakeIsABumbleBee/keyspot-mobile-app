import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/data/demo_data.dart';
import 'package:keyspot_voice/logic/package_qa.dart';

void main() {
  final p = Package.nordheide();

  test('Frist nennt den gültigen Wert aus dem Nachtrag und den alten', () {
    final r = packageQuestion('Wann ist die Angebotsfrist?', p, QaMemory())!;
    expect(r.cards.single.big, startsWith('15.01.2027'));
    expect(r.cards.single.small, contains('bisher 08.01.2027'));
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

  test('Termine stehen in der richtigen Reihenfolge', () {
    expect(p.zeitfolge(), isEmpty);
  });
}
