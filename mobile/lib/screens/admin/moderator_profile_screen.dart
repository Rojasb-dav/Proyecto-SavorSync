import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/business_labels.dart';
import 'admin_components.dart';
import '../auth/login_screen.dart';

class ModeratorProfileScreen extends StatefulWidget {
  const ModeratorProfileScreen({super.key});
  @override
  State<ModeratorProfileScreen> createState() => _Profile();
}

class _Profile extends State<ModeratorProfileScreen> {
  final api = ApiService().dio;
  Map? row;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> exit() async {
    try {
      await context.read<AuthProvider>().logout();
    } catch (_) {
      if (mounted)
        setState(() => error = 'No se pudo confirmar el cierre de sesión.');
      return;
    }
    if (mounted)
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  Future<void> reload([Future<void> Function()? change]) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await change?.call();
      row = (await api.get('/staff/me')).data as Map;
    } catch (_) {
      error =
          'No se pudo confirmar el cambio. Revisa los datos y vuelve a consultar.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit(bool password) async {
    var name = row!['account']['full_name'] as String? ?? '';
    String current = '', replacement = '';
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                scrollable: true,
                title:
                    Text(password ? 'Cambiar contraseña' : 'Actualizar nombre'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (password) ...[
                    const Text(
                        'Se cerrarán todas tus sesiones. Vuelve a entrar con la nueva contraseña.'),
                    TextField(
                        obscureText: true,
                        enableSuggestions: false,
                        autocorrect: false,
                        onChanged: (s) => current = s,
                        decoration: const InputDecoration(
                            labelText: 'Contraseña actual')),
                    const SizedBox(height: 16),
                    TextField(
                        obscureText: true,
                        enableSuggestions: false,
                        autocorrect: false,
                        onChanged: (s) => replacement = s,
                        decoration: const InputDecoration(
                            labelText: 'Contraseña nueva')),
                  ] else
                    TextFormField(
                        initialValue: name,
                        maxLength: 100,
                        onChanged: (s) => name = s.trim(),
                        decoration:
                            const InputDecoration(labelText: 'Nombre completo'))
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Guardar'))
                ]));
    if (!mounted || ok != true) return;
    if (!password) {
      await reload(() async {
        await api.put('/staff/me', data: {'name': name});
      });
      return;
    }
    setState(() => busy = true);
    try {
      await api.put('/staff/me/password',
          data: {'current': current, 'replacement': replacement});
      if (mounted) await exit();
    } catch (_) {
      error =
          'Comprueba la contraseña actual y la política de la nueva contraseña.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = row?['account'];
    return Scaffold(
        appBar: AppBar(title: const Text('Mi perfil institucional'), actions: [
          IconButton(
              tooltip: 'Actualizar',
              onPressed: busy ? null : () => reload(),
              icon: const Icon(Icons.refresh))
        ]),
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(20), children: [
          if (busy) const LinearProgressIndicator(),
          if (error != null) Text(error!),
          if (account != null) ...[
            ListTile(
                leading: const CircleAvatar(child: Icon(Icons.badge_outlined)),
                title: Text(account['full_name'] ?? account['username']),
                subtitle: Text(
                    '@${account["username"]} · ${businessLabel(account["cargo"])}'),
                trailing: IconButton(
                    tooltip: 'Editar nombre',
                    onPressed: busy ? null : () => edit(false),
                    icon: const Icon(Icons.edit_outlined))),
            Wrap(children: [
              for (final v in {
                'actuaciones': 'Actuaciones',
                'reportes': 'Reportes atendidos',
                'casos': 'PQRS asignadas'
              }.entries)
                MetricCard(v.value, '${account[v.key]}')
            ]),
            ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Cambiar contraseña'),
                onTap: busy ? null : () => edit(true)),
            const Divider(),
            Text('Sesiones activas',
                style: Theme.of(context).textTheme.titleMedium),
            const Text('Cierra los accesos que no reconozcas.'),
            for (final v in row!['sessions'])
              ListTile(
                  title: Text(businessLabel(v['plataforma'])),
                  subtitle: Text(businessTime(v['epoch'])),
                  trailing: v['actual'] == 1 || v['actual'] == true
                      ? const Chip(label: Text('Actual'))
                      : TextButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  if (await confirmDecision(
                                              context,
                                              'Cerrar sesión',
                                              'Se revocará el acceso de este dispositivo.') !=
                                          null &&
                                      mounted)
                                    reload(() async {
                                      await api.delete(
                                          '/staff/me/sessions/${v["id"]}');
                                    });
                                },
                          child: const Text('Cerrar'))),
          ],
          const Divider(),
          ListTile(
              onTap: busy ? null : exit,
              leading: const Icon(Icons.logout),
              title: const Text('Cerrar sesión actual'))
        ])));
  }
}
