import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../utils/app_theme.dart';

class ResultScreen extends StatelessWidget {
  final DiagnosisResult result;
  const ResultScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── AppBar avec image ────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppTheme.primaryGreen,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (result.imagePath.isNotEmpty)
                    Image.file(
                      File(result.imagePath),
                      fit: BoxFit.cover,
                    ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end:   Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha:0.75),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 16, left: 20, right: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          _SeverityBadge(
                            severity:  result.severity,
                            isHealthy: result.isHealthy,
                          ),
                          const SizedBox(width: 8),
                          _SourceBadge(source: result.source),
                        ]),
                        const SizedBox(height: 8),
                        Text(
                          result.diseaseName,
                          style: const TextStyle(
                            color:      Colors.white,
                            fontSize:   22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          result.plantName,
                          style: TextStyle(
                            color:    Colors.white.withValues(alpha:0.85),
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Contenu ──────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Confiance
                  _ConfidenceCard(
                    confidence: result.confidence,
                    isHealthy:  result.isHealthy,
                  ),

                  const SizedBox(height: 20),

                  // Description
                  const _SectionTitle(
                    title: 'Description',
                    icon:  Icons.info_outline,
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        result.description,
                        style: const TextStyle(height: 1.6, fontSize: 14),
                      ),
                    ),
                  ),

                  // Symptômes
                  if (result.symptoms.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const _SectionTitle(
                      title: 'Symptômes observés',
                      icon:  Icons.visibility_outlined,
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: result.symptoms
                              .map((s) => _SymptomRow(symptom: s))
                              .toList(),
                        ),
                      ),
                    ),
                  ],

                  // Traitements
                  if (result.treatments.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const _SectionTitle(
                      title: 'Recommandations de traitement',
                      icon:  Icons.medical_services_outlined,
                    ),
                    const SizedBox(height: 8),
                    ...result.treatments
                        .map((t) => _TreatmentCard(treatment: t))
                      ,
                  ],

                  const SizedBox(height: 32),

                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon:  const Icon(Icons.camera_alt_outlined),
                    label: const Text('Nouvelle analyse'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                    ),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Widgets ────────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String  title;
  final IconData icon;
  const _SectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, size: 20, color: AppTheme.primaryGreen),
      const SizedBox(width: 8),
      Text(
        title,
        style: const TextStyle(
          fontSize:   16,
          fontWeight: FontWeight.bold,
        ),
      ),
    ]);
  }
}

class _ConfidenceCard extends StatelessWidget {
  final double confidence;
  final bool   isHealthy;
  const _ConfidenceCard(
      {required this.confidence, required this.isHealthy});

  @override
  Widget build(BuildContext context) {
    final pct   = (confidence * 100).toStringAsFixed(1);
    final color = isHealthy
        ? AppTheme.successGreen
        : AppTheme.warningOrange;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Confiance de l\'analyse',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '$pct%',
                  style: TextStyle(
                    fontSize:   20,
                    fontWeight: FontWeight.bold,
                    color:      color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value:           confidence,
                minHeight:       10,
                backgroundColor: Colors.grey.shade200,
                valueColor:      AlwaysStoppedAnimation(color),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _label(confidence),
              style: TextStyle(
                fontSize: 12,
                color:    Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _label(double c) {
    if (c > 0.85) return 'Résultat très fiable';
    if (c > 0.65) {
      return 'Résultat modérément fiable — vérification recommandée';
    }
    return 'Résultat peu fiable — consultez un expert agricole';
  }
}

class _SymptomRow extends StatelessWidget {
  final String symptom;
  const _SymptomRow({required this.symptom});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.circle,
              size: 8, color: AppTheme.primaryGreen),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              symptom,
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _TreatmentCard extends StatelessWidget {
  final Treatment treatment;
  const _TreatmentCard({required this.treatment});

  Color get _color {
    switch (treatment.type) {
      case 'chemical':   return AppTheme.errorRed;
      case 'biological': return AppTheme.successGreen;
      default:           return Colors.blueGrey;
    }
  }

  String get _label {
    switch (treatment.type) {
      case 'chemical':   return 'Chimique';
      case 'biological': return 'Biologique';
      default:           return 'Préventif';
    }
  }

  IconData get _icon {
    switch (treatment.type) {
      case 'chemical':   return Icons.science_outlined;
      case 'biological': return Icons.eco_outlined;
      default:           return Icons.shield_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(_icon, color: _color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  treatment.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize:   15,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color:        _color.withValues(alpha:0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _label,
                  style: TextStyle(
                    fontSize:   11,
                    color:      _color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Text(
              treatment.description,
              style: const TextStyle(
                fontSize: 13,
                height:   1.5,
                color:    Colors.black87,
              ),
            ),
            if (treatment.product != null) ...[
              const SizedBox(height: 6),
              Row(children: [
                Icon(Icons.medication_outlined,
                    size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 6),
                Text(
                  'Produit : ',
                  style: TextStyle(
                    fontSize:   12,
                    color:      Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Expanded(
                  child: Text(
                    treatment.product!,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ]),
            ],
            if (treatment.dosage != null) ...[
              const SizedBox(height: 4),
              Row(children: [
                Icon(Icons.straighten_outlined,
                    size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 6),
                Text(
                  'Dosage : ',
                  style: TextStyle(
                    fontSize:   12,
                    color:      Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Expanded(
                  child: Text(
                    treatment.dosage!,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

class _SeverityBadge extends StatelessWidget {
  final String severity;
  final bool   isHealthy;
  const _SeverityBadge(
      {required this.severity, required this.isHealthy});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (severity) {
      'high'   => ('Grave',  AppTheme.errorRed),
      'medium' => ('Modéré', AppTheme.warningOrange),
      'low'    => ('Léger',  Colors.amber),
      _        => ('Sain',   AppTheme.successGreen),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color:        color.withValues(alpha:0.85),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color:      Colors.white,
          fontSize:   12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  final String source;
  const _SourceBadge({required this.source});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color:        Colors.white.withValues(alpha:0.2),
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: Colors.white38),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(
          source == 'local'
              ? Icons.phone_android
              : Icons.cloud_outlined,
          size:  12,
          color: Colors.white,
        ),
        const SizedBox(width: 4),
        Text(
          source == 'local' ? 'Local' : 'Cloud',
          style: const TextStyle(
            color:    Colors.white,
            fontSize: 11,
          ),
        ),
      ]),
    );
  }
}