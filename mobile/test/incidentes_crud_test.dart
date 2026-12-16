import 'package:dataguardmx_app/core/network/api_service.dart';
import 'package:dataguardmx_app/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:dataguardmx_app/presentation/views/incidentes_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _ReportesApi extends ApiService {
  Map<String, dynamic>? reporte;

  @override
  Future<bool> canManageReportes() async => true;

  @override
  Future<List<dynamic>> getMyReportes() async => [?reporte];

  @override
  Future<List<dynamic>> getAllReportes() => getMyReportes();

  @override
  Future<List<dynamic>> getAlertas() async => [];

  @override
  Future<List<dynamic>> getConsentimientos() async => [];

  @override
  Future<List<dynamic>> getLatestBreaches({int limit = 10}) async => [];

  @override
  Future<Map<String, dynamic>> performFullSecurityCheck() async => {};

  @override
  Future<Map<String, dynamic>> createReporte({
    required String tipo,
    required String ubicacion,
    required String descripcion,
    double? latitud,
    double? longitud,
  }) async {
    final created = {
      'id': 'fixture',
      'tipo_contaminante': tipo,
      'ubicacion': ubicacion,
      'descripcion': descripcion,
    };
    reporte = created;
    return created;
  }

  @override
  Future<void> updateReporte(
    String id, {
    required String tipo,
    required String ubicacion,
    required String descripcion,
  }) async {
    expect(id, reporte!['id']);
    reporte!['descripcion'] = descripcion;
  }

  @override
  Future<void> deleteReporte(String id) async {
    expect(id, reporte!['id']);
    reporte = null;
  }
}

void main() {
  testWidgets('crea, consulta, edita y elimina un incidente propio', (
    tester,
  ) async {
    final api = _ReportesApi();
    final model = DashboardViewModel(api);
    await model.loadAll();
    addTearDown(model.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: const MaterialApp(home: Scaffold(body: IncidentesView())),
      ),
    );
    await tester.tap(find.text('Reportar incidente'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'Sitio ficticio');
    await tester.enterText(find.byType(TextField).last, 'Descripción inicial');
    final send = find.text('Enviar reporte');
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.textContaining('Descripción inicial'), findsOneWidget);
    expect(find.byTooltip('Opciones del incidente'), findsNothing);
    await tester.tap(find.text('Míos'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones del incidente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'Descripción corregida',
    );
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Descripción corregida'), findsOneWidget);

    await tester.tap(find.byTooltip('Opciones del incidente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(api.reporte, isNotNull);
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(api.reporte, isNull);
    expect(find.textContaining('Descripción corregida'), findsNothing);
  });
}
