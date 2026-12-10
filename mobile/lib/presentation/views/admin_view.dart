import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../viewmodels/admin_viewmodel.dart';
import '../widgets/screen_empty_state.dart';

class AdminView extends StatefulWidget {
  const AdminView({super.key});

  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminViewModel>().loadUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Panel de Administración')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: RefreshIndicator(
            onRefresh: vm.loadUsers,
            child: vm.isLoading && vm.users.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : vm.users.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      ScreenEmptyState(
                        icon: Icons.group_outlined,
                        title: 'Sin usuarios para mostrar',
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: vm.users.length + 1,
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            'Usuarios · ${vm.users.length}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        );
                      }
                      final u = vm.users[i - 1];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: u.isActive
                                ? AppTheme.success.withValues(alpha: 0.2)
                                : AppTheme.danger.withValues(alpha: 0.2),
                            child: Icon(
                              Icons.person_outline,
                              color: u.isActive
                                  ? AppTheme.success
                                  : AppTheme.danger,
                            ),
                          ),
                          title: Text(u.nombre ?? u.email),
                          subtitle: Text(
                            '${u.email} • ${u.role.toUpperCase()}',
                          ),
                          trailing: Switch(
                            value: u.isActive,
                            onChanged: (val) => vm.toggleUserStatus(u.id, val),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
