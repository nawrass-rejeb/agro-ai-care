import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:agro_ai_care/l10n/app_localizations.dart';
import '../../providers/analysis_provider.dart';
import '../../utils/app_theme.dart';
import '../results/result_screen.dart';
import '../../providers/auth_provider.dart'; 
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _picker      = ImagePicker();
  File? _selectedImage;
  bool  _isAnalyzing = false;

  Future<void> _pickImage(ImageSource source) async {
    final l = AppLocalizations.of(context)!;
    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.cameraPermission),
            action: SnackBarAction(
              label: l.settings,
              onPressed: openAppSettings,
            ),
          ),
        );
        return;
      }
    }
    try {
      final picked = await _picker.pickImage(
        source:       source,
        imageQuality: 90,
        maxWidth:     1024,
        maxHeight:    1024,
      );
      if (picked == null) return;
      setState(() => _selectedImage = File(picked.path));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.analysisError)),
      );
    }
  }

  Future<void> _analyze() async {
  if (_selectedImage == null) return;
  final l = AppLocalizations.of(context)!;
  setState(() => _isAnalyzing = true);

  // ✅ Récupère l'userId
  final userId = context.read<AuthProvider>().user?.id ?? '';

  final ok = await context
      .read<AnalysisProvider>()
      .analyze(_selectedImage!.path, userId: userId); // ✅

  setState(() => _isAnalyzing = false);
  if (!mounted) return;

  if (ok) {
    final result = context.read<AnalysisProvider>().currentResult!;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => ResultScreen(result: result)));
  } else {
    final err = context.read<AnalysisProvider>().error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? l.analysisError),
        backgroundColor: AppTheme.errorRed,
      ),
    );
  }
}

  void _reset() {
    setState(() => _selectedImage = null);
    context.read<AnalysisProvider>().clearCurrentResult();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.scanner),
        actions: [
          if (_selectedImage != null)
            IconButton(
              icon:    const Icon(Icons.refresh_rounded),
              onPressed: _reset,
              tooltip: 'Réinitialiser',
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Zone image
              Expanded(
                child: _selectedImage == null
                    ? _EmptyZone(
                        onCamera:  () => _pickImage(ImageSource.camera),
                        onGallery: () => _pickImage(ImageSource.gallery),
                        l: l,
                      )
                    : _Preview(
                        image:       _selectedImage!,
                        isAnalyzing: _isAnalyzing,
                        l: l,
                      ),
              ),

              const SizedBox(height: 24),

              // Boutons
              if (_selectedImage == null) ...[
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon:  const Icon(Icons.camera_alt_rounded),
                  label: Text(l.takePhoto),
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon:  const Icon(Icons.photo_library_outlined),
                  label: Text(l.importGallery),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppTheme.primaryGreen),
                    foregroundColor: AppTheme.primaryGreen,
                  ),
                ),
              ] else ...[
                ElevatedButton.icon(
                  onPressed: _isAnalyzing ? null : _analyze,
                  icon: _isAnalyzing
                      ? const SizedBox(height: 18, width: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.search_rounded),
                  label: Text(_isAnalyzing ? l.analyzing : l.analyzeButton),
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isAnalyzing
                      ? null
                      : () => _pickImage(ImageSource.gallery),
                  icon:  const Icon(Icons.photo_library_outlined),
                  label: Text(l.changeImage),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppTheme.primaryGreen),
                    foregroundColor: AppTheme.primaryGreen,
                  ),
                ),
              ],

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  const Icon(Icons.info_outline,
                      color: AppTheme.primaryGreen, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(l.photoTip,
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade700)),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Zone vide ──────────────────────────────────────────────────────────────
class _EmptyZone extends StatelessWidget {
  final VoidCallback     onCamera, onGallery;
  final AppLocalizations l;
  const _EmptyZone({required this.onCamera, required this.onGallery,
      required this.l});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onCamera,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppTheme.primaryGreen.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add_a_photo_outlined,
                  size: 56, color: AppTheme.primaryGreen),
            ),
            const SizedBox(height: 20),
            Text(l.takePhoto,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600,
                    color: AppTheme.primaryGreen)),
            const SizedBox(height: 8),
            Text(l.importGallery,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
          ],
        ),
      ),
    );
  }
}

// ── Prévisualisation image ─────────────────────────────────────────────────
class _Preview extends StatelessWidget {
  final File             image;
  final bool             isAnalyzing;
  final AppLocalizations l;
  const _Preview({required this.image, required this.isAnalyzing,
      required this.l});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.file(image, fit: BoxFit.cover),
        ),
        if (isAnalyzing)
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 3),
                const SizedBox(height: 20),
                Text(l.analyzing,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 16,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text(l.loading,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 13)),
              ],
            ),
          ),
      ],
    );
  }
}