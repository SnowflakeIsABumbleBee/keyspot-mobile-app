"""Brücke zur keyspot Software auf dem PC (vorerst der Prototyp v6.5).

Der Prototyp läuft auf demselben PC unter http://127.0.0.1:8786. Dort werden
Ausschreibungen hochgeladen und gescreent. Dieser Teil fragt ihn nur lesend
ab: das gerade offene Paket mit seinen Rahmendaten und die Liste der schon
geprüften Pakete. Steckt das Handy per USB, gibt der Sprachserver das beim
Abgleich an die App weiter. Alles bleibt auf PC und Handy, nichts geht ins
Internet.
"""
from __future__ import annotations

import datetime as dt
import json
import os
from pathlib import Path

import httpx

PROTO_URL = os.environ.get("KEYSPOT_PROTOTYP", "http://127.0.0.1:8786")

# Gruppen des Prototyps auf die drei Bereiche der App abbilden.
_BEREICH = {
    "termine": "Termine",
    "verfahren": "Vergabe",
    "teilnahme": "Vergabe",
    "kommerz": "Vertrag",
    "vertrag": "Vertrag",
}


def _quelle(q: dict) -> str:
    dok = q.get("c") or q.get("dok") or "Dok"
    return f"{dok} S. {q.get('seite') or 1}"


def _wert(a: dict) -> str:
    w = str(a.get("kurz") or a.get("wert") or "").strip()
    return " ".join(w.split())[:160]


def _felder(ek: dict) -> list[dict]:
    out = []
    for fid, f in (ek.get("felder") or {}).items():
        al = [a for a in (f.get("angaben") or []) if _wert(a)]
        if not al:
            continue
        bereich = _BEREICH.get(f.get("gruppe", ""))
        if not bereich:
            continue  # Technik bleibt am PC, aufs Handy kommen die Rahmendaten.
        gilt = al[0]
        bisher = next((a for a in al[1:] if not a.get("nachtrag")), None) if gilt.get("nachtrag") else None
        qs = gilt.get("quellen") or [{}]
        out.append({
            "id": fid,
            "bereich": bereich,
            "name": f.get("de") or fid,
            "wert": _wert(gilt),
            "quelle": _quelle(qs[0]),
            "datum": gilt.get("iso") or "",
            "bisher": _wert(bisher) if bisher else "",
            "bisher_quelle": _quelle((bisher.get("quellen") or [{}])[0]) if bisher else "",
            "weitere": [_wert(a) for a in al[1:4] if a is not bisher],
        })
    return out


def _titel(live: dict, felder: list[dict]) -> str:
    for f in felder:
        if f["id"] in ("gegenstand", "projekt", "titel"):
            return f["wert"][:120]
    t = live.get("title") or []
    if isinstance(t, list) and t:
        return str(t[0])
    return "Ausschreibungspaket"


_LETZTER: dict = {}


def stand(timeout: float = 2.5) -> dict:
    """Aktueller Stand des Prototyps. Läuft er nicht, kommt der letzte bekannte
    Stand mit aktiv = False zurück."""
    try:
        live = httpx.get(f"{PROTO_URL}/api/v5/live", timeout=timeout).json()
        try:
            staende = httpx.get(f"{PROTO_URL}/api/v65/staende", timeout=timeout).json().get("staende", [])
        except Exception:
            staende = []
        job = (live.get("job") or {}).get("stage", "")
        felder = _felder(live.get("ek") or {})
        docs = live.get("docs") or []
        res = {
            "aktiv": True,
            "software": "keyspot Prototyp v6.5",
            "abgefragt": dt.datetime.now().isoformat(timespec="seconds"),
            "screening": "fertig" if job in ("done", "idle") and felder else ("läuft" if job not in ("", "idle", "done") else "leer"),
            "paket": {
                "titel": _titel(live, felder),
                "dokumente": len(docs),
                "felder": felder,
            } if felder else None,
            "gepruefte_pakete": [
                {"titel": s.get("titel", ""), "zeit": s.get("zeit", ""), "dokumente": s.get("dokumente", 0),
                 "seiten": s.get("seiten", 0), "aktiv": bool(s.get("aktiv"))}
                for s in staende[:20]
            ],
        }
        if felder:
            _LETZTER.clear()
            _LETZTER.update(res)
        return res
    except Exception:
        if _LETZTER:
            return dict(_LETZTER, aktiv=False)
        return {"aktiv": False, "software": "keyspot Prototyp v6.5", "paket": None, "gepruefte_pakete": []}


def speichern(sync_dir: Path, res: dict) -> None:
    try:
        sync_dir.mkdir(parents=True, exist_ok=True)
        (sync_dir / "prototyp_stand.json").write_text(json.dumps(res, ensure_ascii=False, indent=2), encoding="utf-8")
    except OSError:
        pass


# Der Prototyp braucht für /api/v5/live gern ein, zwei Sekunden. Damit der
# Abgleich nicht wartet, fragt ein Hintergrundfaden alle 5 Sekunden nach und
# der Sprachserver gibt nur den zuletzt gelesenen Stand weiter.
AKTUELL: dict = {"aktiv": False, "software": "keyspot Prototyp v6.5", "paket": None, "gepruefte_pakete": []}


def beobachten(sync_dir: Path | None = None, pause: float = 5.0) -> None:
    import time
    while True:
        res = stand(timeout=8.0)
        AKTUELL.clear()
        AKTUELL.update(res)
        if sync_dir is not None and res.get("paket"):
            speichern(sync_dir, res)
        time.sleep(pause)
