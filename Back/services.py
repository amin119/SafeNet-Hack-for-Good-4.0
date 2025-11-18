import json
from typing import List, Dict, Any
from sqlmodel import select
from models import Device, Incident, Event
from rules import compute_risk


def list_drivers(session) -> List[Dict[str, Any]]:
    q = select(Device)
    devices = session.exec(q).all()
    out = []
    for d in devices:
        cfg = {}
        try:
            cfg = json.loads(d.config) if d.config else {}
        except Exception:
            cfg = {}

        iq = select(Incident).where(Incident.device_id == d.device_id)
        incs = session.exec(iq).all()
        if incs:
            avg_risk = sum([i.score for i in incs]) / len(incs)
            safety = max(0.0, 100.0 - avg_risk)
        else:
            safety = 90.0

        if safety >= 80:
            label = "Low Risk"
        elif safety >= 50:
            label = "Medium Risk"
        else:
            label = "High Risk"

        out.append({
            "id": d.device_id,
            "name": cfg.get("name", d.device_id),
            "policy": cfg.get("policy", ""),
            "email": cfg.get("email", ""),
            "category": cfg.get("category", ""),
            "vehicle": cfg.get("vehicle", ""),
            "lastTrip": cfg.get("lastTrip", ""),
            "miles": cfg.get("miles", ""),
            "score": int(round(safety)),
            "scoreLabel": label,
        })

    return out


def get_driver(session, device_id: str, limit: int = 10) -> Dict[str, Any]:
    q = select(Device).where(Device.device_id == device_id)
    dev = session.exec(q).first()
    if not dev:
        return None

    try:
        cfg = json.loads(dev.config) if dev.config else {}
    except Exception:
        cfg = {}

    iq = select(Incident).where(Incident.device_id == device_id).order_by(Incident.timestamp.desc())
    incs = session.exec(iq).all()
    alerts = []
    for inc in incs[:limit]:
        title = f"{inc.severity.title()} incident"
        try:
            p = json.loads(inc.payload) if inc.payload else {}
            if isinstance(p, dict) and p.get("reason"):
                title = p.get("reason")
        except Exception:
            pass
        alerts.append({
            "id": inc.id,
            "timestamp": inc.timestamp.isoformat(),
            "score": inc.score,
            "severity": inc.severity,
            "thumbnail": inc.thumbnail_path,
            "title": title,
        })

    if incs:
        avg_risk = sum([i.score for i in incs]) / len(incs)
        safety = max(0.0, 100.0 - avg_risk)
    else:
        eq = select(Event).where(Event.device_id == device_id).order_by(Event.timestamp.desc())
        evs = session.exec(eq).all()
        risk_vals = []
        for e in evs[:200]:
            try:
                p = json.loads(e.payload) if e.payload else {}
                risk_vals.append(compute_risk(p))
            except Exception:
                pass
        if risk_vals:
            avg_risk = sum(risk_vals) / len(risk_vals)
            safety = max(0.0, 100.0 - avg_risk)
        else:
            safety = 90.0

    # heuristic risk factors
    fatigue = 0
    distracted = 0
    speeding = 0
    night = 0
    evq = select(Event).where(Event.device_id == device_id)
    for e in session.exec(evq).all():
        try:
            p = json.loads(e.payload) if e.payload else {}
            ds = p.get("driver_state", {}) or {}
            if float(ds.get("eye_closed", 0)) > 0.5:
                fatigue += 1
            if float(ds.get("distracted", 0)) > 0.5:
                distracted += 1
            tel = p.get("telemetry", {}) or {}
            speed = float(tel.get("speed", 0))
            if speed > 70:
                speeding += 1
            meta = p.get("metadata", {}) or {}
            if meta.get("night_time"):
                night += 1
        except Exception:
            pass

    risk_items = []
    risk_items.append({"label": "Night Driving Frequency", "badge": f"{night}", "color": "warning-amber", "progress": f"{min(100, night*10)}%"})
    risk_items.append({"label": "Urban vs Highway Driving", "badge": "Unknown", "color": "info-teal", "progress": "70%"})
    risk_items.append({"label": "Fatigue Alerts", "value": f"{fatigue} events"})
    risk_items.append({"label": "Distracted Driving", "value": f"{distracted} events"})
    risk_items.append({"label": "Speeding Events", "value": f"{speeding} events"})

    score_label = "Low Risk" if safety >= 80 else ("Medium Risk" if safety >= 50 else "High Risk")

    return {
        "device_id": device_id,
        "profile": cfg,
        "score": int(round(safety)),
        "scoreLabel": score_label,
        "alerts": alerts,
        "risk_factors": risk_items,
    }
