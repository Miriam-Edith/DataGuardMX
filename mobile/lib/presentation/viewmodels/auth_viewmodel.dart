import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_service.dart';
import '../../domain/models/models.dart';

class AuthViewModel extends ChangeNotifier {
  static const _googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '223176304972-4vqg739p2knoigrj43v6rmjfotvskd1k.apps.googleusercontent.com',
  );
  static Future<void>? _googleInitialization;
  bool _signedInWithGoogle = false;

  bool get supportsGoogleSignIn =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const _userKey = 'cached_user';
  final ApiService api;

  UserModel? _user;
  bool _isInitializing = true;
  bool _isLoading = false;
  String? _error;

  AuthViewModel({required this.api}) {
    api.onUnauthorized = () => logout(silent: true);
  }

  UserModel? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> init() async {
    _isInitializing = true;
    notifyListeners();
    try {
      final token = await api.getToken();
      if (token != null && token.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final cached = prefs.getString(_userKey);
        if (cached != null) {
          _user = UserModel.fromJson(jsonDecode(cached));
        }
        try {
          final profile = await api.getProfile();
          final userData = profile['user'] ?? profile;
          _user = UserModel.fromJson(Map<String, dynamic>.from(userData));
          await _cacheUser(_user!);
        } on ApiException catch (e) {
          if (e.statusCode == 401 || e.statusCode == 403) {
            await logout(silent: true);
          }
        }
      }
    } catch (_) {
      // Keep cached user if offline
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> loginWithGoogle() async {
    if (_isLoading || !supportsGoogleSignIn) return false;
    return _authenticate(() async {
      if (_googleWebClientId.isEmpty) {
        throw ApiException('Falta configurar GOOGLE_WEB_CLIENT_ID.');
      }
      final google = GoogleSignIn.instance;
      await (_googleInitialization ??= google.initialize(
        serverClientId: _googleWebClientId,
      ));
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw ApiException('Google no devolvió un token de identidad.');
      }
      final result = await api.loginWithGoogle(idToken);
      _signedInWithGoogle = true;
      return result;
    });
  }

  Future<bool> login(String email, String password) =>
      _authenticate(() => api.login(email.trim(), password));

  Future<bool> _authenticate(
    Future<Map<String, dynamic>> Function() request,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await request();
      final token = res['token']?.toString();
      final userData = res['user'];
      if (token == null || userData == null) {
        throw ApiException('Respuesta de autenticación incompleta');
      }
      await api.saveToken(token);
      final user = UserModel.fromJson(Map<String, dynamic>.from(userData));
      await _cacheUser(user);
      _user = user;
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) {
        _error = 'No se pudo acceder con Google (${e.code.name}).';
      }
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String nombre,
    String role = 'ciudadano',
    String? empresaNombre,
    String? telefono,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await api.register(
        email: email.trim(),
        password: password,
        nombre: nombre.trim(),
        role: role,
        empresaNombre: empresaNombre?.trim(),
        telefono: telefono?.trim(),
      );
      return await login(email, password);
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> forgotPassword(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      return await api.forgotPassword(email.trim());
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String nombre,
    String? telefono,
    String? empresaNombre,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await api.updateProfile({
        'nombre': nombre.trim(),
        if (telefono != null) 'telefono': telefono.trim(),
        if (empresaNombre != null) 'empresa_nombre': empresaNombre.trim(),
      });
      final userData = res['user'] ?? res;
      if (userData is Map) {
        _user = UserModel.fromJson(Map<String, dynamic>.from(userData));
        await _cacheUser(_user!);
      }
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> changePassword(String currentPass, String newPass) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await api.changePassword(currentPass, newPass);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout({bool silent = false}) async {
    if (!silent) {
      await api.logout();
    } else {
      await api.clearToken();
    }
    if (_signedInWithGoogle) {
      _signedInWithGoogle = false;
      try {
        await GoogleSignIn.instance.signOut();
      } on GoogleSignInException {
        // La sesión de la aplicación ya se cerró.
      }
    }
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    notifyListeners();
  }

  Future<void> _cacheUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }
}
