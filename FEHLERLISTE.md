# Fehlerliste keyspot Voice, Test vom 15.12.2026

Getestet auf Vikas echtem Handy (Samsung Galaxy S26, SM S942B) mit der Release APK aus GitHub Actions (Release apk 2),
über den Handyspiegel in Android Studio. Drei ausgedachte Testpersonen, App zwischen den Personen neu geöffnet.
Zusätzlich liefen die eingebauten Flutter Tests in GitHub Actions (Workflow `.github/workflows/tests.yml`).

**Ergebnis:** kein einziger Absturz. 46 Tests grün, 2 rot. Unten alle Fehler und Schönheitsfehler zum Beheben.

Bitte jeden Punkt beheben, danach `flutter test` und `flutter analyze` grün machen und eine neue APK bauen
(Push auf `claude/project-thread-c6mjk9` startet den Workflow `Android APK bauen`, der ein Release mit `keyspot-voice.apk` anlegt).

## A. Rote Tests (Layoutfehler)

1. **RenderFlex Overflow, 12 Pixel unten**, in `app/keyspot_voice/lib/screens/talk_screen.dart` um Zeile 821
   (Kachel „NEUE AUSSCHREIBUNGEN“: `Column` mit `Spacer()` in zu niedriger Kachel).
   Test: `app/keyspot_voice/test/tabs_test.dart` „Jeder Reiter baut sich ohne Fehler auf“ und „… Paket vom PC“.
   Lösung zum Beispiel: Kachelhöhe aus dem Inhalt ableiten statt fester Höhe, oder `Spacer` durch `SizedBox` ersetzen, Text mit `maxLines` und `overflow: ellipsis`.
2. **RenderFlex Overflow, 45 Pixel rechts**, in `app/keyspot_voice/lib/widgets/fx.dart` um Zeile 502
   (Fristchip „31 Tage“ / „1 Tag 5 Std.“: `Row(mainAxisSize: min)` wird zu breit). Text in `Flexible` packen oder kürzere Form („1 T 5 h“).

## B. Fehler aus dem Handytest

3. **Filter wirkt nicht aufs Diagramm** (Treffer). Auf „Gefunden 5“ tippen: Die Liste filtert, das Diagramm „Überblick als Grafik“ zeigt weiter alle 16 Blasen. Das Diagramm soll dieselbe gefilterte Liste nutzen (`app/keyspot_voice/lib/screens/tenders_screen.dart`).
4. **Große Schrift: Eingabefeld „Frag keyspot …“ liegt über dem Text der Antwortkarte** (Reiter Sprechen, Profil, Große Schrift an). Der untere Teil der Karte ist verdeckt. Inhalt braucht unten Abstand in Höhe des Eingabefelds, oder die Karte muss scrollbar sein.
5. **„Ausgewogen“ bricht mitten im Wort um** („Ausgewog“ / „en“) im Ansichtsschalter Einfach, Ausgewogen, Alles. Betroffen: Profil und letzte Seite der Einstiegsfragen. Mit Großer Schrift noch schlimmer. Lösung: `FittedBox`/`softWrap: false`, kleinere Schrift im Schalter, oder Bezeichnung „Mittel“.
6. **Überfällige Posten werden nicht markiert** (Reiter Angebot). „Go oder No Go, bis 05.12.2026“ steht am 15.12. nur grau auf „in Arbeit“. Posten mit Frist in der Vergangenheit rot als „überfällig“ zeigen und in „kritisch“ mitzählen.
7. **Demo Daten haben feste Datumswerte**, die veralten (siehe Punkt 6). Fristen in `app/keyspot_voice/lib/data/demo_data.dart` relativ zu `DateTime.now()` berechnen, damit die Demo immer stimmig ist.
8. **„Quelle: VB S. 2“ reagiert nicht** (Detailblatt einer Ausschreibung) und andere `SourceChip`s. Sie sehen aus wie Links. Entweder ein kleines Blatt mit dem Quelltext öffnen oder nicht mehr wie ein Link aussehen lassen (`app/keyspot_voice/lib/widgets/widgets.dart`, `SourceChip`).
9. **Bieterfrage Karte hat eine abgeschnittene Überschrift**: Über Plus Knopf im Angebot, „Bieterfrage“. Die große Zeile lautet nur „zur Vertragsstrafe?“. Gewünscht: „Bieterfrage zur Vertragsstrafe“ als Überschrift, Frage selbst im Text.
10. **Auftragswert in der Trefferkarte abgeschnitten** („ca. 4,…“), besonders mit Großer Schrift. Wert in eigene Zeile oder kürzer („4,2 Mio €“).
11. **Einstiegsfrage „Unterwegs, im Auto“ schaltet den Fahrmodus nicht ein.** Wer das wählt, sollte danach direkt im Fahrmodus landen oder einen klaren Hinweis auf das Autosymbol oben rechts bekommen (`app/keyspot_voice/lib/screens/onboarding_screen.dart`, Zeile 39).

## C. Beobachtungen, kein Fehler, aber prüfen

12. App startet nach Zurück und erneutem Öffnen an derselben Stelle mit altem Zustand (warmer Start). Gewollt? Falls nicht: beim Kaltstart zum Startreiter.
13. Im Fahrmodus hört das Mikrofon auch Gespräche im Raum mit. Die Antwort „Sag es nochmal anders“ ist gut. Eventuell Pegelschwelle oder Startwort erwägen.
14. Treffer wie „Neubau Grundschule, Rohbau“ mit Passung 84 wirken für eine Energietechnik Firma unglaubwürdig. Demo Treffer an das Profil „Demo Energietechnik“ anpassen.
15. GitHub Actions warnt: Node 20 Actions und `setup-java@v4` sind veraltet. `actions/checkout@v5`, `actions/setup-java@v5` nutzen.

## Was gut lief

Alle fünf Reiter, Detailblatt mit Passungstacho, Verteilen und „Ja, senden“ (simuliert), Abhaken im Angebot, Plus Menü,
Stimme (Tempo, Probe hören), Fahrmodus mit Mikrofon, Profil, Einstiegsfragen. Keine Abstürze, keine Hänger.
