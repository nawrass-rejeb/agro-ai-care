import '../models/models.dart';   // Modèles HistoryItem et DiagnosisResult

// ══════════════════════════════════════════════════════════════
//  MODÈLE : résultat de comparaison
// ══════════════════════════════════════════════════════════════

class ComparisonStats {
  final int    totalAnalyses;       // Nombre total d'analyses dans la période étudiée
  final double healingRate;         // % d'analyses où la plante était saine (0-100)
  final int    durationDays;        // Durée totale du suivi en jours (première → dernière analyse)
  final double maxSeverity;         // Pic de gravité atteint (confidence maximale de maladie, en %)
  final double minSeverity;         // Gravité minimale observée (en %)
  final double healthScore;         // Score de santé global calculé (0-100)
  final bool   isImproving;         // Vrai si la maladie régresse sans être totalement guérie (ameloration partielle)
  final bool   isHealed;            // Vrai si la plante était malade au début et saine à la fin
  final bool   isWorsening;         // Vrai si la plante était saine au début et malade à la fin
  final String trend;               // Texte de tendance avec emoji (ex: "Guérison complète ✅")
  final String recommendation;      // Conseil personnalisé à afficher à l'agriculteur
  final List<double> confidenceOverTime; // Courbe d'évolution de la confiance IA (pour le graphique)
  final DateTime firstAnalysisDate; // Date de la première analyse de la période
  final DateTime lastAnalysisDate;  // Date de la dernière analyse de la période

  ComparisonStats({
    required this.totalAnalyses,
    required this.healingRate,
    required this.durationDays,
    required this.maxSeverity,
    required this.minSeverity,
    required this.healthScore,
    required this.isImproving,
    required this.isHealed,
    required this.isWorsening,
    required this.trend,
    required this.recommendation,
    required this.confidenceOverTime,
    required this.firstAnalysisDate,
    required this.lastAnalysisDate,
  });
}

// ══════════════════════════════════════════════════════════════
//  SERVICE : calculs et utilitaires
// ══════════════════════════════════════════════════════════════

class ComparisonService {
  // ── Singleton ────────────────────────────────────────────
  static final ComparisonService instance = ComparisonService._();
  ComparisonService._();

  // ── Calcul principal : toutes les statistiques ───────────
  ComparisonStats? calculateStats(List<HistoryItem> history) {
    if (history.isEmpty) return null;                      // Impossible de calculer sans données

    // Tri chronologique : du plus ancien au plus récent
    final sorted = List<HistoryItem>.from(history)         // Copie pour ne pas modifier la liste originale
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt)); // Tri croissant par date

    final first = sorted.first.result;                     // Résultat de la première analyse (référence de départ)
    final last  = sorted.last.result;                      // Résultat de la dernière analyse (état actuel)

    // ── 1. Taux de guérison ───────────────────────────────
    final healthyCount = sorted.where((h) => h.result.isHealthy).length; // Compte les analyses "saine"
    final healingRate  = healthyCount / sorted.length * 100;              // % d'analyses positives

    // ── 2. Durée du suivi ─────────────────────────────────
    final durationDays = last == first                     // Si une seule analyse (first == last)…
        ? 0                                                // …durée = 0 jour
        : sorted.last.createdAt
              .difference(sorted.first.createdAt)
              .inDays;                                     // Sinon : différence entre dernière et première date

    // ── 3. Pic de gravité (confidence max sur analyses malades) ──
    final diseasedItems = sorted.where((h) => !h.result.isHealthy); // Filtre uniquement les analyses malades
    final maxSeverity   = diseasedItems.isNotEmpty
        ? diseasedItems
              .map((h) => h.result.confidence * 100)       // Convertit en pourcentage
              .reduce((a, b) => a > b ? a : b)             // Garde le maximum
        : 0.0;                                             // 0 si aucune analyse malade

    // ── 4. Gravité minimale (confidence min sur analyses malades) ─
    final minSeverity = diseasedItems.isNotEmpty
        ? diseasedItems
              .map((h) => h.result.confidence * 100)
              .reduce((a, b) => a < b ? a : b)             // Garde le minimum
        : 0.0;

    // ── 5. Score de santé global (0-100) ─────────────────
    final healthScore = sorted
            .map((h) => h.result.isHealthy
                ? 100.0                                    // Plante saine → score 100
                : (1.0 - h.result.confidence) * 100)      // Plante malade → score inversé (moins confiant = moins grave)
            .reduce((a, b) => a + b) /                    // Somme de tous les scores
        sorted.length;                                     // Divisé par le nombre → moyenne

    // ── 6. Calcul des indicateurs de tendance ────────────
    final isHealed    = last.isHealthy && !first.isHealthy;  // Malade → Saine : guérison
    final isWorsening = !last.isHealthy && first.isHealthy;  // Saine → Malade : aggravation
    final diff        = last.confidence - first.confidence;  // Variation de confiance (négatif = amélioration)
    final isImproving = !isHealed && !isWorsening && diff < 0; // Amélioration partielle (toujours malade mais moins)

    // ── 7. Texte de tendance avec emoji ──────────────────
    String trend;
    if (isHealed) {
      trend = 'Guérison complète ✅';                      // Cas idéal : plante guérie
    } else if (isWorsening) {
      trend = 'Aggravation ⚠️';                           // Situation qui s'empire
    } else if (isImproving) {
      trend = 'Amélioration progressive 📈';              // Bonne direction mais pas encore guérie
    } else if (!last.isHealthy && !first.isHealthy && diff > 0) {
      trend = 'Maladie persistante ❌';                   // Toujours malade et confidence en hausse
    } else {
      trend = 'Stable ➡️';                               // Aucun changement significatif
    }

    // ── 8. Recommandation personnalisée selon la tendance ─
    String recommendation;
    if (isHealed) {
      recommendation =
          'Excellent ! Le traitement a été efficace. '
          'Continuez la surveillance préventive.';         // Encouragement + maintien de la vigilance
    } else if (isWorsening) {
      recommendation =
          'La plante s\'est aggravée. '
          'Consultez immédiatement un agronome et changez de traitement.'; // Alerte urgente
    } else if (isImproving) {
      recommendation =
          'Bonne progression ! Continuez le traitement actuel. '
          'Prochaine analyse recommandée dans 7 jours.';  // Encourage la continuité
    } else if (healthScore < 40) {
      recommendation =
          'Score de santé très faible. '
          'Une intervention urgente est recommandée.';     // Score critique → urgence
    } else if (healthScore < 70) {
      recommendation =
          'Score de santé modéré. '
          'Continuez le traitement et surveillez régulièrement.'; // Situation à surveiller
    } else {
      recommendation =
          'Score de santé satisfaisant. '
          'Maintenez les bonnes pratiques agricoles.';    // Situation stable, pas d'inquiétude
    }

    // ── 9. Courbe d'évolution pour le graphique ───────────
    final confidenceOverTime = sorted
        .map((h) => h.result.confidence * 100)            // Convertit chaque confidence en %
        .toList();                                         // Liste ordonnée chronologiquement pour le graphique

    return ComparisonStats(                               // Assemble et retourne toutes les stats calculées
      totalAnalyses:      sorted.length,
      healingRate:        healingRate,
      durationDays:       durationDays,
      maxSeverity:        maxSeverity,
      minSeverity:        minSeverity,
      healthScore:        healthScore,
      isImproving:        isImproving,
      isHealed:           isHealed,
      isWorsening:        isWorsening,
      trend:              trend,
      recommendation:     recommendation,
      confidenceOverTime: confidenceOverTime,
      firstAnalysisDate:  sorted.first.createdAt,
      lastAnalysisDate:   sorted.last.createdAt,
    );
  }

  // ── Couleur du score de santé (pour les indicateurs visuels) ─
  int getHealthScoreColor(double score) {
    if (score >= 80) return 0xFF2E7D32; // Vert foncé  : Excellent
    if (score >= 60) return 0xFF8BC34A; // Vert clair  : Bon
    if (score >= 40) return 0xFFFFA726; // Orange      : Modéré
    if (score >= 20) return 0xFFEF6C00; // Orange foncé: Mauvais
    return 0xFFD32F2F;                  // Rouge       : Critique
  }

  // ── Label textuel du score (pour les badges) ─────────────
  String getHealthScoreLabel(double score) {
    if (score >= 80) return 'Excellent'; // 80-100 : plante en très bonne santé
    if (score >= 60) return 'Bon';       // 60-79  : légères anomalies
    if (score >= 40) return 'Modéré';   // 40-59  : traitement en cours
    if (score >= 20) return 'Mauvais';  // 20-39  : situation préoccupante
    return 'Critique';                  // 0-19   : intervention urgente
  }

  // ── Vitesse de guérison (si guérison atteinte) ───────────
  String getImprovementSpeed(int days, bool isHealed) {
    if (!isHealed) return 'En cours';            // Guérison non encore atteinte
    if (days <= 7)  return 'Très rapide (${days}j) ⚡'; // Guéri en moins d'une semaine
    if (days <= 14) return 'Rapide (${days}j) ✅';      // Guéri en moins de deux semaines
    if (days <= 30) return 'Normale (${days}j) 👍';     // Guéri en moins d'un mois
    return 'Lente (${days}j) ⏳';                       // Plus d'un mois : traitement long
  }

  // ── Regroupement des analyses par semaine ────────────────
  Map<String, List<HistoryItem>> groupByWeek(List<HistoryItem> history) {
    final Map<String, List<HistoryItem>> grouped = {};
    for (final item in history) {
      final weekStart = item.createdAt.subtract(
          Duration(days: item.createdAt.weekday - 1));    // Remonte au lundi de la semaine courante
      final key =
          '${weekStart.day}/${weekStart.month}/${weekStart.year}'; // Clé : "14/04/2025" (lundi de la semaine)
      grouped.putIfAbsent(key, () => []).add(item);       // Crée la liste si absente, puis ajoute l'item
    }
    return grouped;                                        // Ex: {"14/04/2025": [item1, item2], "21/04/2025": [...]}
  }

  // ── Prochaine analyse recommandée selon la tendance ──────
  String getNextAnalysisRecommendation(ComparisonStats stats) {
    if (stats.isHealed)    return 'Dans 30 jours (surveillance préventive)'; // Guérie → simple suivi mensuel
    if (stats.isWorsening) return 'Immédiatement — état urgent !';           // S'aggrave → action immédiate
    if (stats.isImproving) return 'Dans 7 jours (suivi du traitement)';      // Améliore → suivi hebdomadaire
    return 'Dans 3 jours (maladie persistante)';                             // Stagne → suivi rapproché
  }
}