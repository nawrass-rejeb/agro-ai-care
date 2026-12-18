from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func
from pydantic import BaseModel
from typing import Optional
from database import get_db
from models import DiseaseReport
from datetime import datetime, timedelta

router = APIRouter()

# ── Schémas Pydantic ──────────────────────────────────────────────────────
class ReportCreate(BaseModel):
    disease_name: str
    plant_name:   str
    latitude:     float
    longitude:    float
    severity:     Optional[str] = "moderate"
    is_anonymous: bool = True

class ReportResponse(BaseModel):
    id:           int
    disease_name: str
    plant_name:   str
    latitude:     float
    longitude:    float
    severity:     Optional[str]
    created_at:   datetime

    class Config:
        from_attributes = True

# ── Endpoints ─────────────────────────────────────────────────────────────

@router.post("/report", response_model=ReportResponse)
def create_report(report: ReportCreate, db: Session = Depends(get_db)):
    """Enregistrer une detection de maladie avec position GPS."""
    db_report = DiseaseReport(
        disease_name = report.disease_name,
        plant_name   = report.plant_name,
        latitude     = report.latitude,
        longitude    = report.longitude,
        severity     = report.severity,
        is_anonymous = report.is_anonymous,
    )
    db.add(db_report)
    db.commit()
    db.refresh(db_report)
    return db_report


@router.get("/reports")
def get_reports(
    disease:  Optional[str] = None,
    days:     int = 30,
    db: Session = Depends(get_db)
):
    """Recuperer tous les signalements pour la carte."""
    since = datetime.utcnow() - timedelta(days=days)
    query = db.query(DiseaseReport).filter(
        DiseaseReport.created_at >= since
    )
    if disease:
        query = query.filter(
            DiseaseReport.disease_name.ilike(f"%{disease}%")
        )
    reports = query.all()
    return {
        "total": len(reports),
        "reports": [
            {
                "id":           r.id,
                "disease_name": r.disease_name,
                "plant_name":   r.plant_name,
                "latitude":     r.latitude,
                "longitude":    r.longitude,
                "severity":     r.severity,
                "created_at":   r.created_at.isoformat(),
            }
            for r in reports
        ]
    }


@router.get("/stats")
def get_stats(db: Session = Depends(get_db)):
    """Statistiques globales des maladies detectees."""
    total = db.query(DiseaseReport).count()
    by_disease = db.query(
        DiseaseReport.disease_name,
        func.count(DiseaseReport.id).label("count")
    ).group_by(DiseaseReport.disease_name)\
     .order_by(func.count(DiseaseReport.id).desc())\
     .limit(10).all()

    return {
        "total_reports": total,
        "top_diseases": [
            {"disease": d, "count": c}
            for d, c in by_disease
        ]
    }


@router.get("/nearby")
def get_nearby(
    lat:      float,
    lon:      float,
    radius:   float = 100,
    db: Session = Depends(get_db)
):
    """Recuperer les maladies proches d'une position GPS."""
    # Approximation : 1 degre ~ 111 km
    delta = radius / 111.0
    reports = db.query(DiseaseReport).filter(
        DiseaseReport.latitude.between(lat - delta, lat + delta),
        DiseaseReport.longitude.between(lon - delta, lon + delta),
    ).all()

    return {
        "radius_km": radius,
        "total":     len(reports),
        "reports": [
            {
                "id":           r.id,
                "disease_name": r.disease_name,
                "plant_name":   r.plant_name,
                "latitude":     r.latitude,
                "longitude":    r.longitude,
                "severity":     r.severity,
                "created_at":   r.created_at.isoformat(),
            }
            for r in reports
        ]
    }