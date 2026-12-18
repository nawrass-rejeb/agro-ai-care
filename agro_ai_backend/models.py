from sqlalchemy import Column, Integer, String, Float, Boolean, DateTime, ForeignKey, Text
from sqlalchemy.orm import relationship
from datetime import datetime
from database import Base

class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(100), nullable=False)
    email = Column(String(150), unique=True, index=True, nullable=False)
    password_hash = Column(String(255), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)
    is_active = Column(Boolean, default=True)

    analyses = relationship("Analysis", back_populates="user")


class Analysis(Base):
    __tablename__ = "analyses"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    plant = Column(String(100))
    disease = Column(String(150))
    disease_en = Column(String(150))
    confidence = Column(Float)
    is_healthy = Column(Boolean, default=False)
    severity = Column(String(50))
    treatment = Column(Text)
    image_path = Column(String(255))
    created_at = Column(DateTime, default=datetime.utcnow)

    user = relationship("User", back_populates="analyses")

#carte 

class DiseaseReport(Base):
    __tablename__ = "disease_reports"

    id           = Column(Integer, primary_key=True, index=True)
    disease_name = Column(String(150), nullable=False)
    plant_name   = Column(String(100), nullable=False)
    latitude     = Column(Float, nullable=False)
    longitude    = Column(Float, nullable=False)
    severity     = Column(String(50), nullable=True)
    is_anonymous = Column(Boolean, default=True)
    created_at   = Column(DateTime, default=datetime.utcnow)
class CommunityDiagnosis(Base):
    __tablename__ = "community_diagnoses"

    id               = Column(Integer, primary_key=True, index=True)
    plant_name       = Column(String(100), nullable=False)
    disease_name     = Column(String(150), nullable=False)
    ai_confidence    = Column(Float, nullable=False)
    image_base64     = Column(Text, nullable=True)
    user_id          = Column(Integer, nullable=True)
    total_votes      = Column(Integer, default=0)
    confirm_votes    = Column(Integer, default=0)
    reject_votes     = Column(Integer, default=0)
    final_confidence = Column(Float, default=0.0)
    final_disease    = Column(String(150), nullable=True)
    status           = Column(String(50), default="pending")
    created_at       = Column(DateTime, default=datetime.utcnow)

    votes = relationship("CommunityVote", back_populates="diagnosis")


class CommunityVote(Base):
    __tablename__ = "community_votes"

    id                = Column(Integer, primary_key=True, index=True)
    diagnosis_id      = Column(Integer, ForeignKey("community_diagnoses.id"))
    confirms          = Column(Boolean, nullable=False)
    suggested_disease = Column(String(150), nullable=True)
    user_id           = Column(Integer, nullable=True)
    created_at        = Column(DateTime, default=datetime.utcnow)

    diagnosis = relationship("CommunityDiagnosis", back_populates="votes")

    
class EpidemicAlert(Base):
    __tablename__ = "epidemic_alerts"

    id           = Column(Integer, primary_key=True, index=True)
    disease_name = Column(String(150), nullable=False)
    plant_name   = Column(String(100), nullable=False)
    latitude     = Column(Float, nullable=False)
    longitude    = Column(Float, nullable=False)
    radius_km    = Column(Float, default=100.0)
    cases_count  = Column(Integer, default=0)
    is_active    = Column(Boolean, default=True)
    created_at   = Column(DateTime, default=datetime.utcnow)
    updated_at   = Column(DateTime, default=datetime.utcnow)