import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/map_service.dart';

class DiseaseMapScreen extends StatefulWidget {
  const DiseaseMapScreen({super.key});

  @override
  State<DiseaseMapScreen> createState() => _DiseaseMapScreenState();
}

class _DiseaseMapScreenState extends State<DiseaseMapScreen> {
  final MapController _mapController = MapController();

  List<DiseaseMarker> _markers   = [];
  MapStats?           _stats;
  bool                _isLoading = true;
  bool                _hasError  = false; // ← empêche le spinner infini
  String?             _selectedDisease;
  int                 _selectedDays = 30;

  final List<String> _diseases = [
    'Toutes', 'Bacterial spot', 'Early blight', 'Late blight',
    'Leaf mold', 'Septoria leaf spot', 'Spider mites', 'Target spot',
    'Yellow leaf curl virus', 'Mosaic virus', 'Healthy',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _isLoading = true; _hasError = false; });
    try {
      final markers = await MapService.instance.getReports(
        disease: _selectedDisease,
        days:    _selectedDays,
      );
      final stats = await MapService.instance.getStats();
      setState(() {
        _markers   = markers;
        _stats     = stats;
        _isLoading = false;
        _hasError  = markers.isEmpty && stats == null; // serveur injoignable
      });
    } catch (e) {
      setState(() { _isLoading = false; _hasError = true; });
    }
  }

  Future<void> _goToMyLocation() async {
    final position = await MapService.instance.getCurrentPosition();
    if (!mounted) return;
    if (position != null) {
      _mapController.move(
        LatLng(position.latitude, position.longitude),
        8.0,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('GPS non disponible')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Carte des Maladies',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF2E7D32),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon:      const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          if (_stats != null) _buildStatsBar(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: Color(0xFF2E7D32)),
                        SizedBox(height: 12),
                        Text('Chargement de la carte...'),
                      ],
                    ),
                  )
                : _hasError
                    ? _buildError()   // ← affiche erreur au lieu de rester vide
                    : _buildMap(),
          ),
          if (!_hasError) _buildLegend(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF2E7D32),
        onPressed:       _goToMyLocation,
        child: const Icon(Icons.my_location, color: Colors.white),
      ),
    );
  }

  // ── Écran d'erreur (serveur injoignable / timeout) ────────
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded,
                size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'Impossible de charger la carte',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Vérifiez que le serveur est démarré\n'
              'et que vous êtes sur le même réseau Wi-Fi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon:  const Icon(Icons.refresh),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color:   const Color(0xFFE8F5E9),
      child: Row(children: [
        const Icon(Icons.filter_list, color: Color(0xFF2E7D32), size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButton<String>(
            value:      _selectedDisease ?? 'Toutes',
            isExpanded: true,
            underline:  const SizedBox(),
            items: _diseases.map((d) => DropdownMenuItem(
              value: d,
              child: Text(d, style: const TextStyle(fontSize: 12)),
            )).toList(),
            onChanged: (val) {
              setState(() {
                _selectedDisease = val == 'Toutes' ? null : val;
              });
              _loadData();
            },
          ),
        ),
        const SizedBox(width: 8),
        DropdownButton<int>(
          value:     _selectedDays,
          underline: const SizedBox(),
          items: [7, 30, 90].map((d) => DropdownMenuItem(
            value: d,
            child: Text('$d j', style: const TextStyle(fontSize: 12)),
          )).toList(),
          onChanged: (val) {
            setState(() => _selectedDays = val!);
            _loadData();
          },
        ),
      ]),
    );
  }

  Widget _buildStatsBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color:   const Color(0xFF2E7D32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${_markers.length} signalements affichés',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
          Text(
            'Total mondial : ${_stats!.totalReports}',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    return FlutterMap(
      mapController: _mapController,
      options: const MapOptions(
        initialCenter: LatLng(33.0, 9.0),
        initialZoom:   3.0,
        minZoom:       2.0,
        maxZoom:       18.0,
      ),
      children: [
        TileLayer(
          urlTemplate:          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.agro_ai_care',
        ),
        MarkerLayer(
          markers: _markers.map((marker) {
            return Marker(
              point:  LatLng(marker.latitude, marker.longitude),
              width:  36,
              height: 36,
              child: GestureDetector(
                onTap: () => _showMarkerDetails(marker),
                child: Container(
                  decoration: BoxDecoration(
                    color:  marker.color,
                    shape:  BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color:       marker.color.withValues(alpha: 0.5),
                        blurRadius:  6,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.eco, color: Colors.white, size: 18),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildLegend() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color:   Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _legendItem(Colors.red,             'Sévère'),
          _legendItem(Colors.orange,          'Modéré'),
          _legendItem(Colors.yellow.shade700, 'Faible'),
          Text(
            '${_markers.length} cas',
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
          ),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(children: [
      Container(
        width: 14, height: 14,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 11)),
    ]);
  }

  // ── Détails du marqueur avec géocodage inversé ──────────────────────
  void _showMarkerDetails(DiseaseMarker marker) async {
    // Affiche d'abord les coordonnées, puis met à jour avec le nom
    String locationName =
        '${marker.latitude.toStringAsFixed(4)}, ${marker.longitude.toStringAsFixed(4)}';

    // Ouvre le bottom sheet immédiatement
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _MarkerDetailSheet(
        marker:       marker,
        locationName: locationName,
      ),
    );

    // Charge le nom de la ville en arrière-plan
    final name = await MapService.instance
        .getLocationName(marker.latitude, marker.longitude);

    // Met à jour si le bottom sheet est encore ouvert
    if (mounted && Navigator.canPop(context)) {
      Navigator.pop(context);
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (_) => _MarkerDetailSheet(
          marker:       marker,
          locationName: name,
        ),
      );
    }
  }
}

// ── Marker Detail Sheet ────────────────────────────────────────────────────
class _MarkerDetailSheet extends StatelessWidget {
  final DiseaseMarker marker;
  final String        locationName;

  const _MarkerDetailSheet({
    required this.marker,
    required this.locationName,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color:        marker.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.eco, color: marker.color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(marker.diseaseName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(marker.plantName,
                      style: TextStyle(color: Colors.grey.shade600)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 16),
          _detailRow(Icons.warning_amber,   'Sévérité',   marker.severity),
          _detailRow(Icons.location_on,     'Localisation', locationName),
          _detailRow(Icons.calendar_today,  'Détecté le',
              '${marker.createdAt.day}/${marker.createdAt.month}/${marker.createdAt.year}'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color:        const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(children: [
              Icon(Icons.security, color: Color(0xFF2E7D32), size: 16),
              SizedBox(width: 8),
              Text('Position anonyme — Données privées protégées',
                  style: TextStyle(fontSize: 11, color: Color(0xFF2E7D32))),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Icon(icon, size: 16, color: const Color(0xFF2E7D32)),
        const SizedBox(width: 8),
        Text('$label : ',
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13)),
        Expanded(child: Text(value,
            style: const TextStyle(fontSize: 13))),
      ]),
    );
  }
}