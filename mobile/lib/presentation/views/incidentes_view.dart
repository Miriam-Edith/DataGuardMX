import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/app_theme.dart';
import '../../domain/models/models.dart';
import '../viewmodels/dashboard_viewmodel.dart';
import '../widgets/screen_empty_state.dart';

class IncidentesView extends StatefulWidget {
  const IncidentesView({super.key});

  @override
  State<IncidentesView> createState() => _IncidentesViewState();
}

class _IncidentesViewState extends State<IncidentesView> {
  bool _showMap = false;
  bool _onlyMine = false;

  Future<void> _exportPdf() async {
    final vm = context.read<DashboardViewModel>();
    try {
      final file = await vm.exportPdf(
        '/export/incidentes',
        'incidentes_dataguardmx.pdf',
      );
      await Share.shareXFiles([
        file,
      ], text: 'Reporte de Incidentes DataGuardMX');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error al exportar PDF: $e')));
      }
    }
  }

  Future<void> _showReporteModal([ReporteModel? reporte]) async {
    final tipoCtrl = TextEditingController(
      text: reporte?.tipo ?? 'Filtración de datos',
    );
    final ubicacionCtrl = TextEditingController(text: reporte?.ubicacion);
    final descCtrl = TextEditingController(text: reporte?.descripcion);
    double? lat;
    double? lng;
    bool gettingLoc = false;
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  reporte == null
                      ? 'Reportar incidente de datos'
                      : 'Editar incidente',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tipoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de incidente',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ubicacionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ubicación / Entidad o Sitio',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Descripción detallada',
                  ),
                ),
                const SizedBox(height: 10),
                if (reporte == null)
                  OutlinedButton.icon(
                    onPressed: gettingLoc
                        ? null
                        : () async {
                            final vm = context.read<DashboardViewModel>();
                            setModalState(() => gettingLoc = true);
                            try {
                              var perm = await Geolocator.checkPermission();
                              if (perm == LocationPermission.denied) {
                                perm = await Geolocator.requestPermission();
                              }
                              if (perm == LocationPermission.whileInUse ||
                                  perm == LocationPermission.always) {
                                final pos =
                                    await Geolocator.getCurrentPosition();
                                final address = await vm.reverseGeocode(
                                  pos.latitude,
                                  pos.longitude,
                                );
                                setModalState(() {
                                  lat = pos.latitude;
                                  lng = pos.longitude;
                                  if (address != null &&
                                      ubicacionCtrl.text.trim().isEmpty) {
                                    ubicacionCtrl.text = address;
                                  }
                                });
                              }
                            } catch (_) {}
                            setModalState(() => gettingLoc = false);
                          },
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      lat != null
                          ? 'Ubicación adjunta (${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)})'
                          : 'Adjuntar mi ubicación GPS',
                    ),
                  ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: saving || gettingLoc
                      ? null
                      : () async {
                          final tipo = tipoCtrl.text.trim();
                          final ubicacion = ubicacionCtrl.text.trim();
                          final descripcion = descCtrl.text.trim();
                          if (tipo.isEmpty ||
                              ubicacion.isEmpty ||
                              descripcion.isEmpty) {
                            _notice(
                              'Completa el tipo, la ubicación y la descripción.',
                            );
                            return;
                          }
                          final vm = context.read<DashboardViewModel>();
                          setModalState(() => saving = true);
                          try {
                            if (reporte == null) {
                              await vm.createReporte(
                                tipo: tipo,
                                ubicacion: ubicacion,
                                descripcion: descripcion,
                                latitud: lat,
                                longitud: lng,
                              );
                            } else {
                              await vm.updateReporte(
                                reporte.id.toString(),
                                tipo: tipo,
                                ubicacion: ubicacion,
                                descripcion: descripcion,
                              );
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                          } catch (e) {
                            _notice(
                              'No se pudo guardar el incidente. Revisa tu conexión y los datos.',
                            );
                            if (ctx.mounted)
                              setModalState(() => saving = false);
                          }
                        },
                  child: Text(
                    reporte == null ? 'Enviar reporte' : 'Guardar cambios',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _deleteReporte(ReporteModel reporte) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar incidente'),
        content: const Text(
          'El incidente se eliminará de la lista de forma permanente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<DashboardViewModel>().deleteReporte(
        reporte.id.toString(),
      );
      _notice('Incidente eliminado.');
    } catch (_) {
      _notice(
        'No se pudo eliminar el incidente. Revisa tu conexión y permisos.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DashboardViewModel>();
    final List<ReporteModel> list = _onlyMine ? vm.myReportes : vm.allReportes;
    final withCoords = list
        .where((r) => r.latitud != null && r.longitud != null)
        .toList();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                onPressed: _showReporteModal,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Reportar incidente'),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.map_outlined, size: 18),
                      label: Text('Mapa'),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.list_alt, size: 18),
                      label: Text('Lista'),
                    ),
                  ],
                  selected: {_showMap},
                  onSelectionChanged: (s) => setState(() => _showMap = s.first),
                ),
                FilterChip(
                  label: const Text('Míos'),
                  selected: _onlyMine,
                  onSelected: (v) => setState(() => _onlyMine = v),
                ),
                IconButton(
                  tooltip: 'Exportar PDF',
                  onPressed: _exportPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                ),
              ],
            ),
          ),
          Expanded(
            child: _showMap
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: FlutterMap(
                        options: const MapOptions(
                          initialCenter: LatLng(19.4326, -99.1332),
                          initialZoom: 5.2,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.dataguardmx.app',
                          ),
                          MarkerLayer(
                            markers: withCoords
                                .map(
                                  (r) => Marker(
                                    point: LatLng(r.latitud!, r.longitud!),
                                    width: 38,
                                    height: 38,
                                    child: GestureDetector(
                                      onTap: () {
                                        showDialog(
                                          context: context,
                                          builder: (_) => AlertDialog(
                                            title: Text(r.tipo),
                                            content: Text(
                                              '${r.ubicacion}\n\n${r.descripcion}',
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Icon(
                                        Icons.location_on,
                                        color: AppTheme.danger,
                                        size: 36,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: vm.loadAll,
                    child: list.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              ScreenEmptyState(
                                icon: Icons.location_on_outlined,
                                title: 'Sin reportes',
                                detail: 'Los incidentes reportados aparecerán aquí.',
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: list.length,
                            itemBuilder: (_, i) {
                              final r = list[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: const Icon(
                                    Icons.report_problem_outlined,
                                    color: AppTheme.danger,
                                  ),
                                  title: Text(r.tipo),
                                  subtitle: Text(
                                    '${r.ubicacion}\n${r.descripcion}',
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  isThreeLine: true,
                                  trailing:
                                      _onlyMine &&
                                          vm.canManageReportes &&
                                          r.id != null &&
                                          !r.id.toString().startsWith(
                                            'offline_',
                                          )
                                      ? PopupMenuButton<bool>(
                                          tooltip: 'Opciones del incidente',
                                          onSelected: (delete) {
                                            if (delete) {
                                              _deleteReporte(r);
                                            } else {
                                              _showReporteModal(r);
                                            }
                                          },
                                          itemBuilder: (_) => const [
                                            PopupMenuItem(
                                              value: false,
                                              child: Text('Editar'),
                                            ),
                                            PopupMenuItem(
                                              value: true,
                                              child: Text('Eliminar'),
                                            ),
                                          ],
                                        )
                                      : null,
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
