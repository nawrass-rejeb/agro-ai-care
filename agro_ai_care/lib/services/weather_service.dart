import 'dart:convert';                        // Décode les réponses JSON de l'API météo
import 'package:flutter/material.dart';       // Fournit Color, IconData, Icons et debugPrint
import 'package:geolocator/geolocator.dart';  // Accès au GPS pour la position de l'agriculteur
import 'package:http/http.dart' as http;      // Client HTTP pour les requêtes OpenWeatherMap

// ══════════════════════════════════════════════════════════════
//  MODÈLES
// ══════════════════════════════════════════════════════════════

class WeatherData {
  final double temperature;   // Température actuelle en °C
  final int    humidity;      // Humidité relative en % (0-100)
  final double windSpeed;     // Vitesse du vent en km/h (converti depuis m/s)
  final String description;   // Description lisible en français (ex: "ciel dégagé")
  final bool   willRainSoon;  // Vrai si pluie prévue dans les prochaines heures

  WeatherData({
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
    required this.description,
    required this.willRainSoon,
  });
}

class WeatherRecommendation {
  final String   title;    // Titre court de la recommandation (ex: "Moment idéal pour traiter")
  final String   message;  // Explication détaillée avec les valeurs météo
  final Color    color;    // Couleur associée : vert = OK, orange = attention, rouge = danger, bleu = pluie
  final IconData icon;     // Icône représentative affiché dans l'UI
  final bool     canTreat; // Vrai si les conditions permettent d'appliquer un traitement

  WeatherRecommendation({
    required this.title,
    required this.message,
    required this.color,
    required this.icon,
    required this.canTreat,
  });
}

// ══════════════════════════════════════════════════════════════
//  SERVICE
// ══════════════════════════════════════════════════════════════

class WeatherService {
  // ── Singleton ────────────────────────────────────────────
  static final WeatherService instance = WeatherService._();
  WeatherService._();

  // ── Configuration API ────────────────────────────────────
  static const String _apiKey  = ''; // Clé OpenWeatherMap ⚠️ à stocker en variable d'environnement en prod
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5'; // Base URL OpenWeatherMap v2.5
  static const _timeout        = Duration(seconds: 6);                // Abandon si l'API ne répond pas en 6s

  // ── Récupération de la position GPS ──────────────────────
  Future<Position?> _getPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;                    // GPS désactivé dans les paramètres système

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission(); // Demande la permission à l'utilisateur
        if (permission == LocationPermission.denied) return null; // Refus → pas de météo localisée
      }
      if (permission == LocationPermission.deniedForever) return null; // Refus permanent → impossible de re-demander

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,             // Précision basse suffisante pour la météo (ville)
        timeLimit: const Duration(seconds: 8),             // Abandon GPS si trop long (réseau faible)
      );
    } catch (e) {
      debugPrint('Erreur GPS: $e');
      return null;                                         // Erreur matérielle → échec silencieux
    }
  }

  // ── Récupération de la météo actuelle ────────────────────
  Future<WeatherData?> getCurrentWeather() async {
    try {
      final position = await _getPosition();
      if (position == null) return null;                   // Sans position, impossible d'avoir la météo locale

      final lat = position.latitude;
      final lon = position.longitude;

      // ── Requête 1 : météo actuelle ────────────────────────
      final weatherUrl = Uri.parse(
        '$_baseUrl/weather?lat=$lat&lon=$lon'
        '&appid=$_apiKey&units=metric&lang=fr',            // units=metric → °C | lang=fr → description en français
      );
      final response = await http.get(weatherUrl).timeout(_timeout); // Timeout de sécurité
      if (response.statusCode != 200) return null;         // Erreur API (quota dépassé, clé invalide…)

      final data = json.decode(response.body);             // Parse le JSON de la réponse météo

      // ── Requête 2 : prévisions pluie (prochaines heures) ──
      bool willRainSoon = false;
      try {
        final forecastUrl = Uri.parse(
          '$_baseUrl/forecast?lat=$lat&lon=$lon'
          '&appid=$_apiKey&units=metric&cnt=2',            // cnt=2 → seulement les 2 prochaines tranches de 3h
        );
        final forecastResponse =
            await http.get(forecastUrl).timeout(_timeout);

        if (forecastResponse.statusCode == 200) {
          final forecastData = json.decode(forecastResponse.body);
          final forecasts    = forecastData['list'] as List; // Liste des créneaux de prévision
          for (final f in forecasts) {
            if (f['rain'] != null) { willRainSoon = true; break; }    // Champ 'rain' présent → pluie confirmée
            final id = f['weather'][0]['id'] as int;
            if (id >= 200 && id < 700) { willRainSoon = true; break; } // Codes OWM : 2xx=orage, 3xx=bruine, 5xx=pluie, 6xx=neige
          }
        }
      } catch (_) {
        // Prévision échouée → willRainSoon reste false (on continue sans l'info pluie)
      }

      return WeatherData(
        temperature:  (data['main']['temp']  as num).toDouble(),      // Température en °C
        humidity:     data['main']['humidity'] as int,                // Humidité en %
        windSpeed:    (data['wind']['speed']  as num).toDouble() * 3.6, // m/s → km/h (× 3.6)
        description:  data['weather'][0]['description'] as String,   // Ex: "légère pluie"
        willRainSoon: willRainSoon,
      );
    } catch (e) {
      debugPrint('Erreur météo: $e');
      return null;
    }
  }

  // ── Recommandation agricole selon météo + état de la plante ──
  WeatherRecommendation getRecommendation({
    required WeatherData weather,
    required String      disease,   // Nom de la maladie détectée (non utilisé ici, prévu pour extension)
    required bool        isHealthy, // Plante saine ou malade → change la logique de conseil
  }) {

    // ── Cas 1 : plante saine ────────────────────────────────
    if (isHealthy) {
      if (weather.humidity > 80) {                         // Humidité élevée → risque fongique préventif
        return WeatherRecommendation(
          title:    'Vigilance recommandée',
          message:  'Votre plante est saine mais l\'humidité élevée '
              '(${weather.humidity}%) favorise les maladies fongiques.',
          color:    Colors.orange,                         // Orange : pas urgent mais à surveiller
          icon:     Icons.warning_amber,
          canTreat: false,                                 // Pas de traitement curatif si plante saine
        );
      }
      return WeatherRecommendation(                        // Plante saine + météo OK → tout va bien
        title:    'Conditions favorables',
        message:  'Votre plante est saine et les conditions météo sont bonnes.',
        color:    Colors.green,
        icon:     Icons.check_circle,
        canTreat: true,                                    // Peut appliquer un traitement préventif si souhaité
      );
    }

    // ── Cas 2 : plante malade, évaluation des conditions ───
    if (weather.willRainSoon) {                            // Pluie imminente → lavera le traitement
      return WeatherRecommendation(
        title:    'Reporter le traitement',
        message:  'De la pluie est prévue. Le traitement sera inefficace.',
        color:    Colors.blue,                             // Bleu : information neutre (pas de danger, juste attendre)
        icon:     Icons.water_drop,
        canTreat: false,
      );
    }

    if (weather.windSpeed > 20) {                          // Vent > 20 km/h → disperserait le produit
      return WeatherRecommendation(
        title:    'Vent trop fort',
        message:  'Le vent (${weather.windSpeed.toStringAsFixed(0)} km/h) '
            'disperserait le traitement.',
        color:    Colors.orange,
        icon:     Icons.air,
        canTreat: false,
      );
    }

    if (weather.temperature > 32) {                        // Forte chaleur → brûle les feuilles traitées
      return WeatherRecommendation(
        title:    'Chaleur excessive',
        message:  'Traitez le soir après 18h ou tôt le matin.',
        color:    Colors.red,
        icon:     Icons.thermostat,
        canTreat: false,                                   // Pas maintenant, mais possible à un autre moment
      );
    }

    if (weather.humidity > 85) {                           // Humidité très élevée → propagation accélérée
      return WeatherRecommendation(
        title:    'Humidité critique',
        message:  'Conditions favorables à la propagation de maladies.',
        color:    Colors.red,
        icon:     Icons.emergency,
        canTreat: false,                                   // Traitement peu efficace par forte humidité
      );
    }

    // ── Cas 3 : toutes conditions réunies → traiter maintenant
    return WeatherRecommendation(
      title:    'Moment idéal pour traiter',
      message:  'Conditions parfaites ! Temp. '
          '${weather.temperature.toStringAsFixed(0)}°C, '
          'humidité ${weather.humidity}%. Traitez maintenant !',
      color:    Colors.green,
      icon:     Icons.check_circle,
      canTreat: true,                                      // Feu vert : toutes les conditions sont optimales
    );
  }
}