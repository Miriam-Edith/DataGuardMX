import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/config/app_theme.dart';
import 'core/network/api_service.dart';
import 'presentation/viewmodels/admin_viewmodel.dart';
import 'presentation/viewmodels/auth_viewmodel.dart';
import 'presentation/viewmodels/chatbot_viewmodel.dart';
import 'presentation/viewmodels/ci_agent_viewmodel.dart';
import 'presentation/viewmodels/dashboard_viewmodel.dart';
import 'presentation/viewmodels/search_viewmodel.dart';
import 'presentation/views/home_shell_view.dart';
import 'presentation/views/login_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiService();
  runApp(DataGuardApp(api: api));
}

class DataGuardApp extends StatelessWidget {
  final ApiService api;

  const DataGuardApp({super.key, required this.api});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthViewModel(api: api)..init()),
        ChangeNotifierProvider(create: (_) => DashboardViewModel(api)),
        ChangeNotifierProvider(create: (_) => ChatbotViewModel(api)),
        ChangeNotifierProvider(create: (_) => SearchViewModel(api)),
        ChangeNotifierProvider(create: (_) => AdminViewModel(api)),
        ChangeNotifierProvider(create: (_) => CIAgentViewModel(api)),
      ],
      child: MaterialApp(
        title: 'DataGuardMX',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();

    if (auth.isInitializing) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shield, size: 56, color: AppTheme.primary),
              SizedBox(height: 16),
              CircularProgressIndicator(),
            ],
          ),
        ),
      );
    }

    return auth.isAuthenticated ? const HomeShellView() : const LoginView();
  }
}
