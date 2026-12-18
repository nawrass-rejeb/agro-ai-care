import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/analysis_provider.dart';
import '../../services/comparison_service.dart';
import '../../utils/app_theme.dart';

class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({super.key});

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  String? _selectedPlant;
  List<String> _plants = [];

  @override
  void initState() {
    super.initState();
    _loadPlants();
  }

  void _loadPlants() {
    final analysis = context.read<AnalysisProvider>();
    final plants   = analysis.history
        .map((h) => h.result.plantName)
        .toSet()
        .toList();
    setState(() {
      _plants = plants;
      if (plants.isNotEmpty) _selectedPlant = plants.first;
    });
  }

  List<HistoryItem> _getFilteredHistory() {
    if (_selectedPlant == null) return [];
    final analysis = context.read<AnalysisProvider>();
    return analysis.history
        .where((h) => h.result.plantName == _selectedPlant)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Widget build(BuildContext context) {
    final history = _getFilteredHistory();
    final stats   = ComparisonService.instance.calculateStats(history);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Comparaison Avant/Après',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppTheme.primaryGreen,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _plants.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                _buildPlantSelector(),
                Expanded(
                  child: history.length < 2
                      ? _buildNotEnoughData()
                      : SingleChildScrollView(
                          child: Column(
                            children: [
                              if (stats != null) ...[
                                _buildStatsCard(stats),
                                _buildHealthScore(stats),
                                _buildRecommendationCard(stats),
                              ],
                              _buildTimeline(history),
                            ],
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  // ── État vide ─────────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.eco_outlined,
              size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text('Aucune analyse disponible',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            'Analysez vos plantes plusieurs fois\npour voir leur évolution',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  // ── Pas assez de données ──────────────────────────────────────────────────
  Widget _buildNotEnoughData() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.compare_arrows,
              size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text('Une seule analyse disponible',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            'Analysez cette plante au moins 2 fois\npour comparer l\'évolution',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  // ── Sélecteur de plante ───────────────────────────────────────────────────
  Widget _buildPlantSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      color:   const Color(0xFFE8F5E9),
      child: Row(
        children: [
          const Icon(Icons.eco, color: AppTheme.primaryGreen),
          const SizedBox(width: 12),
          const Text('Plante :',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButton<String>(
              value:      _selectedPlant,
              isExpanded: true,
              underline:  const SizedBox(),
              items: _plants
                  .map((p) => DropdownMenuItem(
                      value: p,
                      child: Text(p,
                          style: const TextStyle(fontSize: 13))))
                  .toList(),
              onChanged: (val) =>
                  setState(() => _selectedPlant = val),
            ),
          ),
        ],
      ),
    );
  }

  // ── Statistiques principales ──────────────────────────────────────────────
  Widget _buildStatsCard(ComparisonStats stats) {
    final service = ComparisonService.instance;
    final color   = stats.isHealed
        ? AppTheme.successGreen
        : stats.isWorsening
            ? AppTheme.errorRed
            : AppTheme.warningOrange;

    return Container(
      margin:  const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border:       Border.all(
            color: color.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tendance
          Row(children: [
            Icon(
              stats.isHealed
                  ? Icons.trending_up
                  : stats.isWorsening
                      ? Icons.trending_down
                      : Icons.trending_flat,
              color: color,
              size:  26,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(stats.trend,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize:   15,
                      color:      color)),
            ),
          ]),
          const SizedBox(height: 16),

          // 4 métriques
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _metricItem(Icons.analytics_outlined,
                  '${stats.totalAnalyses}', 'Analyses',
                  AppTheme.primaryGreen),
              _metricItem(Icons.healing_outlined,
                  '${stats.healingRate.toStringAsFixed(0)}%',
                  'Taux guérison', AppTheme.successGreen),
              _metricItem(Icons.timer_outlined,
                  '${stats.durationDays}j', 'Durée',
                  AppTheme.warningOrange),
              _metricItem(Icons.warning_amber_outlined,
                  '${stats.maxSeverity.toStringAsFixed(0)}%',
                  'Pic gravité', AppTheme.errorRed),
            ],
          ),
          const SizedBox(height: 12),

          Row(children: [
            const Icon(Icons.speed_outlined,
                size: 14, color: AppTheme.primaryGreen),
            const SizedBox(width: 6),
            Text(
              'Vitesse : ${service.getImprovementSpeed(stats.durationDays, stats.isHealed)}',
              style: const TextStyle(
                  fontSize: 12, color: AppTheme.primaryGreen),
            ),
          ]),
          const SizedBox(height: 6),

          Row(children: [
            const Icon(Icons.calendar_today_outlined,
                size: 14, color: AppTheme.primaryGreen),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Prochaine analyse : ${service.getNextAnalysisRecommendation(stats)}',
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.primaryGreen),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _metricItem(
      IconData icon, String value, String label, Color color) {
    return Column(children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(height: 4),
      Text(value,
          style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize:   15,
              color:      color)),
      Text(label,
          style: TextStyle(
              fontSize: 10, color: Colors.grey.shade600),
          textAlign: TextAlign.center),
    ]);
  }

  // ── Score de santé ────────────────────────────────────────────────────────
  Widget _buildHealthScore(ComparisonStats stats) {
    final service = ComparisonService.instance;
    final color   = Color(service.getHealthScoreColor(stats.healthScore));
    final label   = service.getHealthScoreLabel(stats.healthScore);

    return Container(
      margin:  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color:      Colors.black.withValues(alpha: 0.04),
              blurRadius: 8)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Score de Santé Global',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14)),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color:        color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(label,
                    style: TextStyle(
                        color:      color,
                        fontWeight: FontWeight.bold,
                        fontSize:   12)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value:           stats.healthScore / 100,
                  backgroundColor: Colors.grey.shade200,
                  valueColor:      AlwaysStoppedAnimation(color),
                  minHeight:       16,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${stats.healthScore.toStringAsFixed(0)}/100',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize:   16,
                  color:      color),
            ),
          ]),
          const SizedBox(height: 12),

          // Progression dans le temps
          Text('Évolution dans le temps',
              style: TextStyle(
                  fontSize: 11, color: Colors.grey.shade600)),
          const SizedBox(height: 6),
          Row(children: [
            const Text('🤒', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(children: [
                    Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color:        Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    ...stats.confidenceOverTime
                        .asMap()
                        .entries
                        .map((entry) {
                      final index   = entry.key;
                      final conf    = entry.value;
                      final percent = stats.confidenceOverTime.length > 1
                          ? index / (stats.confidenceOverTime.length - 1)
                          : 0.0;
                      final left =
                          percent * (constraints.maxWidth - 10);
                      return Positioned(
                        left: left,
                        child: Container(
                          width:  10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: conf < 50
                                ? AppTheme.successGreen
                                : AppTheme.errorRed,
                            shape:  BoxShape.circle,
                            border: Border.all(
                                color: Colors.white, width: 1.5),
                          ),
                        ),
                      );
                    }),
                  ]);
                },
              ),
            ),
            const SizedBox(width: 6),
            const Text('🌿', style: TextStyle(fontSize: 14)),
          ]),
        ],
      ),
    );
  }

  // ── Recommandation ────────────────────────────────────────────────────────
  Widget _buildRecommendationCard(ComparisonStats stats) {
    return Container(
      margin:  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppTheme.primaryGreen.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline,
              color: AppTheme.primaryGreen, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Recommandation',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color:      AppTheme.primaryGreen,
                        fontSize:   13)),
                const SizedBox(height: 4),
                Text(stats.recommendation,
                    style:
                        const TextStyle(fontSize: 12, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Timeline ──────────────────────────────────────────────────────────────
  Widget _buildTimeline(List<HistoryItem> history) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Historique détaillé',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 12),
          ...history.asMap().entries.map((entry) {
            final index   = entry.key;
            final item    = entry.value;
            final result  = item.result;
            final isFirst = index == 0;
            final isLast  = index == history.length - 1;
            final prev    = index > 0 ? history[index - 1] : null;

            final statusColor = result.isHealthy
                ? AppTheme.successGreen
                : AppTheme.errorRed;

            String evolution      = '';
            Color  evolutionColor = Colors.grey;

            if (prev != null) {
              final diff =
                  (result.confidence - prev.result.confidence) * 100;
              if (result.isHealthy && !prev.result.isHealthy) {
                evolution      = '✅ Guérie !';
                evolutionColor = AppTheme.successGreen;
              } else if (!result.isHealthy && prev.result.isHealthy) {
                evolution      = '⚠️ Rechute !';
                evolutionColor = AppTheme.errorRed;
              } else if (diff < 0) {
                evolution =
                    '📈 Amélioration ${diff.abs().toStringAsFixed(0)}%';
                evolutionColor = AppTheme.successGreen;
              } else if (diff > 0) {
                evolution =
                    '📉 Aggravation +${diff.toStringAsFixed(0)}%';
                evolutionColor = AppTheme.errorRed;
              } else {
                evolution      = '➡️ Stable';
                evolutionColor = AppTheme.warningOrange;
              }
            }

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 40,
                    child: Column(children: [
                      Container(
                        width:  20,
                        height: 20,
                        decoration: BoxDecoration(
                          color:  statusColor,
                          shape:  BoxShape.circle,
                          border: Border.all(
                              color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: statusColor.withValues(alpha: 0.4),
                              blurRadius: 4,
                            )
                          ],
                        ),
                        child: Center(
                          child: Text('${index + 1}',
                              style: const TextStyle(
                                  color:      Colors.white,
                                  fontSize:   10,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                              width: 2,
                              color: Colors.grey.shade300),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color:        Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.3),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:      Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                          )
                        ],
                      ),
                      child: Column(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.08),
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(12)),
                          ),
                          child: Row(children: [
                            Icon(
                              result.isHealthy
                                  ? Icons.check_circle
                                  : Icons.warning_amber,
                              color: statusColor,
                              size:  16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isFirst
                                  ? '🔴 Avant traitement'
                                  : isLast
                                      ? '🟢 Après traitement'
                                      : '🟡 Analyse ${index + 1}',
                              style: TextStyle(
                                  color:      statusColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize:   12),
                            ),
                            const Spacer(),
                            Text(
                              '${item.createdAt.day}/${item.createdAt.month}/${item.createdAt.year}',
                              style: TextStyle(
                                  color:    Colors.grey.shade600,
                                  fontSize: 11),
                            ),
                          ]),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: result.imagePath.isNotEmpty
                                  ? Image.file(
                                      File(result.imagePath),
                                      width:  60,
                                      height: 60,
                                      fit:    BoxFit.cover,
                                      errorBuilder: (ctx, err, stack) =>
                                          _fallbackImage(
                                              result.isHealthy),
                                    )
                                  : _fallbackImage(result.isHealthy),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(result.diseaseName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize:   14)),
                                  const SizedBox(height: 4),
                                  Text(result.plantName,
                                      style: TextStyle(
                                          color:    Colors.grey.shade600,
                                          fontSize: 12)),
                                  const SizedBox(height: 8),
                                  Row(children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: result.confidence,
                                          backgroundColor:
                                              Colors.grey.shade200,
                                          valueColor:
                                              AlwaysStoppedAnimation(
                                                  statusColor),
                                          minHeight: 8,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${(result.confidence * 100).toStringAsFixed(0)}%',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize:   12,
                                          color:      statusColor),
                                    ),
                                  ]),
                                  if (evolution.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical:   4),
                                      decoration: BoxDecoration(
                                        color: evolutionColor
                                            .withValues(alpha: 0.1),
                                        borderRadius:
                                            BorderRadius.circular(6),
                                      ),
                                      child: Text(evolution,
                                          style: TextStyle(
                                              fontSize:   11,
                                              color:      evolutionColor,
                                              fontWeight:
                                                  FontWeight.w600)),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _fallbackImage(bool healthy) => Container(
        width:  60,
        height: 60,
        decoration: BoxDecoration(
          color: healthy
              ? AppTheme.successGreen.withValues(alpha: 0.1)
              : AppTheme.errorRed.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          healthy
              ? Icons.check_circle_outline
              : Icons.warning_amber_outlined,
          color: healthy
              ? AppTheme.successGreen
              : AppTheme.errorRed,
          size: 28,
        ),
      );
}