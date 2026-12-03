# keyspot Voice Sprachserver

Kleiner lokaler Server für den Prototyp. Er läuft auf dem PC neben dem Android
Emulator und macht die App wirklich sprachfähig:

* **Whisper** (faster-whisper, Modell `small`, auf der CPU) wandelt die Aufnahme in Text.
* **Gemma** (`gemma4:e4b` über Ollama) versteht den Satz und gibt Absicht, Branche und Region zurück.
* Jede Aufnahme wird als WAV mit einer JSON Datei (erkannter Text, Ergebnis) im Aufnahmeordner gespeichert.

Alles läuft lokal. Die Ausschreibungsdaten in der App sind erfunden.

## Einrichten

```powershell
py -3.12 -m venv E:\dev\keyspot-voice-venv
E:\dev\keyspot-voice-venv\Scripts\python.exe -m pip install -r server\requirements.txt
ollama pull gemma4:e4b
```

## Starten

```powershell
E:\dev\keyspot-voice-venv\Scripts\python.exe server\keyspot_voice_server.py --aufnahmen "E:\Arbeit\keyspot Voice Aufnahmen"
```

Optionen: `--gemma gemma4:12b`, `--whisper medium`, `--port 8765`.
Der Server hört nur auf 127.0.0.1. Die App erreicht ihn im Emulator unter `http://10.0.2.2:8765`.
Für ein echtes Handy im WLAN müsste der Server auf `0.0.0.0` hören und die App mit
`--dart-define=KEYSPOT_SERVER=http://<PC-IP>:8765` gebaut werden.

## Schnittstellen

* `GET /health` Status von Whisper und Gemma
* `POST /voice` Formular mit `audio` (WAV, 16 bit), optional `hasPending`, `hasCards`
* `POST /wake` kurzer Abschnitt (WAV) für das Weckwort „keyspot“. Ohne Weckwort: `{"wake": false}`, nichts wird gespeichert. Mit Weckwort und Befehl kommt die volle Antwort, nur „keyspot“ allein liefert `text` leer.
* `GET /sync/hello` und `POST /sync` Abgleich mit dem Handy, nur über das USB Kabel (siehe `SICHERHEIT.md`)
* `GET /prototyp` gescreente Ausschreibungen aus der keyspot Software auf diesem PC (vorerst Prototyp v6.5 auf `http://127.0.0.1:8786`, änderbar mit `KEYSPOT_PROTOTYP`). Kommt beim Abgleich per USB automatisch mit aufs Handy.
* `POST /transcribe` nur Spracherkennung für den Gesprächsmodus
* `POST /intent` JSON `{"text": "...", "hasPending": false, "hasCards": false}`

Antwort: `{"text", "intent", "industry", "region", "answer"}`. Absichten: tenders, deadlines,
briefing, penalty, distribute, confirm, cancel, next, previous, save, help, smalltalk, unknown.
