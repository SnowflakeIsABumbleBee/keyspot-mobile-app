/// Erfundene Beispieldaten. Keine echten Kunden, Ausschreibungen oder Personen.
library;

enum Tone { normal, warn, red }

/// Eine Karte mit genau einer Aussage, so wie sie vorgelesen wird.
class InfoCard {
  const InfoCard({
    required this.kicker,
    required this.big,
    this.small,
    this.source,
    this.tone = Tone.normal,
  });

  final String kicker;
  final String big;
  final String? small;

  /// Fundstelle, im echten Produkt ein Link zur Stelle im Dokument.
  final String? source;
  final Tone tone;

  String get spoken => [kicker, big, ?small].join('. ');
}

class Tender {
  const Tender({
    required this.id,
    required this.title,
    required this.buyer,
    required this.portal,
    required this.deadline,
    required this.daysLeft,
    required this.value,
    required this.score,
    required this.why,
    required this.source,
  });

  final String id;
  final String title;
  final String buyer;
  final String portal;
  final String deadline;
  final int daysLeft;
  final String value;
  final int score;
  final String why;
  final String source;
}

class Person {
  const Person({
    required this.key,
    required this.team,
    required this.name,
    required this.initials,
    required this.defaultPart,
  });

  final String key;
  final String team;
  final String name;
  final String initials;

  /// Was diese Rolle laut Rollen Weiche normalerweise liest.
  final DocPart defaultPart;
}

class DocPart {
  const DocPart(this.title, this.pages);
  final String title;
  final String pages;
}

class Parts {
  static const liability =
      DocPart('Kapitel 4 Haftung und Vertragsstrafen', 'Vertrag S. 31 bis 38');
  static const lot2 =
      DocPart('Los 2 Technische Spezifikation', 'Spez. Los 2, S. 1 bis 64');
  static const lot1 =
      DocPart('Los 1 Technische Spezifikation', 'Spez. Los 1, S. 1 bis 48');
  static const prices =
      DocPart('Preisblatt und Mengengerüst', 'Anlage 3, S. 1 bis 12');
  static const safety =
      DocPart('Anlage 7 Arbeitssicherheit', 'Anlage 7, S. 1 bis 9');
  static const schedule =
      DocPart('Terminplan und Meilensteine', 'ITT S. 6 bis 8');
}

const people = <Person>[
  Person(key: 'recht', team: 'Recht', name: 'Kerstin Albers', initials: 'KA', defaultPart: Parts.liability),
  Person(key: 'technik', team: 'Technik', name: 'Jonas Brandt', initials: 'JB', defaultPart: Parts.lot2),
  Person(key: 'kalk', team: 'Kalkulation', name: 'Mira Özdemir', initials: 'MÖ', defaultPart: Parts.prices),
  Person(key: 'qhse', team: 'QHSE', name: 'Tobias Lenz', initials: 'TL', defaultPart: Parts.safety),
  Person(key: 'pl', team: 'Projektleitung', name: 'Sven Kruse', initials: 'SK', defaultPart: Parts.schedule),
];

Person personByKey(String key) => people.firstWhere((p) => p.key == key);

const tenders = <Tender>[
  Tender(
    id: 't1',
    title: 'Umspannwerk Nordheide, 110 kV Schaltanlage',
    buyer: 'Nordheide Netz GmbH',
    portal: 'TED EU',
    deadline: '15.01.2027',
    daysLeft: 43,
    value: 'ca. 4,2 Mio €',
    score: 86,
    why: 'Passt zu euren gasisolierten Schaltanlagen, Region Nord, 2 Lose.',
    source: 'VB S. 2',
  ),
  Tender(
    id: 't2',
    title: 'Rahmenvertrag Wartung Mittelspannung, 3 Lose',
    buyer: 'Stadtwerke Elbtal',
    portal: 'DTVP',
    deadline: '22.12.2026',
    daysLeft: 19,
    value: 'ca. 1,8 Mio € pro Jahr',
    score: 72,
    why: 'Wartung passt, aber Bereitschaft rund um die Uhr gefordert.',
    source: 'LV S. 4',
  ),
  Tender(
    id: 't3',
    title: 'Ersatzneubau Pumpwerk Am Kanal, Elektrotechnik',
    buyer: 'Wasserverband Hunte',
    portal: 'Deutsches Ausschreibungsblatt',
    deadline: '08.01.2027',
    daysLeft: 36,
    value: 'nicht genannt',
    score: 58,
    why: 'Nur Teil Elektrotechnik passt, Bauleistung überwiegt.',
    source: 'ITT S. 1',
  ),
];

const briefingCards = <InfoCard>[
  InfoCard(kicker: 'Nächstes Meeting', big: 'Morgen 9:30, Bieterrunde Nordheide', small: 'Mit Einkauf und Technik, 45 Minuten.', source: 'Kalender'),
  InfoCard(kicker: 'Frist', big: '15. Januar, noch 43 Tage', small: 'Nachtrag 2 hat die Frist um eine Woche verschoben.', source: 'NT2 S. 1'),
  InfoCard(kicker: 'Auftragswert', big: 'Rund 4,2 Millionen Euro', small: 'Geschätzter Wert laut Bekanntmachung.', source: 'VB S. 2'),
  InfoCard(kicker: 'Risiko', big: 'Vertragsstrafe 0,3 % pro Tag', small: 'Deckel 10 %, über eurer Grenze von 5 %.', source: 'Vertrag S. 34', tone: Tone.red),
  InfoCard(kicker: 'Offen', big: '2 Fragen an den Auftraggeber', small: 'Bieterfragen bis 18. Dezember möglich.', source: 'ITT S. 3', tone: Tone.warn),
  InfoCard(kicker: 'Deine Aufgabe', big: 'Technikteil freigeben', small: 'Jonas wartet seit Dienstag auf dein Okay.', source: 'keyspot Aufgabe'),
];

const penaltyCards = <InfoCard>[
  InfoCard(kicker: 'Vertragsstrafe, kurz', big: '0,3 % pro Werktag Verzug', small: 'Höchstens 10 % des Auftragswerts.', source: 'Vertrag S. 34', tone: Tone.red),
  InfoCard(kicker: 'Eure Grenze', big: 'Ihr akzeptiert bis 5 %', small: 'Der Deckel liegt doppelt so hoch. Klären oder Bieterfrage stellen.', source: 'Eure Grenzen', tone: Tone.red),
  InfoCard(kicker: 'Wortlaut', big: '„0.3 % of the Contract Price per working day, capped at 10 %.“', small: 'Clause 4.6 Delay Damages, englisch im Original.', source: 'Vertrag S. 34'),
];

/// Beispielsätze, die der Knopf abspielt, wenn kein Mikrofon da ist.
const sampleCommands = <String>[
  'Was gibt es Neues an Ausschreibungen?',
  'Bereite mich auf mein nächstes Meeting vor',
  'Schick die Haftung an Recht und Los 2 an Jonas',
  'Lies mir die Vertragsstrafe vor',
];

/// Sätze für den Stimmtest mit keyspot Begriffen.
const trainingSentences = <String>[
  'Bitte verteile Los 2 der Ausschreibung Nordheide an Jonas Brandt.',
  'Wie hoch ist die Vertragsstrafe im Nachtrag 2?',
  'Zeig mir alle Ausschlussgründe und die Vergabenummer.',
];
