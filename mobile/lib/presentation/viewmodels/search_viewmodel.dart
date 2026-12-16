import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../../core/network/api_service.dart';

class SearchViewModel extends ChangeNotifier {
  final ApiService api;

  SearchViewModel(this.api);

  bool _isLoading = false;
  String? _error;
  String _selectedType = '';
  List<Map<String, dynamic>> _results = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  String get selectedType => _selectedType;
  List<Map<String, dynamic>> get results => _results;

  void setType(String type) {
    _selectedType = type;
    notifyListeners();
  }

  Future<void> search(String queryText) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    const monitor = bool.fromEnvironment('DATAGUARD_MONITOR_QA') && kDebugMode;
    final clock = monitor ? (Stopwatch()..start()) : null;
    final trace = monitor ? developer.TimelineTask() : null;
    trace?.start('dataguard.search');
    var outcome = 'error';

    try {
      final params = <String, dynamic>{
        if (queryText.trim().isNotEmpty) 'q': queryText.trim(),
        if (_selectedType.isNotEmpty) 'type': _selectedType,
      };
      trace?.start('dataguard.search.api');
      final Map<String, dynamic> res;
      try {
        res = await api.search(params);
      } finally {
        trace?.finish();
      }
      final raw = (res['results'] as List?) ?? (res['data'] as List?) ?? [];
      _results = raw.map((e) => Map<String, dynamic>.from(e)).toList();
      outcome = 'ok';
    } catch (e) {
      _error = e.toString();
    } finally {
      if (clock != null) {
        clock.stop();
        final duration = clock.elapsedMilliseconds;
        trace?.finish(arguments: {'outcome': outcome, 'duration_ms': duration});
        debugPrint('dataguard.search outcome=$outcome duration_ms=$duration');
      }
      _isLoading = false;
      notifyListeners();
    }
  }
}
