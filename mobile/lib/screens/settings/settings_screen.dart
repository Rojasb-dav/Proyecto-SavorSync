import 'package:flutter/material.dart';
import 'academic_settings.dart';
import '../admin/venue_panel.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../providers/theme_provider.dart';
import '../auth/login_screen.dart';
import '../profile/privacy_screen.dart';
import '../pqrs/create_pqrs_screen.dart';
import '../notifications/notification_center_screen.dart'
    show DeliveryPreferences;

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Cuenta', style: AppTextStyles.title.copyWith(fontSize: 16)),
          ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: const Text('Equipo e invitaciones'),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const VenuePanel(member: true)))),
          ListTile(
              leading: const Icon(Icons.insights),
              title: const Text('Analítica opcional'),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AnalyticsConsent()))),
          ListTile(
              leading: const Icon(Icons.policy_outlined),
              title: const Text('Términos y privacidad'),
              onTap: () => showAcademicTerms(context, signedIn: true)),
          ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Privacidad y solicitudes'),
              subtitle: const Text(
                  'Gestiona solicitudes. Cambia la visibilidad en Editar perfil.'),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PrivacyScreen()))),
          const SizedBox(height: 20),
          Text('Preferencias de apariencia',
              style: AppTextStyles.title.copyWith(fontSize: 16)),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              children: [
                RadioListTile<ThemeMode>(
                  secondary:
                      const Icon(Icons.wb_sunny_rounded, color: Colors.orange),
                  title: const Text('Modo Claro (Predeterminado)'),
                  subtitle: const Text('Interfaz clara ideal para el día'),
                  value: ThemeMode.light,
                  groupValue: themeProvider.themeMode,
                  onChanged: (mode) {
                    if (mode != null) themeProvider.setThemeMode(mode);
                  },
                ),
                const Divider(height: 1),
                RadioListTile<ThemeMode>(
                  secondary:
                      const Icon(Icons.nightlight_round, color: Colors.indigo),
                  title: const Text('Modo Oscuro (Dark Theme)'),
                  subtitle: const Text('Fondo oscuro para descansar la vista'),
                  value: ThemeMode.dark,
                  groupValue: themeProvider.themeMode,
                  onChanged: (mode) {
                    if (mode != null) themeProvider.setThemeMode(mode);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text('Permisos y Notificaciones',
              style: AppTextStyles.title.copyWith(fontSize: 16)),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              children: [
                ListTile(
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: const Text('Preferencias de notificaciones'),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const DeliveryPreferences()))),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.gps_fixed_rounded, color: Colors.blue),
                  title: const Text('Permisos de Ubicación GPS'),
                  subtitle: const Text(
                      'Para calcular distancia real a restaurantes en Bogotá'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final perm = await Geolocator.requestPermission();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Permiso de GPS: ${perm.name}')),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text('Ayuda', style: AppTextStyles.title.copyWith(fontSize: 16)),
          ListTile(
              leading: const Icon(Icons.support_agent),
              title: const Text('Soporte / PQRS'),
              subtitle: const Text('Crear solicitud y consultar historial'),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const CreatePqrsScreen()))),
          const SizedBox(height: 20),
          Text('Cuenta y sesión',
              style: AppTextStyles.title.copyWith(fontSize: 16)),
          ListTile(
            leading: const Icon(Icons.person_off_outlined),
            title: const Text('Desactivar mi cuenta'),
            subtitle: const Text(
                'Cierra todas las sesiones. La reactivación requiere asistencia.'),
            onTap: () async {
              final accepted = await showDialog<bool>(
                  context: context,
                  builder: (dialog) => AlertDialog(
                        title: const Text('¿Desactivar tu cuenta?'),
                        content: const Text(
                            'Se conservará el historial y perderás acceso hasta que un administrador reactive la cuenta.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(dialog, false),
                              child: const Text('Cancelar')),
                          TextButton(
                              onPressed: () => Navigator.pop(dialog, true),
                              child: const Text('Desactivar')),
                        ],
                      ));
              if (accepted != true || !context.mounted) return;
              final auth = context.read<AuthProvider>();
              try {
                await ApiService().dio.post('/users/me/deactivate');
                await auth.logout();
                if (context.mounted)
                  Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false);
              } catch (_) {
                if (context.mounted)
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('No se pudo confirmar la desactivación.')));
              }
            },
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: Colors.red),
              title: const Text('Cerrar Sesión',
                  style: TextStyle(
                      color: Colors.red, fontWeight: FontWeight.bold)),
              subtitle: const Text('Salir de tu cuenta en este dispositivo'),
              trailing:
                  const Icon(Icons.chevron_right_rounded, color: Colors.red),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Cerrar Sesión'),
                    content: const Text(
                        '¿Estás seguro de que deseas salir de tu cuenta en SavorSync?'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancelar')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Cerrar Sesión',
                              style: TextStyle(color: Colors.red))),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  final auth = context.read<AuthProvider>();
                  await auth.logout();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (_) => false,
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
