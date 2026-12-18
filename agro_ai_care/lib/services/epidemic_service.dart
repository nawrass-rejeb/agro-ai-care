import 'dart:convert';
import 'dart:async';                           // TimeoutException
import 'dart:io';                              // SocketException
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

// ══════════════════════════════════════════════════════════════
//  MODÈLES
// ══════════════════════════════════════════════════════════════

class EpidemicAlert {
  // ── Données d'une alerte épidémique ───────────────────────
  final int      id;           // Identifiant unique de l'alerte sur le serveur
  final String   diseaseName;  // Nom de la maladie concernée (ex: "Mildiou")
  final String   plantName;    // Plante affectée (ex: "Tomate")
  final double   latitude;     // Coordonnée GPS du centre de l'alerte
  final double   longitude;    // Coordonnée GPS du centre de l'alerte
  final double   radiusKm;     // Rayon de la zone d'alerte en kilomètres
  final int      casesCount;   // Nombre de cas déclarés dans la zone
  final bool     isActive;     // Faux si l'épidémie est considérée comme terminée
  final DateTime createdAt;    // Date de création de l'alerte

  EpidemicAlert({
    required this.id,
    required this.diseaseName,
    required this.plantName,
    required this.latitude,
    required this.longitude,
    required this.radiusKm,
    required this.casesCount,
    required this.isActive,
    required this.createdAt,
  });

  // ── Désérialisation JSON → objet Dart ─────────────────────
  factory EpidemicAlert.fromJson(Map<String, dynamic> json) {
    return EpidemicAlert(
      id:          json['id'] as int,
      diseaseName: json['disease_name'] ?? '',
      plantName:   json['plant_name'] ?? '',
      latitude:    (json['latitude'] as num).toDouble(),   // num → double (accepte int ou double côté JSON)
      longitude:   (json['longitude'] as num).toDouble(),
      radiusKm:    (json['radius_km'] as num).toDouble(),
      casesCount:  json['cases_count'] as int,
      isActive:    json['is_active'] as bool,
      createdAt:   DateTime.parse(json['created_at']),     // String ISO 8601 → DateTime
    );
  }

  // ── Getters calculés pour l'UI ────────────────────────────
  Color get severityColor {                                // Couleur du marqueur sur la carte
    if (casesCount >= 10) return const Color(0xFFD32F2F); // Rouge foncé : épidémie critique (10+ cas)
    if (casesCount >= 5)  return const Color(0xFFEF6C00); // Orange foncé : niveau élevé (5-9 cas)
    return const Color(0xFFF57F17);                        // Orange clair : niveau modéré (1-4 cas)
  }

  String get severityLabel {                               // Badge texte affiché sur la carte ou en liste
    if (casesCount >= 10) return '🔴 Critique';
    if (casesCount >= 5)  return '🟠 Élevé';
    return '🟡 Modéré';
  }
}

class EpidemicCheckResult {
  // ── Résultat de la vérification après une analyse ─────────
  final bool   epidemicDetected; // Vrai si une épidémie est confirmée dans la zone
  final String message;          // Message lisible à afficher à l'agriculteur
  final int?   alertId;          // ID de l'alerte créée ou mise à jour (null si pas d'épidémie)
  final String disease;          // Nom de la maladie vérifiée
  final int    casesCount;       // Nombre total de cas dans la zone après ce signalement
  final bool   isNewAlert;       // Vrai si c'est la première alerte pour cette maladie dans la zone

  EpidemicCheckResult({
    required this.epidemicDetected,
    required this.message,
    this.alertId,
    required this.disease,
    required this.casesCount,
    required this.isNewAlert,
  });

  factory EpidemicCheckResult.fromJson(Map<String, dynamic> json) {
    return EpidemicCheckResult(
      epidemicDetected: json['epidemic_detected'] as bool,
      message:          json['message'] ?? '',
      alertId:          json['alert_id'] as int?,          // Nullable : null si aucune alerte déclenchée
      disease:          json['disease'] ?? '',
      casesCount:       json['cases_count'] ?? 0,          // Valeur par défaut 0 si champ absent
      isNewAlert:       json['is_new_alert'] ?? false,     // false par défaut si champ absent
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  SERVICE
// ══════════════════════════════════════════════════════════════

class EpidemicService {
  // ── Singleton ────────────────────────────────────────────
  static final EpidemicService instance = EpidemicService._();
  EpidemicService._();

  // ── URL : émulateur (10.0.2.2) ou vrai téléphone (IP locale)
  // Lance avec : flutter run --dart-define=EMULATOR=true   → émulateur
  //              flutter run --dart-define=EMULATOR=false  → vrai téléphone
  // ⚠️ Remplace 192.168.1.100 par l'IP de ton PC sur le Wi-Fi
  static const bool   _isEmulator = bool.fromEnvironment('EMULATOR', defaultValue: true);
  static const String _host       = _isEmulator ? '' : '';
  static const String _baseUrl    = 'http://$_host:8000/epidemic';

  // ── Timeouts ─────────────────────────────────────────────
  static const _gpsTimeout  = Duration(seconds: 5);  // GPS max 5s avant abandon
  static const _httpTimeout = Duration(seconds: 10); // HTTP max 10s avant abandon

  // ── Récupération de la position GPS ──────────────────────
  Future<Position?> _getPosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;                    // GPS désactivé dans les paramètres → abandon

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission(); // Demande la permission si pas encore accordée
        if (permission == LocationPermission.denied) return null; // Refus → pas de GPS
      }
      if (permission == LocationPermission.deniedForever) return null; // Refus permanent → impossible de re-demander

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,             // Précision faible suffisante (rayon de km, pas de mètres)
      ).timeout(_gpsTimeout, onTimeout: () {               // ← timeout GPS : n'attend plus indéfiniment
        debugPrint('GPS epidemic: timeout');
        throw TimeoutException('GPS timeout');
      });
    } catch (e) {
      debugPrint('Erreur GPS epidemic: $e');
      return null;                                         // Erreur matérielle ou permission → échec silencieux
    }
  }

  // ── Vérifier épidémie après une analyse ──────────────────
  Future<EpidemicCheckResult?> checkEpidemic({
    required String diseaseName,             // Maladie détectée par l'IA
    required String plantName,              // Plante affectée
    String severity = 'moderate',           // Sévérité (légère/modérée/grave) avec valeur par défaut
  }) async {
    try {
      final position = await _getPosition();
      if (position == null) return null;                   // Sans GPS, impossible de géolocaliser le cas

      final response = await http.post( //envoyer les donnes a serveur
        Uri.parse('$_baseUrl/check'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'disease_name': diseaseName,                     // Maladie à vérifier dans la zone
          'plant_name':   plantName,
          'latitude':     position.latitude,               // Position de l'agriculteur → définit la zone de recherche
          'longitude':    position.longitude,
          'severity':     severity,                        // Pondère le seuil de déclenchement d'alerte
        }),
      ).timeout(_httpTimeout);                             // ← timeout HTTP : n'attend plus indéfiniment

      if (response.statusCode == 200) { //lire et reponse
        return EpidemicCheckResult.fromJson(
            json.decode(response.body));                   // Désérialise le résultat de la vérification
      }
      return null;                                         // Erreur HTTP → échec silencieux
    } on SocketException {
      debugPrint('Erreur check epidemic: serveur injoignable');
      return null;
    } on TimeoutException {
      debugPrint('Erreur check epidemic: timeout');
      return null;
    } catch (e) {
      debugPrint('Erreur check epidemic: $e');
      return null;
    }
  }

  // ── Récupérer les alertes actives autour de l'utilisateur ─
  Future<List<EpidemicAlert>> getActiveAlerts({
    double radius = 200.0,                               // Rayon de recherche en km (200km par défaut)
  }) async {
    try {
      final position = await _getPosition();
      String url = '$_baseUrl/active?radius=$radius';    // URL de base avec le rayon

      if (position != null) {
        url += '&lat=${position.latitude}&lon=${position.longitude}'; // Ajoute les coords si GPS disponible
      }                                                  // Sans GPS → le serveur retourne les alertes globales

      final response = await http.get(Uri.parse(url)) //envoyer la requete et repond
          .timeout(_httpTimeout);                        // ← timeout HTTP : n'attend plus indéfiniment
      if (response.statusCode == 200) {
        final data   = json.decode(response.body);
        final alerts = data['alerts'] as List;           // Extrait le tableau d'alertes du JSON
        return alerts
            .map((a) => EpidemicAlert.fromJson(a))       // Convertit chaque Map en EpidemicAlert
            .toList();
      }
      return [];                                         // Erreur HTTP → liste vide (pas d'exception)
    } on SocketException {
      debugPrint('Erreur get alerts: serveur injoignable ($_baseUrl)');
      return [];
    } on TimeoutException {
      debugPrint('Erreur get alerts: timeout');
      return [];
    } catch (e) {
      debugPrint('Erreur get alerts: $e');
      return [];
    }
  }

  // ── Statistiques globales des épidémies ──────────────────
  Future<Map<String, dynamic>?> getStats() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/stats'))
          .timeout(_httpTimeout);                          // ← timeout HTTP : n'attend plus indéfiniment
      if (response.statusCode == 200) {
        return json.decode(response.body);                // Retourne la Map brute (structure variable selon le serveur)
      }
      return null;
    } on SocketException {
      debugPrint('Erreur stats epidemic: serveur injoignable');
      return null;
    } on TimeoutException {
      debugPrint('Erreur stats epidemic: timeout');
      return null;
    } catch (e) {
      debugPrint('Erreur stats epidemic: $e');
      return null;
    }
  }
}