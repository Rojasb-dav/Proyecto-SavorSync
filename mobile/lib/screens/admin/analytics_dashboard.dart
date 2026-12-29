import '../../core/utils/sample_hint.dart';
import '../../core/utils/venue_selection.dart';
import 'admin_components.dart';

import '../../core/services/live_sync.dart';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/restaurant_format.dart';
import '../../models/restaurant_model.dart';
import '../../providers/auth_provider.dart';
import 'report_download.dart'
    if (dart.library.js_interop) 'report_download_web.dart';

const _labels = {
  'visitas': 'Visitas',
  'likes': 'Me gusta',
  'comentarios': 'Comentarios',
  'resenas': 'Reseñas',
  'calificacion': 'Calificación',
  'favoritos': 'Favoritos',
  'reservas': 'Reservas',
  'interacciones': 'Interacciones'
};
String metricValue(dynamic v) =>
    v is num ? v.toStringAsFixed(v % 1 == 0 ? 0 : 2).replaceAll('.', ',') : '—';
String metricChange(dynamic now, dynamic old) {
  if (now is! num || old is! num) return 'Sin comparación';
  final diff = now - old;
  final percent =
      old == 0 ? 'sin base %' : '${metricValue(diff * 100 / old)} %';
  return '${diff > 0 ? "+" : ""}${metricValue(diff)} · $percent';
}

class AnalyticsDashboard extends StatefulWidget {
  final RestaurantModel? restaurant;
  const AnalyticsDashboard({super.key, this.restaurant});
  @override
  State<AnalyticsDashboard> createState() => _AnalyticsState();
}

class _AnalyticsState extends State<AnalyticsDashboard>
    with LiveView<AnalyticsDashboard> {
  @override
  Future<void> reloadLive() async {
    await load();
  }

  final api = ApiService();
  String? id;
  List<RestaurantModel> owned = [];
  Map? result;
  bool busy = false, failed = false;
  String metric = 'visitas';
  String? notice;
  bool exporting = false;
  DateTime from = businessToday.subtract(const Duration(days: 29)),
      to = businessToday;
  String day(DateTime d) => d.toIso8601String().substring(0, 10);
  Map<String, String> get period => {'from': day(from), 'to': day(to)};

  @override
  void initState() {
    super.initState();
    id = widget.restaurant?.id;
    load();
  }

  Future<void> load([String? frequency]) async {
    if (busy) return;
    final owner = context.read<AuthProvider>().user?.id;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final rows = (await api.getRestaurants())
          .where((r) => r.ownerId == owner)
          .toList();
      if (owner == null) return;
      // Programar un informe nunca puede caer en un local distinto del elegido.
      if (frequency != null && !rows.any((r) => r.id == id))
        throw StateError('Local no disponible');
      id = await VenueSelection.resolve(owner, rows.map((r) => r.id),
          current: id);
      if (frequency != null && id != null)
        await api.dio.put('/business/$id/schedule',
            queryParameters: {'frequency': frequency});
      final response = id == null
          ? null
          : await api.dio
              .get('/business/$id/analytics', queryParameters: period);
      if (mounted)
        setState(() {
          owned = rows;
          result = response?.data as Map?;
          if (frequency != null)
            notice = frequency == 'off'
                ? 'Programación desactivada'
                : 'Programación $frequency guardada';
          else if (notice?.startsWith('No se pudo') == true) notice = null;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          failed = true;
          result = null;
          notice = frequency == null
              ? 'No se pudo consultar el informe.'
              : 'No se pudo confirmar la programación. Actualiza antes de volver a guardar.';
        });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export(String format, [Map? file]) async {
    if (exporting || busy) return;
    setState(() => exporting = true);
    final params = file == null
        ? period
        : {'from': file['desde'], 'to': file['hasta'], 'archive': true};
    try {
      final res = await api.dio.get<List<int>>('/business/$id/export',
          queryParameters: {...params, 'format': format},
          options: Options(responseType: ResponseType.bytes));
      final bytes = Uint8List.fromList(res.data!);
      if (bytes.length < 64 ||
          !String.fromCharCodes(bytes.take(5))
              .startsWith(format == 'pdf' ? '%PDF-' : 'PK'))
        throw const FormatException();
      final slug = owned
          .firstWhere((v) => v.id == id)
          .name
          .replaceAll(RegExp('[^a-zA-Z0-9_-]+'), '-');
      await download(
          bytes, 'SavorSync-$slug-${params["from"]}-${params["to"]}.$format');
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No se pudo descargar el informe.')));
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = result?['current'] as Map? ?? {};
    final peers = result?['peers'] as Map? ?? {};
    final audience = result?['audience'] as List? ?? [];
    final sample = result?['sample'] as Map? ?? {};
    final dishes = result?['dishes'] as List? ?? [];
    final own = {
      ...current,
      'interacciones': (current['likes'] ?? 0) + (current['comentarios'] ?? 0)
    };
    final trend = result?['trend'] as List? ?? [];
    final max = trend.fold<double>(
        1,
        (m, row) => ((row[metric] ?? 0) as num) > m
            ? (row[metric] as num).toDouble()
            : m);
    final previous = result?['previous'] as Map? ?? {};
    final schedule = result?['schedule'] as List? ?? [];
    final bookings = result?['bookings'] as List? ?? [];
    final statuses = {for (final r in bookings) r['estado'] as String};
    Widget section(String s) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(s, style: Theme.of(context).textTheme.titleLarge));
    return Scaffold(
        appBar:
            AppBar(title: const Text('Analítica del restaurante'), actions: [
          IconButton(
              tooltip: 'Actualizar',
              icon: const Icon(Icons.refresh),
              onPressed: busy ? null : () => load())
        ]),
        body: SafeArea(
            child: ListView(
                key: const PageStorageKey('business-stats'),
                padding: const EdgeInsets.all(20),
                children: [
              SizedBox(
                  height: 5,
                  child: busy ? const LinearProgressIndicator() : null),
              if (failed) Text(notice ?? 'No se pudo cargar el periodo.'),
              if (!busy && !failed && owned.isEmpty)
                const ListTile(
                    leading: Icon(Icons.store_outlined),
                    title: Text('Sin establecimientos'),
                    subtitle: Text(
                        'Los indicadores aparecerán cuando tengas un restaurante asociado.')),
              if (result != null) ...[
                DropdownButton<String>(
                    isExpanded: true,
                    value: id,
                    items: [
                      for (final r in owned)
                        DropdownMenuItem(value: r.id, child: Text(r.name))
                    ],
                    onChanged: busy
                        ? null
                        : (v) {
                            id = v;
                            final owner =
                                context.read<AuthProvider>().user?.id;
                            if (owner != null && v != null)
                              VenueSelection.save(owner, v);
                            notice = null;
                            result = null;
                            load();
                          }),
                Wrap(spacing: 10, runSpacing: 8, children: [
                  for (final n in [7, 30, 0])
                    ActionChip(
                        label: Text(n == 0 ? 'Mes actual' : 'Últimos $n días'),
                        onPressed: busy
                            ? null
                            : () {
                                to = businessToday;
                                from = n == 0
                                    ? DateTime(to.year, to.month)
                                    : to.subtract(Duration(days: n - 1));
                                load();
                              }),
                  OutlinedButton.icon(
                      icon: const Icon(Icons.date_range),
                      label: const Text('Personalizar'),
                      onPressed: busy
                          ? null
                          : () async {
                              final range = await selectPeriod(
                                  context, DateTimeRange(start: from, end: to));
                              if (range != null && mounted) {
                                from = range.start;
                                to = range.end;
                                load();
                              }
                            }),
                  if (kIsWeb)
                    for (final fmt in ['pdf', 'xlsx'])
                      FilledButton.icon(
                          onPressed:
                              busy || exporting ? null : () => export(fmt),
                          icon: const Icon(Icons.download),
                          label: Text(fmt.toUpperCase())),
                ]),
                section('${civilDate(from)} – ${civilDate(to)}'),
                const Text(
                    'Cambio frente al periodo anterior de igual duración. Elige una tarjeta para ver la tendencia.'),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final k in _labels.keys.where(current.containsKey))
                    MetricCard(_labels[k]!, metricValue(current[k]),
                        detail: metricChange(current[k], previous[k]),
                        selected: k == metric,
                        onTap: () => setState(() => metric = k)),
                ]),
                section('${_labels[metric]} por día de actividad'),
                if (trend.isEmpty) const Text('Sin actividad en estas fechas.'),
                for (final row in trend)
                  ListTile(
                      title: Text(civilDate(row['dia'])),
                      trailing: Text(metricValue(row[metric])),
                      subtitle: LinearProgressIndicator(
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(6),
                          value: ((row[metric] ?? 0) as num).toDouble() / max)),
                const Text(
                    'Una visita es una apertura del detalle. Las reservas se cuentan por fecha de creación y excluyen cancelaciones.'),
                section('Platos que más interesan'),
                const Text(
                    'Clientes que abrieron el detalle del plato. Cada persona cuenta una vez por plato y día.'),
                if (dishes.isEmpty)
                  const Text(
                      'Todavía nadie ha abierto el detalle de un plato en estas fechas.'),
                for (final (i, d) in dishes.indexed)
                  ListTile(
                      leading: CircleAvatar(child: Text('${i + 1}')),
                      title: Text(d['nombre']),
                      subtitle: Text(d['categoria'] ?? ''),
                      trailing: Text(d['aperturas'] == 1
                          ? '1 apertura'
                          : '${d["aperturas"]} aperturas')),
                section('Citas del periodo'),
                const Text(
                    'Por fecha de la cita, independientemente de cuándo se creó. El ingreso indica personas con registro de entrada.'),
                if (statuses.isEmpty) const Text('Sin citas en el periodo.'),
                for (final s in statuses)
                  ListTile(
                      leading: const Icon(Icons.event_available),
                      title: Text('${s[0].toUpperCase()}${s.substring(1)}'),
                      subtitle: Text(
                          '${people(bookings.where((r) => r["estado"] == s).fold<num>(0, (n, r) => n + r["personas"]))} · ${bookings.where((r) => r["estado"] == s).fold<num>(0, (n, r) => n + r["ingresos"])} con ingreso'),
                      trailing: Text(metricValue(bookings
                          .where((r) => r['estado'] == s)
                          .fold<num>(0, (n, r) => n + r['cantidad'])))),
                section('Comparación anónima'),
                if (peers.isEmpty)
                  Text(peersHint(sample)),
                for (final k in peers.keys.where(own.containsKey))
                  ListTile(
                      title: Text(_labels[k] ?? k.toString()),
                      subtitle: Text(
                          'Media ${metricValue(peers[k])} · Cambio ${metricChange(own[k], peers[k])}'),
                      trailing: Text(metricValue(own[k]))),
                section('Audiencia con consentimiento'),
                if (audience.isEmpty)
                  Text(audienceHint(sample)),
                for (final r in audience)
                  ListTile(
                      title: Text('${r["dimension"]} · ${r["segmento"]}'),
                      trailing: Text(people(r['personas']))),
                section('Informes PDF programados'),
                Card(
                    child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  schedule.isEmpty
                                      ? 'Programación inactiva'
                                      : 'Frecuencia ${schedule.first["frecuencia"]} · Próximo informe ${civilDate(schedule.first["siguiente"])}',
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                              const Text(
                                  'Al activar o cambiar la frecuencia, el primer corte será mañana, hora de Bogotá. Incluye la semana o mes anterior al corte.'),
                              Wrap(spacing: 8, children: [
                                for (final f in [
                                  'semanal',
                                  'mensual',
                                  if (schedule.isNotEmpty) 'off'
                                ])
                                  OutlinedButton(
                                      onPressed: busy ||
                                              schedule.firstOrNull?[
                                                      'frecuencia'] ==
                                                  f
                                          ? null
                                          : () => load(f),
                                      child: Text(f == 'off'
                                          ? 'Desactivar'
                                          : f == 'semanal'
                                              ? 'Semanal'
                                              : 'Mensual'))
                              ]),
                              if (notice != null)
                                Semantics(
                                    liveRegion: true, child: Text(notice!))
                            ]))),
                for (final f in result!['files'])
                  ListTile(
                      title: Text(
                          '${civilDate(f["desde"])} – ${civilDate(f["hasta"])}'),
                      trailing: kIsWeb
                          ? IconButton(
                              tooltip: 'Descargar PDF',
                              onPressed:
                                  exporting ? null : () => export('pdf', f),
                              icon: const Icon(Icons.download))
                          : null)
              ]
            ])));
  }
}
