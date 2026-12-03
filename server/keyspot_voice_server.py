"""keyspot Voice Sprachserver fuer den Prototyp.

Laeuft auf dem PC neben dem Android Emulator. Die App erreicht ihn im
Emulator unter http://10.0.2.2:8765.

* POST /voice   nimmt eine WAV Aufnahme an, speichert sie im Aufnahmeordner,
                erkennt den Text mit Whisper (lokal) und versteht ihn mit Gemma.
* POST /intent  versteht einen getippten Satz mit Gemma.
* POST /wake    Weckwort: prueft, ob ein kurzer Abschnitt mit "keyspot" beginnt.
                Abschnitte ohne Weckwort werden sofort verworfen, nichts gespeichert.
* GET  /health  sagt, ob Whisper und Gemma bereit sind.

Alles laeuft lokal. Es geht nichts ins Internet ausser dem einmaligen
Download des Whisper Modells. Ausschreibungsdaten bleiben erfunden.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import logging
import os
import re
import threading
import time
import wave
from pathlib import Path

import numpy as np

import httpx
import uvicorn
from fastapi import FastAPI, File, Form, UploadFile
from fastapi.responses import JSONResponse

log = logging.getLogger("keyspot_voice")

OLLAMA_URL = os.environ.get("OLLAMA_URL", "http://127.0.0.1:11434")
GEMMA_MODEL = os.environ.get("KEYSPOT_GEMMA", "gemma4:e4b")
WHISPER_MODEL = os.environ.get("KEYSPOT_WHISPER", "small")
RECORDINGS = Path(os.environ.get("KEYSPOT_AUFNAHMEN", Path(__file__).resolve().parent.parent / "aufnahmen"))

# Fachwoerter, damit Whisper sie richtig schreibt.
WHISPER_PROMPT = (
    "keyspot, Ausschreibung, Ausschreibungen, Vergabe, Vergabenummer, Los 1, Los 2, "
    "Vertragsstrafe, Haftung, Nachtrag, Bieterfrage, Bieterrunde, Leistungsverzeichnis, "
    "Frist, Abgabefrist, Nordheide, Elbtal, Jonas Brandt, Kerstin Albers, Mira Özdemir, "
    "Tobias Lenz, Sven Kruse, QHSE, Kalkulation, Bauindustrie, Hochbau, Tiefbau, "
    "Straßenbau, Elektrotechnik, Energie, IT, Gesundheitswesen, Facility Management."
)

INTENTS = [
    "tenders",      # neue/passende Ausschreibungen zeigen (optional Branche/Region)
    "deadlines",    # Fristen, Abgabetermine
    "briefing",     # auf Meeting/Termin/Bieterrunde vorbereiten
    "penalty",      # Vertragsstrafe/Haftung vorlesen
    "distribute",   # Teile einer Ausschreibung an Kollegen verteilen
    "confirm",      # ja, senden
    "cancel",       # nein, abbrechen
    "next",         # weiter, naechste Karte
    "previous",     # zurueck
    "save",         # Ausschreibung merken
    "help",         # was kann ich sagen
    "smalltalk",    # Gruss, Dank, Allgemeines
    "unknown",
]

INDUSTRIES = ["bau", "elektro", "it", "gesundheit", "verkehr", "facility", "energie"]

SYSTEM_PROMPT = f"""Du bist der Sprachassistent der App keyspot Voice. keyspot hilft Firmen,
oeffentliche Ausschreibungen zu finden, zu pruefen und im Team zu verteilen.
Der Nutzer spricht Deutsch, oft kurz und umgangssprachlich, manchmal mit Erkennungsfehlern.
Ordne jeden Satz genau einer Absicht zu und antworte NUR mit JSON.

Absichten (intent): {", ".join(INTENTS)}
- tenders: neue, passende, aktuelle Ausschreibungen holen, suchen, zeigen. Auch "was gibt es Neues".
- deadlines: Fristen, Abgabetermine, was laeuft bald ab.
- briefing: auf Meeting, Termin, Bieterrunde, Besprechung vorbereiten.
- penalty: Vertragsstrafe, Haftung, Poenale, Risiken im Vertrag.
- distribute: etwas an Kollegen oder Teams schicken, verteilen, weiterleiten.
- confirm / cancel: nur wenn auf eine Rueckfrage mit ja oder nein geantwortet wird.
- next / previous: weiter oder zurueck blaettern.
- save: eine Ausschreibung merken oder speichern.
- help: der Nutzer fragt, was er sagen kann.
- smalltalk: Gruss, Dank, Frage ohne Bezug zu Ausschreibungen.

Branche (industry), nur wenn genannt oder klar gemeint, sonst null: {", ".join(INDUSTRIES)}
bau = Bauindustrie, Hochbau, Tiefbau, Strassenbau, Bauleistungen.
elektro = Elektrotechnik, Schaltanlagen, Mittelspannung. energie = Energie, Netze, Solar, Wind.
it = IT, Software, Digitalisierung. gesundheit = Kliniken, Medizintechnik, Pflege.
verkehr = Verkehr, Bahn, OePNV, Bruecken. facility = Gebaeudereinigung, Hausmeister, Facility Management.

region: Bundesland, Stadt oder Region falls genannt, sonst null.
answer: ein kurzer, freundlicher deutscher Satz zum Vorlesen (hoechstens 20 Woerter),
ohne Zahlen zu erfinden und ohne Rueckfrage. Sprich den Nutzer mit du an.
Bei tenders zum Beispiel: "Hier sind die neuen Ausschreibungen fuer den Bau."
Bei help nenne zwei oder drei Beispiele, was man sagen kann.
"""

SCHEMA = {
    "type": "object",
    "properties": {
        "intent": {"type": "string", "enum": INTENTS},
        "industry": {"type": ["string", "null"], "enum": INDUSTRIES + [None]},
        "region": {"type": ["string", "null"]},
        "answer": {"type": "string"},
    },
    "required": ["intent", "industry", "region", "answer"],
}

app = FastAPI(title="keyspot Voice Server")
_whisper = None
_whisper_lock = threading.Lock()


def whisper():
    global _whisper
    with _whisper_lock:
        if _whisper is None:
            from faster_whisper import WhisperModel

            log.info("Lade Whisper Modell %s ...", WHISPER_MODEL)
            _whisper = WhisperModel(WHISPER_MODEL, device="cpu", compute_type="int8")
            log.info("Whisper bereit")
        return _whisper


def load_wav(path: Path) -> np.ndarray:
    """WAV als float32 mono 16 kHz, ohne ffmpeg."""
    with wave.open(str(path), "rb") as w:
        rate, ch, width = w.getframerate(), w.getnchannels(), w.getsampwidth()
        raw = w.readframes(w.getnframes())
    if width != 2:
        raise ValueError("Nur 16 bit WAV")
    audio = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    if ch > 1:
        audio = audio.reshape(-1, ch).mean(axis=1)
    if rate != 16000:
        n = int(len(audio) * 16000 / rate)
        audio = np.interp(np.linspace(0, len(audio), n, endpoint=False), np.arange(len(audio)), audio).astype(np.float32)
    return audio


def audio_check(audio: np.ndarray) -> dict:
    """Wie gut kam die Aufnahme an? Anteil digitaler Stille und Spitzenpegel."""
    if len(audio) == 0:
        return {"peak_db": -100.0, "zero_share": 1.0}
    zero = float(np.mean(np.abs(audio) < 1e-5))
    peak = float(np.abs(audio).max())
    return {"peak_db": round(20 * np.log10(peak + 1e-9), 1), "zero_share": round(zero, 2)}


LAST_AUDIO: dict = {}


def transcribe(path: Path) -> str:
    audio = load_wav(path)
    LAST_AUDIO.clear()
    LAST_AUDIO.update(audio_check(audio))
    # Leise Aufnahmen anheben, damit Whisper sie sicher hoert.
    peak = float(np.abs(audio).max()) if len(audio) else 0.0
    if 1e-4 < peak < 0.5:
        audio = (audio * (0.5 / peak)).astype(np.float32)
    segments, _ = whisper().transcribe(
        audio,
        language="de",
        initial_prompt=WHISPER_PROMPT,
        vad_filter=True,
        beam_size=5,
    )
    return " ".join(s.text.strip() for s in segments).strip()


def understand(text: str, has_pending: bool = False, has_cards: bool = False) -> dict:
    context = []
    if has_pending:
        context.append("Die App hat gerade gefragt, ob ein Verteilplan gesendet werden soll.")
    if has_cards:
        context.append("Auf dem Schirm sind Karten, man kann weiter oder zurueck blaettern.")
    user = (" ".join(context) + "\nSatz: " + text).strip()
    t0 = time.time()
    r = httpx.post(
        f"{OLLAMA_URL}/api/chat",
        json={
            "model": GEMMA_MODEL,
            "messages": [
                {"role": "system", "content": SYSTEM_PROMPT},
                {"role": "user", "content": user},
            ],
            "format": SCHEMA,
            "stream": False,
            "think": False,
            "keep_alive": "30m",
            "options": {"temperature": 0},
        },
        timeout=120,
    )
    r.raise_for_status()
    content = r.json()["message"]["content"]
    try:
        data = json.loads(content)
    except json.JSONDecodeError:
        m = re.search(r"\{.*\}", content, re.S)
        data = json.loads(m.group(0)) if m else {}
    if data.get("intent") not in INTENTS:
        data["intent"] = "unknown"
    if data.get("industry") not in INDUSTRIES:
        data["industry"] = None
    data.setdefault("region", None)
    data.setdefault("answer", "")
    data["ms"] = int((time.time() - t0) * 1000)
    log.info("Gemma %s -> %s", text, data)
    return data


@app.get("/health")
def health():
    ok_gemma = False
    try:
        tags = httpx.get(f"{OLLAMA_URL}/api/tags", timeout=3).json()
        ok_gemma = any(m["name"] == GEMMA_MODEL for m in tags.get("models", []))
    except Exception:
        pass
    return {
        "ok": True,
        "whisper": WHISPER_MODEL,
        "whisper_loaded": _whisper is not None,
        "gemma": GEMMA_MODEL,
        "gemma_ok": ok_gemma,
        "recordings": str(RECORDINGS),
    }


@app.post("/intent")
def intent(payload: dict):
    text = str(payload.get("text", "")).strip()
    if not text:
        return {"intent": "unknown", "industry": None, "region": None, "answer": "", "text": ""}
    data = understand(text, bool(payload.get("hasPending")), bool(payload.get("hasCards")))
    data["text"] = text
    return data


# "keyspot" in allen Schreibweisen, die Whisper daraus macht.
WAKE_RE = re.compile(
    r"^\W*(?:(?:hey|hallo|hi|okay|ok|he)\W+)?"
    r"(?:key\W?spots?|kee\W?spot|keys\W?pot|ki\W?spott?|kie\W?spott?|kei\W?spott?|kay\W?spot|kiespot|keyspott)"
    r"\b\W*(.*)$",
    re.I | re.S,
)


def wake_split(text: str):
    """Gibt (True, Rest) zurueck, wenn der Satz mit dem Weckwort beginnt."""
    m = WAKE_RE.match(text.strip())
    if not m:
        return False, ""
    return True, m.group(1).strip(" .,!?:;")


@app.post("/wake")
def wake(
    audio: UploadFile = File(...),
    hasPending: str = Form("false"),
    hasCards: str = Form("false"),
):
    tmp = Path(os.environ.get("TEMP", ".")) / f"keyspot_wake_{time.time_ns()}.wav"
    data = audio.file.read()
    tmp.write_bytes(data)
    try:
        text = transcribe(tmp)
    finally:
        tmp.unlink(missing_ok=True)
    hit, rest = wake_split(text)
    if not hit:
        return {"wake": False}
    log.info("Weckwort erkannt: %s", text)
    # Nur Saetze mit Weckwort kommen in den Aufnahmeordner.
    RECORDINGS.mkdir(parents=True, exist_ok=True)
    stamp = dt.datetime.now().strftime("%Y-%m-%d_%H-%M-%S")
    (RECORDINGS / f"{stamp}_weckwort.wav").write_bytes(data)
    if not rest:
        result = {"wake": True, "intent": "unknown", "industry": None, "region": None, "answer": "", "text": ""}
    else:
        result = understand(rest, hasPending == "true", hasCards == "true")
        result.update(wake=True, text=rest)
    result["file"] = f"{stamp}_weckwort.wav"
    (RECORDINGS / f"{stamp}_weckwort.json").write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    return JSONResponse(result)


@app.post("/voice")
def voice(
    audio: UploadFile = File(...),
    hasPending: str = Form("false"),
    hasCards: str = Form("false"),
):
    RECORDINGS.mkdir(parents=True, exist_ok=True)
    stamp = dt.datetime.now().strftime("%Y-%m-%d_%H-%M-%S")
    wav = RECORDINGS / f"{stamp}.wav"
    wav.write_bytes(audio.file.read())
    t0 = time.time()
    text = transcribe(wav)
    stt_ms = int((time.time() - t0) * 1000)
    log.info("Whisper (%d ms): %s", stt_ms, text)
    if not text:
        result = {"intent": "unknown", "industry": None, "region": None, "answer": "", "text": ""}
    else:
        result = understand(text, hasPending == "true", hasCards == "true")
        result["text"] = text
    result["stt_ms"] = stt_ms
    result["audio"] = dict(LAST_AUDIO)
    result["file"] = wav.name
    # Text und Ergebnis neben der Aufnahme ablegen.
    (RECORDINGS / f"{stamp}.json").write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    return JSONResponse(result)


def main():
    global GEMMA_MODEL, WHISPER_MODEL, RECORDINGS
    p = argparse.ArgumentParser()
    p.add_argument("--port", type=int, default=8765)
    p.add_argument("--gemma", default=GEMMA_MODEL)
    p.add_argument("--whisper", default=WHISPER_MODEL)
    p.add_argument("--aufnahmen", default=str(RECORDINGS))
    a = p.parse_args()
    GEMMA_MODEL, WHISPER_MODEL, RECORDINGS = a.gemma, a.whisper, Path(a.aufnahmen)
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(message)s")
    # Modelle vorwaermen, damit die erste Frage schnell geht.
    threading.Thread(target=whisper, daemon=True).start()
    threading.Thread(target=lambda: understand("Hallo"), daemon=True).start()
    # Nur lokal erreichbar. Der Emulator kommt ueber 10.0.2.2 trotzdem dran.
    uvicorn.run(app, host="127.0.0.1", port=a.port)


if __name__ == "__main__":
    main()
