# Sicherheitskonzept keyspot Voice

Grundregel: **Daten verlassen nie den eigenen Rechner und das eigene Handy. Keine Cloud.**
Austausch zwischen Handy und PC gibt es nur über das USB Kabel.

## Wie die Teile zusammenhängen

```
Handy (keyspot Voice)  ──USB Kabel──  PC mit keyspot Dienst (server/)
  127.0.0.1:8765        adb reverse     127.0.0.1:8765
                                         ├─ Whisper (Spracherkennung, lokal)
                                         ├─ Gemma über Ollama (lokal, 127.0.0.1:11434)
                                         ├─ Aufnahmeordner
                                         └─ Sync Ordner (handy_stand.json, pc_stand.json)
```

* Die App ruft nur `127.0.0.1` auf, also das Handy selbst. Diese Adresse führt erst dann zum PC,
  wenn das Kabel steckt und der PC per `adb reverse` umleitet. Ohne Kabel gibt es keine Gegenstelle.
  Es gibt keinen WLAN Weg und keine Internet Adresse in der App.
* Der Dienst auf dem PC hört nur auf `127.0.0.1`. Andere Rechner im Netz erreichen ihn nicht.
* Android erlaubt der App unverschlüsselte Verbindungen nur zu `127.0.0.1` und `localhost`
  (`network_security_config.xml`), alles andere ist gesperrt.

## Automatischer Abgleich beim Anstecken

1. Der Dienst auf dem PC prüft alle 3 Sekunden mit `adb devices`, ob ein Handy steckt.
2. Steckt eines, richtet er `adb reverse tcp:8765 tcp:8765` ein.
3. Die App fragt alle 4 Sekunden `GET /sync/hello`. Antwortet der PC, gleicht sie sofort ab
   (`POST /sync`) und danach jede Minute, solange das Kabel steckt.
4. Handy schickt: Gemerktes, Verteiltes, Verlauf, Stand des Angebots. PC antwortet mit seinem Stand
   aus `pc_stand.json`. Was im Büro am PC geändert wird, landet so auf dem Handy.
5. Oben in der App steht „USB · abgeglichen 14:32“ oder „Kein Kabel“. Ein Tipp darauf zeigt Details
   und „Jetzt abgleichen“.

Voraussetzung am echten Handy: USB Debugging ist eingeschaltet und der PC wurde einmal am Handy
bestätigt. Das bindet das Handy an genau diesen PC.

## keyspot Software auf dem PC

Vorerst vertritt der Prototyp v6.5 die keyspot Software. Er läuft auf demselben PC unter `127.0.0.1:8786` und rechnet mit Gemma über Ollama, also ohne Cloud. Der keyspot Dienst fragt ihn beim Abgleich nur lesend ab (Rahmendaten des offenen Pakets, Liste der geprüften Pakete) und gibt das über das Kabel an die App. Die Dateien des Prototyps liegen nicht in diesem Repository.

## Auf dem Handy

* **Verschlüsselt gespeichert:** eine Datei im privaten App Ordner, AES 256 GCM. Der Schlüssel liegt im
  Android Keystore und verlässt das Gerät nicht.
* **Abmelden löscht** Datei und Schlüssel.
* **Keine Google Sicherung:** `allowBackup="false"` und `data_extraction_rules.xml` sperren Cloud
  Backup und Geräteumzug.
* **Spracherkennung ohne Server:** Die eigentliche Erkennung macht Whisper auf dem PC. Der Ersatzweg
  über Android ist auf `onDevice` gestellt, damit nichts an Google geht.
* **Vorlesen ohne Netz:** Die App wählt eine deutsche Stimme, die kein Internet braucht.

## Auf dem PC

* Whisper läuft im Offline Modus (`HF_HUB_OFFLINE=1`), sobald das Modell einmal geladen ist.
* Gemma läuft in Ollama auf `127.0.0.1:11434`.
* Aufnahmen und Sync Daten liegen in Ordnern auf dem PC (`E:\Arbeit\keyspot Voice Aufnahmen`,
  `E:\Arbeit\keyspot Voice Sync`). Sie gehören nicht ins Git Repository.

## Offene Punkte für ein echtes Produkt

* Den Sync Ordner auf dem PC zusätzlich verschlüsseln (zum Beispiel BitLocker auf dem Laufwerk).
* Handy und PC zusätzlich mit einem Schlüsselpaar koppeln, damit ein fremder PC mit USB Debugging
  keine Daten abholen kann.
* Ollama prüft beim Start selbst auf Updates. Für strenge Umgebungen die Firewall für Ollama sperren.
* Das Emulator Image hat Google Dienste. Für Tests egal, auf Firmenhandys per MDM einschränken.
