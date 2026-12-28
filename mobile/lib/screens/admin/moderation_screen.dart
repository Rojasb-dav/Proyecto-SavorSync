import 'admin_components.dart';
import '../../core/services/live_sync.dart';
import '../../core/utils/business_labels.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'report_download.dart'
    if (dart.library.js_interop) 'report_download_web.dart';
import '../../core/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/auth_service.dart';

class ModerationScreen extends StatefulWidget {
  const ModerationScreen({super.key});

  @override
  State<ModerationScreen> createState() => _ModerationScreenState();
}

class _ModerationScreenState extends State<ModerationScreen>
    with LiveView<ModerationScreen> {
  @override
  Future<void> reloadLive() async {
    await refresh();
  }

  final AuthService _authService = AuthService();

  Future<void> _showCreateInternalModeratorDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final usernameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    bool loading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.admin_panel_settings_rounded,
                  color: AppColors.primary, size: 26),
              const SizedBox(width: 10),
              Text('Crear Moderador Interno', style: AppTextStyles.title),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nombre completo'),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: usernameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nombre de usuario'),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Correo electrónico'),
                    validator: (v) =>
                        !v!.contains('@') ? 'Correo inválido' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Contraseña'),
                    validator: (v) =>
                        v!.length < 6 ? 'Mínimo 6 caracteres' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar')),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: loading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDlgState(() => loading = true);
                      try {
                        await _authService.createModerator(
                          email: emailCtrl.text.trim(),
                          username: usernameCtrl.text.trim(),
                          password: passwordCtrl.text,
                          fullName: nameCtrl.text.trim(),
                        );

                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Cuenta de moderador creada con éxito'),
                              backgroundColor: Colors.green),
                        );
                      } catch (e) {
                        setDlgState(() => loading = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Error al crear moderador: $e')),
                        );
                      }
                    },
              child: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Crear Moderador',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  final api = ApiService().dio;
  String? state, type;
  DateTimeRange? dates;
  bool downloading = false;
  Future<void> export(String format) async {
    if (downloading || dates == null) return;
    setState(() => downloading = true);
    try {
      final res = await api.get<List<int>>('/staff/export',
          queryParameters: {
            'from': dates!.start.toIso8601String().substring(0, 10),
            'to': dates!.end.toIso8601String().substring(0, 10),
            'format': format,
            if (state != null) 'state': state,
            if (type != null) 'type': type
          },
          options: Options(responseType: ResponseType.bytes));
      final bytes = Uint8List.fromList(res.data!);
      if (bytes.length < 64 ||
          !String.fromCharCodes(bytes.take(5))
              .startsWith(format == 'pdf' ? '%PDF-' : 'PK'))
        throw const FormatException();
      await download(bytes,
          'Moderacion-${dates!.start.toIso8601String().split("T").first}-${dates!.end.toIso8601String().split("T").first}-${DateTime.now().millisecondsSinceEpoch}.$format');
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No se pudo exportar. Prueba un intervalo menor.')));
    } finally {
      if (mounted) setState(() => downloading = false);
    }
  }

  Map? data;
  List staff = [], sanctions = [];
  bool loading = false, failed = false;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh([Future<dynamic> Function()? action]) async {
    if (loading) return;
    final admin = context.read<AuthProvider>().user?.role == 'admin_sistema';
    setState(() => loading = true);
    try {
      await action?.call();
      final result = (await api.get('/staff')).data as Map;
      final holds = (await api.get('/staff/sanctions')).data as List;
      final people = admin ? (await api.get('/personnel')).data as List : [];
      if (mounted)
        setState(() {
          data = result;
          staff = people;
          sanctions = holds;
          failed = false;
        });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<String?> prompt(String label, [String value = '']) async {
    String text = value;
    return showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: Text(label),
                content: TextFormField(
                    initialValue: value,
                    onChanged: (v) => text = v,
                    maxLength: value.isEmpty ? 1000 : 100),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () {
                        if (text.trim().isNotEmpty)
                          Navigator.pop(ctx, text.trim());
                      },
                      child: const Text('Confirmar'))
                ]));
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AuthProvider>().user?.role == 'admin_sistema';
    return Scaffold(
        appBar: AppBar(title: const Text('Moderación'), actions: [
          if (admin)
            FilledButton.icon(
                onPressed: () async {
                  await _showCreateInternalModeratorDialog(context);
                  if (mounted) refresh();
                },
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Crear moderador')),
          IconButton(
              onPressed: () => refresh(), icon: const Icon(Icons.refresh))
        ]),
        body: ListView(padding: const EdgeInsets.all(18), children: [
          if (loading) const LinearProgressIndicator(),
          if (failed)
            const Text('No se pudo completar la operación. Actualiza la cola.'),
          if (data != null) ...[
            Wrap(spacing: 12, children: [
              for (final metric in (data!['metrics'] as Map).entries)
                MetricCard(businessLabel(metric.key), '${metric.value}')
            ]),
            if (admin)
              ExpansionTile(
                  title: Text('Moderadores (${staff.length})'),
                  children: [
                    for (final p in staff)
                      ListTile(
                          title: Text(p['full_name']),
                          subtitle: Text('@${p["username"]}'),
                          onTap: () async {
                            final name =
                                await prompt('Editar nombre', p['full_name']);
                            if (name != null && mounted)
                              refresh(() => api.put('/personnel/${p["id"]}',
                                      data: {
                                        'name': name,
                                        'active': p['is_active'] == true ||
                                            p['is_active'] == 1
                                      }));
                          },
                          trailing: Switch(
                              value:
                                  p['is_active'] == true || p['is_active'] == 1,
                              onChanged: loading
                                  ? null
                                  : (v) async {
                                      if (await confirmDecision(
                                                  context,
                                                  v
                                                      ? 'Reactivar moderador'
                                                      : 'Desactivar moderador',
                                                  'Cambiar el acceso de @${p["username"]}.') !=
                                              null &&
                                          mounted)
                                        refresh(() => api.put(
                                                '/personnel/${p["id"]}',
                                                data: {
                                                  'name': p['full_name'],
                                                  'active': v
                                                }));
                                    }))
                  ]),
            if (kIsWeb)
              ExpansionTile(
                  title: const Text('Exportar actuaciones'),
                  children: [
                    Wrap(spacing: 12, runSpacing: 8, children: [
                      TextButton(
                          onPressed: () async {
                            final selected = await selectPeriod(context, dates);
                            if (mounted && selected != null)
                              setState(() => dates = selected);
                          },
                          child: Text(dates == null
                              ? 'Seleccionar periodo'
                              : '${businessTime(dates!.start).split(" ").first} – ${businessTime(dates!.end).split(" ").first}')),
                      DropdownButton<String>(
                          value: type,
                          hint: const Text('Todo tipo'),
                          items: [
                            const DropdownMenuItem(
                                value: null, child: Text('Todo tipo')),
                            for (final v in [
                              'publicacion',
                              'comentario',
                              'restaurante'
                            ])
                              DropdownMenuItem(
                                  value: v, child: Text(businessLabel(v)))
                          ],
                          onChanged: (v) => setState(() => type = v)),
                      DropdownButton<String>(
                          value: state,
                          hint: const Text('Todo estado'),
                          items: [
                            const DropdownMenuItem(
                                value: null, child: Text('Todo estado')),
                            for (final v in [
                              'pendiente',
                              'revisado',
                              'resuelto'
                            ])
                              DropdownMenuItem(
                                  value: v, child: Text(businessLabel(v)))
                          ],
                          onChanged: (v) => setState(() => state = v)),
                      for (final fmt in ['pdf', 'xlsx'])
                        FilledButton(
                            onPressed: downloading || dates == null
                                ? null
                                : () => export(fmt),
                            child: Text(fmt.toUpperCase())),
                    ])
                  ]),
            ExpansionTile(
                title: Text(
                    'Suspensiones temporales · ${sanctions.where((v) => v["finalizada"] == null).length} abiertas'),
                children: [
                  for (final s in sanctions)
                    ListTile(
                        leading: Icon(s['finalizada'] == null
                            ? Icons.timer_outlined
                            : Icons.check_circle_outline),
                        title: Text('@${s["username"]} · ${s["motivo"]}'),
                        subtitle: Text(s['finalizada'] == null
                            ? 'Hasta ${businessTime(s["fin"])} · ${(s["restante"] as num) > 0 ? "${(s["restante"] / 60).ceil()} min restantes" : "En cierre"}'
                            : '${businessTime(s["finalizada"])} · ${s["cierre"] ?? "Sistema"} · ${s["motivo_cierre"] ?? "Finalizada"}'),
                        trailing: admin &&
                                s['finalizada'] == null &&
                                s['restante'] > 0
                            ? TextButton(
                                onPressed: loading
                                    ? null
                                    : () async {
                                        final reason = await confirmDecision(
                                            context,
                                            'Levantar suspensión',
                                            'Se conservarán los demás bloqueos y las sesiones permanecerán revocadas.',
                                            reason: true);
                                        if (reason != null && mounted)
                                          refresh(() => api.put(
                                              '/staff/sanctions/${s["reporte_id"]}/lift',
                                              data: {'reason': reason}));
                                      },
                                child: const Text('Levantar'))
                            : null)
                ]),
            for (final group in ['pendiente', 'revisado']) ...[
              ListTile(
                  leading: Icon(group == 'pendiente'
                      ? Icons.inbox_outlined
                      : Icons.priority_high),
                  title: Text(group == 'pendiente'
                      ? 'Reportes pendientes'
                      : 'Escalados a administración')),
              if (!(data!['reports'] as List).any((r) => r['estado'] == group))
                const Text('Sin casos en esta sección.'),
              for (final r in (data!['reports'] as List)
                  .where((r) => r['estado'] == group))
                Card(
                    child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Chip(
                                  label: Text(
                                      '${businessLabel(r["tipo_contenido"])} · ${businessTime(r["epoch"])}')),
                              Text(businessLabel(r['motivo']),
                                  style: AppTextStyles.title),
                              if (admin && r['escalamiento'] != null)
                                Text(
                                    'Justificación del escalamiento · ${r["escalamiento"]}'),
                              if (r['estado_publicacion'] == 'en_revision')
                                const Chip(
                                    label: Text(
                                        'En revisión · fuera del feed hasta decidir')),
                              if (r['spam'] == 1)
                                const Chip(
                                    label: Text('Posible spam por repetición')),
                              Text(r['descripcion'] ?? ''),
                              SelectableText(
                                  r['contenido'] ?? 'Contenido retirado'),
                              Text(
                                  'Suspensiones previas · ${r["sanciones"] ?? 0}'),
                              if (r['estado'] == 'revisado')
                                const Text('Escalado a administración'),
                              if (admin || r['estado'] != 'revisado')
                                Wrap(children: [
                                  for (final a in [
                                    'aprobado',
                                    'advertido',
                                    'oculto',
                                    if (r['tipo_contenido'] != 'restaurante')
                                      'eliminado',
                                    if (!admin) 'escalado',
                                    if (admin &&
                                        r['tipo_contenido'] != 'restaurante')
                                      'baneado'
                                  ])
                                    TextButton.icon(
                                        icon: Icon(switch (a) {
                                          'aprobado' => Icons.task_alt,
                                          'advertido' => Icons.warning_amber,
                                          'oculto' =>
                                            Icons.visibility_off_outlined,
                                          'eliminado' => Icons.delete_outline,
                                          'escalado' => Icons.arrow_upward,
                                          _ => Icons.timer_off_outlined
                                        }),
                                        onPressed: loading
                                            ? null
                                            : () async {
                                                final note = await confirmDecision(
                                                    context,
                                                    businessLabel(a),
                                                    'Se registrará la decisión en el historial. No incluyas datos personales.',
                                                    reason: true);
                                                if (note != null && mounted)
                                                  refresh(() => api.put(
                                                          '/staff/${r["id"]}',
                                                          data: {
                                                            'action': a,
                                                            'note': note
                                                          }));
                                              },
                                        label: Text(const {
                                              'aprobado': 'Aprobar',
                                              'advertido': 'Advertir',
                                              'oculto': 'Ocultar',
                                              'eliminado': 'Eliminar'
                                            }[a] ??
                                            businessLabel(a)))
                                ])
                            ]))),
            ],
            for (final resolved in [true, false])
              ExpansionTile(
                  title: Text(resolved
                      ? 'Casos resueltos · actuaciones'
                      : 'Historial de casos en revisión'),
                  children: [
                    for (final h in (data!['history'] as List)
                        .where((h) => (h['estado'] == 'resuelto') == resolved))
                      ListTile(
                          leading: const Icon(Icons.history),
                          title: Text(
                              '${businessLabel(h["accion"])} · ${h["full_name"] ?? h["username"]}'),
                          subtitle: Text(
                              '${businessLabel(h["tipo_contenido"])} · ${businessTime(h["epoch"])}\n${h["notas"]}'))
                  ])
          ]
        ]));
  }
}
