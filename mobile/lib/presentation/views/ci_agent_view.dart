import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../viewmodels/ci_agent_viewmodel.dart';

class CIAgentView extends StatefulWidget {
  const CIAgentView({super.key});

  @override
  State<CIAgentView> createState() => _CIAgentViewState();
}

class _CIAgentViewState extends State<CIAgentView> {
  final _promptCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CIAgentViewModel>().loadPipeline();
    });
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'success':
        return AppTheme.success;
      case 'failed':
        return AppTheme.danger;
      case 'skipped':
        return Colors.white38;
      default:
        return AppTheme.warning;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'success':
        return Icons.check_circle;
      case 'failed':
        return Icons.cancel;
      case 'skipped':
        return Icons.skip_next;
      default:
        return Icons.hourglass_top;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CIAgentViewModel>();
    final stages = vm.stages;
    final overallOk = vm.overallStatus == 'success';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agente CI'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: vm.isLoading ? null : vm.loadPipeline,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: vm.loadPipeline,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Tarjeta resumen del Agente
            Card(
              color: (overallOk ? AppTheme.primary : AppTheme.danger)
                  .withValues(alpha: 0.12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(
                          Icons.smart_toy_outlined,
                          color: overallOk ? AppTheme.primary : AppTheme.danger,
                        ),
                        const Text(
                          'Agente CI — DataGuardMX',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Chip(
                          label: Text(
                            vm.isLoading
                                ? 'Actualizando'
                                : overallOk
                                ? 'Correcto'
                                : 'Bloqueado',
                            style: const TextStyle(fontSize: 11),
                          ),
                          backgroundColor:
                              (overallOk ? AppTheme.success : AppTheme.danger)
                                  .withValues(alpha: 0.25),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      vm.agentReply.isNotEmpty
                          ? vm.agentReply
                          : 'Cargando diagnóstico del pipeline...',
                      style: const TextStyle(fontSize: 13),
                    ),
                    if (vm.recommendations.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ...vm.recommendations.map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• $r',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Acciones rápidas del Agente
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: vm.isLoading
                      ? null
                      : () => vm.analyze(runLiveChecks: true),
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text('Ejecutar diagnóstico en vivo'),
                ),
                OutlinedButton.icon(
                  onPressed: vm.isLoading
                      ? null
                      : () => vm.analyze(
                          prompt: 'Simular fallo en Flutter Test',
                          simulateFailureStage: 'flutter-analyze',
                        ),
                  icon: const Icon(Icons.bug_report_outlined, size: 18),
                  label: const Text('Simular fallo'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Consulta al Agente
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promptCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Pregunta sobre seguridad, Flutter o PWA...',
                      prefixIcon: Icon(Icons.auto_awesome),
                    ),
                    onSubmitted: (v) {
                      vm.analyze(prompt: v);
                      _promptCtrl.clear();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: vm.isLoading
                      ? null
                      : () {
                          vm.analyze(prompt: _promptCtrl.text);
                          _promptCtrl.clear();
                        },
                  icon: const Icon(Icons.send),
                ),
              ],
            ),

            if (vm.isLoading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],

            const SizedBox(height: 20),
            const Text(
              'Flujo Gráfico del Pipeline CI',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Grafo vertical conectado de pasos del Pipeline CI
            ...List.generate(stages.length, (i) {
              final s = stages[i];
              final status = s['status']?.toString() ?? 'pending';
              final color = _statusColor(status);
              final checks = (s['checks'] as List? ?? [])
                  .map((e) => e.toString())
                  .toList();

              return Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: color.withValues(alpha: 0.18),
                            child: Icon(
                              _statusIcon(status),
                              color: color,
                              size: 22,
                            ),
                          ),
                          if (i < stages.length - 1)
                            Container(
                              width: 2,
                              height: 44,
                              color: color.withValues(alpha: 0.45),
                            ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${s['order']}. ${s['name']}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${s['durationSec'] ?? 0}s',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: color,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s['job']?.toString() ?? '',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.secondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  s['summary']?.toString() ?? '',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white70,
                                  ),
                                ),
                                if (s['liveLog'] != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    s['liveLog'].toString(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: color,
                                    ),
                                  ),
                                ],
                                if (checks.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: checks
                                        .map(
                                          (c) => Chip(
                                            label: Text(
                                              c,
                                              style: const TextStyle(
                                                fontSize: 10,
                                              ),
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}
