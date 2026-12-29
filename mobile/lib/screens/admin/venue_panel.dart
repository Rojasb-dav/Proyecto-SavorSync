import '../../core/utils/venue_selection.dart';
import 'package:flutter/material.dart';
import '../../core/utils/business_labels.dart';
import '../../core/utils/restaurant_format.dart';
import '../../core/utils/booking_feedback.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/services/live_sync.dart';
import 'scan_stub.dart' if (dart.library.js_interop) 'scan_web.dart';

/// Formato del código de ingreso que lleva el QR.
final ticketCode = RegExp(r'^[A-F0-9]{20}$');

class VenuePanel extends StatefulWidget {
  const VenuePanel({super.key, this.initial, this.member = false});
  final String? initial;
  final bool member;
  @override
  State<VenuePanel> createState() => _VenueState();
}

class _VenueState extends State<VenuePanel> with LiveView<VenuePanel> {
  final api = ApiService();
  List<Map> venues = [];
  Map? summary, team;
  String? id;
  bool busy = false, dirty = false;
  String? error;
  DateTime day = DateTime.now().toUtc().subtract(const Duration(hours: 5));
  String get path => widget.member ? '/team/$id' : '/business/$id';
  String get date => day.toIso8601String().substring(0, 10);
  @override
  void initState() {
    super.initState();
    id = widget.initial;
    refresh();
  }

  @override
  Future<void> reloadLive() => refresh();
  Future<void> refresh([Future<void> Function()? change]) async {
    if (busy) {
      dirty = true;
      return;
    }
    final owner = context.read<AuthProvider>().user?.id;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (change != null) await change();
      final rows = widget.member
          ? ((await api.dio.get('/team')).data as List).cast<Map>()
          : (await api.getRestaurants())
              .where((r) => r.ownerId == owner)
              .map<Map>(
                  (r) => {'id': r.id, 'nombre': r.name, 'estado': 'activo'})
              .toList();
      if (widget.member || owner == null) {
        if (!rows.any((r) => r['id'] == id)) id = rows.firstOrNull?['id'];
      } else {
        id = await VenueSelection.resolve(
            owner, rows.map((r) => r['id'] as String),
            current: id);
      }
      final active = rows.any((r) => r['id'] == id && r['estado'] == 'activo');
      final stats = active
          ? (await api.dio
                  .get('$path/capacity', queryParameters: {'day': date}))
              .data as Map
          : null;
      final staff = active && !widget.member
          ? (await api.dio.get('$path/team')).data as Map
          : null;
      if (mounted)
        setState(() {
          venues = rows;
          summary = stats;
          team = staff;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          summary = null;
          team = null;
          venues = [];
          error =
              'No se pudo completar. Revisa los permisos, los datos y los cupos comprometidos.';
        });
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (dirty) {
          dirty = false;
          await refresh();
        }
      }
    }
  }

  Future<void> member([Map? existing]) async {
    String name = existing?['username'] ?? '',
        job = existing?['cargo'] ?? '',
        permission = existing?['permiso'] ?? 'agenda';
    final target = '$path/team';
    final save = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text(existing == null
                    ? 'Invitar a Foodie'
                    : 'Editar vinculación'),
                scrollable: true,
                content: SizedBox(
                    width: 380,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextFormField(
                          enabled: existing == null,
                          initialValue: name,
                          decoration:
                              const InputDecoration(labelText: 'Usuario sin @'),
                          onChanged: (v) => name = v.trim()),
                      TextFormField(
                          initialValue: job,
                          maxLength: 60,
                          decoration: const InputDecoration(labelText: 'Cargo'),
                          onChanged: (v) => job = v.trim()),
                      DropdownButtonFormField<String>(
                          initialValue: permission,
                          items: const [
                            DropdownMenuItem(
                                value: 'agenda',
                                child: Text('Consultar agenda')),
                            DropdownMenuItem(
                                value: 'recepcion',
                                child: Text('Agenda e ingresos'))
                          ],
                          onChanged: (v) => permission = v!),
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () {
                        if (name.isNotEmpty && job.isNotEmpty)
                          Navigator.pop(c, true);
                      },
                      child: const Text('Guardar'))
                ]));
    if (save != true || !mounted) return;
    await refresh(() async {
      final data = {'username': name, 'job': job, 'permission': permission};
      if (existing == null) {
        await api.dio.post(target, data: data);
      } else {
        await api.dio.put('$target/${existing["cliente_id"]}', data: data);
      }
    });
  }

  Future<void> input(bool admission) async {
    final target = path;
    var value = '';
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                scrollable: true,
                title:
                    Text(admission ? 'Validar ingreso' : 'Capacidad por hora'),
                content: SizedBox(
                    width: 330,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextFormField(
                          autofocus: true,
                          onChanged: (v) => value = v.trim(),
                          keyboardType: admission
                              ? TextInputType.text
                              : TextInputType.number,
                          decoration: InputDecoration(
                              labelText: admission
                                  ? 'Código de la reserva'
                                  : 'Personas (1 a 9999)')),
                      if (admission) ...[
                        const Text(
                            'De 30 minutos antes a 30 minutos después. Validar registra al grupo completo.'),
                        if (scannerAvailable)
                          TextButton.icon(
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: const Text('Leer QR con cámara'),
                              onPressed: () async {
                                final code = await scanTicket();
                                if (!c.mounted) return;
                                if (code != null && ticketCode.hasMatch(code)) {
                                  value = code;
                                  Navigator.pop(c, true);
                                } else {
                                  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
                                      content: Text(code ??
                                          'Lectura cancelada. Puedes escribir el código.')));
                                }
                              })
                      ]
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(admission ? 'Validar ingreso' : 'Guardar'))
                ]));
    if (ok != true || !mounted) return;
    if (!admission) {
      final seats = int.tryParse(value) ?? 0;
      if (seats < 1 || seats > 9999) {
        notice('Indica una capacidad entre 1 y 9999.');
        return;
      }
      await refresh(() async {
        await api.dio.put('$target/capacity', data: {'seats': seats});
      });
    } else {
      await refresh(() async {
        try {
          final result =
              (await api.dio.post('$target/admission', data: {'code': value}))
                  .data;
          notice('Ingreso registrado para ${people(result["people"])}.');
        } catch (e) {
          notice(bookingFeedback(e));
        }
      });
    }
  }

  void notice(String text) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final active = venues.where((e) => e['id'] == id).firstOrNull;
    return Scaffold(
        appBar: AppBar(
            title: Text(widget.member
                ? 'Equipo del restaurante'
                : 'Ingreso, aforo y equipo'),
            actions: [
              IconButton(
                  onPressed: busy ? null : refresh,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Actualizar')
            ]),
        body: AbsorbPointer(
            absorbing: busy,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              if (busy) const LinearProgressIndicator(),
              if (error != null) Text(error!),
              if (venues.isEmpty && !busy && error == null)
                Card(
                    child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(children: [
                          const Icon(Icons.groups_outlined,
                              size: 48, color: Colors.deepOrange),
                          const SizedBox(height: 12),
                          Text(
                              widget.member
                                  ? 'Aún no tienes invitaciones'
                                  : 'Aún no administras un local',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(
                              widget.member
                                  ? 'Comparte tu nombre de usuario con el administrador del restaurante. Al aceptar podrás consultar la agenda y, si tienes permiso de recepción, registrar ingresos.'
                                  : 'Registra un establecimiento desde Mi local.',
                              textAlign: TextAlign.center)
                        ]))),
              if (active != null) ...[
                DropdownButton<String>(
                    isExpanded: true,
                    value: id,
                    items: [
                      for (final r in venues)
                        DropdownMenuItem(
                            value: r['id'] as String, child: Text(r['nombre']))
                    ],
                    onChanged: (v) {
                      final owner = context.read<AuthProvider>().user?.id;
                      if (!widget.member && owner != null && v != null)
                        VenueSelection.save(owner, v);
                      setState(() {
                        id = v;
                        summary = null;
                        team = null;
                      });
                      refresh();
                    }),
                if (widget.member)
                  Text(
                      '${active["cargo"]} · ${active["permiso"] == "agenda" ? "Solo agenda" : "Agenda e ingresos"}'),
                if (active['estado'] == 'invitado')
                  Wrap(children: [
                    for (final yes in [true, false])
                      TextButton(
                          onPressed: () => refresh(() async {
                                await api.dio.put(path, data: {'accept': yes});
                              }),
                          child: Text(yes ? 'Aceptar invitación' : 'Rechazar')),
                  ]),
              ],
              if (summary != null) ...[
                Wrap(spacing: 12, runSpacing: 12, children: [
                  if (!widget.member || active?['permiso'] == 'recepcion')
                    FilledButton.icon(
                        onPressed: () => input(true),
                        icon: const Icon(Icons.qr_code),
                        label: const Text('Validar ingreso')),
                  if (!widget.member)
                    OutlinedButton(
                        onPressed: () => input(false),
                        child: const Text('Configurar aforo')),
                  TextButton(
                      onPressed: () async {
                        final d = await showDatePicker(
                            context: context,
                            initialDate: DateTime(day.year, day.month, day.day),
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100));
                        if (d != null && mounted) {
                          day = d;
                          await refresh();
                        }
                      },
                      child: Text(
                          'Agenda · ${date.split("-").reversed.join("/")}')),
                ]),
                Text(
                    'Aforo por hora · ${summary!["capacity"] ?? "Sin configurar"}'),
                if ((summary!['slots'] as List).isEmpty)
                  const Text('No hay reservas para esta fecha.'),
                for (final s in summary!['slots'])
                  ListTile(
                      title: Text(
                          '${s["hour"]}:00 · ${count(s["reserved"], "reservado", "reservados")} · ${count(s["available"], "libre", "libres")}'),
                      subtitle: Text(
                          'Proyección ${s["projected"] ?? "—"}% · ${count(s["admitted"], "ingreso", "ingresos")} (${s["actual"] ?? "—"}%)')),
              ],
              if (team != null) ...[
                const Divider(),
                TextButton.icon(
                    onPressed: () => member(),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Invitar empleado')),
                for (final m in team!['members'])
                  ListTile(
                      title: Text('@${m["username"]} · ${m["cargo"]}'),
                      subtitle: Text(
                          '${m["estado"]} · ${m["permiso"] == "agenda" ? "Agenda" : "Recepción"}'),
                      trailing: m['estado'] == 'inactivo'
                          ? null
                          : Wrap(children: [
                              IconButton(
                                  tooltip: 'Editar',
                                  onPressed: () => member(m),
                                  icon: const Icon(Icons.edit)),
                              IconButton(
                                  tooltip: 'Desactivar acceso',
                                  icon: const Icon(Icons.person_off),
                                  onPressed: () async {
                                    final target =
                                        '$path/team/${m["cliente_id"]}';
                                    if (await showDialog<bool>(
                                                context: context,
                                                builder: (c) => AlertDialog(
                                                        title: const Text(
                                                            '¿Desactivar el acceso?'),
                                                        actions: [
                                                          TextButton(
                                                              onPressed: () =>
                                                                  Navigator.pop(
                                                                      c),
                                                              child: const Text(
                                                                  'Cancelar')),
                                                          FilledButton(
                                                              onPressed: () =>
                                                                  Navigator.pop(
                                                                      c, true),
                                                              child: const Text(
                                                                  'Desactivar'))
                                                        ])) ==
                                            true &&
                                        mounted) {
                                      await refresh(() async {
                                        await api.dio.delete(target);
                                      });
                                    }
                                  }),
                            ])),
                ExpansionTile(
                    title: const Text('Historial de equipo'),
                    children: [
                      for (final h in team!['history'])
                        Card(
                            child: ListTile(
                                leading: const Icon(Icons.history),
                                title:
                                    Text('${h["accion"]} · @${h["username"]}'),
                                subtitle: Text([
                                  if (h["cargo"] != null)
                                    '${h["cargo"]} · ${h["permiso"] == "recepcion" ? "Recepción" : "Agenda"}',
                                  'Por @${h["actor"]} · ${businessTime(h["epoch"] ?? h["fecha"])}'
                                ].join('\n')))),
                    ]),
              ],
            ])));
  }
}
