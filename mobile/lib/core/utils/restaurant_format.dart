import 'package:intl/intl.dart';

const _months = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

// Las fechas de vigencia son días de calendario del local, incluso si
// el transporte añade una hora UTC. Convertirlas a local cambiaría el día.
String restaurantDate(Object? raw, {bool compact = false}) {
  final value = raw?.toString().trim() ?? '';
  final day = value.split(RegExp(r'[T ]')).first;
  final date = DateTime.tryParse(day);
  if (date == null || date.toIso8601String().split('T').first != day) {
    return 'Fecha por confirmar';
  }
  final month = _months[date.month - 1];
  return compact
      ? '${date.day} ${month.substring(0, 3)} ${date.year}'
      : '${date.day} de $month de ${date.year}';
}

String bookingLabel(String date, String time) {
  final day = restaurantDate(date, compact: true);
  final parts = time.split(':');
  if (parts.length < 2) return day;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null || hour < 0 || hour > 23 ||
      minute < 0 || minute > 59) return day;
  final h = hour % 12 == 0 ? 12 : hour % 12;
  final suffix = hour < 12 ? 'a. m.' : 'p. m.';
  return "$day · $h:${minute.toString().padLeft(2, '0')} $suffix";
}

String offerLabel(Map<String, dynamic> offer) {
  if (offer['evento'] == true || offer['evento'] == 1) return 'Evento';
  final value = num.tryParse(offer['valor_descuento']?.toString() ?? '');
  if (value == null || !value.isFinite || value <= 0) return 'Promoción';
  final amount = NumberFormat('#,##0.##', 'es_CO').format(value);
  return switch (offer['tipo_descuento']) {
    'porcentaje' => '$amount % de descuento',
    'fijo' => '$amount COP de descuento',
    _ => 'Promoción',
  };
}
