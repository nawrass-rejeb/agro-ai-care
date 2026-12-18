import 'dart:io';                                    // Lecture du fichier image depuis le stockage
import 'dart:typed_data';                            // Float32List : tableau optimisé pour les calculs numériques
import 'package:flutter/services.dart';              // rootBundle : accès aux assets embarqués dans l'app
import 'package:tflite_flutter/tflite_flutter.dart'; // Moteur d'inférence TensorFlow Lite pour Flutter
import 'package:image/image.dart' as img;            // Décodage et redimensionnement d'images
import '../models/models.dart';                      // Modèles DiagnosisResult et Treatment

class TFLiteService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  static final TFLiteService _instance = TFLiteService._internal();
  factory TFLiteService() => _instance;                // Retourne toujours la même instance
  TFLiteService._internal();                           // Constructeur privé

  // ── État interne ──────────────────────────────────────────────────────────
  Interpreter? _interpreter;                           // Moteur TFLite : exécute le modèle (null = pas chargé)
  List<String>? _labels;                               // Liste des classes : ["Tomato___healthy", "Tomato___Late_blight"...]
  bool _isLoaded = false;                              // Vrai quand modèle + labels sont prêts

  // ── Constantes ────────────────────────────────────────────────────────────
  static const int    inputSize  = 224;                // Taille d'entrée du modèle : 224×224 pixels (standard MobileNet)
  static const String modelPath  = 'assets/models/agro_ai_care_model.tflite'; // Modèle IA embarqué dans l'APK
  static const String labelsPath = 'assets/models/labels.txt';                // Fichier texte : une classe par ligne

  // ── Chargement du modèle et des labels ────────────────────────────────────
  Future<bool> loadModel() async {
    try {
      final options = InterpreterOptions()..threads = 4; // Utilise 4 threads CPU pour accélérer l'inférence
      _interpreter  = await Interpreter.fromAsset(
          modelPath, options: options);                  // Charge le .tflite depuis les assets de l'APK
      final labelsData = await rootBundle.loadString(labelsPath); // Lit le fichier labels.txt comme chaîne
      _labels   = labelsData.split('\n')
          .where((l) => l.isNotEmpty).toList();          // Découpe par ligne, ignore les lignes vides
      _isLoaded = true;
      return true;
    } catch (e) {
      _isLoaded = false;
      return false;                                      // Fichier manquant ou corrompu → échec silencieux
    }
  }

  bool get isLoaded => _isLoaded;                        // Consulté par AnalysisService avant d'appeler analyzeImage()

  // ── Analyse principale d'une image ────────────────────────────────────────
  Future<DiagnosisResult?> analyzeImage(String imagePath) async {
    if (!_isLoaded) {
      final loaded = await loadModel();                  // Tentative de chargement tardif si pas encore fait
      if (!loaded) return null;                          // Impossible de charger → abandon
    }
    try {
      // ── Étape 1 : lecture et décodage de l'image ────────────────────────
      final imageBytes = await File(imagePath).readAsBytes(); // Lit l'image en bytes depuis le stockage
      final image      = img.decodeImage(imageBytes);         // Décode les bytes en objet image manipulable
      if (image == null) return null;                         // Format non supporté → abandon

      // ── Étape 2 : redimensionnement au format d'entrée du modèle ────────
      final resized = img.copyResize(
          image, width: inputSize, height: inputSize);   // Force 224×224 pixels (requis par le modèle)

      // ── Étape 3 : conversion pixels → tenseur Float32 ───────────────────
      final input   = _imageToFloat32List(resized);      // RGB normalisé [0.0, 1.0] → tableau plat de 150 528 valeurs

      // ── Étape 4 : préparation du tenseur de sortie ───────────────────────
      final outputShape = _interpreter!.getOutputTensor(0).shape; // demande la forme de sortie du modèle 1 anlyse 38 probabilités de classes → [1, 38]
      final outputSize  = outputShape[1];                // Nombre de classes (ex: 38 maladies différentes)
      final output = List.filled(outputSize, 0.0).reshape([1, outputSize]); // liste vide avec 38 éléments tous mis 0
//allouer un espace mémoire nécessaire pour recevoir la réponse contenant exactement 38 cases, ce qui correspond aux 38 classes
      // ── Étape 5 : exécution de l'inférence ──────────────────────────────
      _interpreter!.run(
          input.reshape([1, inputSize, inputSize, 3]),   // Entrée : [batch=1, hauteur, largeur, canaux RGB]
          output);                                       // Sortie : [batch=1, nb_classes] → rempli par le modèle

      // ── Étape 6 : lecture du résultat ────────────────────────────────────
      final scores   = List<double>.from(output[0]);     // Scores de probabilité pour chaque classe
      final maxIndex = scores.indexWhere(
          (s) => s == scores.reduce((a, b) => a > b ? a : b)); // Index de la classe avec le score le plus élevé
      return _buildResult(
          _labels![maxIndex], scores[maxIndex], imagePath, 'local'); // Construit le diagnostic final
    } catch (e) {
      return null;                                       // Erreur d'inférence → échec silencieux
    }
  }

  // ── Conversion image → tenseur Float32 ────────────────────────────────────
  Float32List _imageToFloat32List(img.Image image) {
    final buffer = Float32List(inputSize * inputSize * 3); // 224×224×3 = 150 528 valeurs (R,G,B pour chaque pixel)
    int idx = 0;
    for (int y = 0; y < inputSize; y++) {                // Parcourt chaque ligne de pixels
      for (int x = 0; x < inputSize; x++) {             // Parcourt chaque colonne de pixels
        final pixel = image.getPixel(x, y);              // Récupère le pixel aux coordonnées (x, y)
        buffer[idx++] = pixel.r / 255.0;                 // Canal Rouge  normalisé : 0-255 → 0.0-1.0
        buffer[idx++] = pixel.g / 255.0;                 // Canal Vert   normalisé : 0-255 → 0.0-1.0
        buffer[idx++] = pixel.b / 255.0;                 // Canal Bleu   normalisé : 0-255 → 0.0-1.0
      }
    }
    return buffer;                                       // Tableau plat ordonné : [R,G,B, R,G,B, ...] pixel par pixel
  }

  // ── Construction du DiagnosisResult depuis le label brut ─────────────────
  DiagnosisResult _buildResult(String label, double confidence,
      String imagePath, String source) {
    final parts      = label.split('___');               // "Tomato___Late_blight" → ["Tomato", "Late_blight"]
    final rawPlant   = parts[0].replaceAll('_', ' ');    // "Tomato" → "Tomato" (ou "Bell_pepper" → "Bell pepper")
    final rawDisease = parts.length > 1
        ? parts[1].replaceAll('_', ' ') : 'Inconnue';   // "Late_blight" → "Late blight" | label sans '___' → "Inconnue"
    final isHealthy  = rawDisease.toLowerCase().contains('healthy'); // "healthy" dans le label → plante saine
    final info       = _getDiseaseInfo(label);           // Récupère description, symptômes et traitements

    return DiagnosisResult(
      plantName:   rawPlant,
      diseaseName: isHealthy ? 'Plante saine' : rawDisease, // Remplace "healthy" par un texte lisible
      confidence:  confidence,                           // Score brut du modèle (ex: 0.94 = 94%)
      isHealthy:   isHealthy,
      description: info['description'] as String,
      symptoms:    List<String>.from(info['symptoms'] as List),
      treatments:  (info['treatments'] as List)
                     .map((t) => Treatment.fromJson(t)).toList(), // Convertit chaque Map en objet Treatment
      severity:    isHealthy ? 'none' : _getSeverity(confidence), // Pas de sévérité si plante saine
      imagePath:   imagePath,                            // Conserve le chemin pour affichage dans l'historique
      analyzedAt:  DateTime.now(),                       // Horodatage de l'analyse
      source:      source,                               // 'local' (TFLite) ou 'api' (serveur distant)
    );
  }

  // ── Sévérité basée sur le score de confiance ──────────────────────────────
  String _getSeverity(double c) {
    if (c > 0.85) return 'high';    // Très haute confiance → maladie bien installée
    if (c > 0.65) return 'medium';  // Confiance moyenne → maladie probable
    return 'low';                   // Faible confiance → à confirmer
  }

  // ── Base de données simplifiée de maladies ────────────────────────────────
  Map<String, dynamic> _getDiseaseInfo(String label) {
    if (label.toLowerCase().contains('healthy')) {
      return {
        'description': 'La plante est en bonne santé.',
        'symptoms': <String>[],                          // Aucun symptôme si plante saine
        'treatments': <Map<String, dynamic>>[
          {'type': 'preventive', 'title': 'Surveillance régulière',
           'description': 'Inspectez régulièrement vos plantes.'},
        ],
      };
    }
    // Réponse générique pour toutes les maladies détectées
  
    return {
      'description': 'Maladie détectée. Une intervention est recommandée.',
      'symptoms': <String>[
        'Décoloration des feuilles',                     // Symptôme visuel commun à beaucoup de maladies
        'Taches anormales',
        'Altération du tissu foliaire',
      ],
      'treatments': <Map<String, dynamic>>[
        {'type': 'biological', 'title': 'Traitement biologique',
         'description': 'Fongicide biologique à base de cuivre.'},
        {'type': 'preventive', 'title': 'Mesures préventives',
         'description': 'Supprimer les parties atteintes.'},
      ],
    };
  }

  // ── Libération des ressources ─────────────────────────────────────────────
  void dispose() {
    _interpreter?.close();                               // Libère la mémoire native allouée par TFLite
    _isLoaded = false;                                   // Remet l'état à "non chargé"
  }
}