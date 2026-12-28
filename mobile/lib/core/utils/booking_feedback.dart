import 'package:dio/dio.dart';

String bookingFeedback(Object error) {
  const fallback =
      'No se pudo completar la operación. Actualiza e inténtalo de nuevo.';
  if (error is! DioException) return fallback;
  final response = error.response;
  if (response == null)
    return 'Sin respuesta del servidor. Revisa la conexión y tus reservas antes de reintentar.';
  if (response.statusCode == 403)
    return 'No tienes permiso para realizar esta operación.';
  final data = response.data;
  if (data is! Map) return fallback;
  final seats = data['available'];
  if (data['code'] == 'CAPACITY_EXCEEDED') {
    final count =
        seats is int && seats >= 0 ? ' Cupos disponibles: $seats.' : '';
    return 'No hay espacio para ese grupo.$count Cambia la cantidad, fecha u hora.';
  }
  if (const {
        'INVALID_CODE',
        'EXPIRED',
        'TOO_EARLY',
        'ALREADY_USED',
        'NOT_CONFIRMED',
        'COMPLETED',
        'CANCELLED',
        'CLOSED_DAY',
        'BEFORE_OPEN',
        'AFTER_CLOSE',
        'SPECIAL_HOURS',
        'INVALID_TIME',
        'VENUE_INACTIVE',
        'PARTY_SIZE'
      }.contains(data['code']) &&
      data['message'] is String) return data['message'];
  return fallback;
}
