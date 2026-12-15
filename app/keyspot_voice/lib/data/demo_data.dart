/// Erfundene Beispieldaten. Keine echten Kunden, Ausschreibungen oder Personen.
library;

/// Die Demo ist für den 3. Dezember 2026 geschrieben. Alle Termine darin werden
/// um den Abstand zu heute verschoben, damit die Fristen immer gleich weit in der
/// Zukunft liegen und nichts veraltet.
final _writtenFor = DateTime(2026, 12, 3);

/// Tage seit dem 03.12.2026, um die alle Demotermine verschoben werden.
int get demoShiftDays {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day).difference(_writtenFor).inDays;
}

/// Ein Demotermin, geschrieben für den 03.12.2026, verschoben auf heute.
DateTime demoDay(int year, int month, int day, [int hour = 0, int minute = 0]) =>
    DateTime(year, month, day + demoShiftDays, hour, minute);

String _two(int v) => v.toString().padLeft(2, '0');

/// TT.MM.JJJJ
String fmtDate(DateTime d) => '${_two(d.day)}.${_two(d.month)}.${d.year}';

DateTime _parse(String written) {
  final p = written.split('.');
  return demoDay(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]));
}

/// „15.01.2027“, so wie für den 03.12.2026 geschrieben, als heutiges Demodatum.
String demoDate(String written) => fmtDate(_parse(written));

const _monthNames = ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'];

/// Wie [demoDate], aber zum Vorlesen: „15. Januar“.
String demoDateWords(String written) {
  final d = _parse(written);
  return '${d.day}. ${_monthNames[d.month - 1]}';
}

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
    required String deadline,
    required int daysLeft,
    required this.value,
    required this.score,
    required this.why,
    required this.source,
    this.region = '',
  // Aufrufer schreiben weiter deadline:, gespeichert wird der Rohwert.
  // ignore: prefer_initializing_formals
  }) : _deadline = deadline;

  final String id;
  final String title;
  final String buyer;
  final String portal;

  /// Frist wie für den 03.12.2026 geschrieben, angezeigt wird [deadline].
  final String _deadline;

  /// Frist TT.MM.JJJJ, auf heute verschoben (siehe [demoDate]).
  String get deadline => demoDate(_deadline);
  final String value;
  final int score;
  final String why;
  final String source;

  /// Bundesland, erfunden passend zum Auftraggeber.
  final String region;

  /// Abgabe am Fristtag um 10:00 Uhr.
  DateTime get due {
    final p = deadline.split('.');
    return DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]), 10);
  }

  /// Ganze Tage bis zur Frist, immer aus dem heutigen Datum gerechnet.
  int get daysLeft {
    final now = DateTime.now();
    final d = due;
    return DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  }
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
    region: 'Niedersachsen',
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
    region: 'Sachsen',
  ),
  Tender(
    id: 't3',
    title: 'Ersatzneubau Pumpwerk Am Kanal, Elektrotechnik',
    buyer: 'Wasserverband Hunte',
    portal: 'Deutsches Ausschreibungsblatt',
    deadline: '08.01.2027',
    daysLeft: 36,
    value: 'Wert nicht genannt',
    score: 58,
    why: 'Nur Teil Elektrotechnik passt, Bauleistung überwiegt.',
    source: 'ITT S. 1',
    region: 'Niedersachsen',
  ),
];

/// Branchen, die Gemma erkennt, mit Anzeigenamen.
const industryNames = <String, String>{
  'elektro': 'Elektrotechnik',
  'bau': 'Bauindustrie',
  'energie': 'Energie',
  'it': 'IT und Digitalisierung',
  'gesundheit': 'Gesundheitswesen',
  'verkehr': 'Verkehr und Infrastruktur',
  'facility': 'Facility Management',
};

/// Erfundene Ausschreibungen je Branche, damit Sätze wie
/// „Hol mir neue Ausschreibungen für die Bauindustrie“ etwas Passendes zeigen.
const industryTenders = <String, List<Tender>>{
  'elektro': tenders,
  'bau': [
    Tender(id: 'b1', title: 'Neubau Grundschule am Lindenpark, Rohbau', buyer: 'Stadt Neuwalde', portal: 'DTVP', deadline: '19.01.2027', daysLeft: 47, value: 'ca. 6,8 Mio €', score: 31, why: 'Reiner Rohbau, kein Elektroanteil. Passt nicht zu euch.', source: 'LV S. 3', region: 'Nordrhein-Westfalen'),
    Tender(id: 'b2', title: 'Sanierung Kreisstraße K 17, 3,2 km Fahrbahn', buyer: 'Landkreis Hügelland', portal: 'Vergabe Bayern', deadline: '12.01.2027', daysLeft: 40, value: 'ca. 2,1 Mio €', score: 18, why: 'Straßenbau, liegt außerhalb eurer Leistungen.', source: 'VB S. 1', region: 'Bayern'),
    Tender(id: 'b3', title: 'Ersatzneubau Brücke über die Aue, Tiefbau', buyer: 'Gemeinde Talbach', portal: 'TED EU', deadline: '05.02.2027', daysLeft: 64, value: 'ca. 3,4 Mio €', score: 24, why: 'Brückenbau ohne Elektroanteil, nur mit fremdem Partner denkbar.', source: 'ITT S. 2', region: 'Hessen'),
  ],
  'energie': [
    Tender(id: 'e1', title: 'Freiflächen Photovoltaik 12 MWp, EPC', buyer: 'Stadtwerke Sonnfeld', portal: 'TED EU', deadline: '28.01.2027', daysLeft: 56, value: 'ca. 8,5 Mio €', score: 81, why: 'EPC Erfahrung mit PV vorhanden, Netzanschluss inklusive.', source: 'VB S. 2', region: 'Thüringen'),
    Tender(id: 'e2', title: 'Wartung Windpark Nordkamm, 14 Anlagen', buyer: 'Windpark Nordkamm GmbH', portal: 'DTVP', deadline: '17.12.2026', daysLeft: 14, value: 'ca. 0,9 Mio € pro Jahr', score: 66, why: 'Frist sehr knapp, Servicekräfte vor Ort fehlen.', source: 'LV S. 5', region: 'Schleswig-Holstein'),
  ],
  'it': [
    Tender(id: 'i1', title: 'Digitalisierung Bauaktenarchiv, Scan und DMS', buyer: 'Stadt Neuwalde', portal: 'eVergabe', deadline: '21.01.2027', daysLeft: 49, value: 'ca. 750.000 €', score: 22, why: 'Scan und DMS, keine Energietechnik.', source: 'LV S. 2', region: 'Nordrhein-Westfalen'),
    Tender(id: 'i2', title: 'Rahmenvertrag IT Support für 24 Schulen', buyer: 'Landkreis Hügelland', portal: 'DTVP', deadline: '09.01.2027', daysLeft: 37, value: 'ca. 1,2 Mio € pro Jahr', score: 27, why: 'IT Support, nur am Rand verwandt.', source: 'VB S. 3', region: 'Bayern'),
  ],
  'gesundheit': [
    Tender(id: 'g1', title: 'Medizintechnik Wartung, Klinikum Westtal', buyer: 'Klinikum Westtal gGmbH', portal: 'TED EU', deadline: '26.01.2027', daysLeft: 54, value: 'ca. 2,3 Mio €', score: 35, why: 'Medizintechnik, nur die Stromversorgung der Geräte passt.', source: 'LV S. 6', region: 'Rheinland-Pfalz'),
    Tender(id: 'g2', title: 'Neubau Pflegeheim, Technische Gebäudeausrüstung', buyer: 'Sozialwerk Auental', portal: 'DTVP', deadline: '14.01.2027', daysLeft: 42, value: 'ca. 3,0 Mio €', score: 58, why: 'Elektroanteil der TGA passt, Lüftung müsste ein Partner übernehmen.', source: 'ITT S. 1', region: 'Baden-Württemberg'),
  ],
  'verkehr': [
    Tender(id: 'v1', title: 'Barrierefreier Ausbau Haltestellen, 18 Stück', buyer: 'Verkehrsverbund Mittelland', portal: 'Vergabe Bayern', deadline: '20.01.2027', daysLeft: 48, value: 'ca. 1,6 Mio €', score: 26, why: 'Haltestellenausbau ist Tiefbau, wenig Elektro.', source: 'LV S. 2', region: 'Bayern'),
    Tender(id: 'v2', title: 'Signaltechnik Bahnübergänge, 6 Anlagen', buyer: 'Regionalbahn Ost', portal: 'TED EU', deadline: '02.02.2027', daysLeft: 61, value: 'ca. 4,7 Mio €', score: 55, why: 'Elektrotechnik passt, Zulassung für Eisenbahnsignaltechnik fehlt noch.', source: 'VB S. 4', region: 'Brandenburg'),
  ],
  'facility': [
    Tender(id: 'f1', title: 'Gebäudereinigung Rathaus und 9 Außenstellen', buyer: 'Stadt Neuwalde', portal: 'DTVP', deadline: '16.12.2026', daysLeft: 13, value: 'ca. 420.000 € pro Jahr', score: 12, why: 'Gebäudereinigung, passt nicht zu euch.', source: 'LV S. 1', region: 'Nordrhein-Westfalen'),
    Tender(id: 'f2', title: 'Hausmeisterdienste Schulzentrum Süd', buyer: 'Landkreis Hügelland', portal: 'eVergabe', deadline: '11.01.2027', daysLeft: 39, value: 'ca. 280.000 € pro Jahr', score: 15, why: 'Hausmeisterdienste, passt nicht zu euch.', source: 'VB S. 2', region: 'Bayern'),
  ],
};

/// Branche einer Ausschreibung.
String industryOf(Tender t) =>
    industryTenders.entries.firstWhere((e) => e.value.any((x) => x.id == t.id)).key;

/// Alle erfundenen Ausschreibungen über alle Branchen.
List<Tender> get allTenders => [for (final l in industryTenders.values) ...l];

Tender? tenderById(String id) {
  for (final t in allTenders) {
    if (t.id == id) return t;
  }
  return null;
}

/// Wird von package_qa gesetzt, damit demo_data nicht davon abhängt.
List<String> Function()? rahmendatenForBot;

/// Was der keyspot Assistent über die Daten wissen darf, damit er Fragen
/// wie „Welche Ausschreibungen laufen bis Mitte Januar ab?“ beantworten kann.
Map<String, Object> botContext() => {
      'heute': fmtDate(DateTime.now()),
      'ausschreibungen': [
        for (final t in allTenders)
          {
            'id': t.id,
            'titel': t.title,
            'branche': industryNames[industryOf(t)] ?? '',
            'region': t.region,
            'auftraggeber': t.buyer,
            'plattform': t.portal,
            'frist': t.deadline,
            'tage_bis_frist': t.daysLeft,
            'wert': t.value,
            'passung': t.score,
            'warum': t.why,
          },
      ],
      'naechstes_meeting': [for (final c in briefingCards) c.spoken],
      'vertrag_nordheide': [for (final c in penaltyCards) c.spoken],
      'rahmendaten_nordheide': rahmendatenForBot?.call() ?? const [],
      'eure_grenzen': 'Vertragsstrafe höchstens 5 % Deckel, Haftung nur begrenzt, Zahlungsziel höchstens 30 Tage.',
    };

/// Typische Sätze, die man der App sagen kann.
const exampleCommands = <String>[
  'Hol mir neue Ausschreibungen für die Bauindustrie',
  'Welche Ausschreibungen laufen bis Mitte Januar ab?',
  'Was gibt es auf DTVP?',
  'Was sind die Knackpunkte für mein Meeting morgen?',
  'Gibt es was Neues im Straßenbau in Bayern?',
  'Zeig mir IT Ausschreibungen',
  'Welche Fristen laufen bald ab?',
  'Bereite mich auf die Bieterrunde vor',
  'Lies mir die Vertragsstrafe vor',
  'Wann ist die Angebotsfrist?',
  'Fehlt etwas im Paket?',
  'Schick die Haftung an Recht und Los 2 an Jonas',
  'Merk dir Nordheide',
];

List<InfoCard> get briefingCards => <InfoCard>[
  InfoCard(kicker: 'Nächstes Meeting', big: 'Morgen 9:30, Bieterrunde Nordheide', small: 'Mit Einkauf und Technik, 45 Minuten.', source: 'Kalender'),
  InfoCard(kicker: 'Frist', big: '${demoDateWords('15.01.2027')}, noch ${tenderById('t1')?.daysLeft ?? 0} Tage', small: 'Nachtrag 2 hat die Frist um eine Woche verschoben.', source: 'NT2 S. 1'),
  InfoCard(kicker: 'Auftragswert', big: 'Rund 4,2 Millionen Euro', small: 'Geschätzter Wert laut Bekanntmachung.', source: 'VB S. 2'),
  InfoCard(kicker: 'Risiko', big: 'Vertragsstrafe 0,3 % pro Tag', small: 'Deckel 10 %, über eurer Grenze von 5 %.', source: 'Vertrag S. 34', tone: Tone.red),
  InfoCard(kicker: 'Offen', big: '2 Fragen an den Auftraggeber', small: 'Bieterfragen bis ${demoDateWords('18.12.2026')} möglich.', source: 'ITT S. 3', tone: Tone.warn),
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
