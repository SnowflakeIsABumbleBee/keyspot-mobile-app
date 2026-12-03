import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/logic/conversation.dart';

void main() {
  test('Schlusswort danke schließt den Auftrag ab', () {
    final t = readPiece('Was gibt es auf DTVP, danke.');
    expect(t.complete, isTrue);
    expect(t.goodbye, isFalse);
    expect(t.command, 'Was gibt es auf DTVP');
  });

  test('bitte und please am Ende zählen auch', () {
    expect(readPiece('Zeig mir die Fristen bitte').command, 'Zeig mir die Fristen');
    expect(readPiece('Show me the deadlines please').complete, isTrue);
  });

  test('ohne Schlusswort ist der Auftrag noch offen', () {
    final t = readPiece('keyspot, welche Ausschreibungen');
    expect(t.complete, isFalse);
    expect(t.command, 'welche Ausschreibungen');
  });

  test('tschüss beendet das Gespräch, ein Auftrag davor bleibt erhalten', () {
    final t = readPiece('Lies mir die Vertragsstrafe vor, danke, tschüss');
    expect(t.goodbye, isTrue);
    expect(t.command, 'Lies mir die Vertragsstrafe vor');
    expect(readPiece('Ich bin fertig.').goodbye, isTrue);
    expect(readPiece('Ich bin fertig.').command, '');
  });

  test('Whisper Fantasie bei Stille wird ignoriert', () {
    expect(isNoise('Untertitel im Auftrag des ZDF, 2021'), isTrue);
    expect(isNoise(' . '), isTrue);
    expect(isNoise('Was gibt es Neues?'), isFalse);
  });
}
