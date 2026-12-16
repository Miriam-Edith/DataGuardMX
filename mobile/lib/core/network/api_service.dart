import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/ci_pipeline.dart';
import '../config/api_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiService {
  static const _tokenKey = 'jwt_token';
  static const _refreshTokenKey = 'fb_refresh_token';
  static const _uidKey = 'fb_uid';
  static const _pendingOpsKey = 'fb_pending_ops';

  static const _authBase = 'https://identitytoolkit.googleapis.com/v1';
  static const _tokenRefreshUrl = 'https://securetoken.googleapis.com/v1/token';
  static const _firestoreBase =
      'https://firestore.googleapis.com/v1/projects/${ApiConfig.firebaseProjectId}/databases/(default)/documents';

  late final Dio _dio;
  void Function()? onUnauthorized;

  ApiService() {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );
  }

  Future<void> _writeStore(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  Future<String?> _readStore(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  Future<void> _deleteStore(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  Future<void> saveToken(String token) => _writeStore(_tokenKey, token);

  Future<String?> getToken() => _readStore(_tokenKey);

  Future<void> clearToken() async {
    await _deleteStore(_tokenKey);
    await _deleteStore(_refreshTokenKey);
    await _deleteStore(_uidKey);
  }

  Future<String?> _getUid() async {
    final stored = await _readStore(_uidKey);
    if (stored != null && stored.isNotEmpty) return stored;
    final raw = await _readStore('cached_user');
    if (raw != null) {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded['id'] != null) {
        return decoded['id'].toString();
      }
    }
    return null;
  }

  Future<bool> _useFirebaseMode() async {
    final base = await ApiConfig.getBaseUrl();
    return base.startsWith('firebase://');
  }

  bool _isOfflineError(Object error) {
    if (error is DioException) {
      return error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          (error.error?.toString().contains('SocketException') ?? false);
    }
    return error.toString().contains('SocketException');
  }

  String _extractFirebaseAuthError(DioException e) {
    final msg = e.response?.data?['error']?['message']?.toString() ?? '';
    switch (msg) {
      case 'EMAIL_NOT_FOUND':
      case 'INVALID_PASSWORD':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Correo electrónico o contraseña incorrectos.';
      case 'EMAIL_EXISTS':
        return 'Ya existe una cuenta registrada con este correo.';
      case 'WEAK_PASSWORD : Password should be at least 6 characters':
      case 'WEAK_PASSWORD':
        return 'La contraseña debe tener al menos 6 caracteres.';
      case 'INVALID_EMAIL':
        return 'El formato del correo electrónico no es válido.';
      case 'USER_DISABLED':
        return 'Esta cuenta ha sido deshabilitada.';
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return 'Demasiados intentos fallidos. Espera unos minutos.';
      case 'OPERATION_NOT_ALLOWED':
        return 'Habilita Correo/Contraseña en Firebase Console → Authentication.';
      default:
        if (_isOfflineError(e)) {
          return 'Sin conexión a internet. Verifica tu red.';
        }
        return msg.isNotEmpty
            ? 'Error Firebase: $msg'
            : 'Error de autenticación';
    }
  }

  String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    if (data is Map &&
        data['error'] is Map &&
        data['error']['message'] != null) {
      return _extractFirebaseAuthError(e);
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'Sin conexión con el servidor. Usando modo offline si hay datos locales.';
    }
    return e.message ?? 'Error en la comunicación';
  }

  Future<String?> _refreshIdTokenIfNeeded() async {
    final refreshToken = await _readStore(_refreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) return null;
    try {
      final res = await _dio.post(
        '$_tokenRefreshUrl?key=${ApiConfig.firebaseApiKey}',
        data: {'grant_type': 'refresh_token', 'refresh_token': refreshToken},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final idToken = res.data['id_token']?.toString();
      final nextRefresh = res.data['refresh_token']?.toString();
      final uid = res.data['user_id']?.toString();
      if (idToken != null && idToken.isNotEmpty) {
        await saveToken(idToken);
        if (nextRefresh != null) {
          await _writeStore(_refreshTokenKey, nextRefresh);
        }
        if (uid != null) {
          await _writeStore(_uidKey, uid);
        }
        return idToken;
      }
    } catch (_) {}
    return null;
  }

  Future<Response<dynamic>> _firestoreRequest(
    String path, {
    String method = 'GET',
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    var token = await getToken();
    try {
      return await _dio.request(
        '$_firestoreBase$path',
        data: data,
        queryParameters: queryParameters,
        options: Options(
          method: method,
          headers: token != null ? {'Authorization': 'Bearer $token'} : null,
        ),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        final refreshed = await _refreshIdTokenIfNeeded();
        if (refreshed != null) {
          return await _dio.request(
            '$_firestoreBase$path',
            data: data,
            queryParameters: queryParameters,
            options: Options(
              method: method,
              headers: {'Authorization': 'Bearer $refreshed'},
            ),
          );
        }
        onUnauthorized?.call();
      }
      rethrow;
    }
  }

  // ============================================
  // CONVERSIÓN FIRESTORE REST
  // ============================================
  Map<String, dynamic> _encodeFields(Map<String, dynamic> map) {
    final fields = <String, dynamic>{};
    map.forEach((key, value) {
      if (value == null) {
        fields[key] = {'nullValue': null};
      } else if (value is bool) {
        fields[key] = {'booleanValue': value};
      } else if (value is int) {
        fields[key] = {'integerValue': value.toString()};
      } else if (value is double) {
        fields[key] = {'doubleValue': value};
      } else {
        fields[key] = {'stringValue': value.toString()};
      }
    });
    return fields;
  }

  dynamic _decodeValue(dynamic raw) {
    if (raw is! Map) return null;
    if (raw.containsKey('stringValue')) return raw['stringValue'];
    if (raw.containsKey('booleanValue')) return raw['booleanValue'];
    if (raw.containsKey('integerValue')) {
      return int.tryParse(raw['integerValue'].toString()) ?? 0;
    }
    if (raw.containsKey('doubleValue')) {
      return (raw['doubleValue'] as num).toDouble();
    }
    if (raw.containsKey('timestampValue')) return raw['timestampValue'];
    if (raw.containsKey('nullValue')) return null;
    return null;
  }

  Map<String, dynamic> _decodeDoc(Map<String, dynamic> doc) {
    final name = doc['name']?.toString() ?? '';
    final id = name.contains('/') ? name.split('/').last : doc['id'];
    final out = <String, dynamic>{'id': id};
    final fields = doc['fields'];
    if (fields is Map) {
      fields.forEach((k, v) {
        out[k.toString()] = _decodeValue(v);
      });
    }
    return out;
  }

  Future<List<Map<String, dynamic>>> _runQuery(
    String collectionId, {
    String? eqUserId,
    String? orderByField,
    int? limitCount,
  }) async {
    final structured = <String, dynamic>{
      'from': [
        {'collectionId': collectionId},
      ],
      if (eqUserId != null)
        'where': {
          'fieldFilter': {
            'field': {'fieldPath': 'user_id'},
            'op': 'EQUAL',
            'value': {'stringValue': eqUserId},
          },
        },
      if (orderByField != null)
        'orderBy': [
          {
            'field': {'fieldPath': orderByField},
            'direction': 'DESCENDING',
          },
        ],
      if (limitCount != null) 'limit': limitCount,
    };

    final res = await _firestoreRequest(
      ':runQuery',
      method: 'POST',
      data: {'structuredQuery': structured},
    );

    final list = <Map<String, dynamic>>[];
    if (res.data is List) {
      for (final row in res.data as List) {
        if (row is Map && row['document'] is Map) {
          list.add(_decodeDoc(Map<String, dynamic>.from(row['document'])));
        }
      }
    }
    list.sort(
      (a, b) => (b['createdAt'] ?? '').toString().compareTo(
        (a['createdAt'] ?? '').toString(),
      ),
    );
    return list;
  }

  // ============================================
  // CACHE Y COLA OFFLINE (SharedPreferences)
  // ============================================
  Future<void> _saveCache(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
  }

  Future<List<dynamic>> _readCachedList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return [];
    final decoded = jsonDecode(raw);
    return decoded is List ? decoded : [];
  }

  Future<void> _enqueuePendingOp(Map<String, dynamic> op) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await _readCachedList(_pendingOpsKey);
    current.add(op);
    await prefs.setString(_pendingOpsKey, jsonEncode(current));
  }

  Future<void> _flushPendingOps() async {
    final prefs = await SharedPreferences.getInstance();
    final pending = await _readCachedList(_pendingOpsKey);
    if (pending.isEmpty) return;

    final remaining = <dynamic>[];
    for (final rawOp in pending) {
      if (rawOp is! Map) continue;
      final op = Map<String, dynamic>.from(rawOp);
      try {
        final type = op['type']?.toString();
        if (type == 'createReporte') {
          await _firestoreRequest(
            '/reportes',
            method: 'POST',
            data: {
              'fields': _encodeFields(Map<String, dynamic>.from(op['data'])),
            },
          );
        } else if (type == 'createConsentimiento') {
          await _firestoreRequest(
            '/consentimientos',
            method: 'POST',
            data: {
              'fields': _encodeFields(Map<String, dynamic>.from(op['data'])),
            },
          );
        } else if (type == 'markAlertaRead') {
          final id = op['id'].toString();
          await _firestoreRequest(
            '/alertas/$id?updateMask.fieldPaths=leida&updateMask.fieldPaths=updatedAt',
            method: 'PATCH',
            data: {
              'fields': _encodeFields({
                'leida': true,
                'updatedAt': DateTime.now().toUtc().toIso8601String(),
              }),
            },
          );
        } else if (type == 'revokeConsentimiento') {
          final id = op['id'].toString();
          await _firestoreRequest(
            '/consentimientos/$id?updateMask.fieldPaths=estado&updateMask.fieldPaths=updatedAt',
            method: 'PATCH',
            data: {
              'fields': _encodeFields({
                'estado': 'revocado',
                'updatedAt': DateTime.now().toUtc().toIso8601String(),
              }),
            },
          );
        }
      } catch (e) {
        if (_isOfflineError(e)) {
          remaining.add(op);
        }
      }
    }
    await prefs.setString(_pendingOpsKey, jsonEncode(remaining));
  }

  // ============================================
  // LEGACY HTTP REQUEST (cuando se configura servidor manual)
  // ============================================
  Future<dynamic> _legacyRequest(
    String path, {
    String method = 'GET',
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final baseUrl = await ApiConfig.getBaseUrl();
      final token = await getToken();
      final response = await _dio.request(
        '$baseUrl$path',
        data: data,
        queryParameters: queryParameters,
        options: Options(
          method: method,
          headers: token != null && token.isNotEmpty
              ? {'Authorization': 'Bearer $token'}
              : null,
        ),
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiException(_extractError(e), e.response?.statusCode);
    }
  }

  // ============================================
  // AUTH
  // ============================================
  Future<Map<String, dynamic>> login(String email, String password) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest(
        '/auth/login',
        method: 'POST',
        data: {'email': email, 'password': password},
      );
      return Map<String, dynamic>.from(res);
    }

    try {
      final res = await _dio.post(
        '$_authBase/accounts:signInWithPassword?key=${ApiConfig.firebaseApiKey}',
        data: {
          'email': email.trim(),
          'password': password,
          'returnSecureToken': true,
        },
      );
      final idToken = res.data['idToken'].toString();
      final refreshToken = res.data['refreshToken']?.toString() ?? '';
      final uid = res.data['localId'].toString();
      final displayName = res.data['displayName']?.toString();

      await saveToken(idToken);
      await _writeStore(_refreshTokenKey, refreshToken);
      await _writeStore(_uidKey, uid);

      final user = await _ensureFirestoreUser(
        uid: uid,
        email: email.trim(),
        nombre: displayName,
      );
      await _flushPendingOps();
      return {'token': idToken, 'user': user};
    } on DioException catch (e) {
      throw ApiException(_extractFirebaseAuthError(e), e.response?.statusCode);
    }
  }

  Future<Map<String, dynamic>> loginWithGoogle(String googleIdToken) async {
    if (!await _useFirebaseMode()) {
      throw ApiException('El acceso con Google requiere el servidor Firebase.');
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$_authBase/accounts:signInWithIdp?key=${ApiConfig.firebaseApiKey}',
        data: {
          'postBody': Uri(
            queryParameters: {
              'id_token': googleIdToken,
              'providerId': 'google.com',
            },
          ).query,
          'requestUri':
              'https://${ApiConfig.firebaseProjectId}.firebaseapp.com',
          'returnSecureToken': true,
        },
      );
      final data = response.data ?? {};
      final token = data['idToken'] as String?;
      final refreshToken = data['refreshToken'] as String?;
      final uid = data['localId'] as String?;
      final email = data['email'] as String?;
      if (token == null ||
          refreshToken == null ||
          uid == null ||
          email == null) {
        throw ApiException('Firebase no pudo completar el acceso con Google.');
      }

      try {
        await saveToken(token);
        await _writeStore(_refreshTokenKey, refreshToken);
        await _writeStore(_uidKey, uid);
        final user = await _ensureFirestoreUser(
          uid: uid,
          email: email,
          nombre: data['displayName'] as String?,
        );
        await _flushPendingOps();
        return {'token': token, 'user': user};
      } catch (_) {
        await clearToken();
        rethrow;
      }
    } on DioException catch (e) {
      throw ApiException(_extractFirebaseAuthError(e), e.response?.statusCode);
    }
  }

  Future<Map<String, dynamic>> _ensureFirestoreUser({
    required String uid,
    required String email,
    String? nombre,
    String role = 'ciudadano',
    String? empresaNombre,
    String? telefono,
  }) async {
    try {
      final snap = await _firestoreRequest('/usuarios/$uid');
      final existing = _decodeDoc(Map<String, dynamic>.from(snap.data));
      if (existing['is_active'] == false) {
        await clearToken();
        throw ApiException('Cuenta desactivada por un administrador.', 403);
      }
      await _saveCache('cache_profile_$uid', existing);
      return existing;
    } on DioException catch (e) {
      if (e.response?.statusCode != 404) {
        final fallback = {
          'id': uid,
          'email': email,
          'role': role,
          'nombre': (nombre != null && nombre.isNotEmpty)
              ? nombre
              : email.split('@').first,
          'is_active': true,
        };
        return fallback;
      }
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final safeRole = role == 'empresa' ? 'empresa' : 'ciudadano';
    final newUser = <String, dynamic>{
      'id': uid,
      'email': email,
      'nombre': (nombre != null && nombre.trim().isNotEmpty)
          ? nombre.trim()
          : email.split('@').first,
      'role': safeRole,
      'is_active': true,
      'createdAt': now,
      'updatedAt': now,
      if (empresaNombre != null && empresaNombre.trim().isNotEmpty)
        'empresa_nombre': empresaNombre.trim(),
      if (telefono != null && telefono.trim().isNotEmpty)
        'telefono': telefono.trim(),
    };

    await _firestoreRequest(
      '/usuarios/$uid',
      method: 'PATCH',
      data: {'fields': _encodeFields(newUser)},
    );

    // Alerta inicial de bienvenida
    try {
      await _firestoreRequest(
        '/alertas',
        method: 'POST',
        data: {
          'fields': _encodeFields({
            'user_id': uid,
            'mensaje': '🛡️ Bienvenido a DataGuardMX. Escanea tu correo o contraseña desde el panel para evaluar tu riesgo.',
            'severidad': 'baja',
            'leida': false,
            'createdAt': now,
          }),
        },
      );
    } catch (_) {}

    await _saveCache('cache_profile_$uid', newUser);
    return newUser;
  }

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String nombre,
    String role = 'ciudadano',
    String? empresaNombre,
    String? telefono,
  }) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest(
        '/auth/register',
        method: 'POST',
        data: {
          'email': email,
          'password': password,
          'nombre': nombre,
          'role': role,
          if (empresaNombre != null && empresaNombre.isNotEmpty)
            'empresa_nombre': empresaNombre,
          if (telefono != null && telefono.isNotEmpty) 'telefono': telefono,
        },
      );
      return Map<String, dynamic>.from(res);
    }

    try {
      final res = await _dio.post(
        '$_authBase/accounts:signUp?key=${ApiConfig.firebaseApiKey}',
        data: {
          'email': email.trim(),
          'password': password,
          'returnSecureToken': true,
        },
      );
      final idToken = res.data['idToken'].toString();
      final refreshToken = res.data['refreshToken']?.toString() ?? '';
      final uid = res.data['localId'].toString();

      await saveToken(idToken);
      await _writeStore(_refreshTokenKey, refreshToken);
      await _writeStore(_uidKey, uid);

      if (nombre.trim().isNotEmpty) {
        await _dio.post(
          '$_authBase/accounts:update?key=${ApiConfig.firebaseApiKey}',
          data: {
            'idToken': idToken,
            'displayName': nombre.trim(),
            'returnSecureToken': false,
          },
        );
      }

      final user = await _ensureFirestoreUser(
        uid: uid,
        email: email.trim(),
        nombre: nombre,
        role: role,
        empresaNombre: empresaNombre,
        telefono: telefono,
      );
      return {'message': 'Cuenta creada exitosamente', 'user': user};
    } on DioException catch (e) {
      throw ApiException(_extractFirebaseAuthError(e), e.response?.statusCode);
    }
  }

  Future<String> forgotPassword(String email) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest(
        '/auth/forgot-password',
        method: 'POST',
        data: {'email': email},
      );
      return res['message']?.toString() ?? 'Solicitud enviada';
    }

    try {
      await _dio.post(
        '$_authBase/accounts:sendOobCode?key=${ApiConfig.firebaseApiKey}',
        data: {'requestType': 'PASSWORD_RESET', 'email': email.trim()},
      );
      return 'Te enviamos un enlace de recuperación a tu correo electrónico.';
    } on DioException catch (e) {
      throw ApiException(_extractFirebaseAuthError(e), e.response?.statusCode);
    }
  }

  Future<void> logout() async {
    if (!await _useFirebaseMode()) {
      try {
        await _legacyRequest('/auth/logout', method: 'POST');
      } catch (_) {}
    }
    await clearToken();
  }

  // ============================================
  // PROFILE
  // ============================================
  Future<Map<String, dynamic>> getProfile() async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/profile');
      return Map<String, dynamic>.from(res);
    }
    final uid = await _getUid();
    if (uid == null) throw ApiException('Sesión no iniciada', 401);
    try {
      await _flushPendingOps();
      final snap = await _firestoreRequest('/usuarios/$uid');
      final doc = _decodeDoc(Map<String, dynamic>.from(snap.data));
      await _saveCache('cache_profile_$uid', doc);
      return {'user': doc};
    } catch (e) {
      final prefs = await SharedPreferences.getInstance();
      final cached =
          prefs.getString('cache_profile_$uid') ??
          prefs.getString('cached_user');
      if (cached != null) {
        return {'user': Map<String, dynamic>.from(jsonDecode(cached))};
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/profile', method: 'PUT', data: data);
      return Map<String, dynamic>.from(res);
    }
    final uid = await _getUid();
    if (uid == null) throw ApiException('Sesión no iniciada', 401);
    final now = DateTime.now().toUtc().toIso8601String();
    final updates = <String, dynamic>{
      if (data['nombre'] != null) 'nombre': data['nombre'].toString().trim(),
      if (data['telefono'] != null)
        'telefono': data['telefono'].toString().trim(),
      if (data['empresa_nombre'] != null)
        'empresa_nombre': data['empresa_nombre'].toString().trim(),
      'updatedAt': now,
    };

    final mask = updates.keys.map((k) => 'updateMask.fieldPaths=$k').join('&');
    await _firestoreRequest(
      '/usuarios/$uid?$mask',
      method: 'PATCH',
      data: {'fields': _encodeFields(updates)},
    );

    final fresh = await getProfile();
    return fresh;
  }

  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    if (!await _useFirebaseMode()) {
      await _legacyRequest(
        '/profile/change-password',
        method: 'POST',
        data: {'currentPassword': currentPassword, 'newPassword': newPassword},
      );
      return;
    }

    var token = await getToken();
    token ??= await _refreshIdTokenIfNeeded();
    if (token == null) throw ApiException('Vuelve a iniciar sesión.', 401);

    try {
      final res = await _dio.post(
        '$_authBase/accounts:update?key=${ApiConfig.firebaseApiKey}',
        data: {
          'idToken': token,
          'password': newPassword,
          'returnSecureToken': true,
        },
      );
      final nextToken = res.data['idToken']?.toString();
      if (nextToken != null) await saveToken(nextToken);
    } on DioException catch (e) {
      throw ApiException(_extractFirebaseAuthError(e), e.response?.statusCode);
    }
  }

  // ============================================
  // ALERTAS (Firestore + Caché Offline)
  // ============================================
  Future<List<dynamic>> getAlertas() async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/alertas');
      return res is List ? res : (res['alertas'] as List? ?? []);
    }
    final uid = await _getUid();
    if (uid == null) return [];
    final key = 'cache_alertas_$uid';
    try {
      await _flushPendingOps();
      final list = await _runQuery('alertas', eqUserId: uid);
      await _saveCache(key, list);
      return list;
    } catch (_) {
      return _readCachedList(key);
    }
  }

  Future<void> markAlertaRead(dynamic id) async {
    if (!await _useFirebaseMode()) {
      await _legacyRequest('/alertas/$id/read', method: 'PATCH');
      return;
    }
    final uid = await _getUid();
    final now = DateTime.now().toUtc().toIso8601String();
    try {
      await _firestoreRequest(
        '/alertas/$id?updateMask.fieldPaths=leida&updateMask.fieldPaths=updatedAt',
        method: 'PATCH',
        data: {
          'fields': _encodeFields({'leida': true, 'updatedAt': now}),
        },
      );
    } catch (e) {
      if (_isOfflineError(e)) {
        await _enqueuePendingOp({
          'type': 'markAlertaRead',
          'id': id.toString(),
        });
      } else {
        rethrow;
      }
    }
    if (uid != null) {
      final key = 'cache_alertas_$uid';
      final cached = await _readCachedList(key);
      final updated = cached.map((item) {
        if (item is Map && item['id'].toString() == id.toString()) {
          return {...item, 'leida': true, 'updatedAt': now};
        }
        return item;
      }).toList();
      await _saveCache(key, updated);
    }
  }

  // ============================================
  // REPORTES / INCIDENTES (Firestore + Caché Offline)
  // ============================================
  Future<bool> canManageReportes() => _useFirebaseMode();

  Future<void> updateReporte(
    String id, {
    required String tipo,
    required String ubicacion,
    required String descripcion,
  }) async {
    final path = await _editableReportePath(id);
    final fields = {
      'tipo_contaminante': tipo.trim(),
      'ubicacion': ubicacion.trim(),
      'descripcion': descripcion.trim(),
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
    if (fields['tipo_contaminante']!.isEmpty ||
        fields['tipo_contaminante']!.length > 120 ||
        fields['ubicacion']!.isEmpty ||
        fields['ubicacion']!.length > 300 ||
        fields['descripcion']!.isEmpty ||
        fields['descripcion']!.length > 2000) {
      throw ApiException('Revisa la longitud de los campos del incidente.');
    }
    final mask = fields.keys
        .map((key) => 'updateMask.fieldPaths=$key')
        .join('&');
    await _firestoreRequest(
      '$path?$mask&currentDocument.exists=true',
      method: 'PATCH',
      data: {'fields': _encodeFields(fields)},
    );
  }

  Future<void> deleteReporte(String id) async {
    final path = await _editableReportePath(id);
    await _firestoreRequest(path, method: 'DELETE');
    final uid = await _getUid();
    for (final key in ['cache_my_reportes_$uid', 'cache_all_reportes']) {
      final items = await _readCachedList(key);
      await _saveCache(
        key,
        items.where((item) => item is! Map || item['id'] != id).toList(),
      );
    }
  }

  Future<String> _editableReportePath(String id) async {
    if (!await canManageReportes()) {
      throw ApiException('Esta operación requiere el servicio Firebase.');
    }
    if (await _getUid() == null) throw ApiException('Sesión no iniciada', 401);
    if (id.isEmpty || id.startsWith('offline_') || id.contains('/')) {
      throw ApiException('El incidente debe estar sincronizado.');
    }
    return '/reportes/${Uri.encodeComponent(id)}';
  }

  Future<List<dynamic>> getMyReportes() async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/reportes');
      return res is List ? res : (res['reportes'] as List? ?? []);
    }
    final uid = await _getUid();
    if (uid == null) return [];
    final key = 'cache_my_reportes_$uid';
    try {
      await _flushPendingOps();
      final list = await _runQuery('reportes', eqUserId: uid);
      await _saveCache(key, list);
      return list;
    } catch (_) {
      return _readCachedList(key);
    }
  }

  Future<List<dynamic>> getAllReportes() async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/reportes/all');
      return res is List ? res : (res['reportes'] as List? ?? []);
    }
    const key = 'cache_all_reportes';
    try {
      await _flushPendingOps();
      final list = await _runQuery(
        'reportes',
        orderByField: 'createdAt',
        limitCount: 50,
      );
      await _saveCache(key, list);
      return list;
    } catch (_) {
      return _readCachedList(key);
    }
  }

  Future<Map<String, dynamic>> createReporte({
    required String tipo,
    required String ubicacion,
    required String descripcion,
    double? latitud,
    double? longitud,
  }) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest(
        '/reportes',
        method: 'POST',
        data: {
          'tipo_contaminante': tipo,
          'ubicacion': ubicacion,
          'descripcion': descripcion,
          'latitud': ?latitud,
          'longitud': ?longitud,
        },
      );
      return Map<String, dynamic>.from(res);
    }

    final uid = await _getUid();
    if (uid == null) throw ApiException('Sesión no iniciada', 401);
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = <String, dynamic>{
      'user_id': uid,
      'tipo_contaminante': tipo.trim(),
      'ubicacion': ubicacion.trim(),
      'descripcion': descripcion.trim(),
      'latitud': latitud,
      'longitud': longitud,
      'createdAt': now,
    };

    Map<String, dynamic> created;
    try {
      final res = await _firestoreRequest(
        '/reportes',
        method: 'POST',
        data: {'fields': _encodeFields(payload)},
      );
      created = _decodeDoc(Map<String, dynamic>.from(res.data));
    } catch (e) {
      if (_isOfflineError(e)) {
        await _enqueuePendingOp({'type': 'createReporte', 'data': payload});
        created = {
          'id': 'offline_${DateTime.now().millisecondsSinceEpoch}',
          ...payload,
        };
      } else {
        rethrow;
      }
    }

    final myList = await _readCachedList('cache_my_reportes_$uid');
    await _saveCache('cache_my_reportes_$uid', [created, ...myList]);
    final allList = await _readCachedList('cache_all_reportes');
    await _saveCache('cache_all_reportes', [created, ...allList]);
    return created;
  }

  // ============================================
  // CONSENTIMIENTOS ARCO (Firestore + Caché Offline)
  // ============================================
  Future<List<dynamic>> getConsentimientos() async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/consentimientos');
      return res is List ? res : (res['consentimientos'] as List? ?? []);
    }
    final uid = await _getUid();
    if (uid == null) return [];
    final key = 'cache_consentimientos_$uid';
    try {
      await _flushPendingOps();
      final list = await _runQuery('consentimientos', eqUserId: uid);
      await _saveCache(key, list);
      return list;
    } catch (_) {
      return _readCachedList(key);
    }
  }

  Future<Map<String, dynamic>> createConsentimiento(
    Map<String, dynamic> data,
  ) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest(
        '/consentimientos',
        method: 'POST',
        data: data,
      );
      return Map<String, dynamic>.from(res);
    }

    final uid = await _getUid();
    if (uid == null) throw ApiException('Sesión no iniciada', 401);
    final now = DateTime.now().toUtc().toIso8601String();
    final empresa = (data['empresa'] ?? data['empresa_nombre'] ?? 'Empresa')
        .toString()
        .trim();
    final finalidad = (data['finalidad'] ?? 'Atención a clientes')
        .toString()
        .trim();
    final vigencia = (data['vigencia'] ?? '1 año').toString().trim();

    final payload = <String, dynamic>{
      'user_id': uid,
      'empresa': empresa,
      'finalidad': finalidad,
      'vigencia': vigencia,
      'estado': 'activo',
      'createdAt': now,
    };

    Map<String, dynamic> created;
    try {
      final res = await _firestoreRequest(
        '/consentimientos',
        method: 'POST',
        data: {'fields': _encodeFields(payload)},
      );
      created = _decodeDoc(Map<String, dynamic>.from(res.data));
    } catch (e) {
      if (_isOfflineError(e)) {
        await _enqueuePendingOp({
          'type': 'createConsentimiento',
          'data': payload,
        });
        created = {
          'id': 'offline_${DateTime.now().millisecondsSinceEpoch}',
          ...payload,
        };
      } else {
        rethrow;
      }
    }

    final key = 'cache_consentimientos_$uid';
    final cached = await _readCachedList(key);
    await _saveCache(key, [created, ...cached]);
    return created;
  }

  Future<void> revokeConsentimiento(dynamic id) async {
    if (!await _useFirebaseMode()) {
      await _legacyRequest('/consentimientos/$id', method: 'DELETE');
      return;
    }
    final uid = await _getUid();
    final now = DateTime.now().toUtc().toIso8601String();
    try {
      await _firestoreRequest(
        '/consentimientos/$id?updateMask.fieldPaths=estado&updateMask.fieldPaths=updatedAt',
        method: 'PATCH',
        data: {
          'fields': _encodeFields({'estado': 'revocado', 'updatedAt': now}),
        },
      );
    } catch (e) {
      if (_isOfflineError(e)) {
        await _enqueuePendingOp({
          'type': 'revokeConsentimiento',
          'id': id.toString(),
        });
      } else {
        rethrow;
      }
    }
    if (uid != null) {
      final key = 'cache_consentimientos_$uid';
      final cached = await _readCachedList(key);
      final updated = cached.map((item) {
        if (item is Map && item['id'].toString() == id.toString()) {
          return {...item, 'estado': 'revocado', 'updatedAt': now};
        }
        return item;
      }).toList();
      await _saveCache(key, updated);
    }
  }

  // ============================================
  // SECURITY / BREACHES (Autónomo + Caché Offline)
  // ============================================
  Future<Map<String, dynamic>> checkMyBreaches() async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/security/breaches/me');
      return Map<String, dynamic>.from(res);
    }

    final profile = await getProfile().catchError((_) => <String, dynamic>{});
    final email = profile['user']?['email']?.toString() ?? '';
    final myReports = await getMyReportes();
    var externalCount = 0;
    var source = 'Firestore';

    if (email.isNotEmpty) {
      try {
        final res = await _dio.get(
          'https://api.xposedornot.com/v1/check-email/${Uri.encodeComponent(email)}',
        );
        final data = res.data;
        final list = (data is Map)
            ? (data['ExposedBreaches']?['breachesDetails'] ??
                  data['breaches'] ??
                  [])
            : [];
        if (list is List) externalCount = list.length;
        source = 'XposedOrNot + Firestore';
      } catch (_) {
        source = 'Caché local / Firestore';
      }
    }

    final count = externalCount + myReports.length;
    return {'found': count > 0, 'count': count, 'source': source};
  }

  Future<Map<String, dynamic>> performFullSecurityCheck() async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/security/full-check');
      return Map<String, dynamic>.from(res);
    }

    final alertas = await getAlertas();
    final reportes = await getMyReportes();
    final unread = alertas.where((a) => a is Map && a['leida'] != true).length;
    final score = (15 + unread * 15 + reportes.length * 10).clamp(5, 100);
    final level = unread >= 3
        ? 'alto'
        : unread >= 1
        ? 'medio'
        : 'bajo';
    return {
      'score': score,
      'riskScore': score,
      'riskLevel': level,
      'unreadAlerts': unread,
    };
  }

  Future<List<dynamic>> getLatestBreaches({int limit = 10}) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest(
        '/security/breaches/latest',
        queryParameters: {'limit': limit},
      );
      if (res is List) return res;
      if (res is Map && res['breaches'] is List) return res['breaches'];
      return [];
    }

    final all = await getAllReportes();
    return all.take(limit).map((r) {
      final m = Map<String, dynamic>.from(r as Map);
      return {
        'id': m['id'],
        'name': m['tipo_contaminante'] ?? 'Incidente',
        'domain': m['ubicacion'] ?? 'México',
        'description': m['descripcion'] ?? '',
        'date': m['createdAt'] ?? '',
      };
    }).toList();
  }

  Future<Map<String, dynamic>> checkPasswordLeak(String password) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest(
        '/security/check-password',
        method: 'POST',
        data: {'password': password},
      );
      return Map<String, dynamic>.from(res);
    }

    try {
      final hash = _sha1Hex(utf8.encode(password)).toUpperCase();
      final prefix = hash.substring(0, 5);
      final suffix = hash.substring(5);
      final res = await _dio.get<String>(
        'https://api.pwnedpasswords.com/range/$prefix',
        options: Options(responseType: ResponseType.plain),
      );
      var count = 0;
      for (final line in (res.data ?? '').split(RegExp(r'\r?\n'))) {
        final parts = line.split(':');
        if (parts.length == 2 && parts[0].trim().toUpperCase() == suffix) {
          count = int.tryParse(parts[1].trim()) ?? 1;
          break;
        }
      }
      return {
        'pwned': count > 0,
        'count': count,
        'message': count > 0
            ? '⚠️ Contraseña filtrada $count veces. Cámbiala cuanto antes.'
            : '✅ Esta contraseña no aparece en filtraciones de HIBP.',
      };
    } catch (_) {
      return {
        'pwned': false,
        'count': 0,
        'message': '📡 Sin conexión: la verificación HIBP requiere internet.',
      };
    }
  }

  Future<Map<String, dynamic>> checkUrlSafety(String url) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest(
        '/security/check-url',
        method: 'POST',
        data: {'url': url},
      );
      return Map<String, dynamic>.from(res);
    }

    final normalized =
        RegExp(r'^https?://', caseSensitive: false).hasMatch(url.trim())
        ? url.trim()
        : 'https://${url.trim()}';
    final uri = Uri.tryParse(normalized);
    final host = (uri?.host ?? '').toLowerCase();
    final riskyTlds = [
      '.zip',
      '.mov',
      '.tk',
      '.ml',
      '.ga',
      '.cf',
      '.gq',
      '.top',
      '.xyz',
    ];
    final phishWords = [
      'login',
      'verify',
      'sat-mx',
      'bancomer',
      'bbva-seguro',
      'actualiza',
    ];

    final isIp = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(host);
    final hasPuny = host.contains('xn--');
    final riskyTld = riskyTlds.any(host.endsWith);
    final hasPhish = phishWords.any(
      (w) => normalized.toLowerCase().contains(w),
    );
    final noHttps = uri?.scheme != 'https';

    var dnsOk = true;
    try {
      final doh = await _dio.get(
        'https://cloudflare-dns.com/dns-query',
        queryParameters: {'name': host, 'type': 'A'},
        options: Options(headers: {'accept': 'application/dns-json'}),
      );
      if (doh.data is Map && doh.data['Status'] != null) {
        dnsOk = doh.data['Status'] == 0;
      }
    } catch (_) {}

    final malicious =
        host.isEmpty || isIp || hasPuny || riskyTld || hasPhish || !dnsOk;
    return {
      'malicious': malicious,
      'message': malicious
          ? '⚠️ Enlace sospechoso ($host). Evita ingresar datos personales.'
          : noHttps
          ? '⚠️ El sitio no usa HTTPS.'
          : '✅ $host pasó las validaciones básicas.',
    };
  }

  Future<Map<String, dynamic>> reverseGeocode(double lat, double lon) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest(
        '/security/reverse-geocode',
        queryParameters: {'lat': lat, 'lon': lon},
      );
      return Map<String, dynamic>.from(res);
    }

    try {
      final res = await _dio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {'format': 'json', 'lat': lat, 'lon': lon},
        options: Options(headers: {'User-Agent': 'DataGuardMX/1.0'}),
      );
      final name = (res.data is Map ? res.data['display_name'] : null)
          ?.toString();
      return {
        'displayName':
            name ?? '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}',
      };
    } catch (_) {
      return {
        'displayName': '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}',
      };
    }
  }

  // ============================================
  // CI PIPELINE AGENT
  // ============================================
  Future<CiPipeline> getCIPipeline() async {
    const base =
        'https://api.github.com/repos/Miriam-Edith/DataGuardMX/actions';
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Accept': 'application/vnd.github+json'},
      ),
    );

    try {
      final response = await dio.get<Map<String, dynamic>>(
        '$base/workflows/ci.yml/runs',
        queryParameters: {'per_page': 1},
      );
      final runs =
          response.data?['workflow_runs'] as List<dynamic>? ?? const [];
      final run = runs.whereType<Map<String, dynamic>>().firstOrNull;
      if (run == null || run['id'] is! int) {
        throw ApiException('GitHub todavía no registra ejecuciones de CI.');
      }
      final jobsResponse = await dio.get<Map<String, dynamic>>(
        '$base/runs/${run['id']}/jobs',
        queryParameters: {'filter': 'latest', 'per_page': 100},
      );
      final jobs = jobsResponse.data?['jobs'] as List<dynamic>? ?? const [];
      return CiPipeline.fromGitHub(run, jobs);
    } on DioException catch (error) {
      final code = error.response?.statusCode;
      throw ApiException(
        code == 403 || code == 429
            ? 'GitHub limitó las consultas. Intenta actualizar más tarde.'
            : 'No se pudo consultar GitHub Actions. Revisa la conexión.',
        code,
      );
    } finally {
      dio.close();
    }
  }

  // ============================================
  // CHATBOT (Guardia IA local)
  // ============================================
  Future<Map<String, dynamic>> sendChatbotMessage({
    required String message,
    required dynamic userId,
    Map<String, dynamic> context = const {},
    List<Map<String, String>> history = const [],
  }) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest(
        '/chatbot/message',
        method: 'POST',
        data: {
          'message': message,
          'userId': userId,
          'context': context,
          'history': history,
        },
      );
      return Map<String, dynamic>.from(res);
    }

    final normalized = message.toLowerCase().trim();
    if (normalized.contains('arco') || normalized.contains('derecho')) {
      return {
        'reply': '🔐 Derechos ARCO (LFPDPPP): Acceso, Rectificación, Cancelación y Oposición. Puedes gestionarlos desde la pestaña Consentimientos incluso sin conexión.',
      };
    }
    if (normalized.contains('riesgo') || normalized.contains('alerta')) {
      final check = await performFullSecurityCheck();
      return {
        'reply':
            '📊 Tu nivel de riesgo actual es ${(check['riskLevel'] ?? 'bajo').toString().toUpperCase()} (puntaje ${check['score']}/100, ${check['unreadAlerts']} alerta(s) sin leer).',
      };
    }
    if (normalized.contains('report') || normalized.contains('incidente')) {
      return {
        'reply': '📝 Entra a Incidentes para registrar filtraciones, phishing o suplantación con ubicación GPS. Si estás sin internet se guardará en tu dispositivo.',
      };
    }
    return {
      'reply': '🛡️ Soy Guardia IA (modo autónomo Firebase). Pregúntame por tu "riesgo", "derechos ARCO" o cómo "reportar incidente".',
    };
  }

  // ============================================
  // SEARCH & ADMIN & EXPORT
  // ============================================
  Future<Map<String, dynamic>> search(Map<String, dynamic> params) async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/search', queryParameters: params);
      return Map<String, dynamic>.from(res);
    }

    final q = (params['q'] ?? '').toString().trim().toLowerCase();
    final type = (params['type'] ?? '').toString().trim().toLowerCase();
    final reportes = type == 'consentimiento'
        ? <dynamic>[]
        : await getMyReportes();
    final consents = type == 'incidente'
        ? <dynamic>[]
        : await getConsentimientos();
    final combined = [...reportes, ...consents];
    final filtered = q.isEmpty
        ? combined
        : combined
              .where((item) => jsonEncode(item).toLowerCase().contains(q))
              .toList();
    return {'results': filtered};
  }

  Future<Map<String, dynamic>> getSearchFilterOptions() async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/search/filters');
      return Map<String, dynamic>.from(res);
    }
    return {
      'types': ['incidente', 'consentimiento'],
    };
  }

  Future<List<dynamic>> getUsers() async {
    if (!await _useFirebaseMode()) {
      final res = await _legacyRequest('/users');
      return res is List ? res : (res['users'] as List? ?? []);
    }
    final res = await _firestoreRequest('/usuarios');
    final docs = (res.data is Map ? res.data['documents'] : null);
    if (docs is! List) return [];
    return docs
        .whereType<Map>()
        .map((d) => _decodeDoc(Map<String, dynamic>.from(d)))
        .toList();
  }

  Future<void> updateUserStatus(dynamic id, bool isActive) async {
    if (!await _useFirebaseMode()) {
      await _legacyRequest(
        '/users/$id/status',
        method: 'PATCH',
        data: {'is_active': isActive},
      );
      return;
    }
    final now = DateTime.now().toUtc().toIso8601String();
    await _firestoreRequest(
      '/usuarios/$id?updateMask.fieldPaths=is_active&updateMask.fieldPaths=updatedAt',
      method: 'PATCH',
      data: {
        'fields': _encodeFields({'is_active': isActive, 'updatedAt': now}),
      },
    );
  }

  Future<XFile> downloadPdf(String endpoint, String filename) async {
    if (!await _useFirebaseMode()) {
      try {
        final baseUrl = await ApiConfig.getBaseUrl();
        final dir = await getTemporaryDirectory();
        final filePath = '${dir.path}/$filename';
        final token = await getToken();
        await _dio.download(
          '$baseUrl$endpoint',
          filePath,
          queryParameters: token != null ? {'token': token} : null,
        );
        return XFile(filePath);
      } on DioException catch (e) {
        throw ApiException(_extractError(e), e.response?.statusCode);
      }
    }

    final safeName = filename.replaceAll('.pdf', '.txt');
    final isConsents =
        endpoint.contains('consentimiento') || endpoint.contains('arco');
    final items = isConsents
        ? await getConsentimientos()
        : await getMyReportes();
    final buffer = StringBuffer()
      ..writeln('DATAGUARDMX - REPORTE LOCAL')
      ..writeln('Generado: ${DateTime.now().toIso8601String()}')
      ..writeln('Registros: ${items.length}')
      ..writeln('----------------------------------------');
    for (final item in items) {
      buffer.writeln(jsonEncode(item));
    }
    final bytes = Uint8List.fromList(utf8.encode(buffer.toString()));
    if (!kIsWeb) {
      final dir = await getTemporaryDirectory();
      final outPath = '${dir.path}/$safeName';
      final xfile = XFile.fromData(
        bytes,
        name: safeName,
        mimeType: 'text/plain',
      );
      await xfile.saveTo(outPath);
      return XFile(outPath);
    }
    return XFile.fromData(bytes, name: safeName, mimeType: 'text/plain');
  }

  // ============================================
  // SHA-1 PURO DART (RFC 3174 para HIBP k-anonimato)
  // ============================================
  String _sha1Hex(List<int> input) {
    final bytes = List<int>.from(input);
    final bitLen = bytes.length * 8;
    bytes.add(0x80);
    while ((bytes.length % 64) != 56) {
      bytes.add(0);
    }
    for (var shift = 56; shift >= 0; shift -= 8) {
      bytes.add((bitLen >> shift) & 0xff);
    }

    var h0 = 0x67452301;
    var h1 = 0xEFCDAB89;
    var h2 = 0x98BADCFE;
    var h3 = 0x10325476;
    var h4 = 0xC3D2E1F0;
    const mask = 0xffffffff;

    int rotl(int n, int s) => ((n << s) | ((n & mask) >> (32 - s))) & mask;

    final w = List<int>.filled(80, 0);
    for (var i = 0; i < bytes.length; i += 64) {
      for (var j = 0; j < 16; j++) {
        w[j] =
            (bytes[i + j * 4] << 24) |
            (bytes[i + j * 4 + 1] << 16) |
            (bytes[i + j * 4 + 2] << 8) |
            bytes[i + j * 4 + 3];
      }
      for (var j = 16; j < 80; j++) {
        w[j] = rotl(w[j - 3] ^ w[j - 8] ^ w[j - 14] ^ w[j - 16], 1);
      }

      var a = h0, b = h1, c = h2, d = h3, e = h4;
      for (var j = 0; j < 80; j++) {
        int f, k;
        if (j < 20) {
          f = (b & c) | ((~b) & d);
          k = 0x5A827999;
        } else if (j < 40) {
          f = b ^ c ^ d;
          k = 0x6ED9EBA1;
        } else if (j < 60) {
          f = (b & c) | (b & d) | (c & d);
          k = 0x8F1BBCDC;
        } else {
          f = b ^ c ^ d;
          k = 0xCA62C1D6;
        }
        final temp = (rotl(a, 5) + f + e + k + w[j]) & mask;
        e = d;
        d = c;
        c = rotl(b, 30);
        b = a;
        a = temp;
      }
      h0 = (h0 + a) & mask;
      h1 = (h1 + b) & mask;
      h2 = (h2 + c) & mask;
      h3 = (h3 + d) & mask;
      h4 = (h4 + e) & mask;
    }

    String hex32(int v) => (v & mask).toRadixString(16).padLeft(8, '0');
    return '${hex32(h0)}${hex32(h1)}${hex32(h2)}${hex32(h3)}${hex32(h4)}';
  }
}
