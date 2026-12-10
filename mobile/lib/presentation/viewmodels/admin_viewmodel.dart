import 'package:flutter/material.dart';
import '../../core/network/api_service.dart';
import '../../domain/models/models.dart';

class AdminViewModel extends ChangeNotifier {
  final ApiService api;

  AdminViewModel(this.api);

  bool _isLoading = false;
  String? _error;
  List<UserModel> _users = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<UserModel> get users => _users;

  Future<void> loadUsers() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final list = await api.getUsers();
      _users = list
          .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleUserStatus(dynamic userId, bool nextStatus) async {
    await api.updateUserStatus(userId, nextStatus);
    await loadUsers();
  }
}
