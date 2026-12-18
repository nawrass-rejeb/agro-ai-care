from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import Optional

from database import get_db
from models import Analysis

router = APIRouter()

class SaveAnalysisRequest(BaseModel):
    user_id: int
    plant: str
    disease: str
    disease_en: str
    confidence: float
    is_healthy: bool
    severity: str
    treatment: str
    image_path: Optional[str] = None

# Sauvegarder une analyse
@router.post("/history/save")
def save_analysis(request: SaveAnalysisRequest, db: Session = Depends(get_db)):
    analysis = Analysis(
        user_id=request.user_id,
        plant=request.plant,
        disease=request.disease,
        disease_en=request.disease_en,
        confidence=request.confidence,
        is_healthy=request.is_healthy,
        severity=request.severity,
        treatment=request.treatment,
        image_path=request.image_path
    )
    db.add(analysis)
    db.commit()
    db.refresh(analysis)

    return {"success": True, "message": "Analyse sauvegardée", "id": analysis.id}

# Récupérer historique
@router.get("/history/{user_id}")
def get_history(user_id: int, db: Session = Depends(get_db)):
    analyses = db.query(Analysis).filter(
        Analysis.user_id == user_id
    ).order_by(Analysis.created_at.desc()).all()

    return {
        "success": True,
        "analyses": [
            {
                "id": a.id,
                "plant": a.plant,
                "disease": a.disease,
                "confidence": a.confidence,
                "is_healthy": a.is_healthy,
                "severity": a.severity,
                "treatment": a.treatment,
                "created_at": str(a.created_at)
            } for a in analyses
        ]
    }

# Statistiques
@router.get("/history/stats/{user_id}")
def get_stats(user_id: int, db: Session = Depends(get_db)):
    total = db.query(Analysis).filter(Analysis.user_id == user_id).count()
    malades = db.query(Analysis).filter(
        Analysis.user_id == user_id,
        Analysis.is_healthy == False
    ).count()
    saines = db.query(Analysis).filter(
        Analysis.user_id == user_id,
        Analysis.is_healthy == True
    ).count()

    return {
        "total": total,
        "malades": malades,
        "saines": saines
    }

# Supprimer une analyse
@router.delete("/history/{user_id}/{analysis_id}")
def delete_analysis(user_id: int, analysis_id: int, db: Session = Depends(get_db)):
    analysis = db.query(Analysis).filter(
        Analysis.id == analysis_id,
        Analysis.user_id == user_id
    ).first()

    if not analysis:
        raise HTTPException(status_code=404, detail="Analyse non trouvée")

    db.delete(analysis)
    db.commit()

    return {"success": True, "message": "Analyse supprimée"}