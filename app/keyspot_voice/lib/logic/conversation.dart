/// Gesprächsmodus wie bei Live Assistenten: Das Mikrofon bleibt an, jeder
/// fertige Auftrag wird sofort bearbeitet, während weiter zugehört wird.
///
/// Schlusswörter wie „danke“, „bitte“ oder „please“ am Ende schließen einen
/// Auftrag ab. „Ich bin fertig“, „tschüss“ oder „das wars“ beenden das
/// ganze Gespräch.
class Turn {
  const Turn({this.command = '', this.complete = false, this.goodbye = false});

  /// Der Auftrag ohne Weckwort und Schlusswort.
  final String command;

  /// true, wenn ein Schlusswort den Auftrag abgeschlossen hat.
  final bool complete;

  /// true, wenn das Gespräch beendet werden soll.
  final bool goodbye;
}

final _wake = RegExp(
  r'^\W*(?:(?:hey|hallo|hi|ok(?:ay)?)\W+)?(?:key\W?spots?|kee\W?spot|keys\W?pot|ki\W?spott?|kie\W?spott?|kei\W?spott?|kay\W?spot|kiespot)\b\W*',
  caseSensitive: false,
);

final _goodbye = RegExp(
  r"\b(ich bin fertig|wir sind fertig|das war'?s|das wäre es|das wäre alles|tschüss|tschüs|tschau|ciao|"
  r'auf wiedersehen|bis später|bis dann|bis bald|gespräch beenden|schluss für heute|ende des gesprächs)\b',
  caseSensitive: false,
);

final _endWord = RegExp(
  r'[\s,]*\b(danke(?: dir| schön| sehr| vielmals)?|vielen dank|bitte(?: schön)?|please|thanks?(?: you)?)\W*$',
  caseSensitive: false,
);

final _noise = RegExp(r'untertitel|amara|zuschauen|copyright|swr \d|ard text', caseSensitive: false);

String _clean(String s) => s.replaceAll(RegExp(r'^[\s,.!?]+|[\s,]+$'), '').trim();

/// Liest den bisher gehörten Text eines Auftrags.
Turn readPiece(String buffer) {
  var t = buffer.trim().replaceFirst(_wake, '');
  final bye = _goodbye.firstMatch(t);
  if (bye != null) {
    var before = t.substring(0, bye.start);
    before = before.replaceFirst(_endWord, '');
    return Turn(command: _clean(before), complete: true, goodbye: true);
  }
  final end = _endWord.firstMatch(t);
  if (end != null) {
    return Turn(command: _clean(t.substring(0, end.start)), complete: true);
  }
  return Turn(command: _clean(t));
}

/// true für Abschnitte ohne echten Inhalt. Whisper erfindet bei Stille
/// gern Sätze wie „Untertitel im Auftrag des ZDF“.
bool isNoise(String text) {
  final t = text.trim();
  if (t.replaceAll(RegExp(r'[\W_]+', unicode: true), '').length < 2) return true;
  return _noise.hasMatch(t);
}
