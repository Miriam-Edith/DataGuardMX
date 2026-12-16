import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/network/api_service.dart';
import '../../domain/models/models.dart';

class DashboardViewModel extends ChangeNotifier {
  final ApiService api;

  DashboardViewModel(this.api);

  bool _isLoading = false;
  String? _error;

  List<AlertaModel> _alertas = [];
  bool _canManageReportes = false;
  List<ReporteModel> _myReportes = [];
  List<ReporteModel> _allReportes = [];
  List<ConsentimientoModel> _consentimientos = [];
  List<Map<String, dynamic>> _latestBreaches = [];
  Map<String, dynamic>? _securityCheck;
  Map<String, dynamic>? _myBreaches;

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<AlertaModel> get alertas => _alertas;
  bool get canManageReportes => _canManageReportes;
  List<ReporteModel> get myReportes => _myReportes;
  List<ReporteModel> get allReportes => _allReportes;
  List<ConsentimientoModel> get consentimientos => _consentimientos;
  List<Map<String, dynamic>> get latestBreaches => _latestBreaches;
  Map<String, dynamic>? get securityCheck => _securityCheck;
  Map<String, dynamic>? get myBreaches => _myBreaches;

  int get alertasNoLeidas => _alertas.where((a) => !a.leida).length;
  int get consentimientosActivos =>
      _consentimientos.where((c) => c.estado == 'activo').length;

  int get riskScore {
    final fromCheck = _securityCheck?['score'] ?? _securityCheck?['riskScore'];
    if (fromCheck is num) return fromCheck.toInt().clamp(0, 100);
    final score = 15 + (alertasNoLeidas * 15) + (_myReportes.length * 10);
    return score.clamp(5, 100);
  }

  Future<void> loadAll() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _canManageReportes = await api.canManageReportes();
      final results = await Future.wait([
        api.getAlertas().catchError((_) => <dynamic>[]),
        api.getMyReportes().catchError((_) => <dynamic>[]),
        api.getAllReportes().catchError((_) => <dynamic>[]),
        api.getConsentimientos().catchError((_) => <dynamic>[]),
        api.getLatestBreaches(limit: 8).catchError((_) => <dynamic>[]),
        api
            .performFullSecurityCheck()
            .then<Map<String, dynamic>?>((v) => v)
            .catchError((_) => null),
      ]);

      _alertas = (results[0] as List)
          .map((e) => AlertaModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      _myReportes = (results[1] as List)
          .map((e) => ReporteModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      _allReportes = (results[2] as List)
          .map((e) => ReporteModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      _consentimientos = (results[3] as List)
          .map(
            (e) => ConsentimientoModel.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
      _latestBreaches = (results[4] as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _securityCheck = results[5] as Map<String, dynamic>?;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  DateTime? _lastScanAt;
  DateTime? get lastScanAt => _lastScanAt;

  Future<bool> scanMyBreaches() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _myBreaches = await api.checkMyBreaches();
      _lastScanAt = DateTime.now();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markAlertaRead(dynamic id) async {
    await api.markAlertaRead(id);
    _alertas = _alertas
        .map(
          (a) => a.id == id
              ? AlertaModel(
                  id: a.id,
                  mensaje: a.mensaje,
                  severidad: a.severidad,
                  leida: true,
                  creadoEn: a.creadoEn,
                )
              : a,
        )
        .toList();
    notifyListeners();
  }

  Future<void> createReporte({
    required String tipo,
    required String ubicacion,
    required String descripcion,
    double? latitud,
    double? longitud,
  }) async {
    await api.createReporte(
      tipo: tipo,
      ubicacion: ubicacion,
      descripcion: descripcion,
      latitud: latitud,
      longitud: longitud,
    );
    await loadAll();
  }

  Future<void> updateReporte(
    String id, {
    required String tipo,
    required String ubicacion,
    required String descripcion,
  }) async {
    await api.updateReporte(
      id,
      tipo: tipo,
      ubicacion: ubicacion,
      descripcion: descripcion,
    );
    await loadAll();
  }

  Future<void> deleteReporte(String id) async {
    await api.deleteReporte(id);
    await loadAll();
  }

  Future<void> createConsentimiento({
    required String empresaNombre,
    required String tipoDato,
    required String finalidad,
  }) async {
    await api.createConsentimiento({
      'empresa_nombre': empresaNombre,
      'tipo_dato': tipoDato,
      'finalidad': finalidad,
    });
    await loadAll();
  }

  Future<void> revokeConsentimiento(dynamic id) async {
    await api.revokeConsentimiento(id);
    await loadAll();
  }

  Future<XFile> exportPdf(String endpoint, String filename) =>
      api.downloadPdf(endpoint, filename);

  Future<Map<String, dynamic>> checkPasswordLeak(String password) =>
      api.checkPasswordLeak(password);

  Future<Map<String, dynamic>> checkUrlSafety(String url) =>
      api.checkUrlSafety(url);

  Future<String?> reverseGeocode(double lat, double lon) async {
    try {
      final res = await api.reverseGeocode(lat, lon);
      return res['displayName']?.toString();
    } catch (_) {
      return null;
    }
  }
}
