# Agro AI Care (Mobile)

Agro AI Care est une application mobile de diagnostic phytosanitaire hors ligne  que j’ai développée pour mon Projet de Fin d’Études (Licence Génie Logiciel & Systèmes d’Information, Faculté des Sciences de Monastir). Elle part d’un constat simple sur le terrain : faire appel à un expert coûte cher, prend du temps et les zones agricoles manquent souvent de réseau. L’application exécute donc l’analyse directement sur le téléphone grâce à un modèle MobileNetV2 / TensorFlow Lite quantifié (3,04 Mo, 38 classes, entraîné sur 57 073 images, 97,61 % en validation), puis accompagne l’agriculteur de bout en bout grâce à des services pensés pour le terrain :

Diagnostic hors ligne (MobileNetV2 / TFLite) : identifie la maladie immédiatement sur la parcelle, même sans connexion internet, sans frais ni délai d’attente.

Carnet local SQLite & suivi avant/après traitement : conserve l’historique des analyses sur le téléphone pour comparer l’état d’une culture dans le temps et vérifier l’efficacité réelle du traitement appliqué.

Météo contextuelle par GPS : récupère les conditions réelles de la parcelle (température, humidité, précipitations) afin d’adapter les recommandations au climat local.

Carte interactive OpenStreetMap : localise les foyers signalés à proximité pour permettre d’anticiper la propagation d’une maladie avant qu’elle ne touche les cultures voisines.

Validation communautaire (votes) : permet aux autres agriculteurs de confirmer ou corriger un diagnostic lorsqu’une photo est ambiguë, afin de ne pas s’appuyer aveuglément sur la seule prédiction du modèle.

Alertes épidémiques (Firebase Cloud Messaging) : envoie des notifications push régionales dès qu’un foyer apparaît dans la zone pour réagir vite et limiter les pertes.

Backend FastAPI / PostgreSQL (BCrypt, FR/AR/EN) : assure la synchronisation sécurisée des données, la protection des comptes utilisateurs et une interface accessible en français, arabe et anglais.

## Fonctionnalités
- Scan de feuilles avec diagnostic IA embarqué
- Pistes de traitement selon la maladie
- Carte des signalements à proximité et alertes épidémiques
- Météo + repères pour savoir si c’est le bon moment de traiter
- Fil communautaire (posts et votes)
- Historique des scans
- FR / AR / EN + dark mode

## Stack
- Flutter + Provider
- TensorFlow Lite (inférence locale)
- Firebase (notifications)
- API backend maison + météo (OpenWeatherMap)

## Structure
lib/
├── main.dart
├── l10n/          # .arb et classes générées
├── models/ #dispo sur commande
├── providers/
├── screens/
├── services/      # api, auth, db, tflite, météo, carte, notifs
├── utils/         # thème, helpers
└── widgets/

## Lancer le projet
1. `flutter pub get`
2. Passer l’URL de l’API / clés via config locale 
3. Vérifier les assets du modèle TFLite et les traductions
4. `flutter run`

© 2026 Nawress Rejeb — Tous droits réservés. Ce dépôt est public uniquement à des fins de consultation (portfolio / PFE). Toute reproduction ou réutilisation sans autorisation est interdite