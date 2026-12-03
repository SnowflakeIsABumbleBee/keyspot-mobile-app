# keyspot Voice

Klickbarer Prototyp einer sprachgesteuerten Handy App für keyspot. Ein großer Sprechknopf, Antworten
Schlag auf Schlag als Karten, Vorlesen, Verteilen von Teilen einer Ausschreibung per Sprache und ein
Fahrmodus. Gebaut mit Flutter, eine Codebasis für Android, iPhone, Windows und Browser.

**Alles ist Demo.** Ausschreibungen, Personen und Zahlen sind erfunden, es gibt keine Verbindung zu keyspot
und es wird nichts verschickt. Die App bekommt vom Handy nur den erkannten Text, es wird kein Ton gespeichert.

So startest du die App auf deinem Windows Rechner: siehe [ANLEITUNG.md](ANLEITUNG.md).

## Aufbau

| Datei | Inhalt |
|---|---|
| `lib/main.dart` | Start, Login davor, Kopfzeile mit Profil und Fahrmodus, untere Leiste mit vier Reitern |
| `lib/logic/auth.dart` | simulierte Anmeldung wie auf der keyspot Plattform (E-Mail und Passwort oder Microsoft) |
| `lib/screens/login_screen.dart`, `profile_screen.dart` | Login, Profil mit Rollen und Abmelden |
| `lib/config.dart` | Einstellungen: Sprache, Vorlesetempo, Zuhördauer |
| `lib/theme.dart` | keyspot Farben, bewusst nur dunkel |
| `lib/data/demo_data.dart` | erfundene Beispieldaten |
| `lib/logic/intent.dart` | versteht Sätze (einfache Schlagwörter, Platzhalter für die echte KI) |
| `lib/logic/app_state.dart` | Zustand: Zuhören, Karten, Verteilplan, Vorlesen, Stimmtest |
| `lib/services/voice_service.dart` | Mikrofon (speech_to_text) und Vorlesen (flutter_tts) |
| `lib/screens/` | Sprechen, Ausschreibungen, Verteilt, Stimme |
| `lib/widgets/widgets.dart` | Sprechknopf, Karte, Punktekreis, Fundstelle |
| `test/` | Logiktests, Anmeldetests und zwei Oberflächentests |

## Abhängigkeiten

Nur zwei Pakete außer Flutter selbst:

- `speech_to_text`: Spracherkennung des Betriebssystems (Android, iOS, Windows, Browser).
- `flutter_tts`: Vorlesen mit der Stimme des Geräts.

## Prüfen

```
flutter analyze
flutter test
```

## Annahmen

A1 keyspot bietet eine Schnittstelle für die App. A2 Verteilt wird als Aufgabe mit Push Nachricht statt Mail.
A3 keyspot kennt Teams und Personen des Kunden. A4 Das Briefing kennt den Kalender. A5 Nichts wird ohne
„Ja, senden“ verschickt. A6 Fahrmodus, später CarPlay und Android Auto.
A7 Die App meldet sich mit demselben keyspot Konto an wie die Plattform (E-Mail und Passwort mit JWT, oder Microsoft Entra). Im Prototyp ist das simuliert.
