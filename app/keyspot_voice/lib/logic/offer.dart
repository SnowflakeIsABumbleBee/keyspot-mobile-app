import '../data/demo_data.dart';

/// Vom Fund zur Abgabe: das Angebot zu einer Ausschreibung, mit allen Posten,
/// die ein Bid Team bis zur Frist erledigen muss. Alle Daten sind erfunden.

enum ItemStatus { offen, inArbeit, kritisch, fertig }

extension ItemStatusText on ItemStatus {
  String get label => switch (this) {
        ItemStatus.offen => 'offen',
        ItemStatus.inArbeit => 'in Arbeit',
        ItemStatus.kritisch => 'kritisch',
        ItemStatus.fertig => 'fertig',
      };
}

class OfferItem {
  OfferItem({
    required this.id,
    required this.group,
    required this.title,
    required this.owner,
    required this.due,
    required this.status,
    this.note = '',
    this.keywords = const [],
  });

  final String id;
  final String group;
  final String title;

  /// Kürzel der Person, siehe [teamMember].
  final String owner;

  /// Fällig am, TT.MM.JJJJ.
  final String due;
  ItemStatus status;
  String note;

  /// Wörter, an denen die Sprachsteuerung den Posten erkennt.
  final List<String> keywords;

  /// Fälligkeitstag als Datum.
  DateTime get dueDate {
    final p = due.split('.');
    return DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]));
  }

  /// Nicht fertig und der Fälligkeitstag ist schon vorbei.
  bool get overdue {
    if (status == ItemStatus.fertig) return false;
    final n = DateTime.now();
    return dueDate.isBefore(DateTime(n.year, n.month, n.day));
  }

  /// Kritisch gesetzt oder überfällig, beides zählt in „kritisch“.
  bool get isCritical => status == ItemStatus.kritisch || overdue;
}

/// Wer im Bid Team was macht. Die Geschäftsführung gibt frei.
class TeamMember {
  const TeamMember(this.key, this.name, this.role, this.initials);
  final String key, name, role, initials;
}

const team = <TeamMember>[
  TeamMember('bid', 'Du', 'Bid Management', 'DU'),
  TeamMember('gf', 'Dr. Elena Vogt', 'Geschäftsführung', 'EV'),
  TeamMember('recht', 'Kerstin Albers', 'Recht', 'KA'),
  TeamMember('technik', 'Jonas Brandt', 'Technik', 'JB'),
  TeamMember('kalk', 'Mira Özdemir', 'Kalkulation', 'MÖ'),
  TeamMember('qhse', 'Tobias Lenz', 'QHSE', 'TL'),
  TeamMember('pl', 'Sven Kruse', 'Projektleitung', 'SK'),
];

TeamMember teamMember(String key) => team.firstWhere((m) => m.key == key, orElse: () => team.first);

/// Kalkulation in Euro. Zuschläge in Prozent.
class Calculation {
  Calculation();

  double material = 1920000;
  double labour = 1050000;
  double subcontractors = 480000;
  double siteOverhead = 210000;
  double generalOverheadPct = 9;
  double riskPct = 2;
  double marginPct = 6;

  /// Schätzwert des Auftraggebers.
  double estimate = 4200000;

  double get direct => material + labour + subcontractors + siteOverhead;
  double get overhead => direct * generalOverheadPct / 100;
  double get risk => (direct + overhead) * riskPct / 100;
  double get margin => (direct + overhead + risk) * marginPct / 100;
  double get total => direct + overhead + risk + margin;
  double get vsEstimatePct => (total / estimate - 1) * 100;
}

class Offer {
  Offer({required this.tenderId, required this.items});

  factory Offer.nordheide() => Offer(tenderId: 't1', items: [
        OfferItem(id: 'gonogo', group: 'Entscheidung', title: 'Go oder No Go', owner: 'gf', due: demoDate('05.12.2026'),
            status: ItemStatus.inArbeit, keywords: ['go', 'mitbieten', 'entscheidung']),
        OfferItem(id: 'ref', group: 'Eignung', title: 'Drei Referenzprojekte 110 kV', owner: 'pl', due: demoDate('18.12.2026'),
            status: ItemStatus.inArbeit, note: '2 von 3 da', keywords: ['referenz']),
        OfferItem(id: 'iso', group: 'Eignung', title: 'ISO 9001 Zertifikat', owner: 'qhse', due: demoDate('20.12.2026'),
            status: ItemStatus.kritisch, note: 'läuft am ${demoDate('31.12.2026')} ab, also vor der Abgabe', keywords: ['iso', 'zertifikat']),
        OfferItem(id: 'insurance', group: 'Eignung', title: 'Nachweis Betriebshaftpflicht', owner: 'recht', due: demoDate('18.12.2026'),
            status: ItemStatus.fertig, keywords: ['versicherung', 'haftpflicht']),
        OfferItem(id: 'letter', group: 'Formblätter', title: 'Angebotsschreiben Formblatt 213', owner: 'bid', due: demoDate('12.01.2027'),
            status: ItemStatus.offen, keywords: ['angebotsschreiben', 'formblatt']),
        OfferItem(id: 'declarations', group: 'Formblätter', title: 'Eigenerklärungen Tariftreue und Sanktionen', owner: 'recht',
            due: demoDate('08.01.2027'), status: ItemStatus.offen, keywords: ['eigenerklärung', 'tariftreue', 'sanktion']),
        OfferItem(id: 'concept', group: 'Technik', title: 'Technisches Konzept Los 1', owner: 'technik', due: demoDate('07.01.2027'),
            status: ItemStatus.inArbeit, note: 'etwa 60 Prozent', keywords: ['konzept', 'technik']),
        OfferItem(id: 'schedule', group: 'Technik', title: 'Bauzeitenplan', owner: 'pl', due: demoDate('09.01.2027'),
            status: ItemStatus.offen, keywords: ['terminplan', 'bauzeitenplan', 'zeitplan']),
        OfferItem(id: 'lv', group: 'Kalkulation', title: 'Leistungsverzeichnis bepreisen, 412 Positionen', owner: 'kalk',
            due: demoDate('08.01.2027'), status: ItemStatus.inArbeit, note: '287 von 412 bepreist', keywords: ['leistungsverzeichnis', 'positionen', 'lv']),
        OfferItem(id: 'sub', group: 'Kalkulation', title: 'Angebote Nachunternehmer Tiefbau', owner: 'kalk', due: demoDate('19.12.2026'),
            status: ItemStatus.offen, note: '0 von 3 Angeboten', keywords: ['nachunternehmer', 'subunternehmer']),
        OfferItem(id: 'questions', group: 'Recht', title: 'Bieterfragen stellen, Frist ${demoDate('22.12.2026')}', owner: 'recht',
            due: demoDate('22.12.2026'), status: ItemStatus.offen, keywords: ['bieterfrage']),
        OfferItem(id: 'penalty', group: 'Recht', title: 'Vertragsstrafe und Haftung prüfen', owner: 'recht', due: demoDate('15.12.2026'),
            status: ItemStatus.kritisch, note: 'Deckel 10 Prozent, eure Grenze 5 Prozent', keywords: ['vertragsstrafe', 'haftung']),
        OfferItem(id: 'bond', group: 'Recht', title: 'Vertragserfüllungsbürgschaft 5 Prozent bei der Bank anfragen',
            owner: 'kalk', due: demoDate('10.01.2027'), status: ItemStatus.offen, keywords: ['bürgschaft', 'bank']),
        OfferItem(id: 'approval', group: 'Abgabe', title: 'Freigabe durch die Geschäftsführung', owner: 'gf', due: demoDate('13.01.2027'),
            status: ItemStatus.offen, keywords: ['freigabe']),
        OfferItem(id: 'submit', group: 'Abgabe', title: 'Abgabe über TED mit Signatur', owner: 'bid', due: demoDate('15.01.2027'),
            status: ItemStatus.offen, keywords: ['abgabe', 'signatur', 'hochladen']),
      ]);

  final String tenderId;
  final List<OfferItem> items;
  final Calculation calc = Calculation();
  final List<String> questions = [];

  Tender? get tender => tenderById(tenderId);
  int get done => items.where((i) => i.status == ItemStatus.fertig).length;
  double get progress => items.isEmpty ? 0 : done / items.length;
  List<OfferItem> get critical => items.where((i) => i.isCritical).toList();
  List<String> get groups => {for (final i in items) i.group}.toList();

  /// Offene Posten nach Fälligkeit.
  List<OfferItem> get nextDue {
    return items.where((i) => i.status != ItemStatus.fertig).toList()..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  OfferItem? findItem(String text) {
    final t = text.toLowerCase();
    for (final i in items) {
      if (i.keywords.any(t.contains)) return i;
    }
    return null;
  }

  /// Go oder No Go: vier Kriterien von 0 bis 100.
  Map<String, int> get goScores => {
        'Passung': tender?.score ?? 80,
        'Kapazität Technik': 62,
        'Vertragsrisiko': 45,
        'Marge': calc.marginPct >= 5 ? 78 : 55,
      };
}

String euro(double v) {
  if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(2).replaceAll('.', ',')} Mio €';
  return '${(v / 1000).round()} Tsd €';
}

String pct(double v, {int digits = 1}) => '${v.toStringAsFixed(digits).replaceAll('.', ',')} %';

/// Antwort der Angebots Sprachsteuerung.
class OfferReply {
  const OfferReply(this.cards, {this.openOffer = false});
  final List<InfoCard> cards;
  final bool openOffer;
}

final _num = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:%|prozent)');

/// Versteht Sätze rund ums Angebot. null heißt: kein Angebotsthema.
OfferReply? offerCommand(String text, Offer offer) {
  final t = text.toLowerCase();
  final tender = offer.tender;
  final name = tender?.title.split(',').first ?? 'Angebot';
  bool has(String pattern) => RegExp(pattern).hasMatch(t);

  // Angebot starten
  if (has(r'start\w* (das |ein |dem )?angebot|angebot (anlegen|starten|beginnen)')) {
    return OfferReply([
      InfoCard(
        kicker: 'Angebot angelegt',
        big: '$name: ${offer.items.length} Posten, Frist ${tender?.deadline ?? ''}',
        small: 'Ich habe die Aufgaben dem Bid Team zugeordnet. Alles steht im Tab Angebot.',
        source: 'keyspot Angebots Cockpit',
      ),
      ..._statusCards(offer),
    ], openOffer: true);
  }

  // Posten abhaken
  final doneMatch = has(r'(ist |sind )?(fertig|erledigt|abgehakt|abhaken|erledigen)\b') && !has(r'ich bin fertig');
  if (doneMatch) {
    final item = offer.findItem(t);
    if (item != null) {
      item.status = ItemStatus.fertig;
      return OfferReply([
        InfoCard(
          kicker: 'Abgehakt',
          big: '${item.title} ist erledigt',
          small: 'Stand jetzt: ${offer.done} von ${offer.items.length} Posten fertig.',
        ),
      ]);
    }
  }

  // Go oder No Go
  if (has(r'\bno go\b|\bgo\b.*(no|oder)|mitbieten|sollen wir (bieten|mitmachen)|lohnt sich|bieten wir')) {
    final s = offer.goScores;
    final avg = s.values.reduce((a, b) => a + b) / s.length;
    return OfferReply([
      InfoCard(
        kicker: 'Go oder No Go',
        big: avg >= 60 ? 'Empfehlung: Go, mit Bieterfrage zur Vertragsstrafe' : 'Empfehlung: eher No Go',
        small: [for (final e in s.entries) '${e.key} ${e.value}'].join(', '),
        source: 'Bewertung aus Passung, Kapazität, Vertrag und Kalkulation',
      ),
      const InfoCard(
        kicker: 'Schwachstelle',
        big: 'Vertragsrisiko 45 von 100',
        small: 'Vertragsstrafe bis 10 Prozent, eure Grenze ist 5. Mit einer Bieterfrage lässt sich das klären.',
        tone: Tone.warn,
      ),
    ]);
  }

  // Kalkulation und Marge
  if (has(r'kalkul|marge|angebotssumme|angebotspreis|was kostet')) {
    final c = offer.calc;
    final m = _num.firstMatch(t);
    if (m != null && has(r'marge|gewinn|rechne')) {
      c.marginPct = double.parse(m.group(1)!.replaceAll(',', '.')).clamp(0, 30).toDouble();
    }
    final diff = c.vsEstimatePct;
    return OfferReply([
      InfoCard(
        kicker: 'Kalkulation $name',
        big: 'Angebotssumme ${euro(c.total)} bei ${pct(c.marginPct, digits: 0)} Marge',
        small: diff > 0
            ? 'Das liegt ${pct(diff)} über dem Schätzwert von ${euro(c.estimate)}.'
            : 'Das liegt ${pct(-diff)} unter dem Schätzwert von ${euro(c.estimate)}.',
        source: 'Kalkulation Mira Özdemir, Stand heute',
        tone: diff > 3 ? Tone.warn : Tone.normal,
      ),
      InfoCard(
        kicker: 'Woraus sich die Summe zusammensetzt',
        big: 'Material ${euro(c.material)}, Lohn ${euro(c.labour)}',
        small: 'Nachunternehmer ${euro(c.subcontractors)}, Baustelle ${euro(c.siteOverhead)}, '
            'Zuschläge ${euro(c.overhead + c.risk)}, Gewinn ${euro(c.margin)}.',
      ),
    ]);
  }

  // Bieterfrage diktieren
  if (has(r'bieterfrage')) {
    final q = text.replaceFirst(RegExp(r'^.*?bieterfrage\w*\s*[:,]?\s*(stellen\s*[:,]?\s*)?', caseSensitive: false), '').trim();
    final item = offer.items.firstWhere((i) => i.id == 'questions');
    // Nur ein Thema genannt („zur Vertragsstrafe“): Thema als Überschrift,
    // die vorgeschlagene Frage in den Text.
    final topic = RegExp(r'^(zur|zum|zu|wegen|über)\s+(.+?)[?.!]?$', caseSensitive: false).firstMatch(q);
    if (topic != null) {
      final subject = topic.group(2)!;
      final question = subject.toLowerCase().contains('vertragsstrafe')
          ? 'Kann der Deckel der Vertragsstrafe von 10 auf 5 Prozent der Auftragssumme gesenkt werden?'
          : 'Bitte erläutern Sie die Regelung ${topic.group(1)!.toLowerCase()} $subject genauer.';
      offer.questions.add(question);
      item.status = ItemStatus.inArbeit;
      item.note = '${offer.questions.length} Frage(n) im Entwurf';
      return OfferReply([
        InfoCard(
          kicker: 'Bieterfrage im Entwurf',
          big: 'Bieterfrage ${topic.group(1)!.toLowerCase()} $subject',
          small: 'Vorschlag: „$question“ Kerstin Albers prüft die Formulierung, dann geht sie über die Plattform raus. '
              'Frist für Fragen: ${demoDate('22.12.2026')}.',
          source: 'Entwurf, nichts verschickt',
        ),
      ]);
    }
    if (q.length > 8) {
      offer.questions.add(q);
      item.status = ItemStatus.inArbeit;
      item.note = '${offer.questions.length} Frage(n) im Entwurf';
      return OfferReply([
        InfoCard(
          kicker: 'Bieterfrage im Entwurf',
          big: q.endsWith('?') ? q : '$q?',
          small: 'Kerstin Albers prüft die Formulierung, dann geht sie über die Plattform raus. Frist für Fragen: ${demoDate('22.12.2026')}.',
          source: 'Entwurf, nichts verschickt',
        ),
      ]);
    }
    return OfferReply([
      InfoCard(
        kicker: 'Bieterfragen',
        big: offer.questions.isEmpty ? 'Noch keine Bieterfrage angelegt' : '${offer.questions.length} Bieterfragen im Entwurf',
        small: 'Sag zum Beispiel: „Bieterfrage: Gilt der Deckel der Vertragsstrafe auch für Los 2?“ Frist ist der ${demoDate('22.12.2026')}.',
      ),
    ]);
  }

  // Freigabe einholen
  if (has(r'freigabe|freigeben|genehmig')) {
    final item = offer.items.firstWhere((i) => i.id == 'approval');
    item.status = ItemStatus.inArbeit;
    item.note = 'angefragt, Kurzfassung verschickt';
    return OfferReply([
      InfoCard(
        kicker: 'Freigabe angefragt',
        big: 'Dr. Elena Vogt bekommt eine Kurzfassung zur Freigabe',
        small: 'Angebotssumme ${euro(offer.calc.total)}, zwei kritische Punkte: ISO Zertifikat und Vertragsstrafe. '
            'Sie kann per Sprache oder mit einem Tipp freigeben.',
        source: 'Im Prototyp geht nichts raus',
      ),
    ]);
  }

  // Nachunternehmer anfragen
  if (has(r'nachunternehmer|subunternehmer|unterauftrag')) {
    final item = offer.items.firstWhere((i) => i.id == 'sub');
    item.status = ItemStatus.inArbeit;
    item.note = '3 Anfragen raus, Antwort bis ${demoDate('15.12.2026')}';
    return OfferReply([
      InfoCard(
        kicker: 'Nachunternehmer angefragt',
        big: 'Drei Anfragen für den Tiefbau sind vorbereitet',
        small: 'Kabeltiefbau Nord, Erdbau Heidmann und TB Lüneburg. Mit den passenden Positionen aus dem '
            'Leistungsverzeichnis, Antwort bis ${demoDate('15.12.2026')}.',
        source: 'Im Prototyp geht nichts raus',
      ),
    ]);
  }

  // Nachweise und Zertifikate
  if (has(r'nachweis|zertifikat|eignung|referenz')) {
    return OfferReply([
      InfoCard(
        kicker: 'Eignungsnachweise',
        big: 'ISO 9001 läuft vor der Abgabe ab',
        small: 'Gültig bis ${demoDate('31.12.2026')}, Abgabe ist am ${demoDate('15.01.2027')}. Tobias Lenz sollte das neue Zertifikat anfordern.',
        tone: Tone.red,
        source: 'Zertifikatsregister QHSE',
      ),
      const InfoCard(
        kicker: 'Referenzen',
        big: '2 von 3 Referenzen sind da',
        small: 'Es fehlt ein Projekt mit 110 kV ab 2021. Vorschlag: Umspannwerk Elbtal 2023.',
        tone: Tone.warn,
      ),
    ]);
  }

  // Erinnern
  if (has(r'erinner')) {
    for (final m in team) {
      final first = m.name.split(' ').where((w) => !w.endsWith('.')).first.toLowerCase();
      if (t.contains(first)) {
        final open = offer.items.where((i) => i.owner == m.key && i.status != ItemStatus.fertig).toList();
        return OfferReply([
          InfoCard(
            kicker: 'Erinnerung',
            big: '${m.name} wird an ${open.length} offene Posten erinnert',
            small: open.map((i) => '${i.title} bis ${i.due}').join('. '),
            source: 'Im Prototyp geht nichts raus',
          ),
        ]);
      }
    }
  }

  // Was ist dringend: kritische Posten zuerst, dann die nächste Frist überhaupt.
  if (has(r'dringend|eilig|brennt|was ist (heute )?(wichtig|offen)|was muss ich (heute )?(tun|machen)|zuerst')) {
    final soon = [...allTenders]..sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    final n = soon.first;
    return OfferReply([
      if (offer.critical.isNotEmpty)
        InfoCard(
          kicker: 'Dringend, ${offer.critical.length} kritisch',
          big: offer.critical.first.title,
          small: [
            for (final i in offer.critical)
              '${i.title} bis ${i.due}, ${teamMember(i.owner).name}.${i.note.isEmpty ? '' : ' ${i.note[0].toUpperCase()}${i.note.substring(1)}${i.note.endsWith('.') ? '' : '.'}'}'
          ].join(' '),
          tone: Tone.warn,
          source: 'Angebot $name',
        ),
      InfoCard(
        kicker: 'Nächste Abgabefrist',
        big: '${n.title.split(',').first} in ${n.daysLeft} Tagen',
        small: 'Abgabe ${n.deadline}. Danach $name in ${tender?.daysLeft ?? 0} Tagen.',
        source: n.portal,
      ),
      ..._statusCards(offer).skip(1),
    ]);
  }

  // Stand und Aufgaben
  if (has(r'(wie weit|stand|status|fortschritt).*angebot|angebot.*(stand|status|fortschritt)|was fehlt|was steht (heute )?an|meine aufgaben|to ?do')) {
    return OfferReply(_statusCards(offer));
  }
  return null;
}

List<InfoCard> _statusCards(Offer offer) {
  final next = offer.nextDue.take(3).toList();
  return [
    InfoCard(
      kicker: 'Stand Angebot',
      big: '${offer.done} von ${offer.items.length} Posten fertig, ${offer.critical.length} kritisch',
      small: offer.critical.map((i) => '${i.title}: ${i.note}').join('. '),
      tone: offer.critical.isEmpty ? Tone.normal : Tone.warn,
    ),
    InfoCard(
      kicker: 'Als Nächstes fällig',
      big: next.isEmpty ? 'Nichts mehr offen' : '${next.first.title} bis ${next.first.due}',
      small: next.skip(1).map((i) => '${i.title} bis ${i.due}, ${teamMember(i.owner).name}').join('. '),
    ),
  ];
}
