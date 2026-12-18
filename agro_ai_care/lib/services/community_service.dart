import 'dart:convert';                        // Encode/décode les données JSON pour les requêtes HTTP
import 'dart:async';                          // TimeoutException
import 'dart:io';                             // SocketException
import 'package:flutter/material.dart';       // Fournit Color et debugPrint
import 'package:http/http.dart' as http;      // Client HTTP léger pour les appels REST

// ══════════════════════════════════════════════════════════════
//  MODÈLES
// ══════════════════════════════════════════════════════════════

class CommunityDiagnosis {
  // ── Données brutes du serveur ──────────────────────────────
  final int      id;               // Identifiant unique du diagnostic en base serveur
  final String   plantName;        // Nom de la plante analysée
  final String   diseaseName;      // Nom de la maladie détectée par l'IA
  final double   aiConfidence;     // Confiance de l'IA en % (ex: 0.87 = 87%)
  final int      totalVotes;       // Nombre total de votes reçus de la communauté
  final int      confirmVotes;     // Votes qui confirment le diagnostic de l'IA
  final int      rejectVotes;      // Votes qui contestent le diagnostic de l'IA
  final double   finalConfidence;  // Confiance finale combinée (IA + votes communauté)
  final String   status;           // État : 'pending', 'confirmed', ou 'corrected'
  final DateTime createdAt;        // Date de soumission du diagnostic

  CommunityDiagnosis({
    required this.id,
    required this.plantName,
    required this.diseaseName,
    required this.aiConfidence,
    required this.totalVotes,
    required this.confirmVotes,
    required this.rejectVotes,
    required this.finalConfidence,
    required this.status,
    required this.createdAt,
  });

  // ── Désérialisation JSON → objet Dart ─────────────────────
  factory CommunityDiagnosis.fromJson(Map<String, dynamic> json) {
    return CommunityDiagnosis(
      id:              json['id'] as int,
      plantName:       json['plant_name'] ?? '',               // Valeur par défaut si champ absent
      diseaseName:     json['disease_name'] ?? '',
      aiConfidence:    (json['ai_confidence'] as num).toDouble(), // num → double (accepte int ou double côté JSON)
      totalVotes:      json['total_votes'] as int,
      confirmVotes:    json['confirm_votes'] as int,
      rejectVotes:     json['reject_votes'] as int,
      finalConfidence: (json['final_confidence'] as num).toDouble(),
      status:          json['status'] ?? 'pending',            // 'pending' par défaut si absent
      createdAt:       DateTime.parse(json['created_at']),     // String ISO 8601 → DateTime
    );
  }

  // ── Getters calculés  ─────────────────────
  double get confirmRate =>
      totalVotes > 0 ? confirmVotes / totalVotes * 100 : 0;   // % de votes positifs (évite la division par 0)

  Color get statusColor {                                       // Couleur associée à chaque statut pour l'UI
    switch (status) {
      case 'confirmed': return const Color(0xFF2E7D32);        // Vert foncé : diagnostic validé
      case 'corrected': return const Color(0xFFEF6C00);        // Orange     : diagnostic corrigé par la communauté
      default:          return const Color(0xFF1565C0);        // Bleu       : en attente de votes
    }
  }

  String get statusLabel {                                      // Texte lisible avec emoji pour l'UI
    switch (status) {
      case 'confirmed': return '✅ Confirmé';
      case 'corrected': return '🔄 Corrigé';
      default:          return '⏳ En attente';
    }
  }
}

class CommunityStats {
  final int    totalDiagnoses; // Nombre total de diagnostics soumis à la communauté
  final int    confirmed;      // Diagnostics validés par la communauté
  final int    corrected;      // Diagnostics corrigés par la communauté
  final int    pending;        // Diagnostics en attente de votes
  final int    totalVotes;     // Nombre total de votes exprimés (toutes questions confondues)
  final double aiAccuracy;     // Précision globale de l'IA calculée par le serveur (%)

  CommunityStats({
    required this.totalDiagnoses,
    required this.confirmed,
    required this.corrected,
    required this.pending,
    required this.totalVotes,
    required this.aiAccuracy,
  });

  factory CommunityStats.fromJson(Map<String, dynamic> json) {
    return CommunityStats(
      totalDiagnoses: json['total_diagnoses'] as int,
      confirmed:      json['confirmed'] as int,
      corrected:      json['corrected'] as int,
      pending:        json['pending'] as int,
      totalVotes:     json['total_votes'] as int,
      aiAccuracy:     (json['ai_accuracy'] as num).toDouble(),  // Précision en float (ex: 0.923 = 92.3%)
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  SERVICE
// ══════════════════════════════════════════════════════════════

class CommunityService {
  // ── Singleton ────────────────────────────────────────────
  static final CommunityService instance = CommunityService._(); // Instance unique nommée 'instance' (pas de factory)
  CommunityService._();                                          // Constructeur privé

  
  static const bool   _isEmulator = bool.fromEnvironment('EMULATOR', defaultValue: true);
  static const String _host       = _isEmulator ? '' : '';
  static const String _baseUrl    = '';

  // ── Timeout HTTP ─────────────────────────────────────────
  static const _httpTimeout = Duration(seconds: 10); // max 10s avant abandon

  // ── Soumettre un diagnostic à la communauté ──────────────
  Future<int?> submitDiagnosis({
    required String plantName,
    required String diseaseName,
    required double aiConfidence,
    int?            userId,           // Optionnel : null = soumission anonyme
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/submit'),
        headers: {'Content-Type': 'application/json'},           // Indique au serveur qu'on envoie du JSON
        body: json.encode({
          'plant_name':    plantName,
          'disease_name':  diseaseName,
          'ai_confidence': aiConfidence,
          'user_id':       userId,                               // null accepté → soumission anonyme possible
        }),
      ).timeout(_httpTimeout);                                   // ← timeout : n'attend plus indéfiniment
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['id'] as int;                                // Retourne l'ID serveur du diagnostic créé
      }
      return null;                                               // Échec HTTP → retour silencieux
    } on SocketException {
      debugPrint('Erreur submit: serveur injoignable ($_baseUrl)');
      return null;
    } on TimeoutException {
      debugPrint('Erreur submit: timeout');
      return null;
    } catch (e) {
      debugPrint('Erreur submit: $e');                           // Log sans crasher l'app
      return null;
    }
  }

  // ── Voter pour ou contre un diagnostic ──────────────────
  Future<Map<String, dynamic>?> vote({
    required int  diagnosisId,        // ID du diagnostic à évaluer
    required bool confirms,           // true = je confirme l'IA | false = je la conteste
    String?       suggestedDisease,   // Si contesté : nom de la vraie maladie selon l'utilisateur
    int?          userId,             // Optionnel : null = vote anonyme
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/vote'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({ //  Données envoyées au serveur pour enregistrer le vote
          'diagnosis_id':      diagnosisId,
          'confirms':          confirms,
          'suggested_disease': suggestedDisease,                 // null si vote de confirmation simple
          'user_id':           userId,
        }),
      ).timeout(_httpTimeout);                                   // ← timeout : n'attend plus indéfiniment
      if (response.statusCode == 200) {
        return json.decode(response.body);                       // Retourne le résultat mis à jour (nouveaux scores, statut)
      }
      return null;
    } on SocketException {
      debugPrint('Erreur vote: serveur injoignable');
      return null;
    } on TimeoutException {
      debugPrint('Erreur vote: timeout');
      return null;
    } catch (e) {
      debugPrint('Erreur vote: $e');
      return null;
    }
  }

  // users voir les diagnostics en attente de votes 
  Future<List<CommunityDiagnosis>> getPendingDiagnoses() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/pending'),                          // GET sans body : filtre côté serveur
      ).timeout(_httpTimeout);                                   // ← timeout : n'attend plus indéfiniment
      if (response.statusCode == 200) {
        final data      = json.decode(response.body);
        final diagnoses = data['diagnoses'] as List;            // Extrait le tableau JSON
        return diagnoses
            .map((d) => CommunityDiagnosis.fromJson(d))         // Convertit chaque Map en objet Dart
            .toList();
      }
      return [];                                                 // Échec → liste vide (pas d'exception)
    } on SocketException {
      debugPrint('Erreur pending: serveur injoignable ($_baseUrl)');
      return [];
    } on TimeoutException {
      debugPrint('Erreur pending: timeout');
      return [];
    } catch (e) {
      debugPrint('Erreur pending: $e');
      return [];
    }
  }

  // ── Récupérer les statistiques globales ──────────────────
  Future<CommunityStats?> getStats() async {
    try {
      final response =
          await http.get(Uri.parse('$_baseUrl/stats'))           // Endpoint de statistiques agrégées
              .timeout(_httpTimeout);                            // ← timeout : n'attend plus indéfiniment
      if (response.statusCode == 200) {
        return CommunityStats.fromJson(json.decode(response.body)); // Désérialise directement en objet stats
      }
      return null;                                               // Échec → null (pas d'exception)
    } on SocketException {
      debugPrint('Erreur stats: serveur injoignable');
      return null;
    } on TimeoutException {
      debugPrint('Erreur stats: timeout');
      return null;
    } catch (e) {
      debugPrint('Erreur stats: $e');
      return null;
    }
  }
}