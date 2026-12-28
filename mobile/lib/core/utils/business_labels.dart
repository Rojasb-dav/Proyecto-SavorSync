import 'package:intl/intl.dart';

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
        'borrador': 'Devuelto',
        'publicacion': 'Publicación',
        'escalado': 'Escalar a administración',
        'baneado': 'Suspender 24 h',
      }[key] ??
      (key[0].toUpperCase() + key.substring(1).replaceAll('_', ' '));
}
