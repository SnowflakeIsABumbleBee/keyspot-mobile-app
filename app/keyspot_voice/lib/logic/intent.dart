import '../data/demo_data.dart';

/// Ein Eintrag im Verteilplan: welcher Teil an wen.
class RouteItem {
  const RouteItem(this.person, this.part);
  final Person person;
  final DocPart part;
}

class DistributionPlan {
  const DistributionPlan({
    required this.tender,
    required this.items,
    required this.suggested,
  });

  final String tender;
  final List<RouteItem> items;

  /// true, wenn niemand genannt wurde und die Rollen Weiche vorschlägt.
  final bool suggested;

  String get spoken =>
      '${suggested ? 'Vorschlag nach Rollen. ' : ''}'
      '${items.map((i) => '${i.part.title} an ${i.person.name}, ${i.person.team}').join('. ')}. '
      'Soll ich das so senden? Sag ja, senden.';
}

/// Was die App auf einen Satz hin tun soll.
sealed class Reply {
  const Reply();
}

class CardsReply extends Reply {
  const CardsReply(this.cards, this.kind);
  final List<InfoCard> cards;
  final String kind;
}

class PlanReply extends Reply {
  const PlanReply(this.plan);
  final DistributionPlan plan;
}

class ConfirmReply extends Reply {
  const ConfirmReply();
}

class CancelReply extends Reply {
  const CancelReply();
}

class StepReply extends Reply {
  const StepReply(this.delta);
  final int delta;
}

class SaveReply extends Reply {
  const SaveReply(this.tenderId);
  final String tenderId;
}

/// Kleinbuchstaben, ohne Satzzeichen, einfache Leerzeichen.
String normalize(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'[.,!?;:„“"]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

bool _hasWord(String t, List<String> words) {
  final tokens = t.split(' ').toSet();
  return words.any(tokens.contains);
}

bool _hasStem(String t, List<String> stems) => stems.any(t.contains);

/// Versteht einen gesprochenen oder getippten Satz.
///
/// Einfache Schlagwortregeln als Platzhalter. In der echten App übernimmt das
/// ein Sprachmodell mit Zugriff auf keyspot (Annahme A1).
Reply understand(String text, {bool hasPending = false, bool hasCards = false}) {
  final t = normalize(text);
  final shortCommand = t.split(' ').length < 4;

  if (hasPending && _hasWord(t, ['ja', 'senden', 'abschicken', 'passt', 'ok', 'okay'])) {
    return const ConfirmReply();
  }
  if (hasPending && _hasWord(t, ['nein', 'abbrechen', 'stopp', 'stop'])) {
    return const CancelReply();
  }
  if (hasCards && shortCommand && _hasWord(t, ['weiter', 'nächste'])) {
    return const StepReply(1);
  }
  if (hasCards && shortCommand && _hasWord(t, ['zurück', 'vorige'])) {
    return const StepReply(-1);
  }
  if (_hasStem(t, ['verteil', 'schick', 'weiterleit', 'leite ']) ||
      RegExp(r'(sende|gib) .* an ').hasMatch('$t ')) {
    return PlanReply(buildPlan(t));
  }
  if (_hasStem(t, ['vertragsstrafe', 'strafe', 'haftung', 'pönale'])) {
    return const CardsReply(penaltyCards, 'penalty');
  }
  if (_hasStem(t, ['meeting', 'termin', 'briefing', 'vorbereit', 'besprechung', 'bieterrunde', 'morgen'])) {
    return CardsReply(briefingCards, 'brief');
  }
  if (_hasStem(t, ['ausschreib', 'tender', 'neu', 'treffer', 'such', 'heute', 'passend'])) {
    return CardsReply(tenderCards(), 'tenders');
  }
  if (_hasStem(t, ['frist', 'deadline', 'abgabe'])) {
    return CardsReply(deadlineCards(), 'deadlines');
  }
  if (_hasStem(t, ['merk', 'speicher'])) {
    return const SaveReply('t1');
  }
  return const CardsReply([
    InfoCard(
      kicker: 'Nicht verstanden',
      big: 'Sag es nochmal anders',
      small: 'Zum Beispiel: „Was gibt es Neues?“, „Bereite mich auf das Meeting vor“ oder „Schick die Haftung an Recht“.',
    ),
  ], 'unknown');
}

List<InfoCard> tenderCards() => [
      InfoCard(
        kicker: 'Neu seit gestern',
        big: '${tenders.length} passende Ausschreibungen',
        small: 'Die beste: Nordheide mit ${tenders.first.score} von 100.',
        source: 'Tender Feed',
      ),
      for (final x in tenders)
        InfoCard(
          kicker: '${x.score} von 100 · ${x.portal}',
          big: x.title,
          small: 'Frist ${x.deadline}, ${x.value == 'nicht genannt' ? 'Wert nicht genannt' : x.value}.',
          source: x.source,
          tone: x.score < 60 ? Tone.warn : Tone.normal,
        ),
    ];

List<InfoCard> deadlineCards() {
  final sorted = [...tenders]..sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
  return [
    for (final x in sorted)
      InfoCard(
        kicker: 'Frist',
        big: '${x.deadline.substring(0, 5)}, noch ${x.daysLeft} Tage',
        small: x.title,
        source: x.source,
        tone: x.daysLeft < 21 ? Tone.warn : Tone.normal,
      ),
  ];
}

/// Ausschreibungen einer Branche als Karten, so wie Gemma sie angefragt hat.
List<InfoCard> industryCards(String industry, {String? region}) {
  final list = industryTenders[industry] ?? tenders;
  final name = industryNames[industry] ?? industry;
  final where = region == null || region.isEmpty ? '' : ', Region $region';
  return [
    InfoCard(
      kicker: 'Neu für $name$where',
      big: '${list.length} passende Ausschreibungen',
      small: 'Die beste: ${list.first.title.split(',').first} mit ${list.first.score} von 100.',
      source: 'Tender Feed, erfunden',
    ),
    for (final x in list)
      InfoCard(
        kicker: '${x.score} von 100 · ${x.portal}',
        big: x.title,
        small: 'Frist ${x.deadline}, ${x.value == 'nicht genannt' ? 'Wert nicht genannt' : x.value}. ${x.why}',
        source: x.source,
        tone: x.score < 65 ? Tone.warn : Tone.normal,
      ),
  ];
}

/// Übersetzt die Antwort von Gemma in eine Aktion der App.
/// Verteilpläne werden weiter mit den Regeln oben zerlegt.
Reply fromServer({
  required String intent,
  required String text,
  String? industry,
  String? region,
  String answer = '',
  List<String> tenderIds = const [],
  bool hasPending = false,
  bool hasCards = false,
}) {
  final answerCard = answer.isEmpty
      ? null
      : InfoCard(kicker: 'keyspot Antwort', big: answer, source: 'keyspot Assistent');
  switch (intent) {
    case 'tenders':
    case 'deadlines':
      final picked = [for (final id in tenderIds) ?tenderById(id)];
      if (picked.isNotEmpty) {
        return CardsReply([
          ?answerCard,
          for (final x in picked)
            InfoCard(
              kicker: 'Frist ${x.deadline} · noch ${x.daysLeft} Tage · ${x.portal}',
              big: x.title,
              small: '${x.region}, ${x.value}. Passung ${x.score} von 100. ${x.why}',
              source: x.source,
              tone: x.daysLeft < 21 ? Tone.warn : Tone.normal,
            ),
        ], intent);
      }
      if (intent == 'deadlines') return CardsReply(deadlineCards(), 'deadlines');
      if (answerCard != null && tenderIds.isEmpty && industry == null && region == null) {
        // Gezielte Frage ohne Treffer: ehrlich sagen statt alles zu zeigen.
        return CardsReply([answerCard], 'tenders');
      }
      return CardsReply(industry == null ? tenderCards() : industryCards(industry, region: region), 'tenders');
    case 'briefing':
      return CardsReply([?answerCard, ...briefingCards], 'brief');
    case 'penalty':
      return CardsReply([?answerCard, ...penaltyCards], 'penalty');
    case 'distribute':
      return PlanReply(buildPlan(normalize(text)));
    case 'confirm':
      if (hasPending) return const ConfirmReply();
    case 'cancel':
      if (hasPending) return const CancelReply();
    case 'next':
      if (hasCards) return const StepReply(1);
    case 'previous':
      if (hasCards) return const StepReply(-1);
    case 'save':
      return const SaveReply('t1');
    case 'help':
      return CardsReply([
        InfoCard(
          kicker: 'Das kannst du sagen',
          big: answer.isEmpty ? 'Frag nach Ausschreibungen, Fristen oder Meetings' : answer,
          small: exampleCommands.take(4).map((e) => '„$e“').join(', '),
          source: 'keyspot Assistent',
        ),
      ], 'help');
    case 'smalltalk':
      if (answer.isNotEmpty) {
        return CardsReply([InfoCard(kicker: 'keyspot Voice', big: answer, source: 'keyspot Assistent')], 'smalltalk');
      }
  }
  // Gemma war unsicher: die einfachen Regeln probieren.
  return understand(text, hasPending: hasPending, hasCards: hasCards);
}

DocPart? _partIn(String seg) {
  if (_hasStem(seg, ['haftung', 'vertragsstrafe', 'strafe'])) return Parts.liability;
  if (RegExp(r'los ?2|los zwei').hasMatch(seg)) return Parts.lot2;
  if (RegExp(r'los ?1|los eins').hasMatch(seg)) return Parts.lot1;
  if (_hasStem(seg, ['preisblatt', 'preis', 'mengen'])) return Parts.prices;
  if (_hasStem(seg, ['sicherheit', 'arbeitsschutz'])) return Parts.safety;
  if (_hasStem(seg, ['terminplan', 'zeitplan', 'meilenstein'])) return Parts.schedule;
  return null;
}

const _teamStems = <String, List<String>>{
  'recht': ['recht', 'legal', 'jurist', 'kerstin'],
  'technik': ['technik', 'jonas', 'engineer', 'ingenieur'],
  'kalk': ['kalkulation', 'einkauf', 'mira'],
  'qhse': ['qhse', 'tobias'],
  'pl': ['projektleit', 'sven'],
};

String? _teamIn(String seg) {
  // Empfänger steht meist hinter dem letzten "an".
  final idx = seg.lastIndexOf(' an ');
  final target = idx >= 0 ? seg.substring(idx + 4) : seg;
  for (final e in _teamStems.entries) {
    if (_hasStem(target, e.value)) return e.key;
  }
  return null;
}

/// Zerlegt "Haftung an Recht und Los 2 an Jonas" in zwei Zeilen.
/// Ohne genannte Empfänger schlägt die Rollen Weiche drei Zeilen vor.
DistributionPlan buildPlan(String normalized) {
  final items = <RouteItem>[];
  DocPart? carry;
  for (final raw in normalized.split(RegExp(r' und |,'))) {
    final seg = ' ${raw.trim()} ';
    final part = _partIn(seg);
    final team = _teamIn(seg);
    if (part != null && team == null) {
      carry = part;
      continue;
    }
    if (team != null) {
      final person = personByKey(team);
      final use = part ?? carry ?? person.defaultPart;
      carry = null;
      final duplicate = items.any((i) => i.person.key == team && i.part.title == use.title);
      if (!duplicate) items.add(RouteItem(person, use));
    }
  }
  if (items.isEmpty) {
    return DistributionPlan(
      tender: 'Umspannwerk Nordheide',
      suggested: true,
      items: [
        for (final k in ['recht', 'technik', 'kalk'])
          RouteItem(personByKey(k), personByKey(k).defaultPart),
      ],
    );
  }
  return DistributionPlan(tender: 'Umspannwerk Nordheide', items: items, suggested: false);
}

/// Ergebnis des Stimmtests: welche Wörter erkannt wurden.
class TrainingResult {
  const TrainingResult(this.words, this.recognized);
  final List<String> words;
  final List<bool> recognized;

  int get percent => words.isEmpty
      ? 0
      : (100 * recognized.where((r) => r).length / words.length).round();

  List<String> get missed => [
        for (var i = 0; i < words.length; i++)
          if (!recognized[i]) words[i],
      ];
}

TrainingResult compareTraining(String expected, String heard) {
  final want = normalize(expected).split(' ');
  final got = normalize(heard).split(' ').where((w) => w.isNotEmpty).toSet();
  return TrainingResult(want, [for (final w in want) got.contains(w)]);
}
