import '../../core/utils/business_labels.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/live_sync.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/push_service.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import '../profile/privacy_screen.dart';
import '../profile/profile_screen.dart';
import '../pqrs/create_pqrs_screen.dart';
import '../admin/moderation_screen.dart';
import '../admin/venue_panel.dart';
import '../admin/pqrs_management_screen.dart';
import '../admin/restaurant_reservations_screen.dart';
import '../admin/restaurant_approvals_screen.dart';

class DeliveryPreferences extends StatefulWidget {
  const DeliveryPreferences({super.key});
  @override
  State<DeliveryPreferences> createState() => _DeliveryPreferencesState();
}

class _DeliveryPreferencesState extends State<DeliveryPreferences> {
  late Future<Map<String, dynamic>> settings = NotificationService.settings();
  bool saving = false;
  Future<void> change(String type, String channel, bool enabled,
      {bool pause = false}) async {
    setState(() => saving = true);
    try {
      await NotificationService.configure(type, channel, enabled,
          mutedUntil: pause
              ? DateTime.now()
                      .add(const Duration(hours: 1))
                      .millisecondsSinceEpoch ~/
                  1000
              : null);
      if (mounted) setState(() => settings = NotificationService.settings());
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No se guardaron los cambios.')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Preferencias de avisos')),
      body: FutureBuilder<Map<String, dynamic>>(
          future: settings,
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return Center(
                  child: TextButton(
                      onPressed: () => setState(
                          () => settings = NotificationService.settings()),
                      child: const Text('Reintentar')));
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            final rows = (snapshot.data!['preferences'] as List)
                .cast<Map<String, dynamic>>();
            const labels = {
              'in_app': 'Bandeja',
              'email': 'Correo',
              'push': 'Push Android'
            };
            return ListView(children: [
              const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                      'Los códigos de seguridad siempre se envían por separado. El correo empieza activo para reservas, PQRS, respuestas a reseñas, moderación y equipo en cuentas nuevas. Aquí puedes cambiarlo.')),
              if ((snapshot.data!['channels'] as List).contains('push'))
                _PhoneNotices(
                    onActive: () => setState(() {
                          settings = NotificationService.settings();
                        })),
              for (final type
                  in (snapshot.data!['types'] as List).cast<String>())
                ExpansionTile(title: Text(businessLabel(type)), children: [
                  for (final channel
                      in (snapshot.data!['channels'] as List).cast<String>())
                    Builder(builder: (_) {
                      final row = rows
                          .where((e) =>
                              e['type'] == type && e['channel'] == channel)
                          .firstOrNull;
                      final enabled = row == null
                          ? channel == 'in_app'
                          : const [1, true].contains(row['enabled']);
                      final paused = ((row?['mutedUntil'] as num?) ?? 0) >
                          DateTime.now().millisecondsSinceEpoch ~/ 1000;
                      return SwitchListTile(
                          title: Text(labels[channel] ?? channel),
                          subtitle: channel == 'push' &&
                                  enabled &&
                                  PushService.instance.state.value ==
                                      PushState.denied
                              ? const Text('Bloqueado en este teléfono')
                              : paused
                                  ? const Text('En pausa')
                                  : null,
                          secondary: IconButton(
                              tooltip:
                                  paused ? 'Reanudar' : 'Silenciar una hora',
                              onPressed: saving || !enabled
                                  ? null
                                  : () => change(type, channel, true,
                                      pause: !paused),
                              icon: Icon(paused
                                  ? Icons.notifications_active
                                  : Icons.snooze)),
                          value: enabled,
                          onChanged:
                              saving ? null : (v) => change(type, channel, v));
                    }),
                ]),
            ]);
          }));
}

/// Estado real de los avisos push en este equipo.
class _PhoneNotices extends StatelessWidget {
  const _PhoneNotices({required this.onActive});
  final VoidCallback onActive;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<PushState>(
      valueListenable: PushService.instance.state,
      builder: (context, state, _) {
        final (icon, text) = switch (state) {
          PushState.active => (
              Icons.notifications_active_outlined,
              'Este teléfono está registrado para recibir avisos push, también con la app cerrada.'
            ),
          PushState.denied => (
              Icons.notifications_off_outlined,
              'Este teléfono tiene bloqueadas las notificaciones de SavorSync. Actívalas en Ajustes > Aplicaciones > SavorSync > Notificaciones y vuelve a comprobar.'
            ),
          PushState.startFailed => (
              Icons.error_outline,
              'No se pudieron iniciar los avisos en este teléfono.'
            ),
          PushState.unsupported => (
              Icons.phone_android_outlined,
              'Los avisos push llegan a la app de SavorSync para Android. Este equipo no los recibe.'
            ),
          _ => (
              Icons.notifications_none_outlined,
              'Este teléfono todavía no está registrado para recibir avisos push.'
            ),
        };
        return ListTile(
            leading: Icon(icon),
            title: Text(text),
            trailing: state == PushState.active || state == PushState.unsupported
                ? null
                : TextButton(
                    onPressed: () async {
                      await PushService.instance.activate();
                      if (context.mounted) onActive();
                    },
                    child: const Text('Comprobar')));
      });
}

class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});
  @override
  State<NotificationBell> createState() => _BellState();
}

class _BellState extends State<NotificationBell>
    with LiveView<NotificationBell> {
  int? unread;
  @override
  void initState() {
    super.initState();
    reloadLive();
  }

  @override
  Future<void> reloadLive() async {
    final owner = context.read<AuthProvider>().user;
    if (owner == null) return;
    try {
      final rows = await NotificationService.list(owner.id);
      if (mounted && context.read<AuthProvider>().user?.id == owner.id) {
        setState(() => unread = rows.where((n) => !n.read).length);
      }
    } catch (_) {
      if (mounted) setState(() => unread = null);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
      tooltip: unread == null
          ? 'Consultar notificaciones'
          : 'Notificaciones · $unread sin leer',
      onPressed: () async {
        await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const NotificationCenterScreen()));
        if (mounted) reloadLive();
      },
      icon: Badge.count(
          count: unread ?? 0,
          isLabelVisible: (unread ?? 0) > 0,
          child: const Icon(Icons.notifications_outlined)));
}

class NotificationCenterScreen extends StatefulWidget {
  const NotificationCenterScreen({super.key});
  @override
  State<NotificationCenterScreen> createState() => _CenterState();
}

class _CenterState extends State<NotificationCenterScreen>
    with LiveView<NotificationCenterScreen> {
  List<NotificationModel> items = [];
  List<Map<String, dynamic>> pending = [];
  String? filter;
  String? message;
  int generation = 0;
  bool busy = false, loading = true;

  @override
  void initState() {
    super.initState();
    reloadLive();
  }

  @override
  Future<void> reloadLive() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    final current = ++generation;
    try {
      final rows = await NotificationService.list(user.id);
      final requests = user.role == 'foodie'
          ? await NotificationService.incoming()
          : <Map<String, dynamic>>[];
      if (!mounted ||
          generation != current ||
          context.read<AuthProvider>().user?.id != user.id) return;
      rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      setState(() {
        items = rows;
        pending = requests;
        message = null;
        loading = false;
        if (!rows.any((n) => n.type == filter)) filter = null;
      });
    } catch (_) {
      if (mounted && current == generation) {
        setState(() {
          message = 'No se pudo consultar la bandeja.';
          loading = false;
        });
      }
    }
  }

  Future<bool> change(Future<void> Function() action) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      await action();
      if (mounted) await reloadLive();
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'No se pudo completar la acción. Revisa el estado actual.')));
        await reloadLive();
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(NotificationModel n) async {
    if (!n.read && !await change(() => NotificationService.markAsRead(n.id)))
      return;
    if (!mounted) return;
    final role = context.read<AuthProvider>().user?.role;
    final Widget? target = switch (n.type) {
      'equipo' when role == 'foodie' => const VenuePanel(member: true),
      'equipo' when role == 'restaurant_admin' => const VenuePanel(),
      'moderacion' when role == 'foodie' =>
        const CreatePqrsScreen(history: true),
      'seguidor' when role == 'foodie' => const PrivacyScreen(),
      'pqrs' when role == 'foodie' && n.title != 'Aviso de moderación' =>
        const CreatePqrsScreen(history: true),
      'reserva' when role == 'restaurant_admin' =>
        const RestaurantReservationsScreen(),
      'nueva_pqrs' => const PqrsManagementScreen(),
      'nuevo_restaurante' => const RestaurantApprovalsScreen(),
      'nuevo_reporte' ||
      'publicacion_revision' ||
      'escalamiento' => const ModerationScreen(),
      'reserva' ||
      'like' ||
      'comentario' ||
      'respuesta_resena' when role == 'foodie' =>
        const ProfileScreen(),
      _ => null,
    };
    if (target != null)
      await Navigator.push(context, MaterialPageRoute(builder: (_) => target));
  }

  @override
  Widget build(BuildContext context) {
    final visible = items.where((n) => filter == null || n.type == filter);
    return Scaffold(
        appBar: AppBar(title: const Text('Avisos'), actions: [
          IconButton(
              tooltip: 'Preferencias',
              icon: const Icon(Icons.tune),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const DeliveryPreferences()))),
          IconButton(
              tooltip: 'Actualizar',
              onPressed: reloadLive,
              icon: const Icon(Icons.refresh)),
          IconButton(
              tooltip: 'Marcar todas como leídas',
              onPressed:
                  busy ? null : () => change(NotificationService.markAllAsRead),
              icon: const Icon(Icons.done_all)),
          IconButton(
              tooltip: 'Vaciar avisos',
              icon: const Icon(Icons.delete_outline),
              onPressed: busy
                  ? null
                  : () async {
                      final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                                  title: const Text('¿Vaciar avisos?'),
                                  content: const Text(
                                      'Las solicitudes de seguimiento se conservan.'),
                                  actions: [
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: const Text('Cancelar')),
                                    FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        child: const Text('Vaciar'))
                                  ]));
                      if (ok == true && mounted)
                        await change(NotificationService.clearAllNotifications);
                    })
        ]),
        body: RefreshIndicator(
            onRefresh: reloadLive,
            child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (loading || busy) const LinearProgressIndicator(),
                  if (message != null)
                    ListTile(
                        title: Text(message!),
                        trailing: const Icon(Icons.refresh),
                        onTap: reloadLive),
                  if (context.watch<AuthProvider>().user?.role == 'foodie') ...[
                    ListTile(
                        title:
                            Text('Solicitudes pendientes (${pending.length})'),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const PrivacyScreen()))),
                    for (final r in pending)
                      ListTile(
                          title: Text('@${r["username"]}'),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      ProfileScreen(userId: r['id']))),
                          trailing: Wrap(children: [
                            for (final a in [true, false])
                              IconButton(
                                  tooltip: a
                                      ? 'Aceptar solicitud'
                                      : 'Rechazar solicitud',
                                  icon: Icon(a ? Icons.check : Icons.close),
                                  onPressed: busy
                                      ? null
                                      : () => change(() =>
                                          NotificationService.decide(
                                              r['id'], a)))
                          ])),
                  ],
                  Wrap(spacing: 5, children: [
                    for (final t in <String?>{
                      null,
                      ...items.map((n) => n.type)
                    })
                      ChoiceChip(
                          label: Text(t == null ? 'Todas' : businessLabel(t)),
                          selected: t == filter,
                          onSelected: (_) => setState(() => filter = t))
                  ]),
                  if (!loading && message == null && visible.isEmpty)
                    const ListTile(title: Text('Sin avisos en esta sección')),
                  for (final n in visible)
                    ListTile(
                        key: ValueKey(n.id),
                        leading: Icon(n.read
                            ? Icons.drafts_outlined
                            : Icons.mark_email_unread),
                        title: Text(n.title,
                            style: TextStyle(
                                fontWeight: n.read
                                    ? FontWeight.normal
                                    : FontWeight.bold)),
                        subtitle:
                            Text('${n.body}\n${businessTime(n.createdAt)}'),
                        onTap: busy ? null : () => open(n),
                        trailing: IconButton(
                            tooltip: 'Eliminar aviso',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: busy
                                ? null
                                : () => change(() =>
                                    NotificationService.deleteNotification(
                                        n.id)))),
                ])));
  }
}
