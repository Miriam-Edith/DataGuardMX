import 'package:flutter/material.dart';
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
    try {
      final params = <String, dynamic>{
        if (queryText.trim().isNotEmpty) 'q': queryText.trim(),
        if (_selectedType.isNotEmpty) 'type': _selectedType,
      };
      final res = await api.search(params);
      final raw = (res['results'] as List?) ?? (res['data'] as List?) ?? [];
      _results = raw.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
