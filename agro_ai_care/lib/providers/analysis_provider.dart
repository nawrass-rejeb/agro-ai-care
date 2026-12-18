import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/analysis_service.dart';
import '../services/notification_service.dart';
import '../services/epidemic_service.dart';

class AnalysisProvider extends ChangeNotifier {
  final _service = AnalysisService();

  DiagnosisResult?     _currentResult;
  List<HistoryItem>    _history            = [];
  bool                 _isAnalyzing        = false;
  String?              _error;
  EpidemicCheckResult? _lastEpidemicResult;

  DiagnosisResult?     get currentResult      => _currentResult;
  List<HistoryItem>    get history            => _history;
  bool                 get isAnalyzing        => _isAnalyzing;
  String?              get error              => _error;
  EpidemicCheckResult? get lastEpidemicResult => _lastEpidemicResult;

  // ✅ init() ne charge plus l'historique
  Future<void> init() async {
    await _service.init();
  }

  // ✅ Nouvelle méthode : appelée après login/register
  Future<void> loadHistoryForUser(String userId) async {
    _history = await _service.getHistory(userId: userId);
    notifyListeners();
  }

  // ✅ Nouvelle méthode : appelée au logout
  void clearForLogout() {
    _history            = [];
    _currentResult      = null;
    _error              = null;
    _lastEpidemicResult = null;
    notifyListeners();
  }

  // ✅ userId ajouté
  Future<bool> analyze(String imagePath, {required String userId}) async {
    _isAnalyzing        = true;
    _error              = null;
    _currentResult      = null;
    _lastEpidemicResult = null;
    notifyListeners();

    try {
      final result = await _service.analyze(imagePath, userId: userId); // ✅

      if (result.success && result.diagnosis != null) {
        _currentResult = result.diagnosis;
        _isAnalyzing   = false;

        final newItem = HistoryItem(
          id:        DateTime.now().millisecondsSinceEpoch.toString(),
          result:    result.diagnosis!,
          createdAt: DateTime.now(),
        );

        _history.insert(0, newItem);
        notifyListeners();

        _runBackgroundTasks(result);
        return true;
      } else {
        _isAnalyzing = false;
        _error       = result.errorMessage ?? "Erreur d'analyse";
        notifyListeners();
        return false;
      }
    } catch (e) {
      _isAnalyzing = false;
      _error       = "Erreur technique : ${e.toString()}";
      notifyListeners();
      return false;
    }
  }

  void _runBackgroundTasks(AnalysisResult result) async {
    try {
      await NotificationService.instance.notifyAfterAnalysis(
        plant:     result.diagnosis!.plantName,
        disease:   result.diagnosis!.diseaseName,
        isHealthy: result.diagnosis!.isHealthy,
      );
    } catch (e) {
      debugPrint('Erreur notification: $e');
    }

    if (!result.diagnosis!.isHealthy) {
      try {
        final epidemic = await EpidemicService.instance.checkEpidemic(
          diseaseName: result.diagnosis!.diseaseName,
          plantName:   result.diagnosis!.plantName,
          severity:    result.diagnosis!.severity,
        );
        if (epidemic != null) {
          _lastEpidemicResult = epidemic;
          if (epidemic.epidemicDetected) {
            await NotificationService.instance.notifyEpidemicAlert(
              disease: epidemic.disease,
              region:  'votre région',
            );
          }
          notifyListeners();
        }
      } catch (e) {
        debugPrint('Erreur épidémie: $e');
      }
    }
  }

  // ✅ userId ajouté
  Future<void> deleteHistoryItem(String id, {required String userId}) async {
    await _service.deleteHistoryItem(id, userId: userId);
    _history.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  // ✅ userId ajouté
  Future<void> clearHistory({required String userId}) async {
    await _service.clearHistory(userId: userId);
    _history.clear();
    notifyListeners();
  }

  void clearCurrentResult() {
    _currentResult      = null;
    _error              = null;
    _lastEpidemicResult = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}