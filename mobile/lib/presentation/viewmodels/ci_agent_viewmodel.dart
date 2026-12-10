import 'package:flutter/foundation.dart';

import '../../core/network/api_service.dart';
import '../../domain/models/ci_pipeline.dart';

class CIAgentViewModel extends ChangeNotifier {
  CIAgentViewModel(this.api);

  final ApiService api;
  bool _disposed = false;
  bool _isLoading = false;
  String? _error;
  CiPipeline? _pipeline;

  bool get isLoading => _isLoading;
  String? get error => _error;
  CiPipeline? get pipeline => _pipeline;

  String get diagnosis {
    final current = pipeline;
    if (current == null) return 'Consulta la ejecución más reciente en GitHub.';
    final failure = current.steps
        .where((step) => step.status == CiStatus.failed)
        .firstOrNull;
    if (failure != null)
      return 'Falló «${failure.name}». Revisa su registro en GitHub Actions.';

    return switch (current.status) {
      CiStatus.pending => 'GitHub está preparando el trabajo móvil.',
      CiStatus.running => 'El trabajo móvil sigue en ejecución. Los pasos se actualizan automáticamente.',
      CiStatus.success => 'El trabajo móvil terminó correctamente.',
      CiStatus.failed =>
        'El trabajo móvil falló. Consulta la ejecución para ver el detalle.',
      CiStatus.cancelled => 'La ejecución móvil fue cancelada.',
      CiStatus.skipped => 'GitHub omitió el trabajo móvil.',
      CiStatus.unknown => 'GitHub no informa un estado para el trabajo móvil.',
    };
  }

  Future<void> loadPipeline() async {
    if (_isLoading || _disposed) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _pipeline = await api.getCIPipeline();
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'No se pudo interpretar el estado del pipeline.';
    } finally {
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
