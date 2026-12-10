import 'package:dataguardmx_app/presentation/viewmodels/admin_viewmodel.dart';
import 'package:dataguardmx_app/presentation/viewmodels/chatbot_viewmodel.dart';
import 'package:dataguardmx_app/presentation/viewmodels/ci_agent_viewmodel.dart';
import 'package:dataguardmx_app/presentation/viewmodels/search_viewmodel.dart';
import 'package:dataguardmx_app/presentation/views/admin_view.dart';
import 'package:dataguardmx_app/presentation/views/alertas_view.dart';
import 'package:dataguardmx_app/presentation/views/chatbot_view.dart';
import 'package:dataguardmx_app/presentation/views/ci_agent_view.dart';
import 'package:dataguardmx_app/presentation/views/consentimientos_view.dart';
import 'package:dataguardmx_app/presentation/views/home_shell_view.dart';
import 'package:dataguardmx_app/presentation/views/incidentes_view.dart';
import 'package:dataguardmx_app/presentation/views/profile_view.dart';
import 'package:dataguardmx_app/presentation/views/search_view.dart';
import 'package:dataguardmx_app/core/config/app_theme.dart';
import 'package:dataguardmx_app/core/network/api_service.dart';
import 'package:dataguardmx_app/presentation/viewmodels/auth_viewmodel.dart';
import 'package:dataguardmx_app/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:dataguardmx_app/presentation/views/dashboard_view.dart';
import 'package:dataguardmx_app/presentation/views/login_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Las pantallas se ajustan al ancho disponible', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final api = ApiService();
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final width in [320.0, 1100.0]) {
      await tester.binding.setSurfaceSize(Size(width, 850));
      for (final page in [
        const LoginView(key: ValueKey('login')),
        const DashboardView(key: ValueKey('dashboard')),
        const HomeShellView(),
        const AlertasView(),
        const IncidentesView(),
        const ChatbotView(),
        const ConsentimientosView(),
        const SearchView(),
        const ProfileView(),
        const AdminView(),
        const CIAgentView(),
      ]) {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => AuthViewModel(api: api)),
              ChangeNotifierProvider<DashboardViewModel>(
                create: (_) => _TestDashboard(api),
              ),
              ChangeNotifierProvider(create: (_) => SearchViewModel(api)),
              ChangeNotifierProvider(create: (_) => ChatbotViewModel(api)),
              ChangeNotifierProvider<AdminViewModel>(
                create: (_) => _TestAdmin(api),
              ),
              ChangeNotifierProvider<CIAgentViewModel>(
                create: (_) => _TestCI(api),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: Scaffold(body: page),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (page is HomeShellView) {
          final buscar = find.widgetWithText(ChoiceChip, 'Buscar');
          await tester.ensureVisible(buscar);
          await tester.tap(buscar);
          await tester.pumpAndSettle();
          expect(find.byType(SearchView), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    }
  });
}

class _TestAdmin extends AdminViewModel {
  _TestAdmin(super.api);

  @override
  Future<void> loadUsers() async {}
}

class _TestCI extends CIAgentViewModel {
  _TestCI(super.api);

  @override
  Future<void> loadPipeline() async {}
}

class _TestDashboard extends DashboardViewModel {
  _TestDashboard(super.api);

  @override
  Future<void> loadAll() async {}
}
