import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../viewmodels/dashboard_viewmodel.dart';
import '../widgets/screen_empty_state.dart';

class AlertasView extends StatefulWidget {
  const AlertasView({super.key});

  @override
  State<AlertasView> createState() => _AlertasViewState();
}

class _AlertasViewState extends State<AlertasView> {
  bool _onlyUnread = false;

  Color _sevColor(String sev) {
    switch (sev.toLowerCase()) {
      case 'alta':
      case 'critica':
        return AppTheme.danger;
      case 'media':
        return AppTheme.warning;
      default:
        return AppTheme.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DashboardViewModel>();
    final items = _onlyUnread
        ? vm.alertas.where((a) => !a.leida).toList()
        : vm.alertas;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Wrap(
            spacing: 16,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${items.length} alertas',
                style: const TextStyle(color: AppTheme.mutedText),
              ),
              FilterChip(
                label: const Text('Solo no leídas'),
                selected: _onlyUnread,
                onSelected: (v) => setState(() => _onlyUnread = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: vm.loadAll,
            child: items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      ScreenEmptyState(
                        icon: Icons.notifications_none,
                        title: 'Sin alertas',
                        detail: 'No hay alertas para este filtro.',
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final a = items[i];
                      final color = _sevColor(a.severidad);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: color.withValues(alpha: 0.15),
                            child: Icon(Icons.notifications, color: color),
                          ),
                          title: Text(
                            a.mensaje,
                            style: TextStyle(
                              fontWeight: a.leida
                                  ? FontWeight.normal
                                  : FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            'Severidad: ${a.severidad.toUpperCase()}',
                            style: TextStyle(color: color, fontSize: 12),
                          ),
                          trailing: a.leida
                              ? const Icon(
                                  Icons.check_circle_outline,
                                  color: AppTheme.success,
                                )
                              : TextButton(
                                  onPressed: () => vm.markAlertaRead(a.id),
                                  child: const Text('Marcar leída'),
                                ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
