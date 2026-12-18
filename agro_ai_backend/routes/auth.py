from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel, EmailStr
import hashlib
import uuid

from database import get_db
from models import User

router = APIRouter()

# Schemas
class RegisterRequest(BaseModel):
    name: str
    email: str
    password: str

class LoginRequest(BaseModel):
    email: str
    password: str

def hash_password(password: str) -> str:
    return hashlib.sha256(password.encode()).hexdigest()

# Register
@router.post("/auth/register")
def register(request: RegisterRequest, db: Session = Depends(get_db)):
    # Vérifier si email existe déjà
    existing = db.query(User).filter(User.email == request.email).first()
    if existing:
        raise HTTPException(status_code=400, detail="Email déjà utilisé")

    user = User(
        name=request.name,
        email=request.email,
        password_hash=hash_password(request.password)
    )
    db.add(user)
    db.commit()
    db.refresh(user)

    return {
        "success": True,
        "message": "Compte créé avec succès",
        "user": {
            "id": user.id,
            "name": user.name,
            "email": user.email
        }
    }

# Login
@router.post("/auth/login")
def login(request: LoginRequest, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == request.email).first()

    if not user or user.password_hash != hash_password(request.password):
        raise HTTPException(status_code=401, detail="Email ou mot de passe incorrect")

    return {
        "success": True,
        "message": "Connexion réussie",
        "user": {
            "id": user.id,
            "name": user.name,
            "email": user.email
        }
    }

# Get user
@router.get("/auth/me/{user_id}")
def get_user(user_id: int, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Utilisateur non trouvé")
    return {"id": user.id, "name": user.name, "email": user.email}