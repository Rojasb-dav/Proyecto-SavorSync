import 'package:intl/intl.dart';

import 'restaurant_format.dart';

String businessTime(Object? raw) {
  final d = raw is num
      ? DateTime.fromMillisecondsSinceEpoch((raw * 1000).round(), isUtc: true)
      : raw is DateTime
          ? raw
          : DateTime.tryParse(raw?.toString() ?? '');
  if (d == null) return 'Fecha no disponible';
  // Bogotá no aplica horario de verano. Las fechas civiles no llevan zona.
  return DateFormat('dd/MM/yyyy · HH:mm')
      .format(d.isUtc ? d.subtract(const Duration(hours: 5)) : d);
}

/// El servidor guarda en UTC. Una fecha que llega sin zona se lee como UTC.
DateTime? serverDate(Object? raw) {
  final date = raw is DateTime ? raw : DateTime.tryParse(raw?.toString() ?? '');
  if (date == null || date.isUtc) return date;
  return DateTime.utc(date.year, date.month, date.day, date.hour, date.minute,
      date.second, date.millisecond, date.microsecond);
}

/// Momento del servidor en hora de Bogotá: 28/12/2026, 8:11 p. m.
String historyTime(Object? raw) {
  final date = serverDate(raw)?.subtract(const Duration(hours: 5));
  if (date == null) return 'Fecha no disponible';
  return '${DateFormat('dd/MM/yyyy').format(date)}, ${clockLabel(date.hour, date.minute)}';
}

/// En los locales, "borrador" significa que la solicitud fue devuelta.
String venueLabel(Object? value) =>
    value?.toString() == 'borrador' ? 'Devuelto' : businessLabel(value);

String businessLabel(Object? value) {
  final key = value?.toString().trim().toLowerCase() ?? '';
  if (key.isEmpty) return 'Sin especificar';
  return const {
        'equipo': 'Equipo e invitaciones',
        'moderacion': 'Moderación',
        'escalamiento': 'Escalamiento',
        'suspension': 'Suspensión',
        'reactivacion': 'Reactivación',
        'desactivacion': 'Desactivación',
        'aprobacion': 'Aprobación',
        'recepcion': 'Recepción',
        'pqrs': 'PQRS',
        'en_gestion': 'En gestión',
        'peticion': 'Petición',
        'restaurant_admin': 'Administrador de restaurante',
        'admin_sistema': 'Administrador del sistema',
        'moderador': 'Moderador',
        'foodie': 'Foodie',
        'comentario': 'Comentarios',
        'reserva': 'Reservas',
        'like': 'Me gusta',
        'seguidor': 'Seguidores',
        'promocion': 'Promociones',
        'respuesta_resena': 'Respuesta a reseña',
        'nueva_pqrs': 'Nueva PQRS',
        'nuevo_reporte': 'Nuevo reporte',
        'nuevo_restaurante': 'Nuevo establecimiento',
        'publicacion_revision': 'Publicaciones en revisión',
        'en_revision': 'En revisión',
        'publicacion': 'Publicación',
        'escalado': 'Escalar a administración',
        'baneado': 'Suspender 24 h',
      }[key] ??
      (key[0].toUpperCase() + key.substring(1).replaceAll('_', ' '));
}
