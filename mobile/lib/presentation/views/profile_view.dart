import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/api_config.dart';
import '../../core/config/app_theme.dart';
import '../viewmodels/auth_viewmodel.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  late TextEditingController _nombreCtrl;
  late TextEditingController _telefonoCtrl;
  late TextEditingController _empresaCtrl;
  final _serverCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthViewModel>().user;
    _nombreCtrl = TextEditingController(text: user?.nombre ?? '');
    _telefonoCtrl = TextEditingController(text: user?.telefono ?? '');
    _empresaCtrl = TextEditingController(text: user?.empresaNombre ?? '');
    ApiConfig.getBaseUrl().then((url) {
      if (mounted) _serverCtrl.text = url;
    });
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _telefonoCtrl.dispose();
    _empresaCtrl.dispose();
    _serverCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final vm = context.read<AuthViewModel>();
    final ok = await vm.updateProfile(
      nombre: _nombreCtrl.text,
      telefono: _telefonoCtrl.text,
      empresaNombre: vm.user?.isEmpresa == true ? _empresaCtrl.text : null,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Perfil actualizado' : (vm.error ?? 'Error al actualizar'),
          ),
        ),
      );
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final currCtrl = TextEditingController();
    final newCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cambiar contraseña'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Contraseña actual'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Nueva contraseña'),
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
              final vm = context.read<AuthViewModel>();
              final ok = await vm.changePassword(currCtrl.text, newCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Contraseña actualizada'
                          : (vm.error ?? 'Error al cambiar contraseña'),
                    ),
                  ),
                );
              }
            },
            child: const Text('Actualizar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final user = vm.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Perfil y Seguridad')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.primary,
                    child: Icon(Icons.person, color: AppTheme.darkBg),
                  ),
                  title: Text(user?.nombre ?? user?.email ?? 'Mi cuenta'),
                  subtitle: Text(
                    [
                      if (user?.nombre != null && user?.email != null)
                        user!.email,
                      'Cuenta ${user?.role ?? 'ciudadano'}',
                    ].join(' · '),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Datos personales',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(labelText: 'Nombre'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _telefonoCtrl,
                decoration: const InputDecoration(labelText: 'Teléfono'),
              ),
              if (user?.isEmpresa == true) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _empresaCtrl,
                  decoration: const InputDecoration(labelText: 'Empresa'),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: vm.isLoading ? null : _saveProfile,
                child: const Text('Guardar perfil'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _showChangePasswordDialog,
                icon: const Icon(Icons.lock_reset),
                label: const Text('Cambiar contraseña'),
              ),
              const Divider(height: 32),
              Text(
                'Conexión al servidor',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _serverCtrl,
                decoration: const InputDecoration(
                  labelText: 'URL del servidor API',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () async {
                  await ApiConfig.setBaseUrl(_serverCtrl.text);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('URL del servidor guardada'),
                      ),
                    );
                  }
                },
                child: const Text('Actualizar URL API'),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.danger,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  await vm.logout();
                  if (context.mounted) {
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  }
                },
                icon: const Icon(Icons.logout),
                label: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
