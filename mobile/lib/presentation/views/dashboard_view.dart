import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/dashboard_viewmodel.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  Color _riskColor(int score) {
    if (score >= 70) return AppTheme.danger;
    if (score >= 40) return AppTheme.warning;
    return AppTheme.success;
  }

  String _riskLabel(int score) {
    if (score >= 70) return 'Riesgo Alto';
    if (score >= 40) return 'Riesgo Medio';
    return 'Riesgo Bajo';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final vm = context.watch<DashboardViewModel>();
    final score = vm.riskScore;
    final riskColor = _riskColor(score);

    return RefreshIndicator(
      onRefresh: vm.loadAll,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 420 ||
              MediaQuery.textScalerOf(context).scale(16) > 20;
          final columns = constraints.maxWidth >= 850 && !stacked
              ? 4
              : constraints.maxWidth >= 340 && !stacked
              ? 2
              : 1;
          final statWidth =
              (constraints.maxWidth - 32 - 12 * (columns - 1)) / columns;

          final contentWidth = constraints.maxWidth - 32;
          final toolWidth = contentWidth >= 620 && !stacked
              ? (contentWidth - 12) / 2
              : contentWidth;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Hola, ${auth.user?.nombre ?? auth.user?.email ?? 'Usuario'}',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Cuenta ${auth.user?.role ?? 'ciudadano'}',
                style: const TextStyle(color: AppTheme.mutedText),
              ),
              const SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF19364B),
                      AppTheme.darkCard,
                      AppTheme.darkSurface,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Flex(
                    direction: stacked ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: stacked
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 110,
                        height: 110,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            PieChart(
                              PieChartData(
                                startDegreeOffset: -90,
                                sectionsSpace: 0,
                                centerSpaceRadius: 38,
                                sections: [
                                  PieChartSectionData(
                                    value: score.toDouble(),
                                    color: riskColor,
                                    radius: 12,
                                    showTitle: false,
                                  ),
                                  PieChartSectionData(
                                    value: (100 - score).toDouble(),
                                    color: Colors.white12,
                                    radius: 12,
                                    showTitle: false,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '$score%',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: riskColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: stacked ? 0 : 20,
                        height: stacked ? 16 : 0,
                      ),
                      Flexible(
                        flex: stacked ? 0 : 1,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nivel de riesgo',
                              style: TextStyle(
                                color: AppTheme.mutedText,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _riskLabel(score),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: riskColor,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: vm.isLoading
                                  ? null
                                  : () async {
                                      final ok = await vm.scanMyBreaches();
                                      if (!context.mounted) return;
                                      final found =
                                          vm.myBreaches?['found'] == true;
                                      final count =
                                          vm.myBreaches?['count'] ?? 0;
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            ok
                                                ? (found
                                                      ? 'Se detectaron $count filtración(es) para tu correo'
                                                      : 'Escaneo completado: tu correo está limpio')
                                                : (vm.error ??
                                                      'Error al escanear'),
                                          ),
                                          backgroundColor: !ok || found
                                              ? AppTheme.danger
                                              : AppTheme.success,
                                        ),
                                      );
                                    },
                              icon: vm.isLoading
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.radar, size: 18),
                              label: Text(
                                vm.isLoading
                                    ? 'Escaneando...'
                                    : 'Escanear mi correo',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (vm.myBreaches != null) ...[
                const SizedBox(height: 12),
                Card(
                  color: (vm.myBreaches!['found'] == true)
                      ? AppTheme.danger.withValues(alpha: 0.15)
                      : AppTheme.success.withValues(alpha: 0.15),
                  child: ListTile(
                    leading: Icon(
                      vm.myBreaches!['found'] == true
                          ? Icons.warning_amber_rounded
                          : Icons.verified_user_outlined,
                      color: vm.myBreaches!['found'] == true
                          ? AppTheme.danger
                          : AppTheme.success,
                    ),
                    title: Text(
                      vm.myBreaches!['found'] == true
                          ? 'Se detectaron ${vm.myBreaches!['count']} coincidencia(s)'
                          : 'Sin filtraciones registradas para tu correo',
                    ),
                    subtitle: Text(
                      'Fuente: ${vm.myBreaches!['source'] ?? 'BD'}'
                      '${vm.lastScanAt != null ? ' • ${vm.lastScanAt!.hour.toString().padLeft(2, '0')}:${vm.lastScanAt!.minute.toString().padLeft(2, '0')}:${vm.lastScanAt!.second.toString().padLeft(2, '0')}' : ''}',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: toolWidth,
                    child: _SecurityCheckCard(
                      title: 'Verificar contraseña filtrada',
                      fieldLabel: 'Contraseña a verificar',
                      buttonLabel: 'Verificar',
                      icon: Icons.lock_outline,
                      check: vm.checkPasswordLeak,
                      warningKey: 'pwned',
                      obscureText: true,
                    ),
                  ),
                  SizedBox(
                    width: toolWidth,
                    child: _SecurityCheckCard(
                      title: 'Analizar enlace sospechoso',
                      fieldLabel: 'URL o dominio',
                      buttonLabel: 'Analizar',
                      icon: Icons.link_outlined,
                      check: vm.checkUrlSafety,
                      warningKey: 'malicious',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children:
                    [
                          _StatCard(
                            title: 'Alertas sin leer',
                            value: '${vm.alertasNoLeidas}',
                            icon: Icons.notifications_active_outlined,
                            color: AppTheme.warning,
                          ),
                          _StatCard(
                            title: 'Mis incidentes',
                            value: '${vm.myReportes.length}',
                            icon: Icons.report_problem_outlined,
                            color: AppTheme.danger,
                          ),
                          _StatCard(
                            title: 'Consentimientos',
                            value: '${vm.consentimientosActivos}',
                            icon: Icons.verified_outlined,
                            color: AppTheme.primary,
                          ),
                          _StatCard(
                            title: 'Mapa nacional',
                            value: '${vm.allReportes.length}',
                            icon: Icons.public_outlined,
                            color: AppTheme.secondary,
                          ),
                        ]
                        .map((card) => SizedBox(width: statWidth, child: card))
                        .toList(),
              ),
              const SizedBox(height: 20),
              const Text(
                'Últimas filtraciones e incidentes',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (vm.latestBreaches.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No hay incidentes recientes registrados.'),
                  ),
                )
              else
                ...vm.latestBreaches.map(
                  (b) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(
                        Icons.security_outlined,
                        color: AppTheme.secondary,
                      ),
                      title: Text(b['name']?.toString() ?? 'Incidente'),
                      subtitle: Text(
                        '${b['domain'] ?? ''} • ${b['description'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: const TextStyle(fontSize: 13, color: AppTheme.mutedText),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecurityCheckCard extends StatefulWidget {
  const _SecurityCheckCard({
    required this.title,
    required this.fieldLabel,
    required this.buttonLabel,
    required this.icon,
    required this.check,
    required this.warningKey,
    this.obscureText = false,
  });

  final String title;
  final String fieldLabel;
  final String buttonLabel;
  final IconData icon;
  final Future<Map<String, dynamic>> Function(String) check;
  final String warningKey;
  final bool obscureText;

  @override
  State<_SecurityCheckCard> createState() => _SecurityCheckCardState();
}

class _SecurityCheckCardState extends State<_SecurityCheckCard> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _message;
  bool _warning = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final raw = _controller.text;
    final value = widget.obscureText ? raw : raw.trim();
    if (_loading || value.isEmpty) return;
    setState(() {
      _loading = true;
      _message = null;
    });
    if (widget.obscureText) _controller.clear();

    try {
      final result = await widget.check(value);
      if (!mounted) return;
      setState(() {
        _message = result['message']?.toString();
        _warning = result[widget.warningKey] == true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.toString();
        _warning = true;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              obscureText: widget.obscureText,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: widget.obscureText
                  ? TextInputType.visiblePassword
                  : TextInputType.url,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: widget.fieldLabel,
                prefixIcon: Icon(widget.icon),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: Text(widget.buttonLabel),
              ),
            ),
            if (_loading) const LinearProgressIndicator(),
            if (_message != null) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  _message!,
                  style: TextStyle(
                    color: _warning ? AppTheme.danger : AppTheme.success,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
