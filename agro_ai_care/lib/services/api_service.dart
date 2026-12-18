import 'package:dio/dio.dart';                       // Client HTTP avancé : gère multipart, timeouts, intercepteurs
import 'package:connectivity_plus/connectivity_plus.dart'; // Détecte l'état de la connexion réseau de l'appareil
import '../models/models.dart';                      // Modèle DiagnosisResult : structure le résultat de l'analyse

class ApiService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  static final ApiService _instance = ApiService._internal(); // Instance unique créée une seule fois
  factory ApiService() => _instance;                          // Toujours retourne la même instance
  ApiService._internal();                                     // Constructeur privé → empêche new ApiService()

  static const bool   _isEmulator = bool.fromEnvironment('EMULATOR', defaultValue: true);
  static const String baseUrl     = _isEmulator
    ? ''
    : '';// URL de base de l'API (à remplacer en prod)

  late final Dio _dio;                               // Client HTTP Dio, initialisé dans init() et non dans le constructeur

  // ── Initialisation ─────────────────────────────────────────────────────────
  void init() {
    _dio = Dio(BaseOptions(
      baseUrl:        baseUrl,                       // Préfixe automatique pour tous les appels (ex: '/analyze' → URL complète)
      connectTimeout: const Duration(seconds: 30),  // Abandon si le serveur ne répond pas en 30s
      receiveTimeout: const Duration(seconds: 60),  // Abandon si la réponse met plus de 60s (images lourdes)
      headers:        {'Accept': 'application/json'}, // Indique au serveur qu'on attend du JSON en retour
    ));
    _dio.interceptors.add(LogInterceptor(responseBody: false)); // Logue les requêtes/réponses en console (sans le body pour éviter les données sensibles)
  }

  // ── Vérification de la connexion réseau ────────────────────────────────────
  Future<bool> isConnected() async {
    // checkConnectivity() retourne une List<ConnectivityResult> (wifi, mobile, none…)
    final results = await Connectivity().checkConnectivity();
    return !results.contains(ConnectivityResult.none); // Connecté si au moins un réseau actif (wifi ou mobile)
  }

  // ── Analyse d'image via l'API ───────────────────────────────────────────────
  Future<DiagnosisResult?> analyzeImageApi(String imagePath) async {
    try {
      if (!await isConnected()) return null;         // Vérifie la connexion avant tout appel réseau

      final formData = FormData.fromMap({
        'image': await MultipartFile.fromFile(
            imagePath, filename: 'plant.jpg'),       // Prépare l'image en multipart/form-data pour l'upload
      });

      final response = await _dio.post('/analyze', data: formData); // Envoie l'image au endpoint /analyze

      if (response.statusCode == 200) {             // Succès HTTP : le serveur a analysé l'image
        final data         = Map<String, dynamic>.from(response.data); // Convertit la réponse JSON en Map Dart
        data['image_path'] = imagePath;             // Ajoute le chemin local de l'image (non fourni par le serveur)
        data['source']     = 'api';                 // Marque l'origine du résultat pour traçabilité
        return DiagnosisResult.fromJson(data);      // Désérialise la Map en objet DiagnosisResult
      }
      return null;                                  // Statut HTTP inattendu (4xx, 5xx) → échec silencieux
    } on DioException {
      return null;                                  // Erreur réseau (timeout, pas de réponse…) → échec silencieux
    }
  }

  // ── Vérification de la disponibilité du serveur ────────────────────────────
  Future<bool> isApiAvailable() async {
    try {
      if (!await isConnected()) return false;       // Inutile de contacter le serveur sans réseau
      final response = await _dio.get('/health');   // Appel au endpoint de santé (health check standard)
      return response.statusCode == 200;            // Serveur disponible si réponse 200 OK
    } catch (_) {
      return false;                                 // N'importe quelle erreur → serveur considéré indisponible
    }
  }
}