import 'package:flutter/material.dart';
import '../../services/epidemic_service.dart';
import '../../utils/app_theme.dart';

class EpidemicScreen extends StatefulWidget {
  const EpidemicScreen({super.key});

  @override
  State<EpidemicScreen> createState() => _EpidemicScreenState();
}

class _EpidemicScreenState extends State<EpidemicScreen> {
  List<EpidemicAlert>    _alerts    = [];
  Map<String, dynamic>?  _stats;
  bool                   _isLoading = true;
  bool                   _hasError  = false; // ← empêche le spinner infini

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _isLoading = true; _hasError = false; });
    try {
      final alerts = await EpidemicService.instance.getActiveAlerts();
      final stats  = await EpidemicService.instance.getStats();
      setState(() {
        _alerts    = alerts;
        _stats     = stats;
        _isLoading = false;
        _hasError  = alerts.isEmpty && stats == null; // serveur injoignable
      });
    } catch (e) {
      setState(() { _isLoading = false; _hasError = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '🚨 Alertes Épidémies',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppTheme.errorRed,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon:      const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                  color: AppTheme.errorRed))
          : _hasError
              ? _buildError()   // ← affiche une erreur au lieu de rester vide
              : RefreshIndicator(
                  onRefresh: _loadData,
                  color:     AppTheme.errorRed,
                  child: SingleChildScrollView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        // Bannière d'info
                        _buildInfoBanner(),
                        const SizedBox(height: 16),

                        // Statistiques
                        if (_stats != null) _buildStatsRow(),
                        const SizedBox(height: 20),

                        // Alertes actives
                        Row(children: [
                          const Icon(Icons.warning_rounded,
                              color: AppTheme.errorRed, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Alertes actives dans votre région',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ]),
                        const SizedBox(height: 12),

                        _alerts.isEmpty
                            ? _buildNoAlerts()
                            : Column(
                                children: _alerts
                                    .map((a) => _AlertCard(alert: a))
                                    .toList(),
                              ),
                      ],
                    ),
                  ),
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
              'Impossible de charger les alertes',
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
                backgroundColor: AppTheme.errorRed,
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

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        AppTheme.errorRed.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppTheme.errorRed.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline,
              color: AppTheme.errorRed, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Système d\'alerte épidémique',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color:      AppTheme.errorRed,
                      fontSize:   13),
                ),
                const SizedBox(height: 4),
                Text(
                  'Quand 3 agriculteurs ou plus détectent la même '
                  'maladie dans un rayon de 100 km, une alerte '
                  'épidémique est automatiquement déclenchée '
                  'et tous les agriculteurs de la région '
                  'sont notifiés immédiatement.',
                  style: const TextStyle(
                      fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    final totalActive = _stats!['total_active_alerts'] ?? 0;
    final totalAll    = _stats!['total_alerts'] ?? 0;
    final topDiseases =
        (_stats!['top_diseases'] as List?)?.take(3).toList() ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          _statItem('$totalActive', 'Alertes\nactives',
              AppTheme.errorRed,     Icons.warning_rounded),
          const SizedBox(width: 12),
          _statItem('$totalAll', 'Total\nalertes',
              AppTheme.warningOrange, Icons.history),
          const SizedBox(width: 12),
          _statItem('${_alerts.length}', 'Dans votre\nrégion',
              AppTheme.primaryGreen,  Icons.location_on),
        ]),
        if (topDiseases.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Maladies les plus fréquentes',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          ...topDiseases.map((d) => _diseaseItem(
              d['disease'] ?? '', d['cases'] ?? 0)),
        ],
      ],
    );
  }

  Widget _statItem(
      String value, String label, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color:        color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize:   20,
                  color:      color)),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10, color: Colors.grey.shade600)),
        ]),
      ),
    );
  }

  Widget _diseaseItem(String disease, int cases) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        const Icon(Icons.local_hospital_outlined,
            color: AppTheme.errorRed, size: 14),
        const SizedBox(width: 8),
        Expanded(
            child: Text(disease,
                style: const TextStyle(fontSize: 12))),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color:        AppTheme.errorRed.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('$cases cas',
              style: const TextStyle(
                  color:      AppTheme.errorRed,
                  fontSize:   11,
                  fontWeight: FontWeight.bold)),
        ),
      ]),
    );
  }

  Widget _buildNoAlerts() {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(Icons.check_circle_outline,
              size: 64, color: AppTheme.successGreen),
          const SizedBox(height: 16),
          const Text(
            'Aucune épidémie dans votre région',
            style: TextStyle(
                fontSize:   18,
                fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Vos cultures ne sont pas menacées\n'
            'par une épidémie dans un rayon de 200 km.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

// ── Carte d'alerte ─────────────────────────────────────────────────────────
class _AlertCard extends StatelessWidget {
  final EpidemicAlert alert;
  const _AlertCard({required this.alert});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color:        Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: alert.severityColor.withValues(alpha: 0.4),
            width: 1.5),
        boxShadow: [
          BoxShadow(
              color:      Colors.black.withValues(alpha: 0.05),
              blurRadius: 8)
        ],
      ),
      child: Column(children: [
        // Header
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: alert.severityColor.withValues(alpha: 0.1),
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16)),
          ),
          child: Row(children: [
            Icon(Icons.warning_rounded,
                color: alert.severityColor, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '🚨 ALERTE ÉPIDÉMIE',
                style: TextStyle(
                    color:      alert.severityColor,
                    fontWeight: FontWeight.bold,
                    fontSize:   13),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color:        alert.severityColor
                    .withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                alert.severityLabel,
                style: TextStyle(
                    color:      alert.severityColor,
                    fontSize:   11,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ]),
        ),

        // Body
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: alert.severityColor
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.local_hospital,
                      color: alert.severityColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(alert.diseaseName,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize:   16)),
                      Text(alert.plantName,
                          style: TextStyle(
                              color:    Colors.grey.shade600,
                              fontSize: 13)),
                    ],
                  ),
                ),
              ]),

              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 10),

              // Infos épidémie
              _infoRow(Icons.people_outline,
                  'Cas détectés',
                  '${alert.casesCount} agriculteurs touchés',
                  alert.severityColor),
              const SizedBox(height: 8),
              _infoRow(Icons.radar,
                  'Zone d\'alerte',
                  'Rayon de ${alert.radiusKm.toInt()} km',
                  AppTheme.primaryGreen),
              const SizedBox(height: 8),
              _infoRow(Icons.calendar_today,
                  'Détectée le',
                  '${alert.createdAt.day}/${alert.createdAt.month}/${alert.createdAt.year}',
                  Colors.grey),
              const SizedBox(height: 8),
              _infoRow(Icons.location_on,
                  'Position',
                  '${alert.latitude.toStringAsFixed(3)}, '
                  '${alert.longitude.toStringAsFixed(3)}',
                  Colors.grey),

              const SizedBox(height: 14),

              // Recommandation
              Container(
                width:   double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: alert.severityColor
                      .withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: alert.severityColor
                          .withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      '⚠️ Recommandations urgentes',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color:      alert.severityColor,
                          fontSize:   12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _getRecommendation(alert.diseaseName),
                      style: const TextStyle(
                          fontSize: 12, height: 1.4),
                    ),
                  ],
                ),
              ),

              // Badge anonymat
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color:        const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(children: [
                  Icon(Icons.security,
                      color: AppTheme.primaryGreen, size: 14),
                  SizedBox(width: 6),
                  Text(
                    'Données anonymes — Vie privée protégée',
                    style: TextStyle(
                        fontSize: 11,
                        color:    AppTheme.primaryGreen),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _infoRow(
      IconData icon, String label, String value, Color color) {
    return Row(children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 8),
      Text('$label : ',
          style: const TextStyle(
              fontWeight: FontWeight.w600, fontSize: 12)),
      Expanded(
          child: Text(value,
              style: const TextStyle(fontSize: 12))),
    ]);
  }

  String _getRecommendation(String disease) {
    final d = disease.toLowerCase();
    if (d.contains('blight')) {
      return '• Appliquez un fongicide à base de cuivre\n'
          '• Évitez d\'arroser le feuillage\n'
          '• Supprimez les feuilles malades immédiatement\n'
          '• Inspectez vos cultures toutes les 48h';
    } else if (d.contains('mold') || d.contains('mildew')) {
      return '• Améliorez la ventilation entre les plants\n'
          '• Réduisez l\'humidité\n'
          '• Appliquez un antifongique préventif\n'
          '• Inspectez régulièrement';
    } else if (d.contains('spot') || d.contains('rust')) {
      return '• Retirez les feuilles infectées\n'
          '• Appliquez un fongicide approprié\n'
          '• Évitez la propagation par l\'eau\n'
          '• Consultez un agronome si aggravation';
    }
    return '• Inspectez vos cultures immédiatement\n'
        '• Contactez un agronome local\n'
        '• Évitez de déplacer du matériel végétal\n'
        '• Appliquez un traitement préventif';
  }
}