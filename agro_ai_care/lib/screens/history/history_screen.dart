import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:agro_ai_care/l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/analysis_provider.dart';
import '../../providers/auth_provider.dart'; // ✅ AJOUTÉ
import '../../utils/app_theme.dart';
import '../results/result_screen.dart';
import '../comparison/comparison_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l        = AppLocalizations.of(context)!;
    final provider = context.watch<AnalysisProvider>();
    final history  = provider.history;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.history),
        actions: [
          IconButton(
            icon: const Icon(Icons.compare_arrows_rounded),
            tooltip: 'Comparer avant/après traitement',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ComparisonScreen(),
              ),
            ),
          ),
          if (history.isNotEmpty)
            IconButton(
              icon:    const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Vider l\'historique',
              onPressed: () => _confirmClear(context, l),
            ),
        ],
      ),
      body: history.isEmpty
          ? _EmptyHistory(l: l)
          : ListView.builder(
              padding:     const EdgeInsets.all(16),
              itemCount:   history.length,
              itemBuilder: (context, index) {
                return _HistoryCard(
                  item:     history[index],
                  l:        l,
                  onTap:    () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) =>
                          ResultScreen(result: history[index].result))),
                  onDelete: () { // ✅ CORRIGÉ
                    final userId = context.read<AuthProvider>().user?.id ?? '';
                    provider.deleteHistoryItem(history[index].id, userId: userId);
                  },
                );
              },
            ),
    );
  }

  Future<void> _confirmClear(
      BuildContext context, AppLocalizations l) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:   Text(l.deleteConfirmTitle),
        content: const Text('Toutes les analyses seront supprimées.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorRed),
            child: const Text('Supprimer tout'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final userId = context.read<AuthProvider>().user?.id ?? ''; // ✅ AJOUTÉ
      await context.read<AnalysisProvider>().clearHistory(userId: userId); // ✅ CORRIGÉ
    }
  }
}

// ── History Card ───────────────────────────────────────────────────────────
class _HistoryCard extends StatelessWidget {
  final HistoryItem      item;
  final AppLocalizations l;
  final VoidCallback     onTap, onDelete;
  const _HistoryCard({
    required this.item,
    required this.l,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final result      = item.result;
    final dateStr     =
        DateFormat('dd/MM/yyyy • HH:mm').format(item.createdAt);
    final pct         = (result.confidence * 100).toStringAsFixed(0);
    final statusColor = result.isHealthy
        ? AppTheme.successGreen
        : AppTheme.warningOrange;

    return Dismissible(
      key:       Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding:   const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color:        AppTheme.errorRed,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline,
            color: Colors.white, size: 28),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title:   Text(l.deleteConfirmTitle),
            content: Text(l.confirmDelete),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.cancel),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.errorRed),
                child: const Text('Supprimer'),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap:        onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: result.imagePath.isNotEmpty
                    ? Image.file(
                        File(result.imagePath),
                        width:  68,
                        height: 68,
                        fit:    BoxFit.cover,
                        errorBuilder: (ctx, err, stack) =>
                            _placeholder(result.isHealthy),
                      )
                    : _placeholder(result.isHealthy),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(
                          result.diseaseName,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$pct%',
                          style: TextStyle(
                              color:      statusColor,
                              fontSize:   12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Text(
                      result.plantName,
                      style: TextStyle(
                          color:    Colors.grey.shade600,
                          fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Row(children: [
                      Icon(Icons.access_time_outlined,
                          size: 12, color: Colors.grey.shade500),
                      const SizedBox(width: 4),
                      Text(
                        dateStr,
                        style: TextStyle(
                            color:    Colors.grey.shade500,
                            fontSize: 11),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        result.source == 'local'
                            ? Icons.phone_android
                            : Icons.cloud_outlined,
                        size:  12,
                        color: Colors.grey.shade400,
                      ),
                    ]),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: Colors.grey),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _placeholder(bool healthy) => Container(
        width:  68,
        height: 68,
        color: healthy
            ? AppTheme.successGreen.withValues(alpha: 0.1)
            : AppTheme.warningOrange.withValues(alpha: 0.1),
        child: Icon(
          healthy
              ? Icons.check_circle_outline
              : Icons.warning_amber_outlined,
          color: healthy
              ? AppTheme.successGreen
              : AppTheme.warningOrange,
        ),
      );
}

// ── Empty State ────────────────────────────────────────────────────────────
class _EmptyHistory extends StatelessWidget {
  final AppLocalizations l;
  const _EmptyHistory({required this.l});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_rounded,
              size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 20),
          Text(
            l.noHistory,
            style: TextStyle(
                fontSize:   18,
                fontWeight: FontWeight.bold,
                color:      Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            'Vos analyses apparaîtront ici',
            style: TextStyle(color: Colors.grey.shade400),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ComparisonScreen(),
              ),
            ),
            icon: const Icon(Icons.compare_arrows_rounded,
                color: AppTheme.primaryGreen),
            label: const Text(
              'Comparer avant/après',
              style: TextStyle(color: AppTheme.primaryGreen),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppTheme.primaryGreen),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}