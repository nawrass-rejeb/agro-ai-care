import 'package:flutter/material.dart';
import '../services/weather_service.dart';

class WeatherCard extends StatefulWidget {
  final String disease;
  final bool isHealthy;

  const WeatherCard({
    super.key,
    required this.disease,
    required this.isHealthy,
  });

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  WeatherData? _weather;
  WeatherRecommendation? _recommendation;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  Future<void> _loadWeather() async {
    setState(() => _isLoading = true);
    try {
      final weather = await WeatherService.instance.getCurrentWeather();
      if (weather != null) {
        final rec = WeatherService.instance.getRecommendation(
          weather: weather,
          disease: widget.disease,
          isHealthy: widget.isHealthy,
        );
        setState(() {
          _weather = weather;
          _recommendation = rec;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'GPS non disponible';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Météo non disponible';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: const [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text('Chargement météo...'),
            ],
          ),
        ),
      );
    }

    if (_error != null || _weather == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.cloud_off, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                _error ?? 'Météo non disponible',
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    final weather = _weather!;
    final rec = _recommendation!;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Titre
            Row(
              children: [
                const Icon(Icons.wb_sunny, color: Color(0xFF2E7D32)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Conditions Météo Locales',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 18),
                  onPressed: _loadWeather,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const Divider(),

            // Données météo
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _weatherItem(
                  Icons.thermostat,
                  '${weather.temperature.toStringAsFixed(0)}°C',
                  'Température',
                ),
                _weatherItem(
                  Icons.water_drop,
                  '${weather.humidity}%',
                  'Humidité',
                ),
                _weatherItem(
                  Icons.air,
                  '${weather.windSpeed.toStringAsFixed(0)} km/h',
                  'Vent',
                ),
                _weatherItem(
                  weather.willRainSoon ? Icons.umbrella : Icons.wb_sunny,
                  weather.willRainSoon ? 'Oui' : 'Non',
                  'Pluie',
                ),
              ],
            ),

            const SizedBox(height: 8),
            Text(
              weather.description.toUpperCase(),
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),

            const SizedBox(height: 12),
            const Divider(),

            // Recommandation
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: rec.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: rec.color, width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(rec.icon, color: rec.color, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rec.title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: rec.color,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rec.message,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weatherItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF2E7D32), size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}