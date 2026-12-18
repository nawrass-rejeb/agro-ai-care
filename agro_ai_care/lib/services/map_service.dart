import 'dart:convert';
import 'dart:async';                          // TimeoutException
import 'dart:io';                             // SocketException
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

class DiseaseMarker {
  final String   id;
  final String   diseaseName;
  final String   plantName;
  final double   latitude;
  final double   longitude;
  final String   severity;
  final DateTime createdAt;

  DiseaseMarker({
    required this.id,
    required this.diseaseName,
    required this.plantName,
    required this.latitude,
    required this.longitude,
    required this.severity,
    required this.createdAt,
  });

  factory DiseaseMarker.fromJson(Map<String, dynamic> json) {
    return DiseaseMarker(
      id:          json['id'].toString(),
      diseaseName: json['disease_name'] ?? '',
      plantName:   json['plant_name']   ?? '',
      latitude:    (json['latitude']    as num).toDouble(),
      longitude:   (json['longitude']   as num).toDouble(),
      severity:    json['severity']     ?? 'moderate',
      createdAt:   DateTime.parse(json['created_at']),
    );
  }

  Color get color {
    switch (severity.toLowerCase()) {
      case 'high':     return Colors.red;
      case 'moderate': return Colors.orange;
      case 'low':      return Colors.yellow.shade700;
      default:         return Colors.orange;
    }
  }
}

class MapStats {
  final int                        totalReports;
  final List<Map<String, dynamic>> topDiseases;

  MapStats({required this.totalReports, required this.topDiseases});

  factory MapStats.fromJson(Map<String, dynamic> json) { 
    return MapStats(
      totalReports: json['total_reports'] ?? 0,
      topDiseases:  List<Map<String, dynamic>>.from(json['top_diseases'] ?? []),
    );
  }
}

class MapService {
  static final MapService instance = MapService._();
  MapService._();


  static const bool   _isEmulator = bool.fromEnvironment('EMULATOR', defaultValue: true);
  static const String _host       = _isEmulator ? '' : '';
  static const String _baseUrl    = 'http://$_host:8000/map';

  static const _timeout = Duration(seconds: 5); // inchangé

  // ── Récupérer tous les signalements ──────────────────────────────────
  Future<List<DiseaseMarker>> getReports({
    String? disease,
    int     days = 30,
  }) async {
    try {
      String url = '$_baseUrl/reports?days=$days';
      if (disease != null) url += '&disease=$disease'; // Filtre optionnel par maladie

      final response = await http
          .get(Uri.parse(url))
          .timeout(_timeout);

      if (response.statusCode != 200) return [];

      final data    = json.decode(response.body); 
      final reports = data['reports'] as List;
      return reports.map((r) => DiseaseMarker.fromJson(r)).toList();
    } on SocketException {
      debugPrint('Erreur carte: serveur injoignable ($_baseUrl)');
      return [];
    } on TimeoutException {
      debugPrint('Erreur carte: timeout');
      return [];
    } catch (e) {
      debugPrint('Erreur carte: $e');
      return [];
    }
  }

  // ── Signaler une maladie ──────────────────────────────────────────────
  Future<bool> reportDisease({
    required String diseaseName,
    required String plantName,
    required double latitude,
    required double longitude,
    required String severity,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/report'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'disease_name': diseaseName,
              'plant_name':   plantName,
              'latitude':     latitude,
              'longitude':    longitude,
              'severity':     severity,
              'is_anonymous': true,
            }),
          )
          .timeout(_timeout);
      return response.statusCode == 200;
    } on SocketException {
      debugPrint('Erreur signalement: serveur injoignable');
      return false;
    } on TimeoutException {
      debugPrint('Erreur signalement: timeout');
      return false;
    } catch (e) {
      debugPrint('Erreur signalement: $e');
      return false;
    }
  }

  // ── Récupérer les maladies proches ────────────────────────────────────
  Future<List<DiseaseMarker>> getNearbyDiseases({
    required double lat,
    required double lon,
    double          radius = 100,
  }) async {
    try {
      final url = '$_baseUrl/nearby?lat=$lat&lon=$lon&radius=$radius'; 
      final response = await http
          .get(Uri.parse(url))
          .timeout(_timeout);

      if (response.statusCode != 200) return [];

      final data    = json.decode(response.body);
      final reports = data['reports'] as List;
      return reports.map((r) => DiseaseMarker.fromJson(r)).toList();
    } on SocketException {
      debugPrint('Erreur nearby: serveur injoignable');
      return [];
    } on TimeoutException {
      debugPrint('Erreur nearby: timeout');
      return [];
    } catch (e) {
      debugPrint('Erreur nearby: $e');
      return [];
    }
  }

  // ── Statistiques la maladie la plus fréquents ──────────────────────────────────────────────────────
  Future<MapStats?> getStats() async { 
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/stats'))
          .timeout(_timeout);

      if (response.statusCode != 200) return null;
      return MapStats.fromJson(json.decode(response.body));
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

  // ── Géocodage inversé — coordonnées → nom de ville ───────────────────
  Future<String> getLocationName(double lat, double lon) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?lat=$lat&lon=$lon&format=json&accept-language=fr',
      );
      final response = await http.get(url, headers: {
        'User-Agent': 'AgroAICare/1.0',
      }).timeout(_timeout);

      if (response.statusCode == 200) {
        final data    = json.decode(response.body);
        final address = data['address'] as Map<String, dynamic>? ?? {};
        final city    = address['city']
            ?? address['town']
            ?? address['village']
            ?? address['county']
            ?? '';
        final country = address['country'] ?? '';
        if (city.isNotEmpty && country.isNotEmpty) {
          return '$city, $country';
        }
        return data['display_name']?.toString().split(',').first ?? '$lat, $lon';
      }
      return '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}';
    } catch (e) {
      return '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}';
    }
  }

  // ── Position GPS actuelle ─────────────────────────────────────────────
  Future<Position?> getCurrentPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 8),
      );
    } catch (e) {
      debugPrint('Erreur GPS: $e');
      return await Geolocator.getLastKnownPosition();
    }
  }
}