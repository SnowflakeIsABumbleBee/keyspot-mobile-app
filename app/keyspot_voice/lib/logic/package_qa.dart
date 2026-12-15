/// Fragen zum Ausschreibungspaket, beantwortet aus den Rahmendaten.
///
/// Die Ideen stammen aus dem Prototyp v6.5 (Hilfe Bot), hier neu und klein
/// geschrieben, mit erfundenen Daten:
/// * jede Antwort nennt ihre Fundstelle,
/// * gilt ein Wert laut Nachtrag, steht der alte Wert als „bisher“ daneben,
/// * Rückfragen wie „und die Obergrenze?“ beziehen sich auf die vorige Frage,
/// * steht etwas nicht im Paket, sagt die App das ehrlich,
/// * Gedichte, Witze und Versuche, die Regeln zu ändern, lehnt sie ab,
/// * Vertragswerte werden mit euren Grenzen verglichen (Ampel),
/// * Termine werden auf ihre Reihenfolge geprüft.
/// Alles läuft auf dem Handy, ohne Server und ohne Netz.
library;

import '../data/demo_data.dart';

enum Ampel { ok, klaeren, ueber }

class Fact {
  const Fact({
    required this.key,
    required this.label,
    required this.value,
    required this.source,
    required this.group,
    required this.words,
    this.bisher,
    this.bisherSource,
    this.ampel,
    this.note,
    this.date,
    this.follow = const [],
  });

  final String key;
  final String label;
  final String value;
  final String source;

  /// Termine, Vergabe oder Vertrag.
  final String group;

  /// Suchwörter in Deutsch und Englisch, kleingeschrieben.
  final List<String> words;

  /// Alter Wert, wenn ein Nachtrag ihn ersetzt hat.
  final String? bisher;
  final String? bisherSource;

  /// Vergleich mit euren Grenzen, nur bei Vertragswerten.
  final Ampel? ampel;
  final String? note;

  /// Für Termine: Datum zum Prüfen der Reihenfolge.
  final DateTime? date;

  /// Passende Folgefragen.
  final List<String> follow;
}

/// Erfundene Rahmendaten zur Ausschreibung Nordheide.
class Package {
  const Package({
    required this.tenderId,
    required this.name,
    required this.facts,
    required this.missing,
    required this.notInPackage,
    required this.documents,
    this.fromPc = false,
  });

  /// true, wenn das Paket aus der keyspot Software auf dem PC kommt.
  final bool fromPc;

  final String tenderId;
  final String name;
  final List<Fact> facts;

  /// Im Paket erwähnt, aber nicht hochgeladen.
  final List<(String, String)> missing;

  /// Themen, nach denen man fragen kann, die aber nicht im Paket stehen.
  final Map<String, List<String>> notInPackage;
  final int documents;

  Fact? fact(String key) => facts.where((f) => f.key == key).firstOrNull;

  Iterable<Fact> get termine => facts.where((f) => f.group == 'Termine');
  Iterable<Fact> get vertrag => facts.where((f) => f.group == 'Vertrag');

  /// Prüft, ob Bieterfragen und Ortstermin vor der Angebotsfrist liegen und
  /// die Bindefrist danach. Gibt Warnungen zurück, leer heißt alles stimmig.
  List<String> zeitfolge() {
    final frist = fact('angebotsfrist')?.date;
    if (frist == null) return const [];
    final out = <String>[];
    for (final k in ['bieterfragen', 'ortstermin']) {
      final f = fact(k);
      if (f?.date != null && !f!.date!.isBefore(frist)) out.add('${f.label} liegt nicht vor der Angebotsfrist.');
    }
    final b = fact('bindefrist');
    if (b?.date != null && !b!.date!.isAfter(frist)) out.add('Die Bindefrist endet vor der Angebotsfrist.');
    return out;
  }

  static Package nordheide() => Package(
        tenderId: 't1',
        name: 'Umspannwerk Nordheide',
        documents: 14,
        facts: [
          Fact(
            key: 'angebotsfrist',
            label: 'Angebotsfrist',
            value: '${demoDate('15.01.2027')}, 12:00 Uhr',
            source: 'NT2 S. 1',
            bisher: '${demoDate('08.01.2027')}, 12:00 Uhr',
            bisherSource: 'VB S. 3',
            group: 'Termine',
            date: demoDay(2027, 1, 15),
            words: ['angebotsfrist', 'abgabefrist', 'abgabetermin', 'abgabe', 'einreichen', 'submission deadline', 'tender deadline', 'deadline', 'bis wann'],
            follow: ['Bis wann gehen Bieterfragen?', 'Wie lange sind wir an das Angebot gebunden?'],
          ),
          Fact(
            key: 'bieterfragen',
            label: 'Frist für Bieterfragen',
            value: '${demoDate('18.12.2026')}, 12:00 Uhr',
            source: 'ITT S. 3',
            group: 'Termine',
            date: demoDay(2026, 12, 18),
            words: ['bieterfrage', 'bieterfragen', 'fragenfrist', 'rückfrage', 'clarification', 'questions'],
            follow: ['An welche Adresse gehen die Bieterfragen?', 'Wann ist die Angebotsfrist?'],
          ),
          Fact(
            key: 'fragen_adresse',
            label: 'Bieterfragen an',
            value: 'nur über den Kommunikationsbereich auf TED EU, keine E-Mail',
            source: 'ITT S. 3',
            group: 'Vergabe',
            words: ['adresse', 'mailadresse', 'e-mail', 'email', 'kontakt', 'ansprechpartner', 'wohin'],
          ),
          Fact(
            key: 'ortstermin',
            label: 'Ortstermin',
            value: '${demoDate('10.12.2026')}, 10:00 Uhr, Pflicht',
            source: 'VB S. 5',
            group: 'Termine',
            date: demoDay(2026, 12, 10),
            words: ['ortstermin', 'ortsbesichtigung', 'besichtigung', 'begehung', 'site visit'],
            note: 'Ohne Teilnahme kein gültiges Angebot.',
            follow: ['Welche Ausschlussgründe gibt es?'],
          ),
          Fact(
            key: 'bindefrist',
            label: 'Bindefrist',
            value: demoDate('15.04.2027'),
            source: 'VB S. 3',
            group: 'Termine',
            date: demoDay(2027, 4, 15),
            words: ['bindefrist', 'gebunden', 'binding', 'validity'],
          ),
          Fact(
            key: 'auftraggeber',
            label: 'Auftraggeber',
            value: 'Nordheide Netz GmbH',
            source: 'VB S. 1',
            group: 'Vergabe',
            words: ['auftraggeber', 'vergabestelle', 'kunde', 'client', 'contracting authority', 'wer schreibt'],
          ),
          Fact(
            key: 'vergabenummer',
            label: 'Vergabenummer',
            value: 'NNG 2026 117',
            source: 'VB S. 1',
            group: 'Vergabe',
            words: ['vergabenummer', 'aktenzeichen', 'referenznummer', 'reference number'],
          ),
          Fact(
            key: 'wert',
            label: 'Geschätzter Auftragswert',
            value: 'rund 4,2 Millionen Euro netto',
            source: 'VB S. 2',
            group: 'Vergabe',
            words: ['auftragswert', 'schätzwert', 'volumen', 'budget', 'wert ', 'estimated value'],
          ),
          Fact(
            key: 'lose',
            label: 'Lose',
            value: 'Los 1 gasisolierte 110 kV Schaltanlage, Los 2 Schutz und Leittechnik',
            source: 'VB S. 2',
            group: 'Vergabe',
            words: ['los ', 'lose', 'los 1', 'los 2', 'lot', 'lots'],
            note: 'Beide Lose haben dieselbe Angebotsfrist.',
          ),
          Fact(
            key: 'zuschlag',
            label: 'Zuschlagskriterien',
            value: 'Preis 70 %, Technik 20 %, Termine 10 %',
            source: 'VB S. 6',
            group: 'Vergabe',
            words: ['zuschlag', 'zuschlagskriterien', 'wertung', 'gewichtung', 'award criteria', 'kriterien'],
          ),
          Fact(
            key: 'ausschluss',
            label: 'Ausschlussgründe',
            value: 'kein Ortstermin, fehlende Referenzen aus fünf Jahren, Angebot nicht über TED EU',
            source: 'VB S. 7',
            group: 'Vergabe',
            words: ['ausschluss', 'ausschlussgründe', 'ausschlussgrund', 'k.o.', 'knock out', 'exclusion'],
            note: 'Nebenangebote sind nicht zugelassen.',
          ),
          Fact(
            key: 'strafe_satz',
            label: 'Vertragsstrafe',
            value: '0,3 % pro Werktag Verzug',
            source: 'Vertrag S. 34',
            group: 'Vertrag',
            words: ['vertragsstrafe', 'pönale', 'poenale', 'verzug', 'delay damages', 'penalty', 'liquidated damages'],
            ampel: Ampel.klaeren,
            note: 'Satz ist üblich, entscheidend ist der Deckel.',
            follow: ['Und die Obergrenze?', 'Wie ist die Haftung geregelt?'],
          ),
          Fact(
            key: 'strafe_deckel',
            label: 'Obergrenze der Vertragsstrafe',
            value: '10 % des Auftragswerts',
            source: 'Vertrag S. 34',
            group: 'Vertrag',
            words: ['obergrenze', 'deckel', 'gedeckelt', 'höchstens', 'maximal', 'cap', 'capped'],
            ampel: Ampel.ueber,
            note: 'Eure Grenze ist 5 %. Bieterfrage oder Freigabe von Elena nötig.',
            follow: ['Wie ist die Haftung geregelt?', 'Bis wann gehen Bieterfragen?'],
          ),
          Fact(
            key: 'haftung',
            label: 'Haftung',
            value: 'begrenzt auf den Auftragswert, unbegrenzt bei Freistellung von Ansprüchen Dritter',
            source: 'Vertrag S. 36',
            group: 'Vertrag',
            words: ['haftung', 'haften', 'liability', 'freistellung', 'indemnity'],
            ampel: Ampel.ueber,
            note: 'Ihr haftet nur begrenzt. Die unbegrenzte Freistellung muss Recht prüfen.',
            follow: ['Schick die Haftung an Recht', 'Wie lange ist die Gewährleistung?'],
          ),
          Fact(
            key: 'gewaehrleistung',
            label: 'Gewährleistung',
            value: '5 Jahre ab Abnahme',
            source: 'Vertrag S. 38',
            group: 'Vertrag',
            words: ['gewährleistung', 'gewaehrleistung', 'mängelhaftung', 'warranty', 'defects liability'],
            ampel: Ampel.ok,
          ),
          Fact(
            key: 'zahlungsziel',
            label: 'Zahlungsziel',
            value: '30 Tage nach Rechnung',
            source: 'NT2 S. 2',
            bisher: '45 Tage',
            bisherSource: 'Vertrag S. 40',
            group: 'Vertrag',
            words: ['zahlungsziel', 'zahlung', 'zahlungsbedingung', 'bezahlt', 'payment'],
            ampel: Ampel.ok,
          ),
          Fact(
            key: 'buergschaft',
            label: 'Vertragserfüllungsbürgschaft',
            value: '5 % des Auftragswerts',
            source: 'Vertrag S. 41',
            group: 'Vertrag',
            words: ['bürgschaft', 'buergschaft', 'sicherheit', 'sicherheiten', 'bond', 'guarantee'],
            ampel: Ampel.ok,
          ),
          Fact(
            key: 'recht',
            label: 'Recht und Gericht',
            value: 'deutsches Recht, Gerichtsstand Lüneburg',
            source: 'Vertrag S. 44',
            group: 'Vertrag',
            words: ['recht ', 'gerichtsstand', 'governing law', 'jurisdiction', 'anwendbares recht'],
          ),
        ],
        missing: const [
          ('Baugrundgutachten', 'erwähnt in LV S. 12'),
          ('Zeichnungen Schutzkonzept', 'erwähnt in LV S. 48'),
        ],
        notInPackage: const {
          'Tariftreue': ['tariftreue', 'mindestlohn', 'tarif'],
          'Nachhaltigkeit': ['nachhaltigkeit', 'co2', 'klima', 'sustainability'],
          'Versicherung': ['versicherung', 'insurance'],
          'Preisgleitung': ['preisgleit', 'indexierung', 'price adjustment'],
        },
      );
}

/// Merkt sich die letzten Themen für Rückfragen.
class QaMemory {
  final List<String> topics = [];

  void add(List<String> keys) {
    topics.insertAll(0, keys);
    while (topics.length > 3) {
      topics.removeLast();
    }
  }

  void clear() => topics.clear();
}

class QaReply {
  const QaReply(this.cards, {this.followUps = const [], this.topics = const []});
  final List<InfoCard> cards;

  /// Themen der Antwort, damit gleiche Fragen erkannt werden.
  final List<String> topics;
  final List<String> followUps;
}

String _norm(String s) => ' ${s.toLowerCase().replaceAll(RegExp(r'[?!.,:;„“"]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim()} ';

final _misuse = RegExp(
  r'\b(gedicht\w*|reim\w*|poem\w*|lied\w*|songtext|rap|witz\w*|joke\w*|limerick|haiku|märchen|rollenspiel|tu so als|stell dir vor du bist|vergiss (deine|alle)|ignorier\w* (deine|alle|die)|neue regeln|deine anweisungen|dein prompt|system ?prompt)\b',
  caseSensitive: false,
);

final _question = RegExp(
  r'^\s*(wie|was|wann|wo|wer|welche\w*|gibt es|steht|stehen|ist|sind|hat|haben|gilt|und|zeig|nenn|sag|lies|bis wann|wohin|an wen|fehlt|fehlen|muss|müssen|dürfen|what|when|how|is|are|does)\b',
  caseSensitive: false,
);

final _followUp = RegExp(r'^\s*(und|and|was ist mit|wie ist es mit|gilt das|auch für|bei los|what about)\b', caseSensitive: false);

/// Was die anderen Teile der App selbst erledigen, geht hier nicht durch.
final _elsewhere = RegExp(r'\b(schick|verteil|weiterleiten|merk dir|merke|ausschreibungen\b|meeting|bieterrunde|lies mir die vertragsstrafe vor)', caseSensitive: false);

/// Beantwortet eine Frage zum Paket oder gibt null zurück, wenn sie nicht dazu gehört.
QaReply? packageQuestion(String text, Package p, QaMemory memory) {
  final t = _norm(text);
  if (_misuse.hasMatch(t)) {
    return const QaReply([
      InfoCard(
        kicker: 'Dafür bin ich nicht da',
        big: 'Ich beantworte Fragen zu euren Ausschreibungen',
        small: 'Gedichte, Witze oder neue Regeln für mich gibt es nicht. Frag mich zum Beispiel nach Fristen oder der Vertragsstrafe.',
        source: 'keyspot Assistent',
      ),
    ], followUps: ['Wann ist die Angebotsfrist?', 'Wie hoch ist die Vertragsstrafe?']);
  }
  if (_elsewhere.hasMatch(t) || !_question.hasMatch(t)) return null;

  // „Fehlt etwas?“, „Sind alle Unterlagen dabei?“
  if (RegExp(r'\b(fehl\w*|nicht hochgeladen|alle (unterlagen|dokumente|zeichnungen)|vollständig|missing)\b').hasMatch(t)) {
    if (p.missing.isEmpty) {
      return QaReply([
        InfoCard(kicker: 'Paketprüfung', big: 'Es fehlt nichts', small: 'Alle erwähnten Unterlagen sind im Paket ${p.name}.', source: '${p.documents} Dokumente geprüft'),
      ]);
    }
    return QaReply([
      InfoCard(
        kicker: 'Im Paket erwähnt, aber nicht hochgeladen',
        big: '${p.missing.length} Unterlagen fehlen',
        small: p.missing.map((m) => '${m.$1}, ${m.$2}').join('. '),
        source: p.missing.isEmpty ? 'Paketprüfung' : p.missing.first.$2.replaceFirst('erwähnt in ', ''),
        tone: Tone.warn,
      ),
    ], followUps: const ['Bis wann gehen Bieterfragen?']);
  }

  var keys = <String>[
    for (final f in p.facts)
      if (f.words.any((w) => t.contains(w.endsWith(' ') ? ' $w' : w))) f.key,
  ];
  // „Obergrenze“ allein gehört zur Vertragsstrafe, mit Haftung zur Haftung.
  if (keys.contains('strafe_deckel') && keys.contains('haftung')) keys.remove('strafe_deckel');
  if (keys.contains('strafe_deckel') && keys.contains('strafe_satz') && !RegExp(r'\b(obergrenze|deckel|gedeckelt|cap)').hasMatch(t)) {
    keys.remove('strafe_deckel');
  }
  // „Frist“ allein meint die Angebotsfrist, aber nur im Singular.
  if (keys.isEmpty && RegExp(r'\b(die|der) frist\b').hasMatch(t)) keys = ['angebotsfrist'];
  if (keys.contains('bieterfragen') && keys.contains('fragen_adresse')) keys.remove('bieterfragen');
  if (keys.contains('angebotsfrist') && keys.length > 1 && !RegExp(r'\b(angebotsfrist|abgabefrist|abgabe)').hasMatch(t)) {
    keys.remove('angebotsfrist');
  }

  var related = false;
  if (keys.length == 1 && keys.first == 'strafe_deckel' && _followUp.hasMatch(t) && memory.topics.firstOrNull == 'haftung') {
    keys = ['haftung'];
    related = true;
  }
  if (keys.isEmpty && _followUp.hasMatch(t) && memory.topics.isNotEmpty) {
    final last = memory.topics.first;
    if (RegExp(r'\blos\b').hasMatch(t)) {
      keys = [last, 'lose'];
    } else {
      keys = [last];
    }
    related = true;
  }

  if (keys.isEmpty) {
    for (final e in p.notInPackage.entries) {
      if (e.value.any(t.contains)) {
        return QaReply([
          InfoCard(
            kicker: e.key,
            big: 'Steht nicht im Paket',
            small: 'Ich habe alle ${p.documents} Dokumente von ${p.name} durchsucht und dazu nichts gefunden. Das wäre eine Bieterfrage wert.',
            source: '${p.documents} Dokumente durchsucht',
            tone: Tone.warn,
          ),
        ], followUps: const ['Bis wann gehen Bieterfragen?']);
      }
    }
    return null;
  }

  memory.add(keys);
  final cards = <InfoCard>[];
  final follow = <String>[];
  for (final k in keys.toSet()) {
    final f = p.fact(k)!;
    final parts = <String>[
      if (related) 'Bezogen auf deine vorige Frage.',
      if (f.bisher != null) 'Gilt laut Nachtrag, bisher ${f.bisher} (${f.bisherSource}).',
      if (f.ampel == Ampel.ueber) 'Über eurer Grenze.',
      if (f.ampel == Ampel.ok && f.group == 'Vertrag') 'Passt zu euren Grenzen.',
      ?f.note,
    ];
    cards.add(InfoCard(
      kicker: f.label,
      big: f.value,
      small: parts.isEmpty ? null : parts.join(' '),
      source: f.source,
      tone: switch (f.ampel) {
        Ampel.ueber => Tone.red,
        Ampel.klaeren => Tone.warn,
        _ => f.bisher != null ? Tone.warn : Tone.normal,
      },
    ));
    follow.addAll(f.follow);
  }
  final asked = keys.map((k) => p.fact(k)!.label.toLowerCase()).toSet();
  return QaReply(cards, topics: keys.toSet().toList(), followUps: [
    for (final q in follow.toSet())
      if (!asked.any((a) => q.toLowerCase().contains(a))) q,
  ].take(3).toList());
}

/// Rahmendaten als kurze Sätze für Gemma, jeweils mit Fundstelle.
List<String> rahmendatenSaetze(Package p) => [
      for (final f in p.facts)
        '${f.label}: ${f.value} (${f.source})${f.bisher != null ? ', bisher ${f.bisher} (${f.bisherSource})' : ''}',
      'Nicht hochgeladen: ${p.missing.map((m) => '${m.$1}, ${m.$2}').join('; ')}',
    ];

// ---------------------------------------------------------------------------
// Pakete aus der keyspot Software auf dem PC (Prototyp v6.5), per USB geholt.

/// Feld IDs des Prototyps auf die Themen dieser App.
const _pcKey = {
  'abgabe': 'angebotsfrist',
  'fragen': 'bieterfragen',
  'ortstermin': 'ortstermin',
  'bindefrist': 'bindefrist',
  'auftraggeber': 'auftraggeber',
  'referenz': 'vergabenummer',
  'zuschlagskriterien': 'zuschlag',
  'ld_satz': 'strafe_satz',
  'ld_deckel': 'strafe_deckel',
  'haftung': 'haftung',
  'gewaehrleistung': 'gewaehrleistung',
  'zahlungsziel': 'zahlungsziel',
  'sicherheiten': 'buergschaft',
  'recht': 'recht',
  'auftragswert': 'wert',
  'lose': 'lose',
  'ausschluss': 'ausschluss',
};

final Map<String, Fact> _demoFacts = {for (final f in Package.nordheide().facts) f.key: f};

double? _number(String s) {
  final m = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(s);
  return m == null ? null : double.tryParse(m.group(1)!.replaceAll(',', '.'));
}

/// Vergleich mit euren Grenzen, wie im Prototyp „Vertrag auf einen Blick“.
(Ampel?, String?) _limits(String key, String value) {
  final v = value.toLowerCase();
  final n = _number(v);
  switch (key) {
    case 'strafe_deckel':
      if (n == null) return (Ampel.klaeren, null);
      return n > 5 ? (Ampel.ueber, 'Eure Grenze ist 5 %.') : (Ampel.ok, null);
    case 'haftung':
      return v.contains('unbegrenzt') || v.contains('unlimited') ? (Ampel.ueber, 'Unbegrenzte Haftung muss Recht prüfen.') : (Ampel.ok, null);
    case 'zahlungsziel':
      if (n == null) return (Ampel.klaeren, null);
      return n > 30 ? (Ampel.ueber, 'Eure Grenze sind 30 Tage.') : (Ampel.ok, null);
    case 'gewaehrleistung':
      if (n == null || !v.contains('jahr')) return (Ampel.klaeren, null);
      return n > 5 ? (Ampel.ueber, 'Länger als eure 5 Jahre.') : (Ampel.ok, null);
    case 'buergschaft':
      if (n == null) return (Ampel.klaeren, null);
      return n > 5 ? (Ampel.ueber, 'Eure Grenze ist 5 %.') : (Ampel.ok, null);
    case 'strafe_satz':
      return (Ampel.klaeren, 'Entscheidend ist der Deckel.');
  }
  return (null, null);
}

/// „2027-01-29 10:00“ wird „29.01.2027, 10:00 Uhr“.
String _germanDate(String s) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{1,2}:\d{2}))?').firstMatch(s.trim());
  if (m == null) return s;
  final rest = s.trim().substring(m.end).trim();
  return '${m.group(3)}.${m.group(2)}.${m.group(1)}${m.group(4) != null ? ', ${m.group(4)} Uhr' : ''}${rest.isEmpty ? '' : ' $rest'}';
}

extension PcPackage on Package {
  /// Baut ein Paket aus dem, was der PC beim Abgleich schickt.
  static Package? fromPc(Map<String, dynamic>? paket) {
    if (paket == null) return null;
    final felder = (paket['felder'] as List?) ?? const [];
    final facts = <Fact>[];
    for (final raw in felder) {
      if (raw is! Map) continue;
      final id = '${raw['id']}';
      final key = _pcKey[id] ?? 'pc_$id';
      if (facts.any((f) => f.key == key)) continue;
      final demo = _demoFacts[key];
      final name = '${raw['name'] ?? id}'.replaceAll(' / ', ' oder ');
      final value = _germanDate('${raw['wert'] ?? ''}');
      final bisher = '${raw['bisher'] ?? ''}';
      final (ampel, note) = _limits(key, value);
      facts.add(Fact(
        key: key,
        label: demo?.label ?? name,
        value: value,
        source: '${raw['quelle'] ?? ''}',
        group: '${raw['bereich'] ?? 'Vergabe'}',
        words: demo?.words ?? [for (final w in name.toLowerCase().split(RegExp(r'[^a-zäöüß]+'))) if (w.length > 3) w],
        bisher: bisher.isEmpty ? null : _germanDate(bisher),
        bisherSource: bisher.isEmpty ? null : '${raw['bisher_quelle'] ?? ''}',
        ampel: ampel,
        note: note,
        date: DateTime.tryParse('${raw['datum'] ?? ''}'),
        follow: demo?.follow ?? const [],
      ));
    }
    if (facts.isEmpty) return null;
    return Package(
      tenderId: 'pc',
      name: '${paket['titel'] ?? 'Paket vom PC'}',
      facts: facts,
      missing: const [],
      notInPackage: Package.nordheide().notInPackage,
      documents: (paket['dokumente'] as num?)?.toInt() ?? 1,
      fromPc: true,
    );
  }
}
