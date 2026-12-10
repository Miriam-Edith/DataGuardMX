import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../viewmodels/search_viewmodel.dart';
import '../widgets/screen_empty_state.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final _queryCtrl = TextEditingController();
  bool _hasSearched = false;

  void _search(SearchViewModel vm) {
    if (!_hasSearched) setState(() => _hasSearched = true);
    vm.search(_queryCtrl.text);
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SearchViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Buscar en DataGuardMX')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _queryCtrl,
                  onSubmitted: (_) => _search(vm),
                  decoration: InputDecoration(
                    hintText: 'Buscar incidentes o consentimientos...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () => _search(vm),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: const Text('Todos'),
                      selected: vm.selectedType.isEmpty,
                      onSelected: (_) {
                        vm.setType('');
                        _search(vm);
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Incidentes'),
                      selected: vm.selectedType == 'incidente',
                      onSelected: (_) {
                        vm.setType('incidente');
                        _search(vm);
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Consentimientos'),
                      selected: vm.selectedType == 'consentimiento',
                      onSelected: (_) {
                        vm.setType('consentimiento');
                        _search(vm);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (vm.isLoading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: vm.results.isEmpty
                ? SingleChildScrollView(
                    child: ScreenEmptyState(
                      icon: Icons.manage_search_outlined,
                      title: vm.isLoading
                          ? 'Buscando…'
                          : vm.error != null
                          ? 'No se pudo completar la búsqueda'
                          : _hasSearched
                          ? 'Sin resultados'
                          : 'Busca en tus registros',
                      detail: vm.isLoading
                          ? null
                          : vm.error != null
                          ? 'Vuelve a intentar la búsqueda.'
                          : _hasSearched
                          ? 'Prueba con otro término o cambia el filtro.'
                          : 'Escribe un término y elige un filtro.',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: vm.results.length,
                    itemBuilder: (_, i) {
                      final item = vm.results[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.primary.withValues(
                              alpha: 0.12,
                            ),
                            child: const Icon(
                              Icons.find_in_page_outlined,
                              color: AppTheme.primary,
                            ),
                          ),
                          title: Text(
                            item['title']?.toString() ??
                                item['tipo_contaminante']?.toString() ??
                                item['empresa_nombre']?.toString() ??
                                'Resultado',
                          ),
                          subtitle: Text(
                            item['description']?.toString() ??
                                item['descripcion']?.toString() ??
                                item['finalidad']?.toString() ??
                                '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
