import '../../core/utils/image_url.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/business_labels.dart';
import 'admin_components.dart';
import '../../core/services/live_sync.dart';

class RestaurantApprovalsScreen extends StatefulWidget {
  const RestaurantApprovalsScreen({super.key});
  @override
  State<RestaurantApprovalsScreen> createState() => _Decisions();
}

class _Decisions extends State<RestaurantApprovalsScreen>
    with LiveView<RestaurantApprovalsScreen> {
  final api = ApiService().dio;
  List venues = [], history = [];
  String filter = '', category = '', query = '';
  bool busy = false;
  String? notice;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  Future<void> reloadLive() => refresh();
  Future<void> refresh([Future<void> Function()? change]) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await change?.call();
      final data = (await api.get('/staff/venues')).data;
      venues = data['venues'];
      history = data['history'];
      if (!venues.any((v) => v['categoria'] == category)) category = '';
      notice = change == null ? null : 'Decisión registrada.';
    } catch (_) {
      notice =
          'No fue posible confirmar el estado. Actualiza antes de volver a intentar.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String value(dynamic s) => s == null || s.toString().trim().isEmpty
      ? 'Sin información'
      : s.toString();
  Future<void> decide(Map r, String action, String title) async {
    final note = await confirmDecision(
        context,
        title,
        '${r["nombre"]} · ${switch (action) {
          "retirar" =>
            "Se retirará del catálogo y del panel, sin borrar el historial. Revisa antes las reservas futuras.",
          "suspendido" =>
            "Se ocultará del catálogo. Las reservas existentes se conservan. El propietario verá la justificación.",
          "borrador" =>
            "Se devolverá al propietario con la justificación para que lo corrija.",
          _ => "Se habilitará su visibilidad pública."
        }}',
        reason: action != 'retirar' && r['estado'] != 'pendiente' ||
            action == 'borrador');
    if (note == null || !mounted) return;
    await refresh(() async {
      final path = '/restaurants/${r["id"]}';
      if (action == 'retirar') {
        await api.delete(path);
      } else {
        await api.put('$path/status',
            data: {'status': action, 'decisionReason': note});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AuthProvider>().user?.role == 'admin_sistema';
    final list = venues
        .where((r) =>
            (filter.isEmpty || filter == r['estado']) &&
            (category.isEmpty || category == r['categoria']) &&
            '${r["nombre"]} ${r["username"]} ${r["ciudad"]}'
                .toLowerCase()
                .contains(query))
        .toList();
    return Scaffold(
        appBar: AppBar(title: const Text('Establecimientos'), actions: [
          IconButton(
              tooltip: 'Actualizar',
              onPressed: busy ? null : () => refresh(),
              icon: const Icon(Icons.refresh))
        ]),
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(18), children: [
          TextField(
              decoration: const InputDecoration(
                  labelText: 'Buscar local, ciudad o propietario',
                  prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => query = v.trim().toLowerCase())),
          Wrap(spacing: 12, children: [
            for (final s in [
              '',
              'pendiente',
              'activo',
              'suspendido',
              'borrador'
            ])
              ChoiceChip(
                  selected: s == filter,
                  label: Text(s.isEmpty
                      ? 'Todos'
                      : s == 'borrador'
                          ? 'Devueltos'
                          : businessLabel(s)),
                  onSelected: (_) => setState(() => filter = s)),
            SizedBox(
                width: 195,
                child: DropdownButton<String>(
                    isExpanded: true,
                    value: category,
                    items: [
                      for (final c in {
                        '',
                        ...venues.map((v) => v['categoria']).whereType<String>()
                      })
                        DropdownMenuItem(
                            value: c,
                            child: Text(c.isEmpty ? 'Todas las categorías' : c))
                    ],
                    onChanged: (v) => setState(() => category = v ?? '')))
          ]),
          if (busy) const LinearProgressIndicator(),
          if (notice != null) Text(notice!),
          if (!busy &&
              notice == null &&
              !venues.any((r) => r['estado'] == 'pendiente'))
            const ListTile(
                leading: Icon(Icons.task_alt),
                title: Text('No hay solicitudes pendientes')),
          if (!busy && list.isEmpty)
            const Text('Sin coincidencias. Prueba otros filtros.'),
          for (final r in list)
            Card(
                child: ExpansionTile(
                    key: ValueKey(r['id']),
                    leading: cover(r['image_url']),
                    title: Text(value(r['nombre'])),
                    subtitle: Text(
                        '${businessLabel(r["estado"])} · ${value(r["categoria"])} · @${r["username"]}'),
                    childrenPadding: const EdgeInsets.all(16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Chip(
                      avatar: Icon(r['estado'] == 'activo'
                          ? Icons.verified_outlined
                          : r['estado'] == 'suspendido'
                              ? Icons.pause_circle
                              : Icons.pending_outlined),
                      label: Text(businessLabel(r['estado']))),
                  Text(
                      'Propietario · ${value(r["full_name"])} (@${r["username"]})'),
                  Text(
                      'Ubicación · ${value(r["direccion"])} · ${value(r["ciudad"])}'),
                  Text(
                      'Contacto · ${value(r["telefono"])} · ${value(r["sitio_web"])}'),
                  Text(value(r['descripcion'])),
                  if (r['documento_url'] == null)
                    const Text(
                        'Documentación legal · El propietario aún no la adjunta. No se puede aprobar.')
                  else ...[
                    Text('Razón social · ${value(r["razon_social"])}'),
                    SelectableText('NIT · ${value(r["nit"])}'),
                    TextButton.icon(
                        icon: const Icon(Icons.description_outlined),
                        label: const Text('Ver documento'),
                        onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => Dialog(
                                child: InteractiveViewer(
                                    child: Image.network(
                                        displayImage(r['documento_url'], 960),
                                        errorBuilder: (_, __, ___) =>
                                            const Padding(
                                                padding: EdgeInsets.all(32),
                                                child: Text(
                                                    'Imagen no disponible'))))))),
                  ],
                  if (r['aprobacion'] != null)
                    Text(
                        'Primera aprobación · ${businessTime(r["aprobacion"])}'),
                  for (final h
                      in history.where((v) => v['restaurante_id'] == r['id']))
                    ListTile(
                        leading: const Icon(Icons.history),
                        title: Text(
                            '${businessLabel(h["decision"])} · @${h["username"]}'),
                        subtitle: Text(
                            '${businessTime(h["epoch"])} · ${h["motivo"]}')),
                  Wrap(spacing: 10, children: [
                    for (final entry in {
                      if (r['estado'] == 'pendiente') ...{
                        'activo': 'Aprobar local',
                        'borrador': 'Rechazar y devolver'
                      },
                      if (r['estado'] == 'activo') 'suspendido': 'Suspender',
                      if (r['estado'] == 'suspendido') 'activo': 'Reactivar',
                      if (admin) 'retirar': 'Desactivar definitivamente'
                    }.entries)
                      OutlinedButton(
                          onPressed: busy ||
                                  r['estado'] == 'pendiente' &&
                                      entry.key == 'activo' &&
                                      r['documento_url'] == null
                              ? null
                              : () => decide(r, entry.key, entry.value),
                          child: Text(entry.value))
                  ])
                ]))
        ])));
  }

  Widget cover(dynamic url) {
    const empty = CircleAvatar(child: Icon(Icons.storefront));
    if (url is! String ||
        url.isEmpty ||
        const bool.fromEnvironment('LOCAL_DEMO') &&
            !url.startsWith('http://127.0.0.1:8080/')) return empty;
    return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(displayImage(url, 46),
            width: 46,
            height: 46,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => empty));
  }
}
