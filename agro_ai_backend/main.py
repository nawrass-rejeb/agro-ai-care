"""
Agro AI Care — Backend FastAPI
API REST pour la détection des maladies des plantes
"""

from fastapi import FastAPI, File, UploadFile, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import uvicorn
import io
from PIL import Image
from routes.disease_map import router as map_router

from model.predictor import PlantDiseasePredictor
from utils.image_utils import preprocess_image, validate_image
from routes.auth import router as auth_router
from routes.history import router as history_router

from database import engine, Base
import models

from routes.community import router as community_router

from routes.epidemic import router as epidemic_router

# Créer les tables automatiquement
Base.metadata.create_all(bind=engine)

# ─── Initialisation de l'app ───────────────────────────────────────────────
app = FastAPI(
    title="Agro AI Care API",
    description="API de détection des maladies des plantes par Intelligence Artificielle",
    version="1.0.0",
)

# ─── CORS (autoriser Flutter mobile) ───────────────────────────────────────
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ─── Chargement du modèle au démarrage ─────────────────────────────────────
predictor = PlantDiseasePredictor(
    model_path="model/agro_ai_care_model.tflite",
    labels_path="model/labels.txt",
)


# ─── Routes principales ────────────────────────────────────────────────────

@app.get("/")
def root():
    return {
        "message": "Agro AI Care API",
        "version": "1.0.0",
        "status": "running",
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "model_loaded": predictor.is_loaded,
        "num_classes": predictor.num_classes,
    }


@app.post("/predict")
async def predict(file: UploadFile = File(...)):
    """
    Analyse une image de feuille et retourne le diagnostic.
    
    - **file**: Image JPG/PNG de la feuille à analyser
    
    Retourne:
    - disease: nom de la maladie détectée
    - plant: nom de la plante
    - confidence: score de confiance (0-1)
    - is_healthy: True si la plante est saine
    - recommendations: conseils de traitement
    - top3: top 3 des prédictions
    """
    # Validation du fichier
    if not validate_image(file.content_type):
        raise HTTPException(
            status_code=400,
            detail="Format non supporté. Utilisez JPG ou PNG."
        )

    try:
        # Lecture et prétraitement de l'image
        contents = await file.read()
        image = Image.open(io.BytesIO(contents)).convert("RGB")
        processed = preprocess_image(image, target_size=(224, 224))

        # Prédiction
        result = predictor.predict(processed)
        return JSONResponse(content=result)

    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Erreur lors de l'analyse: {str(e)}")


@app.post("/predict/base64")
async def predict_base64(data: dict):
    """
    Analyse une image encodée en base64.
    Utile pour Flutter Web ou cas spéciaux.
    """
    import base64

    if "image" not in data:
        raise HTTPException(status_code=400, detail="Champ 'image' manquant")

    try:
        image_bytes = base64.b64decode(data["image"])
        image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        processed = preprocess_image(image, target_size=(224, 224))
        result = predictor.predict(processed)
        return JSONResponse(content=result)

    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Erreur: {str(e)}")


@app.get("/classes")
def get_classes():
    """Retourne la liste de toutes les maladies/classes détectables."""
    return {
        "classes": predictor.labels,
        "total": len(predictor.labels),
    }


# ─── Inclusion des routes ──────────────────────────────────────────────────
app.include_router(auth_router, prefix="/auth", tags=["Authentification"])
app.include_router(history_router, prefix="/history", tags=["Historique"])
app.include_router(map_router, prefix="/map", tags=["Carte des Maladies"])

app.include_router(
    community_router,
    prefix="/community",
    tags=["Diagnostic Communautaire"]
)
app.include_router(
    epidemic_router,
    prefix="/epidemic",
    tags=["Alertes Épidémies"]
)

# ─── Lancement local ───────────────────────────────────────────────────────
if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)