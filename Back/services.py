import json
from typing import List, Dict, Any
from sqlmodel import select
from models import Device, Incident, Event, AdminSettings, User
from rules import compute_risk
from datetime import datetime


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

        # Fetch linked user to get medical status
        medical_status = None
        emergency_contact = None
        user = None
        
        # Try to fetch by user_id first
        if d.user_id:
            uq = select(User).where(User.id == d.user_id)
            user = session.exec(uq).first()
        
        # If not found by user_id, try to fetch by email from device config
        if not user and cfg.get("email"):
            uq = select(User).where(User.email == cfg.get("email"))
            user = session.exec(uq).first()
        
        if user:
            # Parse medical_status from CSV string
            if user.medical_status:
                medical_status = [s.strip() for s in user.medical_status.split(',') if s.strip()]
            
            # Parse emergency_contact from JSON string
            if user.emergency_contact:
                try:
                    emergency_contact = json.loads(user.emergency_contact)
                except Exception:
                    emergency_contact = user.emergency_contact

        out.append({
            "id": d.device_id,
            "name": user.full_name if user and user.full_name else cfg.get("name", d.device_id),
            "policy": cfg.get("policy", ""),
            "email": cfg.get("email", ""),
            "category": cfg.get("category", ""),
            "vehicle": cfg.get("vehicle", ""),
            "lastTrip": cfg.get("lastTrip", ""),
            "miles": cfg.get("miles", ""),
            "score": int(round(safety)),
            "scoreLabel": label,
            "medical_status": medical_status,
            "emergency_contact": emergency_contact,
            "car_make": user.car_make if user else None,
            "car_model": user.car_model if user else None,
            "car_year": user.car_year if user else None,
            "license_plate": user.license_plate if user else None,
            "car_color": user.car_color if user else None,
            "full_name": user.full_name if user else None,
        })

    return out


def dashboard_summary(session) -> Dict[str, Any]:
    """Compute dashboard-level aggregated metrics.

    Returns keys:
      total_drivers: int
      active_high_risk_alerts: int
      average_fleet_score: int (0-100)
      speeding_incidents: int
      hard_braking: int
      sharp_cornering: int
      event_breakdown: dict (phone_use, drowsiness, inattention)
    """
    # total drivers
    dcount = session.exec(select(Device)).all()
    total_drivers = len(dcount)

    # active high risk alerts (incidents with severity 'high')
    iq = select(Incident).where(Incident.severity == 'high')
    high_alerts = session.exec(iq).all()
    active_high_risk_alerts = len(high_alerts)

    # average fleet score: compute safety per device similar to list_drivers and average
    scores = []
    for d in dcount:
        iq = select(Incident).where(Incident.device_id == d.device_id)
        incs = session.exec(iq).all()
        if incs:
            avg_risk = sum([i.score for i in incs]) / len(incs)
            safety = max(0.0, 100.0 - avg_risk)
        else:
            # if no incidents, use events to estimate
            eq = select(Event).where(Event.device_id == d.device_id)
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
        scores.append(safety)

    average_fleet_score = int(round(sum(scores) / len(scores))) if scores else 0

    # event-level aggregates (scan events payloads)
    speeding_incidents = 0
    hard_braking = 0
    sharp_cornering = 0
    breakdown = {"phone_use": 0, "drowsiness": 0, "inattention": 0}

    eq = select(Event)
    for e in session.exec(eq).all():
        try:
            p = json.loads(e.payload) if e.payload else {}
            tel = p.get('telemetry', {}) or {}
            # speeding
            try:
                speed = float(tel.get('speed', 0))
            except Exception:
                speed = 0.0
            if speed > 70:
                speeding_incidents += 1

            # braking
            try:
                braking_g = float(tel.get('braking_g', tel.get('braking', 0)))
            except Exception:
                braking_g = 0.0
            if braking_g > 0.7:
                hard_braking += 1

            # cornering
            try:
                cornering_g = float(tel.get('cornering_g', tel.get('cornering', 0)))
            except Exception:
                cornering_g = 0.0
            if cornering_g > 0.8:
                sharp_cornering += 1

            # driver_state and payload reasons for breakdown
            ds = p.get('driver_state', {}) or {}
            if float(ds.get('distracted', 0)) > 0.5:
                breakdown['inattention'] += 1
            if float(ds.get('eye_closed', 0)) > 0.5:
                breakdown['drowsiness'] += 1

            # check incident/payload reason text
            if isinstance(p, dict):
                reason = ''
                if 'reason' in p:
                    reason = str(p.get('reason', '')).lower()
                elif 'payload' in p and isinstance(p.get('payload'), dict):
                    reason = str(p.get('payload').get('reason', '')).lower()
                if 'phone' in reason or 'distract' in reason:
                    breakdown['phone_use'] += 1
        except Exception:
            pass

    return {
        'total_drivers': total_drivers,
        'active_high_risk_alerts': active_high_risk_alerts,
        'average_fleet_score': f"{average_fleet_score}/100",
        'speeding_incidents': speeding_incidents,
        'hard_braking': hard_braking,
        'sharp_cornering': sharp_cornering,
        'event_breakdown': breakdown,
    }


def reports_overview(session) -> Dict[str, Any]:
    """Return a list of clients (drivers) with policy, risk label and whether they have accidents."""
    out = []
    drivers = list_drivers(session)
    for d in drivers:
        has_accident = False
        iq = select(Incident).where(Incident.device_id == d['id'])
        incs = session.exec(iq).all()
        if incs:
            has_accident = any(True for _ in incs)
        out.append({
            'id': d['id'],
            'client': d.get('name', d['id']),
            'policy': d.get('policy', ''),
            'risk': d.get('scoreLabel', 'Unknown'),
            'hasAccident': has_accident,
        })
    return out


def reports_get_accident(session, device_id: str) -> Dict[str, Any]:
    # return incidents for device
    iq = select(Incident).where(Incident.device_id == device_id).order_by(Incident.timestamp.desc())
    incs = session.exec(iq).all()
    if not incs:
        return None
    out = []
    for inc in incs:
        try:
            p = json.loads(inc.payload) if inc.payload else {}
        except Exception:
            p = {}
        out.append({
            'id': inc.id,
            'timestamp': inc.timestamp.isoformat(),
            'score': inc.score,
            'severity': inc.severity,
            'reason': p.get('reason') if isinstance(p, dict) else None,
            'payload': p,
        })
    return {'device_id': device_id, 'incidents': out}


def reports_get_monthly(session, device_id: str) -> Dict[str, Any]:
    # simple monthly aggregates for a device (last 30 days)
    now = __import__('datetime').datetime.utcnow()
    cutoff = now - __import__('datetime').timedelta(days=30)
    eq = select(Event).where(Event.device_id == device_id)
    events = [e for e in session.exec(eq).all() if e.timestamp >= cutoff]
    total_events = len(events)
    speeding = 0
    braking_events = 0
    cornering_events = 0
    rpm_vals = []
    for e in events:
        try:
            p = json.loads(e.payload) if e.payload else {}
            tel = p.get('telemetry', {}) or {}
            try:
                speed = float(tel.get('speed', 0))
            except Exception:
                speed = 0
            if speed > 70:
                speeding += 1
            try:
                bg = float(tel.get('braking_g', tel.get('braking', 0)))
            except Exception:
                bg = 0
            if bg > 0.7:
                braking_events += 1
            try:
                cg = float(tel.get('cornering_g', tel.get('cornering', 0)))
            except Exception:
                cg = 0
            if cg > 0.8:
                cornering_events += 1
            for rk in ('rpm', 'engine_rpm', 'rev'):
                if rk in tel:
                    try:
                        rpm_vals.append(float(tel.get(rk) or 0))
                    except Exception:
                        pass
                    break
        except Exception:
            pass

    avg_rpm = int(round(sum(rpm_vals) / len(rpm_vals))) if rpm_vals else None
    return {
        'device_id': device_id,
        'total_events_30d': total_events,
        'speeding_events_30d': speeding,
        'hard_braking_30d': braking_events,
        'sharp_cornering_30d': cornering_events,
        'avg_rpm_30d': avg_rpm,
    }


def get_driver(session, device_id: str, limit: int = 10) -> Dict[str, Any]:
    q = select(Device).where(Device.device_id == device_id)
    dev = session.exec(q).first()
    if not dev:
        return None

    try:
        cfg = json.loads(dev.config) if dev.config else {}
    except Exception:
        cfg = {}

    # Fetch linked user to get medical status
    medical_status = None
    emergency_contact = None
    user = None
    
    # Try to fetch by user_id first
    if dev.user_id:
        uq = select(User).where(User.id == dev.user_id)
        user = session.exec(uq).first()
    
    # If not found by user_id, try to fetch by email from device config
    if not user and cfg.get("email"):
        uq = select(User).where(User.email == cfg.get("email"))
        user = session.exec(uq).first()
    
    if user:
        # Parse medical_status from CSV string
        if user.medical_status:
            medical_status = [s.strip() for s in user.medical_status.split(',') if s.strip()]
        
        # Parse emergency_contact from JSON string
        if user.emergency_contact:
            try:
                emergency_contact = json.loads(user.emergency_contact)
            except Exception:
                emergency_contact = user.emergency_contact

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
    # telemetry aggregates
    rpm_sum = 0.0
    rpm_count = 0
    braking_sum = 0.0
    braking_count = 0
    cornering_sum = 0.0
    cornering_count = 0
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
            # speed / rpm / braking / cornering extraction
            try:
                speed = float(tel.get("speed", 0))
            except Exception:
                speed = 0.0
            if speed > 70:
                speeding += 1

            # rpm (try several keys)
            for rk in ("rpm", "engine_rpm", "rev"):
                if rk in tel:
                    try:
                        v = float(tel.get(rk) or 0)
                        rpm_sum += v
                        rpm_count += 1
                    except Exception:
                        pass
                    break

            # braking force (g) keys
            for bk in ("braking", "braking_g", "brake_g"):
                if bk in tel:
                    try:
                        v = float(tel.get(bk) or 0)
                        braking_sum += v
                        braking_count += 1
                    except Exception:
                        pass
                    break

            # cornering g
            for ck in ("cornering", "cornering_g", "lat_g"):
                if ck in tel:
                    try:
                        v = float(tel.get(ck) or 0)
                        cornering_sum += v
                        cornering_count += 1
                    except Exception:
                        pass
                    break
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
        # telemetry summaries for frontend
        "avgRpm": (int(round(rpm_sum / rpm_count)) if rpm_count else None),
        "braking": (round(braking_sum / braking_count, 2) if braking_count else None),
        "cornering": (round(cornering_sum / cornering_count, 2) if cornering_count else None),
        "speedingEvents": speeding,
        # Medical information
        "medical_status": medical_status,
        "emergency_contact": emergency_contact,
        # User and car information
        "full_name": user.full_name if user else None,
        "car_make": user.car_make if user else None,
        "car_model": user.car_model if user else None,
        "car_year": user.car_year if user else None,
        "license_plate": user.license_plate if user else None,
        "car_color": user.car_color if user else None,
    }


def get_settings(session) -> Dict[str, Any]:
    """Return the application/admin settings. If not present, create defaults."""
    q = select(AdminSettings)
    s = session.exec(q).first()
    if not s:
        s = AdminSettings(
            full_name="Admin User",
            email="admin@insurance.co",
            language="English (United States)",
            theme="light",
            alerts_on=True,
            weekly_summary=True,
            policy_notifications=False,
            data_retention_days=365,
        )
        session.add(s)
        session.commit()
        session.refresh(s)

    return {
        "fullName": s.full_name,
        "email": s.email,
        "language": s.language,
        "theme": s.theme,
        "alertsOn": bool(s.alerts_on),
        "weeklySummary": bool(s.weekly_summary),
        "policyNotifications": bool(s.policy_notifications),
        "dataRetentionDays": s.data_retention_days,
    }


def update_settings(session, data: Dict[str, Any]) -> Dict[str, Any]:
    """Create or update the AdminSettings row from the provided payload.

    The frontend uses keys like `fullName`, `email`, `language`, `theme`,
    `alertsOn`, `weeklySummary`, `policyNotifications`, `dataRetentionDays`.
    """
    q = select(AdminSettings)
    s = session.exec(q).first()
    if not s:
        s = AdminSettings()

    if 'fullName' in data:
        s.full_name = data.get('fullName')
    if 'email' in data:
        s.email = data.get('email')
    if 'language' in data:
        s.language = data.get('language')
    if 'theme' in data:
        s.theme = data.get('theme')
    if 'alertsOn' in data:
        s.alerts_on = bool(data.get('alertsOn'))
    if 'weeklySummary' in data:
        s.weekly_summary = bool(data.get('weeklySummary'))
    if 'policyNotifications' in data:
        s.policy_notifications = bool(data.get('policyNotifications'))
    if 'dataRetentionDays' in data:
        try:
            s.data_retention_days = int(data.get('dataRetentionDays'))
        except Exception:
            pass

    session.add(s)
    session.commit()
    session.refresh(s)
    return get_settings(session)


def list_events(session, device_id: str = None, category: str = None, sub_category: str = None, limit: int = 50, offset: int = 0) -> Dict[str, Any]:
    """List events with optional filters.
    
    Args:
        session: Database session
        device_id: Filter by device_id
        category: Filter by category (driver/environment)
        sub_category: Filter by sub_category
        limit: Max results to return
        offset: Pagination offset
    
    Returns:
        Dict with total count and paginated events list
    """
    # Build query
    q = select(Event)
    
    if device_id:
        q = q.where(Event.device_id == device_id)
    
    if category:
        q = q.where(Event.category == category)
    
    if sub_category:
        q = q.where(Event.sub_category == sub_category)
    
    # Order by timestamp descending (newest first)
    q = q.order_by(Event.timestamp.desc())
    
    # Get total count
    all_events = session.exec(q).all()
    total_count = len(all_events)
    
    # Apply pagination
    events = all_events[offset:offset + limit]
    
    # Format output
    out = []
    for e in events:
        out.append({
            "id": e.id,
            "event_id": e.event_id,
            "device_id": e.device_id,
            "driver_id": e.driver_id,
            "category": e.category,
            "sub_category": e.sub_category,
            "latitude": e.latitude,
            "longitude": e.longitude,
            "geohash": e.geohash,
            "timestamp": e.timestamp.isoformat(),
            "location": e.location,
        })
    
    return {
        "total": total_count,
        "limit": limit,
        "offset": offset,
        "count": len(out),
        "events": out,
    }
