from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func
from pydantic import BaseModel
from typing import Optional, List
from database import get_db
from models import CommunityDiagnosis, CommunityVote
from datetime import datetime

router = APIRouter()

# ── Schémas ───────────────────────────────────────────────────────────────
class DiagnosisCreate(BaseModel):
    plant_name:    str
    disease_name:  str
    ai_confidence: float
    image_base64:  Optional[str] = None
    user_id:       Optional[int] = None

class VoteCreate(BaseModel):
    diagnosis_id:     int
    confirms:         bool
    suggested_disease: Optional[str] = None
    user_id:          Optional[int] = None

class DiagnosisResponse(BaseModel):
    id:             int
    plant_name:     str
    disease_name:   str
    ai_confidence:  float
    total_votes:    int
    confirm_votes:  int
    reject_votes:   int
    final_confidence: float
    final_disease:  str
    status:         str
    created_at:     str

    class Config:
        from_attributes = True

# ── Endpoints ─────────────────────────────────────────────────────────────
@router.post("/submit")
def submit_diagnosis(
    data: DiagnosisCreate,
    db: Session = Depends(get_db)
):
    """Soumettre un diagnostic pour confirmation communautaire."""
    diagnosis = CommunityDiagnosis(
        plant_name    = data.plant_name,
        disease_name  = data.disease_name,
        ai_confidence = data.ai_confidence,
        image_base64  = data.image_base64,
        user_id       = data.user_id,
        status        = "pending",
    )
    db.add(diagnosis)
    db.commit()
    db.refresh(diagnosis)
    return {
        "id":      diagnosis.id,
        "message": "Diagnostic soumis à la communauté !",
        "status":  "pending"
    }


@router.post("/vote")
def vote_diagnosis(
    data: VoteCreate,
    db:   Session = Depends(get_db)
):
    """Voter pour confirmer ou corriger un diagnostic."""
    diagnosis = db.query(CommunityDiagnosis).filter(
        CommunityDiagnosis.id == data.diagnosis_id
    ).first()

    if not diagnosis:
        raise HTTPException(status_code=404,
                            detail="Diagnostic non trouvé")

    # Ajouter le vote
    vote = CommunityVote(
        diagnosis_id      = data.diagnosis_id,
        confirms          = data.confirms,
        suggested_disease = data.suggested_disease,
        user_id           = data.user_id,
    )
    db.add(vote)

    # Mettre à jour les compteurs
    diagnosis.total_votes  += 1
    if data.confirms:
        diagnosis.confirm_votes += 1
    else:
        diagnosis.reject_votes  += 1

    # Calculer la confiance finale
    if diagnosis.total_votes > 0:
        community_confidence = (
            diagnosis.confirm_votes / diagnosis.total_votes
        )
        diagnosis.final_confidence = (
            diagnosis.ai_confidence * 0.4 +
            community_confidence    * 0.6
        )

    # Mise à jour statut
    if diagnosis.total_votes >= 3:
        if diagnosis.confirm_votes > diagnosis.reject_votes:
            diagnosis.status = "confirmed"
        else:
            diagnosis.status = "corrected"
            # Trouver la maladie la plus suggérée
            suggestions = db.query(
                CommunityVote.suggested_disease,
                func.count(CommunityVote.id).label("count")
            ).filter(
                CommunityVote.diagnosis_id == data.diagnosis_id,
                CommunityVote.suggested_disease != None
            ).group_by(CommunityVote.suggested_disease)\
             .order_by(func.count(CommunityVote.id).desc())\
             .first()

            if suggestions:
                diagnosis.final_disease = suggestions[0]

    db.commit()
    db.refresh(diagnosis)

    return {
        "message":          "Vote enregistré !",
        "total_votes":      diagnosis.total_votes,
        "confirm_votes":    diagnosis.confirm_votes,
        "reject_votes":     diagnosis.reject_votes,
        "final_confidence": round(diagnosis.final_confidence * 100, 1),
        "status":           diagnosis.status,
    }


@router.get("/pending")
def get_pending_diagnoses(
    limit: int = 20,
    db:    Session = Depends(get_db)
):
    """Récupérer les diagnostics en attente de votes."""
    diagnoses = db.query(CommunityDiagnosis).filter(
        CommunityDiagnosis.status == "pending"
    ).order_by(
        CommunityDiagnosis.created_at.desc()
    ).limit(limit).all()

    return {
        "total": len(diagnoses),
        "diagnoses": [
            {
                "id":               d.id,
                "plant_name":       d.plant_name,
                "disease_name":     d.disease_name,
                "ai_confidence":    round(d.ai_confidence * 100, 1),
                "total_votes":      d.total_votes,
                "confirm_votes":    d.confirm_votes,
                "reject_votes":     d.reject_votes,
                "final_confidence": round(d.final_confidence * 100, 1),
                "status":           d.status,
                "created_at":       d.created_at.isoformat(),
            }
            for d in diagnoses
        ]
    }


@router.get("/stats")
def get_community_stats(db: Session = Depends(get_db)):
    """Statistiques globales de la communauté."""
    total      = db.query(CommunityDiagnosis).count()
    confirmed  = db.query(CommunityDiagnosis).filter(
        CommunityDiagnosis.status == "confirmed").count()
    corrected  = db.query(CommunityDiagnosis).filter(
        CommunityDiagnosis.status == "corrected").count()
    pending    = db.query(CommunityDiagnosis).filter(
        CommunityDiagnosis.status == "pending").count()
    total_votes = db.query(CommunityVote).count()

    return {
        "total_diagnoses":  total,
        "confirmed":        confirmed,
        "corrected":        corrected,
        "pending":          pending,
        "total_votes":      total_votes,
        "ai_accuracy":      round(confirmed / total * 100, 1) if total > 0 else 0,
    }