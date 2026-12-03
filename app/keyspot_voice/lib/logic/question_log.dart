/// Verlauf aller Fragen mit Antworten und Erkennung häufiger Fragen.
///
/// Gleiche Bedeutung, andere Worte: Fragen zum Paket haben ihr Thema
/// (zum Beispiel Vertragsstrafe), alle anderen bekommen eine Signatur aus
/// ihren Inhaltswörtern. Wörter werden vereinheitlicht (Umlaute, Endungen,
/// Synonyme wie Deadline und Frist). Zwei Fragen gelten als gleich, wenn sie
/// dasselbe Thema haben oder sich ihre Signaturen zu mindestens 60 % decken.
/// Alles bleibt auf dem Handy und liegt in der verschlüsselten Ablage.
library;

class Asked {
  Asked({required this.question, required this.answer, required this.source, required this.time, required this.meaning});

  final String question;
  final String answer;
  final String source;
  final DateTime time;
  final String meaning;

  Map<String, Object?> toJson() => {'f': question, 'a': answer, 'q': source, 't': time.toIso8601String(), 'm': meaning};

  static Asked? fromJson(Object? o) {
    if (o is! Map) return null;
    final t = DateTime.tryParse('${o['t']}');
    if (t == null || o['f'] == null) return null;
    return Asked(question: '${o['f']}', answer: '${o['a'] ?? ''}', source: '${o['q'] ?? ''}', time: t, meaning: '${o['m'] ?? ''}');
  }
}

class Frequent {
  Frequent(this.question, this.count, this.variants);

  /// Die kürzeste Formulierung, so wird sie vorgeschlagen.
  final String question;
  final int count;
  final List<String> variants;
}

const _stop = {
  'der', 'die', 'das', 'den', 'dem', 'des', 'ein', 'eine', 'einen', 'einem', 'einer', 'und', 'oder', 'ist', 'sind',
  'wie', 'was', 'wann', 'wo', 'wer', 'welche', 'welcher', 'welches', 'mir', 'mich', 'mal', 'bitte', 'danke', 'doch',
  'gibt', 'es', 'zeig', 'zeige', 'hol', 'hole', 'gib', 'sag', 'sage', 'nenn', 'nenne', 'lies', 'vor', 'für', 'fuer',
  'im', 'in', 'am', 'an', 'auf', 'zu', 'zum', 'zur', 'bei', 'von', 'vom', 'mit', 'noch', 'schon', 'eigentlich', 'denn',
  'da', 'hoch', 'viel', 'wieviel', 'gerade', 'aktuell', 'jetzt', 'kannst', 'du', 'ich', 'wir', 'uns', 'unser', 'unsere',
  'haben', 'hat', 'habe', 'gilt', 'steht', 'keyspot', 'the', 'is', 'what', 'when', 'a', 'of', 'ab', 'bis',
};

const _same = {
  'deadline': 'frist', 'deadlin': 'frist', 'abgabefrist': 'frist', 'angebotsfrist': 'frist', 'abgabetermin': 'frist', 'termin': 'frist',
  'poenal': 'vertragsstraf', 'penalty': 'vertragsstraf', 'straf': 'vertragsstraf',
  'tender': 'ausschreibung', 'vergab': 'ausschreibung', 'projekt': 'ausschreibung',
  'neu': 'neu', 'neue': 'neu', 'neuigkeit': 'neu', 'aktuell': 'neu',
  'besprechung': 'meeting', 'termin_meeting': 'meeting', 'bieterrund': 'meeting',
  'obergrenz': 'deckel', 'cap': 'deckel',
  'haft': 'haftung', 'liability': 'haftung',
  'ablauf': 'lauf', 'auslauf': 'lauf', 'expir': 'lauf', 'endet': 'lauf', 'end': 'lauf',
};

String _fold(String w) => w
    .replaceAll('ä', 'ae')
    .replaceAll('ö', 'oe')
    .replaceAll('ü', 'ue')
    .replaceAll('ß', 'ss');

String _stem(String w) {
  for (final end in ['ungen', 'ung', 'en', 'er', 'es', 'e', 's', 'n']) {
    if (w.length > end.length + 3 && w.endsWith(end)) return w.substring(0, w.length - end.length);
  }
  return w;
}

/// Inhaltswörter einer Frage, vereinheitlicht und sortiert.
Set<String> signature(String text) {
  final words = RegExp(r'[a-zäöüß0-9]+').allMatches(text.toLowerCase()).map((m) => m.group(0)!);
  final out = <String>{};
  for (final w in words) {
    if (_stop.contains(w) || w.length < 2) continue;
    var s = _stem(_fold(w));
    s = _same[s] ?? _same[_fold(w)] ?? s;
    out.add(s);
  }
  return out;
}

double _overlap(Set<String> a, Set<String> b) {
  if (a.isEmpty || b.isEmpty) return 0;
  return a.intersection(b).length / a.union(b).length;
}

class QuestionLog {
  final List<Asked> entries = [];
  static const max = 300;

  /// Bedeutung bestimmen: Thema, wenn bekannt, sonst die Signatur.
  static String meaningOf(String text, {List<String> topics = const []}) {
    if (topics.isNotEmpty) return 'thema:${(topics.toSet().toList()..sort()).join('+')}';
    return 'worte:${(signature(text).toList()..sort()).join(' ')}';
  }

  void add(Asked a) {
    entries.insert(0, a);
    if (entries.length > max) entries.removeRange(max, entries.length);
  }

  /// Volltextsuche in Fragen, Antworten und Quellen.
  List<Asked> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return entries;
    final sig = signature(q);
    return [
      for (final e in entries)
        if ('${e.question} ${e.answer} ${e.source}'.toLowerCase().contains(q) ||
            (sig.isNotEmpty && sig.every(signature('${e.question} ${e.answer}').contains)))
          e,
    ];
  }

  bool _sameMeaning(String a, String b) {
    if (a == b) return true;
    if (a.startsWith('thema:') || b.startsWith('thema:')) return false;
    Set<String> s(String m) => m.substring(6).split(' ').where((x) => x.isNotEmpty).toSet();
    return _overlap(s(a), s(b)) >= 0.6;
  }

  /// Fragen, die mindestens [min] Mal in irgendeiner Form gestellt wurden.
  List<Frequent> frequent({int min = 2, int limit = 5}) {
    final groups = <List<Asked>>[];
    for (final e in entries) {
      if (e.meaning == 'worte:') continue;
      final g = groups.where((g) => _sameMeaning(g.first.meaning, e.meaning)).firstOrNull;
      if (g == null) {
        groups.add([e]);
      } else {
        g.add(e);
      }
    }
    final out = [
      for (final g in groups)
        if (g.length >= min)
          Frequent(
            (g.map((e) => e.question).toList()..sort((a, b) => a.length.compareTo(b.length))).first,
            g.length,
            g.map((e) => e.question).toSet().toList(),
          ),
    ]..sort((a, b) => b.count.compareTo(a.count));
    return out.take(limit).toList();
  }

  List<Map<String, Object?>> toJson() => [for (final e in entries) e.toJson()];

  void load(Object? list) {
    entries.clear();
    if (list is! List) return;
    for (final o in list) {
      final a = Asked.fromJson(o);
      if (a != null) entries.add(a);
    }
  }
}
