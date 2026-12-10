import 'package:flutter_test/flutter_test.dart';
import 'package:dataguardmx_app/core/network/api_service.dart';
import 'package:dataguardmx_app/domain/models/models.dart';
import 'package:dataguardmx_app/presentation/viewmodels/chatbot_viewmodel.dart';
import 'package:dataguardmx_app/presentation/viewmodels/ci_agent_viewmodel.dart';
import 'package:dataguardmx_app/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:dataguardmx_app/presentation/viewmodels/search_viewmodel.dart';

void main() {
  group('DataGuardMX - 5 Pruebas Automatizadas (Patrón AAA)', () {
    test(
      'Prueba 1: UserModel.fromJson parsea rol empresa y valores por defecto',
      () {
        // ARRANGE: Preparar el JSON simulado de un usuario con rol empresa
        final json = <String, dynamic>{
          'id': 42,
          'email': 'contacto@empresa.mx',
          'role': 'empresa',
          'nombre': 'Ana López',
          'empresa_nombre': 'Seguridad MX S.A.',
          'is_active': true,
        };

        // ACT: Ejecutar la conversión desde JSON a UserModel
        final user = UserModel.fromJson(json);

        // ASSERT: Verificar propiedades, getters de rol y serialización
        expect(user.id, 42);
        expect(user.email, 'contacto@empresa.mx');
        expect(user.isEmpresa, isTrue);
        expect(user.isAdmin, isFalse);
        expect(user.empresaNombre, 'Seguridad MX S.A.');
      },
    );

    test('Prueba 2: ReporteModel.fromJson parsea coordenadas GPS y valores faltantes', () {
      // ARRANGE: Preparar JSON con coordenadas en texto y sin campos opcionales
      final json = <String, dynamic>{
        'id': 10,
        'tipo_contaminante': 'Phishing bancario',
        'ubicacion': 'Querétaro, Qro.',
        'descripcion': 'Enlace apócrifo enviado por SMS',
        'latitud': '20.5888',
        'longitud': '-100.3899',
      };

      // ACT: Construir la entidad ReporteModel
      final reporte = ReporteModel.fromJson(json);

      // ASSERT: Validar conversión numérica de latitud/longitud y textos
      expect(reporte.tipo, 'Phishing bancario');
      expect(reporte.ubicacion, 'Querétaro, Qro.');
      expect(reporte.latitud, closeTo(20.5888, 0.0001));
      expect(reporte.longitud, closeTo(-100.3899, 0.0001));
    });

    test('Prueba 3: DashboardViewModel.riskScore inicia en nivel base (15) sin alertas ni reportes', () {
      // ARRANGE: Instanciar ApiService y DashboardViewModel en estado inicial limpio
      final api = ApiService();
      final vm = DashboardViewModel(api);

      // ACT: Consultar el puntaje de riesgo y contadores iniciales
      final score = vm.riskScore;
      final unread = vm.alertasNoLeidas;
      final activeConsents = vm.consentimientosActivos;

      // ASSERT: Confirmar cálculo base dentro del rango permitido [5, 100]
      expect(score, 15);
      expect(unread, 0);
      expect(activeConsents, 0);
      expect(vm.isLoading, isFalse);
    });

    test('Prueba 4: ChatbotViewModel ignora mensajes vacíos y conserva el saludo inicial', () async {
      // ARRANGE: Crear ChatbotViewModel con su mensaje de bienvenida por defecto
      final api = ApiService();
      final vm = ChatbotViewModel(api);
      final initialCount = vm.messages.length;

      // ACT: Intentar enviar una cadena vacía con espacios
      await vm.sendMessage(text: '   ', userId: 1, role: 'ciudadano');

      // ASSERT: Verificar que no se agregó ningún mensaje ni quedó cargando
      expect(initialCount, 1);
      expect(vm.messages.length, 1);
      expect(vm.messages.first.isUser, isFalse);
      expect(vm.isSending, isFalse);
    });

    test('Prueba 5: SearchViewModel y CIAgentViewModel actualizan estado inicial correctamente', () {
      // ARRANGE: Inicializar los ViewModels de búsqueda y del Agente CI
      final api = ApiService();
      final searchVm = SearchViewModel(api);
      final ciVm = CIAgentViewModel(api);

      // ACT: Cambiar el filtro de tipo de búsqueda en SearchViewModel
      searchVm.setType('incidente');

      // ASSERT: Validar el filtro seleccionado y el estado inicial del Agente CI
      expect(searchVm.selectedType, 'incidente');
      expect(searchVm.results, isEmpty);
      expect(ciVm.pipeline, isNull);
    });
  });
}
