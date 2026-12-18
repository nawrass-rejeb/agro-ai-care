import 'package:uuid/uuid.dart';
import 'tflite_service.dart';
import 'api_service.dart';
import 'database_service.dart';
import 'map_service.dart';
import '../models/models.dart';
import 'package:flutter/foundation.dart';

enum AnalysisSource { local, api, none }

class AnalysisResult {
  final DiagnosisResult? diagnosis;
  final AnalysisSource   source;
  final String?          errorMessage;

  AnalysisResult({this.diagnosis, required this.source, this.errorMessage});
  bool get success => diagnosis != null;
}

class AnalysisService {
  static final AnalysisService _instance = AnalysisService._internal();
  factory AnalysisService() => _instance;
  AnalysisService._internal();

  final _tflite = TFLiteService();
  final _api    = ApiService();
  final _db     = DatabaseService();
  final _uuid   = const Uuid();

  Future<void> init() async {
    _api.init();
    await _tflite.loadModel();
  }

  // ✅ userId ajouté
  Future<AnalysisResult> analyze(String imagePath, {required String userId}) async {

    if (_tflite.isLoaded) {
      final result = await _tflite.analyzeImage(imagePath);
      if (result != null) {
        await _save(result, userId: userId); // ✅
        return AnalysisResult(diagnosis: result, source: AnalysisSource.local);
      }
    }

    if (await _api.isConnected()) {
      final result = await _api.analyzeImageApi(imagePath);
      if (result != null) {
        await _save(result, userId: userId); // ✅
        return AnalysisResult(diagnosis: result, source: AnalysisSource.api);
      }
    }

    return AnalysisResult(
      source: AnalysisSource.none,
      errorMessage: 'Analyse impossible. Vérifiez votre connexion.',
    );
  }

  // ✅ userId ajouté
  Future<void> _save(DiagnosisResult result, {required String userId}) async {
    await _db.insertHistory(
      HistoryItem(
        id:        _uuid.v4(),
        result:    result,
        createdAt: DateTime.now(),
      ),
      userId: userId, // ✅
    );

    if (!result.isHealthy) {
      try {
        final position = await MapService.instance.getCurrentPosition();
        if (position != null) {
          await MapService.instance.reportDisease(
            diseaseName: result.diseaseName,
            plantName:   result.plantName,
            latitude:    position.latitude,
            longitude:   position.longitude,
            severity:    result.severity,
          );
        }
      } catch (e) {
        debugPrint('Erreur signalement carte: $e');
      }
    }
  }

  // ✅ userId ajouté partout
  Future<List<HistoryItem>> getHistory({required String userId, int limit = 50}) =>
      _db.getHistory(userId: userId, limit: limit);

  Future<void> deleteHistoryItem(String id, {required String userId}) =>
      _db.deleteHistory(id, userId: userId);

  Future<void> clearHistory({required String userId}) =>
      _db.clearAllHistory(userId: userId);

  Future<int> getHistoryCount({required String userId}) =>
      _db.getHistoryCount(userId: userId);
}