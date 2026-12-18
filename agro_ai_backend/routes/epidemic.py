from fastapi import APIRouter, Depends, BackgroundTasks
from sqlalchemy.orm import Session
from sqlalchemy import func, and_
from pydantic import BaseModel
from typing import Optional, List
from database import get_db
from models import DiseaseReport, EpidemicAlert
from datetime import datetime, timedelta

router = APIRouter()

# ── Seuil de déclenchement ────────────────────────────────────────────────
MIN_CASES    = 3      # Nombre minimum de cas
RADIUS_KM    = 100.0  # Rayon de détection en km
DAYS_BACK    = 7      # Jours en arrière
ALERT_RADIUS = 150.0  # Rayon de notification

class ReportRequest(BaseModel):
    disease_name: str
    plant_name:   str
    latitude:     float
    longitude:    float
    severity:     Optional[str] = "moderate"

class AlertResponse(BaseModel):
    id:           int
    disease_name: str
    plant_name:   str
    latitude:     float
    longitude:    float
    radius_km:    float
    cases_count:  int
    is_active:    bool
    created_at:   str

# ── Vérifier et déclencher épidémie ──────────────────────────────────────
def check_epidemic(
    disease_name: str,
    plant_name:   str,
    latitude:     float,
    longitude:    float,
    db:           Session,
) -> Optional[dict]:
    """
    Vérifie si un cas déclenche une épidémie régionale.
    Retourne les infos d'alerte si épidémie détectée.
    """
    since = datetime.utcnow() - timedelta(days=DAYS_BACK)
    delta = RADIUS_KM / 111.0  # 1 degré ≈ 111 km

    # Compter les cas similaires dans la zone et la période
    cases = db.query(DiseaseReport).filter(
        and_(
            DiseaseReport.disease_name.ilike(f"%{disease_name}%"),
            DiseaseReport.created_at >= since,
            DiseaseReport.latitude.between(latitude - delta, latitude + delta),
            DiseaseReport.longitude.between(longitude - delta, longitude + delta),
        )
    ).count()

    if cases >= MIN_CASES:
        # Vérifier si une alerte existe déjà
        existing = db.query(EpidemicAlert).filter(
            and_(
                EpidemicAlert.disease_name.ilike(f"%{disease_name}%"),
                EpidemicAlert.is_active == True,
                EpidemicAlert.latitude.between(latitude - delta, latitude + delta),
                EpidemicAlert.longitude.between(longitude - delta, longitude + delta),
            )
        ).first()

        if existing:
            # Mettre à jour le compteur
            existing.cases_count = cases
            existing.updated_at  = datetime.utcnow()
            db.commit()
            return {
                "alert_id":    existing.id,
                "disease":     disease_name,
                "cases_count": cases,
                "is_new":      False,
            }
        else:
            # Créer nouvelle alerte
            alert = EpidemicAlert(
                disease_name = disease_name,
                plant_name   = plant_name,
                latitude     = latitude,
                longitude    = longitude,
                radius_km    = RADIUS_KM,
                cases_count  = cases,
                is_active    = True,
            )
            db.add(alert)
            db.commit()
            db.refresh(alert)
            return {
                "alert_id":    alert.id,
                "disease":     disease_name,
                "cases_count": cases,
                "is_new":      True,
            }
    return None


@router.post("/check")
def check_and_report(
    data: ReportRequest,
    db:   Session = Depends(get_db),
):
    """
    Vérifie si un nouveau cas déclenche une alerte épidémique.
    Appelé automatiquement après chaque analyse.
    """
    epidemic = check_epidemic(
        disease_name = data.disease_name,
        plant_name   = data.plant_name,
        latitude     = data.latitude,
        longitude    = data.longitude,
        db           = db,
    )

    if epidemic:
        return {
            "epidemic_detected": True,
            "alert_id":          epidemic["alert_id"],
            "disease":           epidemic["disease"],
            "cases_count":       epidemic["cases_count"],
            "is_new_alert":      epidemic["is_new"],
            "message": f"🚨 ÉPIDÉMIE DÉTECTÉE : {data.disease_name} "
                       f"— {epidemic['cases_count']} cas dans un rayon "
                       f"de {int(RADIUS_KM)} km !",
            "notification_sent": True,
        }

    return {
        "epidemic_detected": False,
        "message":           "Aucune épidémie détectée dans votre région.",
        "notification_sent": False,
    }


@router.get("/active")
def get_active_alerts(
    lat:    Optional[float] = None,
    lon:    Optional[float] = None,
    radius: float = 200.0,
    db:     Session = Depends(get_db),
):
    """Récupérer les alertes épidémiques actives."""
    query = db.query(EpidemicAlert).filter(
        EpidemicAlert.is_active == True
    )

    if lat and lon:
        delta  = radius / 111.0
        query  = query.filter(
            EpidemicAlert.latitude.between(lat - delta, lat + delta),
            EpidemicAlert.longitude.between(lon - delta, lon + delta),
        )

    alerts = query.order_by(EpidemicAlert.created_at.desc()).all()

    return {
        "total":  len(alerts),
        "alerts": [
            {
                "id":           a.id,
                "disease_name": a.disease_name,
                "plant_name":   a.plant_name,
                "latitude":     a.latitude,
                "longitude":    a.longitude,
                "radius_km":    a.radius_km,
                "cases_count":  a.cases_count,
                "is_active":    a.is_active,
                "created_at":   a.created_at.isoformat(),
            }
            for a in alerts
        ],
    }


@router.get("/stats")
def get_epidemic_stats(db: Session = Depends(get_db)):
    """Statistiques globales des épidémies."""
    total_active = db.query(EpidemicAlert).filter(
        EpidemicAlert.is_active == True).count()
    total_all    = db.query(EpidemicAlert).count()

    top_diseases = db.query(
        EpidemicAlert.disease_name,
        func.sum(EpidemicAlert.cases_count).label("total_cases")
    ).group_by(EpidemicAlert.disease_name)\
     .order_by(func.sum(EpidemicAlert.cases_count).desc())\
     .limit(5).all()

    return {
        "total_active_alerts": total_active,
        "total_alerts":        total_all,
        "top_diseases": [
            {"disease": d, "cases": c}
            for d, c in top_diseases
        ],
    }


@router.put("/resolve/{alert_id}")
def resolve_alert(alert_id: int, db: Session = Depends(get_db)):
    """Marquer une alerte comme résolue."""
    alert = db.query(EpidemicAlert).filter(
        EpidemicAlert.id == alert_id).first()
    if alert:
        alert.is_active  = False
        alert.updated_at = datetime.utcnow()
        db.commit()
        return {"message": "Alerte résolue avec succès"}
    return {"message": "Alerte non trouvée"}