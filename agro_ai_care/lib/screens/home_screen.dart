import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_ai_care/l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/analysis_provider.dart';
import '../models/models.dart';
import '../services/weather_service.dart';
import '../services/notification_service.dart';
import '../utils/app_theme.dart';
import 'scan/scan_screen.dart';
import 'history/history_screen.dart';
import 'profile/profile_screen.dart';
import 'map/disease_map_screen.dart';
import 'community/community_screen.dart';
import 'epidemic/epidemic_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  void _goToTab(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final screens = [
      _DashboardTab(
        onGoToScan:      () => _goToTab(1),
        onGoToHistory:   () => _goToTab(2),
        onGoToCommunity: () => _goToTab(3),
      ),
      const ScanScreen(),
      const HistoryScreen(),
      const CommunityScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex:         _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        backgroundColor: Theme.of(context).cardColor,
        indicatorColor:  AppTheme.primaryGreen.withValues(alpha: 0.15),
        destinations: [
          NavigationDestination(
            icon:         const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded, color: AppTheme.primaryGreen),
            label: l.home,
          ),
          NavigationDestination(
            icon:         const Icon(Icons.camera_alt_outlined),
            selectedIcon: const Icon(Icons.camera_alt_rounded, color: AppTheme.primaryGreen),
            label: l.scanner,
          ),
          NavigationDestination(
            icon:         const Icon(Icons.history_outlined),
            selectedIcon: const Icon(Icons.history_rounded, color: AppTheme.primaryGreen),
            label: l.history,
          ),
          NavigationDestination(
            icon:         const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups_rounded, color: AppTheme.primaryGreen),
            label: 'Communauté',
          ),
          NavigationDestination(
            icon:         const Icon(Icons.person_outlined),
            selectedIcon: const Icon(Icons.person_rounded, color: AppTheme.primaryGreen),
            label: l.profile,
          ),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final VoidCallback onGoToScan;
  final VoidCallback onGoToHistory;
  final VoidCallback onGoToCommunity;

  const _DashboardTab({
    required this.onGoToScan,
    required this.onGoToHistory,
    required this.onGoToCommunity,
  });

  Future<void> _testNotification(BuildContext context) async {
    await NotificationService.instance.showLocalNotification(
      title: '🌱 Agro AI Care',
      body:  'Les notifications fonctionnent correctement !',
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Notification envoyée !'),
          duration: Duration(seconds: 2),
          backgroundColor: AppTheme.successGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l        = AppLocalizations.of(context)!;
    final auth     = context.watch<AuthProvider>();
    final analysis = context.watch<AnalysisProvider>();
    final hour     = DateTime.now().hour;
    final greeting = hour < 12 ? 'Bonjour 👋'
        : hour < 18 ? 'Bon après-midi 👋' : 'Bonsoir 👋';

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const Icon(Icons.eco_rounded, size: 22),
          const SizedBox(width: 8),
          Text(l.appName),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: l.notifications,
            onPressed: () => _testNotification(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryGreen, AppTheme.lightGreen],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                  blurRadius: 16, offset: const Offset(0, 6),
                )],
              ),
              child: Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(greeting, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(
                      auth.isLoggedIn ? auth.user!.name : 'Agriculteur',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(l.scanPlant, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                )),
                const Icon(Icons.agriculture_rounded, size: 64, color: Colors.white24),
              ]),
            ),

            const SizedBox(height: 24),

            // Stats
            Row(children: [
              _StatCard(icon: Icons.analytics_outlined, color: AppTheme.primaryGreen,
                  label: l.totalAnalyses, value: analysis.history.length.toString()),
              const SizedBox(width: 12),
              _StatCard(icon: Icons.warning_amber_outlined, color: AppTheme.warningOrange,
                  label: l.diseased,
                  value: analysis.history.where((h) => !h.result.isHealthy).length.toString()),
              const SizedBox(width: 12),
              _StatCard(icon: Icons.check_circle_outline, color: AppTheme.successGreen,
                  label: l.healthy,
                  value: analysis.history.where((h) => h.result.isHealthy).length.toString()),
            ]),

            const SizedBox(height: 24),

            // Météo
            Text(l.weatherTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const _HomeWeatherCard(),

            const SizedBox(height: 24),

            // Carte (bouton preview)
            Text('Carte des Maladies',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _PreviewCard(
              icon: Icons.map_rounded,
              color: AppTheme.primaryGreen,
              title: 'Carte de propagation',
              subtitle: 'Voir les maladies détectées dans le monde',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const DiseaseMapScreen())),
            ),

            const SizedBox(height: 24),

            // Communauté
            Text('Communauté Agricole',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _PreviewCard(
              icon:  Icons.groups_rounded,
              color: AppTheme.primaryGreen,
              title: 'Diagnostic Communautaire',
              subtitle: 'Votez et confirmez les diagnostics IA',
              onTap: onGoToCommunity,
            ),

            const SizedBox(height: 24),

            // Alertes Épidémies
            Text('Alertes Épidémies',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _PreviewCard(
              icon:  Icons.warning_rounded,
              color: AppTheme.errorRed,
              title: 'Alertes Épidémies Régionales',
              subtitle: 'Maladies détectées dans votre région',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const EpidemicScreen())),
            ),

            const SizedBox(height: 24),

            // Scan rapide
            Text('Action rapide',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _QuickScanCard(onTap: onGoToScan, label: l.scanPlant),

            const SizedBox(height: 24),

            // Analyses récentes
            if (analysis.history.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l.history,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  TextButton(onPressed: onGoToHistory, child: const Text('Voir tout')),
                ],
              ),
              const SizedBox(height: 8),
              Card(child: Column(
                children: analysis.history.take(3).map((item) => _RecentItem(item: item)).toList(),
              )),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Preview Card générique ─────────────────────────────────────────────────
class _PreviewCard extends StatelessWidget {
  final IconData     icon;
  final Color        color;
  final String       title;
  final String       subtitle;
  final VoidCallback onTap;

  const _PreviewCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          ])),
          Icon(Icons.arrow_forward_ios_rounded, color: color, size: 18),
        ]),
      ),
    );
  }
}

// ── Home Weather Card ──────────────────────────────────────────────────────
class _HomeWeatherCard extends StatefulWidget {
  const _HomeWeatherCard();
  @override
  State<_HomeWeatherCard> createState() => _HomeWeatherCardState();
}

class _HomeWeatherCardState extends State<_HomeWeatherCard> {
  WeatherData? _weather;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final w = await WeatherService.instance.getCurrentWeather();
      if (mounted) {
        setState(() {
          _weather = w; _isLoading = false;
          if (w == null) _error = 'Activez le GPS pour voir la météo';
        });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = 'Météo non disponible'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Padding(padding: EdgeInsets.all(20),
          child: Row(children: [
            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 12), Text('Récupération de la météo...'),
          ]),
        ),
      );
    }
    if (_error != null || _weather == null) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(padding: const EdgeInsets.all(16),
          child: Row(children: [
            const Icon(Icons.location_off_outlined, color: Colors.grey, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(_error ?? 'GPS non disponible', style: const TextStyle(color: Colors.grey))),
            IconButton(icon: const Icon(Icons.refresh_rounded, color: AppTheme.primaryGreen), onPressed: _load),
          ]),
        ),
      );
    }

    final w = _weather!;
    final String riskLabel; final Color riskColor; final IconData riskIcon;
    if (w.humidity > 85 || w.willRainSoon) {
      riskLabel = 'Risque fongique élevé — inspectez vos cultures';
      riskColor = AppTheme.errorRed; riskIcon = Icons.warning_rounded;
    } else if (w.humidity > 70) {
      riskLabel = 'Humidité modérée — surveillez vos plantes';
      riskColor = AppTheme.warningOrange; riskIcon = Icons.warning_amber_rounded;
    } else if (w.windSpeed > 20) {
      riskLabel = 'Vent fort — évitez de traiter aujourd\'hui';
      riskColor = AppTheme.warningOrange; riskIcon = Icons.air_rounded;
    } else if (w.temperature > 32) {
      riskLabel = 'Chaleur forte — traitez le soir après 18h';
      riskColor = AppTheme.warningOrange; riskIcon = Icons.thermostat_rounded;
    } else {
      riskLabel = 'Conditions favorables pour vos cultures';
      riskColor = AppTheme.successGreen; riskIcon = Icons.check_circle_rounded;
    }

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.location_on_rounded, color: AppTheme.primaryGreen, size: 18),
            const SizedBox(width: 6),
            Expanded(child: Text(w.description.toUpperCase(),
                style: TextStyle(color: Colors.grey.shade600, fontSize: 11,
                    letterSpacing: 0.5, fontWeight: FontWeight.w600))),
            IconButton(icon: const Icon(Icons.refresh_rounded, size: 18), onPressed: _load,
                padding: EdgeInsets.zero, constraints: const BoxConstraints(), color: Colors.grey.shade500),
          ]),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _WeatherItem(icon: Icons.thermostat_rounded, value: '${w.temperature.toStringAsFixed(0)}°C', label: 'Temp.',
                color: w.temperature > 32 ? AppTheme.errorRed : AppTheme.primaryGreen),
            _WeatherItem(icon: Icons.water_drop_rounded, value: '${w.humidity}%', label: 'Humidité',
                color: w.humidity > 85 ? AppTheme.errorRed : w.humidity > 70 ? AppTheme.warningOrange : AppTheme.primaryGreen),
            _WeatherItem(icon: Icons.air_rounded, value: '${w.windSpeed.toStringAsFixed(0)} km/h', label: 'Vent',
                color: w.windSpeed > 20 ? AppTheme.warningOrange : AppTheme.primaryGreen),
            _WeatherItem(icon: w.willRainSoon ? Icons.umbrella_rounded : Icons.wb_sunny_rounded,
                value: w.willRainSoon ? 'Oui' : 'Non', label: 'Pluie',
                color: w.willRainSoon ? AppTheme.warningOrange : AppTheme.primaryGreen),
          ]),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: riskColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: riskColor.withValues(alpha: 0.4), width: 1),
            ),
            child: Row(children: [
              Icon(riskIcon, color: riskColor, size: 18), const SizedBox(width: 8),
              Expanded(child: Text(riskLabel,
                  style: TextStyle(fontSize: 12, color: riskColor, fontWeight: FontWeight.w600))),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _WeatherItem extends StatelessWidget {
  final IconData icon; final String value, label; final Color color;
  const _WeatherItem({required this.icon, required this.value, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Column(children: [
    Icon(icon, color: color, size: 22), const SizedBox(height: 4),
    Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
    Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 10)),
  ]);
}

class _StatCard extends StatelessWidget {
  final IconData icon; final String label, value; final Color color;
  const _StatCard({required this.icon, required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(children: [
        Icon(icon, color: color, size: 24), const SizedBox(height: 6),
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600), textAlign: TextAlign.center),
      ]),
    )),
  );
}

class _QuickScanCard extends StatelessWidget {
  final VoidCallback onTap; final String label;
  const _QuickScanCard({required this.onTap, required this.label});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppTheme.primaryGreen, borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          const Text('Prenez une photo ou importez depuis la galerie',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.primaryGreen, size: 18),
      ]),
    ),
  );
}

class _RecentItem extends StatelessWidget {
  final HistoryItem item;
  const _RecentItem({required this.item});
  @override
  Widget build(BuildContext context) {
    final result = item.result;
    final statusColor = result.isHealthy ? AppTheme.successGreen : AppTheme.warningOrange;
    final pct = (result.confidence * 100).toStringAsFixed(0);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: result.imagePath.isNotEmpty
            ? Image.file(File(result.imagePath), width: 52, height: 52, fit: BoxFit.cover,
                errorBuilder: (ctx, err, stack) => _fallback(result.isHealthy))
            : _fallback(result.isHealthy),
      ),
      title: Text(result.diseaseName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(result.plantName, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
        child: Text('$pct%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: statusColor)),
      ),
    );
  }
  Widget _fallback(bool healthy) => Container(
    width: 52, height: 52,
    color: healthy ? AppTheme.successGreen.withValues(alpha: 0.1) : AppTheme.warningOrange.withValues(alpha: 0.1),
    child: Icon(healthy ? Icons.check_circle_outline : Icons.warning_amber_outlined,
        color: healthy ? AppTheme.successGreen : AppTheme.warningOrange),
  );
}