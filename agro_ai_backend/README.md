
# Agro AI Care - Backend

Agro AI Care est une application mobile de diagnostic phytosanitaire hors ligne que j’ai développée pour mon Projet de Fin d’Études (Licence Génie Logiciel & Systèmes d’Information, Faculté des Sciences de Monastir). Elle part d’un constat simple sur le terrain : faire appel à un expert coûte cher, prend du temps et les zones agricoles manquent souvent de réseau. L’application exécute donc l’analyse directement sur le téléphone grâce à un modèle MobileNetV2 / TensorFlow Lite quantifié (3,04 Mo, 38 classes, entraîné sur 57 073 images, 97,61 % en validation), puis accompagne l’agriculteur de bout en bout grâce à des services pensés pour le terrain :

Diagnostic hors ligne (MobileNetV2 / TFLite) : identifie la maladie immédiatement sur la parcelle, même sans connexion internet, sans frais ni délai d’attente.

Carnet local SQLite & suivi avant/après traitement : conserve l’historique des analyses sur le téléphone pour comparer l’état d’une culture dans le temps et vérifier l’efficacité réelle du traitement appliqué.

Météo contextuelle par GPS : récupère les conditions réelles de la parcelle (température, humidité, précipitations) afin d’adapter les recommandations au climat local.

Carte interactive OpenStreetMap : localise les foyers signalés à proximité pour permettre d’anticiper la propagation d’une maladie avant qu’elle ne touche les cultures voisines.

Validation communautaire (votes) : permet aux autres agriculteurs de confirmer ou corriger un diagnostic lorsqu’une photo est ambiguë, afin de ne pas s’appuyer aveuglément sur la seule prédiction du modèle.

Alertes épidémiques (Firebase Cloud Messaging) : envoie des notifications push régionales dès qu’un foyer apparaît dans la zone pour réagir vite et limiter les pertes.

Backend FastAPI / PostgreSQL (BCrypt, FR/AR/EN) : assure la synchronisation sécurisée des données, la protection des comptes utilisateurs et une interface accessible en français, arabe et anglais.

## Technologies utilisées

- **Python** : langage de développement.
- **FastAPI** : création de l'API REST.
- **TensorFlow Lite** : exécution du modèle de détection des maladies.
- **MobileNetV2** : architecture utilisée pour le modèle de Deep Learning.
- **PostgreSQL** : gestion de la base de données.
- **SQLAlchemy** : interaction avec la base de données.
- **Pillow et NumPy** : traitement et préparation des images.

## Fonctionnalités

Le backend regroupe les fonctionnalités suivantes :

- **Authentification** : inscription, connexion et récupération des informations utilisateur.
- **Détection des maladies** : analyse des images de feuilles et identification des maladies à l'aide du modèle IA.
- **Historique** : enregistrement et consultation des analyses effectuées.
- **Carte des maladies** : gestion des signalements géolocalisés et visualisation de leur répartition.
- **Communauté** : partage des diagnostics et participation à leur validation.
- **Alertes épidémiques** : détection des regroupements de cas similaires et gestion des alertes.

## Structure du projet

```text
agro_ai_backend/
│
├── main.py
├── database.py
├── models.py
├── requirements.txt
├── README.md
│
├── model/
│   ├── predictor.py
│   ├── labels.txt
│   └── agro_ai_care_model.tflite #sur commande
│
├── routes/
│   ├── auth.py
│   ├── history.py
│   ├── disease_map.py
│   ├── community.py
│   └── epidemic.py
│
└── utils/
    └── image_utils.py
```

## Installation

### 1. Cloner le projet

```bash
git clone https://github.com/USERNAME/REPOSITORY.git
cd REPOSITORY
```

Accéder au dossier du backend :

```bash
cd agro_ai_backend
```

### 2. Créer un environnement virtuel

```bash
python -m venv venv
```

Activer l'environnement sous Windows :

```bash
venv\Scripts\activate
```

Sous Linux et macOS :

```bash
source venv/bin/activate
```

### 3. Installer les dépendances

```bash
pip install -r requirements.txt
```

### 4. Configurer la base de données

Le backend utilise PostgreSQL pour stocker les données de l'application.

Créer une base de données nommée `agro_ai_care`, puis configurer les informations de connexion dans `database.py`.

### 5. Vérifier le modèle

Placer le modèle entraîné et son fichier de classes dans le dossier `model/` :

```text
model/
├── agro_ai_care_model.tflite
└── labels.txt
```

## Lancement du serveur

Depuis le dossier `agro_ai_backend`, exécuter :

```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

L'API sera accessible à l'adresse suivante :

```text
http://localhost:8000
```

La documentation interactive des endpoints est disponible sur :

```text
http://localhost:8000/docs
```

## Principaux endpoints

| Méthode | Endpoint | Description |
|---|---|---|
| GET | `/` | Vérification de l'API |
| GET | `/health` | État du backend et du modèle |
| POST | `/predict` | Détection à partir d'une image |
| POST | `/predict/base64` | Détection à partir d'une image Base64 |
| GET | `/classes` | Liste des classes détectables |
| POST | `/auth/auth/register` | Inscription |
| POST | `/auth/auth/login` | Connexion |
| GET | `/auth/auth/me/{user_id}` | Informations utilisateur |
| GET | `/epidemic/active` | Liste des alertes actives |
| GET | `/epidemic/stats` | Statistiques des alertes |
| POST | `/epidemic/check` | Vérification des cas épidémiques |

Les autres endpoints sont consultables directement depuis Swagger UI.

## Modèle de détection

La détection des maladies repose sur un modèle MobileNetV2 entraîné par Transfer Learning.

Le modèle prend en entrée une image de feuille redimensionnée en 224 × 224 pixels et retourne les prédictions correspondant aux 38 classes apprises pendant l'entraînement.

Les résultats comprennent notamment la maladie identifiée, le niveau de confiance et les meilleures prédictions.

Le modèle est exécuté au format TensorFlow Lite afin de faciliter son intégration dans le système.

## Déploiement

Le backend peut être déployé sur un service compatible avec Python et FastAPI.

La configuration de déploiement doit prendre en compte :
- Les dépendances Python.
- La connexion à PostgreSQL.
- Le fichier du modèle TensorFlow Lite.
- Les variables d'environnement nécessaires.

---

**Agro AI Care**  
Backend développé dans le cadre d'un projet de fin d'études (PFE).

© 2026 Nawress Rejeb — Tous droits réservés. Ce dépôt est public uniquement à des fins de consultation (portfolio / PFE). Toute reproduction ou réutilisation sans autorisation est interdite
