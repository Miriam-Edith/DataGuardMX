import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/api_config.dart';
import '../../core/config/app_theme.dart';
import '../../core/feature_flags.dart';
import '../../core/validators.dart';
import '../viewmodels/auth_viewmodel.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  final _empresaCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();

  bool _isRegister = false;
  bool _obscurePass = true;
  bool _showPasswordMeter = FeatureFlags.newPasswordMeterDefault;
  String _selectedRole = 'ciudadano';

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nombreCtrl.dispose();
    _empresaCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final vm = context.read<AuthViewModel>();

    final ok = _isRegister
        ? await vm.register(
            email: _emailCtrl.text,
            password: _passCtrl.text,
            nombre: _nombreCtrl.text,
            role: _selectedRole,
            empresaNombre: _selectedRole == 'empresa'
                ? _empresaCtrl.text
                : null,
            telefono: _telefonoCtrl.text,
          )
        : await vm.login(_emailCtrl.text, _passCtrl.text);

    if (!ok && mounted && vm.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.error!), backgroundColor: AppTheme.danger),
      );
    }
  }

  Future<void> _submitGoogle() async {
    final vm = context.read<AuthViewModel>();
    final ok = await vm.loginWithGoogle();
    if (!ok && mounted && vm.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.error!), backgroundColor: AppTheme.danger),
      );
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final ctrl = TextEditingController(text: _emailCtrl.text);
    final vm = context.read<AuthViewModel>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Recuperar contraseña'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Correo electrónico',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final msg = await vm.forgotPassword(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(msg ?? vm.error ?? 'Error')),
                );
              }
            },
            child: const Text('Enviar enlace'),
          ),
        ],
      ),
    );
  }

  Future<void> _showServerConfigDialog() async {
    final current = await ApiConfig.getBaseUrl();
    final ctrl = TextEditingController(text: current);
    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configurar servidor API'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Usa 10.0.2.2 en emulador Android o la IP local de tu PC en dispositivo físico.',
              style: TextStyle(fontSize: 12, color: Colors.white70),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                labelText: 'URL base del API',
                hintText: 'http://10.0.2.2:3001/api',
              ),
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
              await ApiConfig.setBaseUrl(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('URL del servidor actualizada')),
                );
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
    final vm = context.watch<AuthViewModel>();
    final compact = MediaQuery.sizeOf(context).width < 400;
    final padding = EdgeInsets.all(compact ? 12 : 24);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.84),
            radius: 1.12,
            colors: [Color(0xFF193951), AppTheme.darkBg],
          ),
        ),
        child: SizedBox.expand(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: padding,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Card(
                    child: Padding(
                      padding: padding,
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              AppTheme.primary,
                                              Color(0xFF8CF8DD),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.shield_outlined,
                                          color: AppTheme.darkBg,
                                          size: 28,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'DataGuardMX',
                                              style: TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              'Tu identidad digital bajo control',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.mutedText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Configurar servidor',
                                  onPressed: _showServerConfigDialog,
                                  icon: const Icon(Icons.dns_outlined),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            SegmentedButton<bool>(
                              segments: const [
                                ButtonSegment(
                                  value: false,
                                  label: Text('Iniciar sesión'),
                                ),
                                ButtonSegment(
                                  value: true,
                                  label: Text('Crear cuenta'),
                                ),
                              ],
                              selected: {_isRegister},
                              onSelectionChanged: (s) {
                                setState(() => _isRegister = s.first);
                              },
                            ),
                            const SizedBox(height: 24),
                            Text(
                              _isRegister ? 'Crea tu cuenta' : 'Bienvenido',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.65,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            if (_isRegister) ...[
                              TextFormField(
                                controller: _nombreCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Nombre completo',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Ingresa tu nombre'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                initialValue: _selectedRole,
                                decoration: const InputDecoration(
                                  labelText: 'Tipo de cuenta',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'ciudadano',
                                    child: Text('Ciudadano'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'empresa',
                                    child: Text('Empresa'),
                                  ),
                                ],
                                onChanged: (v) {
                                  if (v != null)
                                    setState(() => _selectedRole = v);
                                },
                              ),
                              const SizedBox(height: 12),
                              if (_selectedRole == 'empresa') ...[
                                TextFormField(
                                  controller: _empresaCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Nombre de la empresa',
                                    prefixIcon: Icon(Icons.business_outlined),
                                  ),
                                  validator: (v) =>
                                      _selectedRole == 'empresa' &&
                                          (v == null || v.trim().isEmpty)
                                      ? 'Ingresa el nombre de la empresa'
                                      : null,
                                ),
                                const SizedBox(height: 12),
                              ],
                              TextFormField(
                                controller: _telefonoCtrl,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  labelText: 'Teléfono (opcional)',
                                  prefixIcon: Icon(Icons.phone_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextFormField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Correo electrónico',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: validateEmail,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _passCtrl,
                              obscureText: _obscurePass,
                              decoration: InputDecoration(
                                labelText: 'Contraseña',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePass
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePass = !_obscurePass,
                                  ),
                                ),
                              ),
                              validator: (v) => (v == null || v.length < 6)
                                  ? 'Mínimo 6 caracteres'
                                  : null,
                            ),
                            if (kDebugMode)
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Indicador de fortaleza'),
                                subtitle: const Text(
                                  'Demostrador de depuración',
                                ),
                                value: _showPasswordMeter,
                                onChanged: (enabled) => setState(
                                  () => _showPasswordMeter = enabled,
                                ),
                              ),
                            if (kDebugMode && _showPasswordMeter)
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _passCtrl,
                                builder: (context, value, _) {
                                  final score = passwordStrength(value.text);
                                  const levels = [
                                    'Muy débil',
                                    'Débil',
                                    'Media',
                                    'Fuerte',
                                  ];
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Fortaleza: ${levels[score]}'),
                                      const SizedBox(height: 6),
                                      LinearProgressIndicator(
                                        value: (score + 1) / 4,
                                      ),
                                    ],
                                  );
                                },
                              ),
                            if (!_isRegister)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _showForgotPasswordDialog,
                                  child: const Text(
                                    '¿Olvidaste tu contraseña?',
                                  ),
                                ),
                              )
                            else
                              const SizedBox(height: 16),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(50),
                              ),
                              onPressed: vm.isLoading ? null : _submit,
                              child: vm.isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      _isRegister ? 'Registrarme' : 'Entrar',
                                    ),
                            ),
                            if (!_isRegister && vm.supportsGoogleSignIn) ...[
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: vm.isLoading ? null : _submitGoogle,
                                child: const Text('Continuar con Google'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
