# keyspot Voice auf Windows starten

Es gibt vier Wege. Fang mit Weg 1 an, der dauert am kürzesten. Für das echte Handygefühl ist Weg 2 am besten.

| Weg | Wo läuft die App | Mikrofon | Aufwand |
|---|---|---|---|
| 1 | in Chrome | ja | gering |
| 2 | auf deinem Android Handy per USB | ja, am besten | mittel |
| 3 | im Android Emulator (Android Studio) | geht, etwas hakelig | mittel bis hoch |
| 4 | als Windows Programm (braucht Visual Studio) | ja | mittel |

Ein iPhone geht nur mit einem Mac, das lassen wir erst mal weg.

## Einmal einrichten (für alle Wege)

1. **Git für Windows** installieren: https://git-scm.com/download/win (alles auf Standard lassen).
2. **Visual Studio Code** installieren: https://code.visualstudio.com
   Hinweis: Für Flutter nimmt man VS Code, nicht das große Visual Studio. Das große Visual Studio brauchst
   du nur für Weg 4.
3. In VS Code links auf **Erweiterungen** (vier Quadrate) klicken, nach **Flutter** suchen und installieren.
4. In VS Code `Strg + Umschalt + P` drücken, **Flutter: New Project** eintippen. VS Code fragt, ob es das
   Flutter SDK herunterladen soll. Ja sagen und als Ordner zum Beispiel `C:\dev` wählen. Danach kannst du das
   neue Testprojekt wieder schließen, es ging nur ums SDK.
   Wenn das nicht klappt: offizielle Anleitung unter https://docs.flutter.dev/get-started/install/windows
5. Prüfen: In VS Code unten das **Terminal** öffnen (Menü Terminal, Neues Terminal) und eingeben:
   ```
   flutter doctor
   ```
   Grüne Haken bei Flutter und Chrome reichen für Weg 1. Rote Kreuze bei Android oder Visual Studio sind
   erst für die anderen Wege wichtig.

## Projekt öffnen

1. Die ZIP Datei `keyspot_voice_app.zip` entpacken, zum Beispiel nach `C:\dev\keyspot_voice`.
   Achte darauf, dass im Ordner direkt `pubspec.yaml` liegt.
2. In VS Code: Datei, Ordner öffnen, `C:\dev\keyspot_voice` wählen.
3. Im Terminal einmal die Pakete holen:
   ```
   flutter pub get
   ```

## Weg 1: In Chrome

```
flutter run -d chrome
```

Chrome öffnet sich mit der App. Mit `F12` und dem Handysymbol oben links in den Entwicklertools kannst du
eine Handygröße einstellen. Beim ersten Tippen auf den großen Knopf fragt Chrome nach dem Mikrofon: erlauben.

## Weg 2: Auf deinem Android Handy (empfohlen)

1. Am Handy: Einstellungen, Über das Telefon, siebenmal auf **Build Nummer** tippen. Jetzt gibt es die
   **Entwickleroptionen**.
2. In den Entwickleroptionen **USB Debugging** einschalten.
3. Handy per USB Kabel an den Rechner, am Handy „USB Debugging zulassen“ bestätigen.
4. Für Android braucht der Rechner das Android SDK. Am einfachsten **Android Studio** installieren
   (https://developer.android.com/studio), einmal starten und den Einrichtungsassistenten durchklicken.
   Danach im Terminal:
   ```
   flutter doctor --android-licenses
   ```
   und alle Fragen mit `y` beantworten.
5. Im Terminal:
   ```
   flutter devices
   flutter run
   ```
   Das Handy taucht in der Liste auf, die App wird installiert und startet. Beim ersten Tippen auf den Knopf
   fragt Android nach dem Mikrofon: erlauben.

Der erste Start dauert einige Minuten. Danach geht es schnell, und mit `r` im Terminal lädt die App
Änderungen am Code sofort neu.

## Weg 3: Im Android Emulator

1. Android Studio wie in Weg 2, Schritt 4.
2. In Android Studio: **Device Manager**, neues Gerät, zum Beispiel Pixel 8, als System ein Abbild **mit
   Google Play** wählen. Nur damit ist die Google Spracherkennung dabei.
3. Emulator starten. Im Emulator einmal den Play Store öffnen und mit einem Google Konto anmelden.
4. Mikrofon durchreichen: im Emulator die drei Punkte (Extended controls), **Microphone**, den Schalter
   **Virtual microphone uses host audio input** einschalten. Der Schalter springt nach jedem Neustart des
   Emulators wieder aus.
5. In VS Code unten rechts den Emulator als Gerät wählen und `F5` drücken, oder im Terminal `flutter run`.

Klappt das Mikrofon im Emulator nicht, spielt der Knopf Beispielsätze ab. Unten im Feld tippen geht immer.

## Weg 4: Als Windows Programm

1. **Visual Studio 2022 Community** installieren (https://visualstudio.microsoft.com) und dabei den Baustein
   **Desktopentwicklung mit C++** auswählen.
2. Im Terminal:
   ```
   flutter run -d windows
   ```
3. In Windows unter Einstellungen, Datenschutz, Mikrofon prüfen, dass Desktop Apps das Mikrofon nutzen dürfen.

## Was du ausprobieren kannst

- Zuerst kommt der Login. Er ist simuliert: irgendeine gültige E-Mail und irgendein Passwort, oder „Mit Microsoft anmelden“. Bitte kein echtes Passwort eingeben.
- Oben rechts der runde Kreis mit deinen Initialen öffnet das Profil. Dort ist **Abmelden**.

- Großen Knopf tippen, sprechen, nochmal tippen. Zum Beispiel:
  - „Was gibt es Neues an Ausschreibungen?“
  - „Bereite mich auf mein nächstes Meeting vor“
  - „Schick die Haftung an Recht und Los 2 an Jonas“, danach „Ja, senden“
  - „Lies mir die Vertragsstrafe vor“
  - „weiter“ und „zurück“ blättern durch die Karten
- Oben rechts **Fahrmodus**: nur noch Knopf und große Karte, alles wird vorgelesen.
- Reiter **Stimme**: Stimmtest mit keyspot Begriffen, Vorlesetempo, Schalter für Aufnahmen (im Prototyp aus).

## Wenn etwas hakt

| Problem | Lösung |
|---|---|
| `flutter` wird nicht gefunden | VS Code neu starten. Sonst den Ordner `C:\dev\flutter\bin` in die Windows Umgebungsvariable PATH aufnehmen. |
| Knopf spielt nur Beispielsätze ab | Auf diesem Gerät gibt es keine Spracherkennung. Im Emulator ein Abbild mit Google Play nehmen, am Handy die Google App aktualisieren. |
| Nichts wird vorgelesen | Lautstärke prüfen. Android: Einstellungen, Bedienungshilfen, Sprachausgabe, Deutsch als Sprache. |
| Gradle Fehler beim ersten Android Start | `flutter clean`, dann `flutter run`. Android Studio einmal öffnen, damit es fehlende Teile nachlädt. |
| `flutter doctor` meldet Lizenzen | `flutter doctor --android-licenses` und alles mit `y` bestätigen. |

## Prüfen, dass der Code in Ordnung ist

```
flutter analyze
flutter test
```

Beide sollten ohne Fehler durchlaufen (Stand 03.12.2026: keine Hinweise, 19 Tests grün).

## Echte Spracherkennung mit Whisper und Gemma

Läuft auf dem PC der lokale Sprachserver (Ordner `server/` im Repo), nimmt die App
beim Sprechknopf wirklich auf, schickt die Aufnahme an den Server und zeigt die Antwort:

1. Whisper wandelt die Aufnahme in Text (lokal, ohne Internet).
2. Gemma (über Ollama) versteht den Satz, zum Beispiel „Hol mir neue Ausschreibungen für die Bauindustrie“.
3. Die App zeigt passende, erfundene Ausschreibungen und liest sie vor.

Jede Aufnahme landet als WAV mit dem erkannten Text im Aufnahmeordner auf dem PC.
Einrichtung und Start stehen in `server/README.md`. Ohne Server nutzt die App wie bisher die
Android Spracherkennung und einfache Schlagwortregeln.

Im Emulator muss das PC Mikrofon durchgereicht werden: `adb emu avd hostmicon`
(oder im Emulator unter Extended controls, Microphone, „Virtual microphone uses host audio input“).

### Weckwort „keyspot“

Auf dem Sprechen Schirm gibt es den Schalter „Weckwort keyspot“. Ist er an, lauscht die App
dauerhaft. Sagst du „keyspot, hol mir neue Ausschreibungen für den Bau“, führt sie den Befehl
direkt aus. Sagst du nur „keyspot“, antwortet sie „Ja?“ und hört zu. Kurze Abschnitte gehen nur an
den Sprachserver auf dem eigenen PC, Abschnitte ohne Weckwort werden sofort gelöscht. Während die
App vorliest, lauscht sie nicht, damit sie sich nicht selbst weckt.
