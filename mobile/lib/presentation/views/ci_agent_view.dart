import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../../domain/models/ci_pipeline.dart';
import '../viewmodels/ci_agent_viewmodel.dart';

class CIAgentView extends StatefulWidget {
  const CIAgentView({super.key});

  @override
  State<CIAgentView> createState() => _CIAgentViewState();
}

class _CIAgentViewState extends State<CIAgentView> {
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<CIAgentViewModel>();
      unawaited(vm.loadPipeline());
      _refresh = Timer.periodic(const Duration(seconds: 20), (_) {
        if (vm.pipeline?.status.active == true && vm.error == null) {
          unawaited(vm.loadPipeline());
        }
      });
    });
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CIAgentViewModel>();
    final run = vm.pipeline;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agente CI móvil'),
        actions: [
          IconButton(
            tooltip: 'Actualizar GitHub Actions',
            icon: const Icon(Icons.refresh),
            onPressed: vm.isLoading ? null : vm.loadPipeline,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: vm.loadPipeline,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (vm.isLoading) const LinearProgressIndicator(),
            if (vm.error != null)
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.cloud_off_outlined,
                    color: AppTheme.warning,
                  ),
                  title: Text(vm.error!),
                  subtitle: run == null
                      ? null
                      : const Text('Se muestra la última consulta exitosa.'),
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GitHub Actions',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (run != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Ejecución #${run.runId} · ${run.branch}',
                        style: const TextStyle(color: AppTheme.mutedText),
                      ),
                      const SizedBox(height: 8),
                      _StatusLabel(status: run.status),
                    ],
                    const SizedBox(height: 8),
                    Text(vm.diagnosis),
                    if (run != null && run.steps.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        '${run.finished} de ${run.steps.length} pasos finalizados',
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: run.finished / run.steps.length,
                      ),
                    ],
                    if (run != null)
                      TextButton.icon(
                        icon: const Icon(Icons.copy_outlined),
                        label: const Text('Copiar enlace de la ejecución'),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: run.url));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Enlace copiado')),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            if (run != null && run.steps.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Pasos del trabajo móvil',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final (i, step) in run.steps.indexed)
                Card(
                  margin: const EdgeInsets.only(bottom: 7),
                  child: ListTile(
                    leading: CircleAvatar(
                      radius: 15,
                      backgroundColor: step.status.color.withValues(
                        alpha: 0.16,
                      ),
                      foregroundColor: step.status.color,
                      child: Text('${i + 1}'),
                    ),
                    title: Text(step.name),
                    subtitle: _StatusLabel(status: step.status),
                    trailing: step.duration == null
                        ? null
                        : Text('${step.duration!.inSeconds} s'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  final CiStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (status) {
      CiStatus.pending => ('En espera', Icons.schedule),
      CiStatus.running => ('En ejecución', Icons.play_circle_outline),
      CiStatus.success => ('Aprobado', Icons.check_circle_outline),
      CiStatus.failed => ('Falló', Icons.error_outline),
      CiStatus.cancelled => ('Cancelado', Icons.cancel_outlined),
      CiStatus.skipped => ('Omitido', Icons.skip_next_outlined),
      CiStatus.unknown => ('Sin estado', Icons.help_outline),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: status.color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(label, style: TextStyle(color: status.color)),
        ),
      ],
    );
  }
}

extension on CiStatus {
  Color get color => switch (this) {
    CiStatus.success => AppTheme.success,
    CiStatus.running => AppTheme.secondary,
    CiStatus.failed => AppTheme.danger,
    CiStatus.pending => AppTheme.warning,
    _ => AppTheme.mutedText,
  };
}
