"""
Agro AI Care — Module de prédiction TFLite
Basé sur MobileNetV2 entraîné sur PlantVillage + PlantDoc
"""

import numpy as np
import os
from typing import Optional

# Recommandations de traitement par maladie
RECOMMENDATIONS = {
    # ── Apple ──────────────────────────────────────────────────────────────
    "Apple___Apple_scab": {
        "fr": "Tavelure du pommier",
        "treatment": "Appliquer des fongicides à base de captane ou de myclobutanil. Éliminer les feuilles infectées. Tailler pour améliorer la circulation d'air.",
        "severity": "moderate",
    },
    "Apple___Black_rot": {
        "fr": "Pourriture noire du pommier",
        "treatment": "Retirer les fruits et branches infectés. Appliquer du soufre ou du cuivre. Désinfecter les outils de taille.",
        "severity": "high",
    },
    "Apple___Cedar_apple_rust": {
        "fr": "Rouille du pommier",
        "treatment": "Utiliser des fongicides préventifs au printemps. Éviter de planter près de genévriers. Pulvériser du myclobutanil.",
        "severity": "moderate",
    },
    "Apple___healthy": {
        "fr": "Pommier sain",
        "treatment": "Aucun traitement nécessaire. Continuer l'entretien régulier.",
        "severity": "none",
    },

    # ── Blueberry ──────────────────────────────────────────────────────────
    "Blueberry___healthy": {
        "fr": "Myrtillier sain",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },

    # ── Cherry ─────────────────────────────────────────────────────────────
    "Cherry_(including_sour)___Powdery_mildew": {
        "fr": "Oïdium du cerisier",
        "treatment": "Appliquer du soufre pulvérisable ou du potassium bicarbonate. Assurer une bonne circulation d'air.",
        "severity": "moderate",
    },
    "Cherry_(including_sour)___healthy": {
        "fr": "Cerisier sain",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },

    # ── Corn ───────────────────────────────────────────────────────────────
    "Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot": {
        "fr": "Tache grise du maïs",
        "treatment": "Utiliser des variétés résistantes. Appliquer des fongicides triazoles. Pratiquer la rotation des cultures.",
        "severity": "moderate",
    },
    "Corn_(maize)___Common_rust_": {
        "fr": "Rouille commune du maïs",
        "treatment": "Planter des hybrides résistants. Appliquer des fongicides si infection sévère.",
        "severity": "moderate",
    },
    "Corn_(maize)___Northern_Leaf_Blight": {
        "fr": "Brûlure foliaire du maïs",
        "treatment": "Utiliser des semences résistantes. Appliquer des fongicides à base de strobilurines.",
        "severity": "high",
    },
    "Corn_(maize)___healthy": {
        "fr": "Maïs sain",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },

    # ── Grape ──────────────────────────────────────────────────────────────
    "Grape___Black_rot": {
        "fr": "Pourriture noire de la vigne",
        "treatment": "Retirer les parties infectées. Appliquer du mancozèbe ou du myclobutanil dès le printemps.",
        "severity": "high",
    },
    "Grape___Esca_(Black_Measles)": {
        "fr": "Esca de la vigne",
        "treatment": "Pas de traitement chimique efficace. Tailler les parties malades. Protéger les plaies de taille.",
        "severity": "high",
    },
    "Grape___Leaf_blight_(Isariopsis_Leaf_Spot)": {
        "fr": "Brûlure foliaire de la vigne",
        "treatment": "Appliquer des fongicides cupriques. Améliorer la ventilation.",
        "severity": "moderate",
    },
    "Grape___healthy": {
        "fr": "Vigne saine",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },

    # ── Orange ─────────────────────────────────────────────────────────────
    "Orange___Haunglongbing_(Citrus_greening)": {
        "fr": "HLB / Verdissement des agrumes",
        "treatment": "Aucun remède connu. Arracher et détruire les plantes infectées. Contrôler l'insecte vecteur Diaphorina citri.",
        "severity": "critical",
    },

    # ── Peach ──────────────────────────────────────────────────────────────
    "Peach___Bacterial_spot": {
        "fr": "Tache bactérienne du pêcher",
        "treatment": "Appliquer des bactéricides cupriques. Utiliser des variétés résistantes.",
        "severity": "moderate",
    },
    "Peach___healthy": {
        "fr": "Pêcher sain",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },

    # ── Pepper ─────────────────────────────────────────────────────────────
    "Pepper,_bell___Bacterial_spot": {
        "fr": "Tache bactérienne du poivron",
        "treatment": "Utiliser des semences saines. Appliquer des bactéricides cupriques. Éviter l'arrosage par aspersion.",
        "severity": "moderate",
    },
    "Pepper,_bell___healthy": {
        "fr": "Poivron sain",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },

    # ── Potato ─────────────────────────────────────────────────────────────
    "Potato___Early_blight": {
        "fr": "Alternariose de la pomme de terre",
        "treatment": "Appliquer des fongicides à base de chlorothalonil ou d'azoxystrobine. Rotation des cultures obligatoire.",
        "severity": "moderate",
    },
    "Potato___Late_blight": {
        "fr": "Mildiou de la pomme de terre",
        "treatment": "URGENT : Appliquer des fongicides systémiques (métalaxyl). Détruire les plants infectés immédiatement.",
        "severity": "critical",
    },
    "Potato___healthy": {
        "fr": "Pomme de terre saine",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },

    # ── Raspberry ──────────────────────────────────────────────────────────
    "Raspberry___healthy": {
        "fr": "Framboisier sain",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },

    # ── Soybean ────────────────────────────────────────────────────────────
    "Soybean___healthy": {
        "fr": "Soja sain",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },

    # ── Squash ─────────────────────────────────────────────────────────────
    "Squash___Powdery_mildew": {
        "fr": "Oïdium de la courge",
        "treatment": "Appliquer du soufre ou du bicarbonate de potassium. Assurer une bonne aération.",
        "severity": "moderate",
    },

    # ── Strawberry ─────────────────────────────────────────────────────────
    "Strawberry___Leaf_scorch": {
        "fr": "Brûlure foliaire du fraisier",
        "treatment": "Retirer les feuilles infectées. Appliquer des fongicides cupriques.",
        "severity": "moderate",
    },
    "Strawberry___healthy": {
        "fr": "Fraisier sain",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },

    # ── Tomato ─────────────────────────────────────────────────────────────
    "Tomato___Bacterial_spot": {
        "fr": "Tache bactérienne de la tomate",
        "treatment": "Appliquer des bactéricides cupriques. Éviter l'arrosage foliaire. Utiliser des semences certifiées.",
        "severity": "moderate",
    },
    "Tomato___Early_blight": {
        "fr": "Alternariose de la tomate",
        "treatment": "Appliquer du chlorothalonil ou du mancozèbe. Supprimer les feuilles basses infectées.",
        "severity": "moderate",
    },
    "Tomato___Late_blight": {
        "fr": "Mildiou de la tomate",
        "treatment": "URGENT : Appliquer du métalaxyl immédiatement. Détruire les plants très infectés.",
        "severity": "critical",
    },
    "Tomato___Leaf_Mold": {
        "fr": "Moisissure foliaire de la tomate",
        "treatment": "Réduire l'humidité. Appliquer des fongicides à base de chlorothalonil.",
        "severity": "moderate",
    },
    "Tomato___Septoria_leaf_spot": {
        "fr": "Septoriose de la tomate",
        "treatment": "Retirer les feuilles infectées. Appliquer du mancozèbe ou du chlorothalonil.",
        "severity": "moderate",
    },
    "Tomato___Spider_mites Two-spotted_spider_mite": {
        "fr": "Acariens tétranyques de la tomate",
        "treatment": "Appliquer des acaricides (abamectine). Augmenter l'humidité ambiante. Introduire des prédateurs naturels.",
        "severity": "moderate",
    },
    "Tomato___Target_Spot": {
        "fr": "Tache cible de la tomate",
        "treatment": "Appliquer des fongicides triazoles ou strobilurines.",
        "severity": "moderate",
    },
    "Tomato___Tomato_Yellow_Leaf_Curl_Virus": {
        "fr": "Virus TYLCV de la tomate",
        "treatment": "Aucun traitement direct. Contrôler la mouche blanche vectrice. Arracher les plants infectés.",
        "severity": "critical",
    },
    "Tomato___Tomato_mosaic_virus": {
        "fr": "Virus de la mosaïque de la tomate",
        "treatment": "Arracher et détruire les plants infectés. Désinfecter les outils. Utiliser des variétés résistantes.",
        "severity": "high",
    },
    "Tomato___healthy": {
        "fr": "Tomate saine",
        "treatment": "Aucun traitement nécessaire.",
        "severity": "none",
    },
}

DEFAULT_RECOMMENDATION = {
    "fr": "Maladie détectée",
    "treatment": "Consultez un agronome pour un diagnostic précis et un traitement adapté.",
    "severity": "unknown",
}


class PlantDiseasePredictor:
    """
    Prédicteur de maladies des plantes basé sur TFLite.
    Compatible avec le modèle MobileNetV2 entraîné sur PlantVillage + PlantDoc.
    """

    def __init__(self, model_path: str, labels_path: str):
        self.model_path  = model_path
        self.labels_path = labels_path
        self.interpreter = None
        self.labels: list[str] = []
        self.is_loaded   = False
        self._load()

    def _load(self):
        """Charge le modèle TFLite et les labels."""
        try:
            import tflite_runtime.interpreter as tflite
            Interpreter = tflite.Interpreter
        except ImportError:
            try:
                import tensorflow as tf
                Interpreter = tf.lite.Interpreter
            except ImportError:
                print("⚠️  Ni tflite_runtime ni tensorflow n'est installé.")
                return

        if not os.path.exists(self.model_path):
            print(f"⚠️  Modèle introuvable : {self.model_path}")
            print("    Placez agro_ai_care_model.tflite dans model/")
            return

        if not os.path.exists(self.labels_path):
            print(f"⚠️  Labels introuvables : {self.labels_path}")
            return

        # Chargement TFLite
        self.interpreter = Interpreter(model_path=self.model_path)
        self.interpreter.allocate_tensors()

        # Détails tenseurs
        self._input_details  = self.interpreter.get_input_details()
        self._output_details = self.interpreter.get_output_details()

        # Chargement labels
        with open(self.labels_path, "r", encoding="utf-8") as f:
            self.labels = [line.strip() for line in f if line.strip()]

        self.is_loaded  = True
        self.num_classes = len(self.labels)
        print(f"✅  Modèle chargé — {self.num_classes} classes")

    def predict(self, image_array: np.ndarray) -> dict:
        """
        Effectue la prédiction sur une image prétraitée.

        Args:
            image_array: numpy array shape (1, 224, 224, 3) float32 normalisé [0,1]

        Returns:
            dict avec disease, plant, confidence, recommendations, top3
        """
        if not self.is_loaded:
            return self._mock_prediction()

        # Inférence TFLite
        self.interpreter.set_tensor(
            self._input_details[0]['index'], image_array
        )
        self.interpreter.invoke()
        output = self.interpreter.get_tensor(
            self._output_details[0]['index']
        )[0]

        # Top 3 prédictions
        top3_indices = np.argsort(output)[-3:][::-1]
        top3 = [
            {
                "label":      self.labels[i] if i < len(self.labels) else f"class_{i}",
                "confidence": float(round(float(output[i]), 4)),
            }
            for i in top3_indices
        ]

        # Meilleure prédiction
        best_idx    = top3_indices[0]
        best_label  = self.labels[best_idx] if best_idx < len(self.labels) else "unknown"
        confidence  = float(round(float(output[best_idx]), 4))

        # Parsing plante / maladie
        plant, disease = self._parse_label(best_label)
        is_healthy     = "healthy" in best_label.lower()

        # Recommandation
        rec = RECOMMENDATIONS.get(best_label, DEFAULT_RECOMMENDATION)

        return {
            "success":        True,
            "label":          best_label,
            "plant":          plant,
            "disease":        rec["fr"],
            "disease_en":     disease,
            "confidence":     confidence,
            "confidence_pct": f"{confidence * 100:.1f}%",
            "is_healthy":     is_healthy,
            "severity":       rec["severity"],
            "treatment":      rec["treatment"],
            "top3":           top3,
        }

    def _parse_label(self, label: str) -> tuple[str, str]:
        """Parse 'Apple___Apple_scab' → ('Apple', 'Apple scab')"""
        parts = label.split("___")
        plant   = parts[0].replace("_", " ").strip() if len(parts) > 0 else label
        disease = parts[1].replace("_", " ").strip() if len(parts) > 1 else "Unknown"
        return plant, disease

    def _mock_prediction(self) -> dict:
        """Réponse de test quand le modèle n'est pas encore chargé."""
        return {
            "success":        False,
            "label":          "model_not_loaded",
            "plant":          "N/A",
            "disease":        "Modèle non chargé",
            "disease_en":     "Model not loaded",
            "confidence":     0.0,
            "confidence_pct": "0%",
            "is_healthy":     False,
            "severity":       "unknown",
            "treatment":      "Veuillez placer le fichier agro_ai_care_model.tflite dans model/",
            "top3":           [],
        }

    @property
    def num_classes(self) -> int:
        return len(self.labels)

    @num_classes.setter
    def num_classes(self, value: int):
        self._num_classes = value
