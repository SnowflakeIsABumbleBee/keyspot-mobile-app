import 'package:flutter_test/flutter_test.dart';
import 'package:keyspot_voice/logic/question_log.dart';

Asked _a(String q, {List<String> topics = const [], String answer = 'x'}) =>
    Asked(question: q, answer: answer, source: '', time: DateTime(2026, 12, 3), meaning: QuestionLog.meaningOf(q, topics: topics));

void main() {
  test('Gleiche Bedeutung in anderen Worten wird zusammengefasst', () {
    final log = QuestionLog()
      ..add(_a('Welche Fristen laufen bald ab?'))
      ..add(_a('Was für Deadlines laufen bald ab?'))
      ..add(_a('Zeig mir die Fristen, die bald ablaufen'))
      ..add(_a('Merk dir Nordheide'));
    final f = log.frequent();
    expect(f.single.count, 3);
    expect(f.single.variants, hasLength(3));
  });

  test('Paketfragen zählen über ihr Thema', () {
    final log = QuestionLog()
      ..add(_a('Wie hoch ist die Vertragsstrafe?', topics: ['strafe_satz']))
      ..add(_a('Was steht zur Pönale drin?', topics: ['strafe_satz']));
    expect(log.frequent().single.question, 'Was steht zur Pönale drin?'.length < 'Wie hoch ist die Vertragsstrafe?'.length ? 'Was steht zur Pönale drin?' : 'Wie hoch ist die Vertragsstrafe?');
  });

  test('Suche findet Fragen und Antworten', () {
    final log = QuestionLog()
      ..add(_a('Wann ist die Angebotsfrist?', answer: '15.01.2027, 12:00 Uhr'))
      ..add(_a('Wie ist die Haftung geregelt?', answer: 'begrenzt'));
    expect(log.search('15.01').single.question, 'Wann ist die Angebotsfrist?');
    expect(log.search('haftung').single.question, 'Wie ist die Haftung geregelt?');
  });

  test('Verlauf übersteht Speichern und Laden', () {
    final log = QuestionLog()..add(_a('Wann ist die Angebotsfrist?'));
    final copy = QuestionLog()..load(log.toJson());
    expect(copy.entries.single.question, 'Wann ist die Angebotsfrist?');
  });
}
