import 'package:flutter/material.dart';
import '../../services/community_service.dart';
import '../../utils/app_theme.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<CommunityDiagnosis> _diagnoses = [];
  CommunityStats?          _stats;
  bool                     _isLoading = true;
  bool                     _hasError  = false; // ← empêche le spinner infini

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this); 
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() { _isLoading = true; _hasError = false; });
    try {
      final diagnoses =
          await CommunityService.instance.getPendingDiagnoses();
      final stats = await CommunityService.instance.getStats();
      setState(() {
        _diagnoses = diagnoses;
        _stats     = stats;
        _isLoading = false;
        _hasError  = diagnoses.isEmpty && stats == null; // serveur injoignable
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
          'Communauté Agricole',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppTheme.primaryGreen,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon:    const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
        bottom: TabBar(
          controller:       _tabController,
          indicatorColor:   Colors.white,
          labelColor:       Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(icon: Icon(Icons.pending_actions), text: 'À voter'),
            Tab(icon: Icon(Icons.bar_chart),       text: 'Statistiques'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                  color: AppTheme.primaryGreen),
            )
          : _hasError
              ? _buildError()   // ← affiche une erreur au lieu de rester vide
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDiagnosesTab(),
                    _buildStatsTab(),
                  ],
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
              'Impossible de charger la communauté',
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
                backgroundColor: AppTheme.primaryGreen,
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

  // ── Onglet diagnostics ────────────────────────────────────────────────
  Widget _buildDiagnosesTab() {
    if (_diagnoses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline,
                size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text('Aucun diagnostic en attente',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              'Tous les diagnostics ont été traités\npar la communauté !',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color:     AppTheme.primaryGreen,
      child: ListView.builder(
        padding:     const EdgeInsets.all(16),
        itemCount:   _diagnoses.length,
        itemBuilder: (context, index) =>
            _DiagnosisCard(
          diagnosis: _diagnoses[index],
          onVoted:   _loadData,
        ),
      ),
    );
  }

  // ── Onglet statistiques ───────────────────────────────────────────────
  Widget _buildStatsTab() {
    if (_stats == null) {
      return const Center(
          child: Text('Statistiques non disponibles'));
    }

    final s = _stats!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Hero stats
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryGreen, AppTheme.lightGreen],
                begin:  Alignment.topLeft,
                end:    Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(children: [
              const Text('Communauté Agro AI Care',
                  style: TextStyle(
                      color:      Colors.white,
                      fontSize:   18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _heroStat('${s.totalVotes}',    'Votes',        Icons.how_to_vote),
                  _heroStat('${s.totalDiagnoses}','Diagnostics',  Icons.science),
                  _heroStat('${s.aiAccuracy.toStringAsFixed(0)}%','Précision IA',Icons.psychology),
                ],
              ),
            ]),
          ),

          const SizedBox(height: 20),

          // Répartition
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Répartition des diagnostics',
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15)),
          ),
          const SizedBox(height: 12),

          Row(children: [
            _statsCard(
              '${s.confirmed}',
              'Confirmés',
              Icons.check_circle,
              AppTheme.successGreen,
            ),
            const SizedBox(width: 12),
            _statsCard(
              '${s.corrected}',
              'Corrigés',
              Icons.edit,
              AppTheme.warningOrange,
            ),
            const SizedBox(width: 12),
            _statsCard(
              '${s.pending}',
              'En attente',
              Icons.pending,
              const Color(0xFF1565C0),
            ),
          ]),

          const SizedBox(height: 20),

          // Barre de précision IA
          Container(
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
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Précision de l\'IA validée\npar la communauté',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize:   14)),
                    Text(
                      '${s.aiAccuracy.toStringAsFixed(1)}%',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize:   22,
                          color:      AppTheme.primaryGreen),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value:           s.aiAccuracy / 100,
                    backgroundColor: Colors.grey.shade200,
                    valueColor:      const AlwaysStoppedAnimation(
                        AppTheme.primaryGreen),
                    minHeight:       16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Basé sur ${s.totalVotes} votes de la communauté',
                  style: TextStyle(
                      fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Info box
          Container(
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
                const Icon(Icons.info_outline,
                    color: AppTheme.primaryGreen, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Comment ça fonctionne ?',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color:      AppTheme.primaryGreen,
                              fontSize:   13)),
                      const SizedBox(height: 4),
                      Text(
                        '1. L\'IA analyse votre plante\n'
                        '2. Si la confiance est faible (<70%), soumettez à la communauté\n'
                        '3. D\'autres agriculteurs votent pour confirmer ou corriger\n'
                        '4. La confiance finale combine IA + votes communautaires',
                        style: const TextStyle(
                            fontSize: 12, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroStat(String value, String label, IconData icon) {
    return Column(children: [
      Icon(icon, color: Colors.white, size: 28),
      const SizedBox(height: 6),
      Text(value,
          style: const TextStyle(
              color:      Colors.white,
              fontSize:   22,
              fontWeight: FontWeight.bold)),
      Text(label,
          style: const TextStyle(
              color: Colors.white70, fontSize: 11)),
    ]);
  }

  Widget _statsCard(
      String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color:        color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize:   20,
                  color:      color)),
          Text(label,
              style: TextStyle(
                  fontSize: 11, color: Colors.grey.shade600),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

// ── Carte diagnostic ───────────────────────────────────────────────────────
class _DiagnosisCard extends StatefulWidget {
  final CommunityDiagnosis diagnosis;
  final VoidCallback        onVoted;

  const _DiagnosisCard({
    required this.diagnosis,
    required this.onVoted,
  });

  @override
  State<_DiagnosisCard> createState() => _DiagnosisCardState();
}

class _DiagnosisCardState extends State<_DiagnosisCard> {
  bool _hasVoted   = false;
  bool _isLoading  = false;

  Future<void> _vote(bool confirms, {String? suggestion}) async {
    setState(() => _isLoading = true);
    try {
      final result = await CommunityService.instance.vote(
        diagnosisId:      widget.diagnosis.id,
        confirms:         confirms,
        suggestedDisease: suggestion,
      );

      if (result != null && mounted) {
        setState(() {
          _hasVoted  = true;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(confirms
                ? '✅ Vous avez confirmé ce diagnostic !'
                : '🔄 Vous avez suggéré une correction !'),
            backgroundColor: confirms
                ? AppTheme.successGreen
                : AppTheme.warningOrange,
            duration: const Duration(seconds: 2),
          ),
        );
        widget.onVoted();
      } else {
        // vote échoué (timeout ou serveur KO) → on sort du loading
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showCorrectionDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Suggérer une correction'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Quelle maladie avez-vous identifiée ?',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller:  controller,
              decoration:  const InputDecoration(
                hintText:    'Ex: Late blight',
                border:      OutlineInputBorder(),
                prefixIcon:  Icon(Icons.edit),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              if (controller.text.isNotEmpty) {
                _vote(false, suggestion: controller.text);
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.warningOrange),
            child: const Text('Soumettre'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.diagnosis;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color:        AppTheme.primaryGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.eco,
                    color: AppTheme.primaryGreen, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.diseaseName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize:   15)),
                    Text(d.plantName,
                        style: TextStyle(
                            color:    Colors.grey.shade600,
                            fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color:        d.statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(d.statusLabel,
                    style: TextStyle(
                        color:      d.statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize:   11)),
              ),
            ]),

            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 10),

            // Confiance IA
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Confiance IA :',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                Text('${d.aiConfidence.toStringAsFixed(1)}%',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize:   13,
                        color: d.aiConfidence >= 70
                            ? AppTheme.successGreen
                            : AppTheme.warningOrange)),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value:           d.aiConfidence / 100,
                backgroundColor: Colors.grey.shade200,
                valueColor:      AlwaysStoppedAnimation(
                    d.aiConfidence >= 70
                        ? AppTheme.successGreen
                        : AppTheme.warningOrange),
                minHeight: 8,
              ),
            ),

            const SizedBox(height: 12),

            // Votes
            Row(children: [
              _voteChip(Icons.thumb_up, '${d.confirmVotes}',
                  AppTheme.successGreen, 'Confirment'),
              const SizedBox(width: 8),
              _voteChip(Icons.thumb_down, '${d.rejectVotes}',
                  AppTheme.errorRed, 'Corrigent'),
              const Spacer(),
              Text('${d.totalVotes} vote(s)',
                  style: TextStyle(
                      color:    Colors.grey.shade600,
                      fontSize: 12)),
            ]),

            // Confiance finale
            if (d.totalVotes > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(children: [
                  const Icon(Icons.groups,
                      color: AppTheme.primaryGreen, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Confiance communautaire : '
                    '${d.finalConfidence.toStringAsFixed(1)}%',
                    style: const TextStyle(
                        fontSize:   12,
                        color:      AppTheme.primaryGreen,
                        fontWeight: FontWeight.w600),
                  ),
                ]),
              ),
            ],

            const SizedBox(height: 14),

            // Boutons de vote
            if (!_hasVoted && d.status == 'pending')
              _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.primaryGreen))
                  : Row(children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _vote(true),
                          icon:  const Icon(Icons.thumb_up,
                              size: 16),
                          label: const Text('Confirmer'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successGreen,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _showCorrectionDialog,
                          icon:  const Icon(Icons.edit, size: 16),
                          label: const Text('Corriger'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.warningOrange,
                            side: const BorderSide(
                                color: AppTheme.warningOrange),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ])
            else if (_hasVoted)
              Container(
                width:   double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color:        AppTheme.successGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle,
                        color: AppTheme.successGreen, size: 16),
                    SizedBox(width: 8),
                    Text('Merci pour votre contribution !',
                        style: TextStyle(
                            color:      AppTheme.successGreen,
                            fontWeight: FontWeight.w600,
                            fontSize:   13)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _voteChip(
      IconData icon, String count, Color color, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color:        color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 4),
        Text('$count $label',
            style: TextStyle(
                color:      color,
                fontSize:   11,
                fontWeight: FontWeight.w600)),
      ]),
    );
  }
}