import 'package:flutter/material.dart';
import '../../core/network/api_service.dart';

class CIAgentViewModel extends ChangeNotifier {
  final ApiService api;

  CIAgentViewModel(this.api);

  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _pipeline;
  String _agentReply = '';
  List<String> _recommendations = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic>? get pipeline => _pipeline;
  String get agentReply => _agentReply;
  List<String> get recommendations => _recommendations;

  List<Map<String, dynamic>> get stages {
    final raw = _pipeline?['stages'];
    if (raw is List) {
      return raw.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  String get overallStatus =>
      _pipeline?['overallStatus']?.toString() ?? 'success';

  Future<void> loadPipeline() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _pipeline = await api.getCIPipeline();
      _agentReply = _pipeline?['agentSummary']?.toString() ?? '';
      _recommendations = [];
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> analyze({
    String prompt = '',
    bool runLiveChecks = false,
    String? simulateFailureStage,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await api.analyzeCIPipeline(
        prompt: prompt,
        runLiveChecks: runLiveChecks,
        simulateFailureStage: simulateFailureStage,
      );
      _pipeline = res;
      _agentReply = res['agentReply']?.toString() ?? '';
      final recs = res['recommendations'];
      _recommendations =
          recs is List ? recs.map((e) => e.toString()).toList() : [];
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
