import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/app_theme.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/dashboard_viewmodel.dart';
import '../widgets/screen_empty_state.dart';

class ConsentimientosView extends StatelessWidget {
  const ConsentimientosView({super.key});

  Future<void> _exportPdf(
    BuildContext context,
    String endpoint,
    String filename,
    String title,
  ) async {
    final vm = context.read<DashboardViewModel>();
    try {
      final file = await vm.exportPdf(endpoint, filename);
      await Share.shareXFiles([file], text: title);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error al exportar: $e')));
      }
    }
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    final empresaCtrl = TextEditingController();
    final datoCtrl = TextEditingController(
      text: 'Correo electrónico y teléfono',
    );
    final finCtrl = TextEditingController(text: 'Atención a clientes');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo consentimiento ARCO'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: empresaCtrl,
              decoration: const InputDecoration(labelText: 'Empresa / Entidad'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: datoCtrl,
              decoration: const InputDecoration(labelText: 'Tipo de dato'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: finCtrl,
              decoration: const InputDecoration(labelText: 'Finalidad'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (empresaCtrl.text.trim().isEmpty) return;
              final vm = context.read<DashboardViewModel>();
              try {
                await vm.createConsentimiento(
                  empresaNombre: empresaCtrl.text.trim(),
                  tipoDato: datoCtrl.text.trim(),
                  finalidad: finCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final vm = context.watch<DashboardViewModel>();
    final isEmpresa =
        auth.user?.isEmpresa == true || auth.user?.isAdmin == true;

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                onPressed: () => _showCreateDialog(context),
                icon: const Icon(Icons.add_moderator_outlined),
                label: const Text('Otorgar consentimiento'),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${vm.consentimientos.length} registros',
                  style: const TextStyle(color: AppTheme.mutedText),
                ),
                OutlinedButton.icon(
                  onPressed: () => _exportPdf(
                    context,
                    '/export/consentimientos',
                    'consentimientos_dataguardmx.pdf',
                    'Mis Consentimientos ARCO',
                  ),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('PDF'),
                ),
                if (isEmpresa) ...[
                  OutlinedButton.icon(
                    onPressed: () => _exportPdf(
                      context,
                      '/export/certificado-arco',
                      'certificado_arco.pdf',
                      'Certificado ARCO DataGuardMX',
                    ),
                    icon: const Icon(
                      Icons.workspace_premium_outlined,
                      size: 18,
                    ),
                    label: const Text('Certificado'),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: vm.loadAll,
              child: vm.consentimientos.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        ScreenEmptyState(
                          icon: Icons.verified_user_outlined,
                          title: 'Sin consentimientos',
                          detail: 'Aquí podrás consultar tus registros ARCO.',
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: vm.consentimientos.length,
                      itemBuilder: (_, i) {
                        final c = vm.consentimientos[i];
                        final activo = c.estado == 'activo';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: Icon(
                              activo
                                  ? Icons.verified_user_outlined
                                  : Icons.block_outlined,
                              color: activo
                                  ? AppTheme.success
                                  : AppTheme.danger,
                            ),
                            title: Text(c.empresaNombre),
                            subtitle: Text('${c.tipoDato} • ${c.finalidad}'),
                            trailing: activo
                                ? TextButton(
                                    onPressed: () =>
                                        vm.revokeConsentimiento(c.id),
                                    child: const Text(
                                      'Revocar',
                                      style: TextStyle(color: AppTheme.danger),
                                    ),
                                  )
                                : const Text(
                                    'Revocado',
                                    style: TextStyle(color: Colors.white54),
                                  ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
