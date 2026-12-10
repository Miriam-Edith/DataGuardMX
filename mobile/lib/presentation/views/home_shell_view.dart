import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/dashboard_viewmodel.dart';
import 'admin_view.dart';
import 'alertas_view.dart';
import 'chatbot_view.dart';
import 'ci_agent_view.dart';
import 'consentimientos_view.dart';
import 'dashboard_view.dart';
import 'incidentes_view.dart';
import 'profile_view.dart';
import 'search_view.dart';

class HomeShellView extends StatefulWidget {
  const HomeShellView({super.key});

  @override
  State<HomeShellView> createState() => _HomeShellViewState();
}

class _HomeShellViewState extends State<HomeShellView> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<DashboardViewModel>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final unread = context.select(
      (DashboardViewModel vm) => vm.alertasNoLeidas,
    );
    final destinations = [
      (
        label: 'Riesgo',
        icon: Icons.shield_outlined,
        page: const DashboardView(),
      ),
      (
        label: 'Alertas',
        icon: Icons.notifications_outlined,
        page: const AlertasView(),
      ),
      (
        label: 'Incidentes',
        icon: Icons.map_outlined,
        page: const IncidentesView(),
      ),
      (
        label: 'ARCO',
        icon: Icons.verified_user_outlined,
        page: const ConsentimientosView(),
      ),
      (
        label: 'Guardia IA',
        icon: Icons.smart_toy_outlined,
        page: const ChatbotView(),
      ),
      (
        label: 'Agente CI',
        icon: Icons.account_tree_outlined,
        page: const CIAgentView(),
      ),
      (label: 'Buscar', icon: Icons.search, page: const SearchView()),
      (
        label: 'Perfil',
        icon: Icons.account_circle_outlined,
        page: const ProfileView(),
      ),
      if (auth.user?.isAdmin == true)
        (
          label: 'Admin',
          icon: Icons.admin_panel_settings_outlined,
          page: const AdminView(),
        ),
    ];
    final selected = _index < destinations.length ? _index : 0;
    final compact = MediaQuery.sizeOf(context).width < 440;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.darkSurface,
        titleSpacing: 16,
        title: const Text(
          'DataGuardMX',
          style: TextStyle(color: AppTheme.primary),
        ),
        actions: [
          if (!compact)
            Chip(label: Text((auth.user?.role ?? 'ciudadano').toUpperCase())),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => auth.logout(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppTheme.darkSurface,
              border: Border(bottom: BorderSide(color: AppTheme.border)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final items = [
                  for (final (index, destination) in destinations.indexed)
                    ChoiceChip(
                      avatar: Badge(
                        isLabelVisible: index == 1 && unread > 0,
                        label: Text('$unread'),
                        child: Icon(destination.icon, size: 18),
                      ),
                      label: Text(destination.label),
                      selected: selected == index,
                      showCheckmark: false,
                      selectedColor: AppTheme.primary.withValues(alpha: 0.18),
                      onSelected: (_) => setState(() => _index = index),
                    ),
                ];

                if (constraints.maxWidth >= 760) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Wrap(spacing: 8, runSpacing: 4, children: items),
                  );
                }
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(spacing: 8, children: items),
                );
              },
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: SizedBox.expand(child: destinations[selected].page),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
