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
  return '$day · ${clockLabel(hour, minute)}';
}

/// 1:00 p. m.
String clockLabel(int hour, int minute) =>
    '${hour % 12 == 0 ? 12 : hour % 12}:${minute.toString().padLeft(2, '0')} '
    '${hour < 12 ? 'a. m.' : 'p. m.'}';

/// $15.000. Los centavos solo aparecen si existen.
String priceLabel(Object? value) {
  final amount = num.tryParse(value?.toString() ?? '');
  if (amount == null || !amount.isFinite) return 'Precio por confirmar';
  final whole = amount == amount.roundToDouble();
  return '\$${NumberFormat(whole ? '#,##0' : '#,##0.00', 'es_CO').format(amount)}';
}

/// Lee lo que escribe una persona: 15000, 15.000, 15.000,50 o 15000.5.
double? parsePrice(String text) {
  var value = text.replaceAll(RegExp(r'[\s$]'), '');
  if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d{1,2})?$').hasMatch(value)) {
    value = value.replaceAll('.', '');
  }
  if (!RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(value)) return null;
  final price = double.parse(value.replaceAll(',', '.'));
  return price < 100000000 ? price : null;
}

String count(Object? value, String one, String many) =>
    '${value ?? '—'} ${value == 1 ? one : many}';

String people(Object? value) => count(value, 'persona', 'personas');

String distanceLabel(double km) => km < 1
    ? '${(km * 1000).round()} m'
    : '${NumberFormat('#,##0.0', 'es_CO').format(km)} km';

/// Días como los guarda el servidor: 0 domingo … 6 sábado.
const weekDays = [
  'Domingo', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado',
];

/// Horario legible de lunes a domingo y después las fechas especiales.
List<String> scheduleLabels(List<dynamic> hours) {
  int order(Map row) {
    final day = _weekDay(row['dia']);
    return day == null ? 7 : (day + 6) % 7;
  }

  final rows = hours.cast<Map>().toList()
    ..sort((a, b) {
      final byDay = order(a).compareTo(order(b));
      return byDay != 0 ? byDay : '${a['dia']}'.compareTo('${b['dia']}');
    });
  return [for (final row in rows) '${_dayName(row['dia'])} · ${_openLabel(row)}'];
}

int? _weekDay(Object? raw) {
  final match = RegExp(r'^Día ([0-6])$').firstMatch('$raw');
  return match == null ? null : int.parse(match.group(1)!);
}

String _dayName(Object? raw) {
  final day = _weekDay(raw);
  if (day != null) return weekDays[day];
  final date = DateTime.tryParse('$raw');
  return date == null ? '$raw' : DateFormat('dd/MM/yyyy').format(date);
}

String _openLabel(Map row) {
  String? time(Object? raw) {
    final parts = '$raw'.split(':');
    final hour = int.tryParse(parts.first);
    final minute = parts.length < 2 ? null : int.tryParse(parts[1]);
    return hour == null || minute == null ? null : clockLabel(hour, minute);
  }

  final closed = row['cerrado'] == true || row['cerrado'] == 1;
  final opens = time(row['hora_apertura']), closes = time(row['hora_cierre']);
  return closed || opens == null || closes == null ? 'Cerrado' : '$opens – $closes';
}

/// Movimiento del historial de carta, con los valores que guarda la base.
String menuChange(Object? operation) => switch (operation) {
      'alta' => 'Plato agregado',
      'cambio' => 'Plato modificado',
      'baja' => 'Plato eliminado',
      _ => 'Cambio en la carta',
    };

String offerLabel(Map<String, dynamic> offer) {
  if (offer['evento'] == true || offer['evento'] == 1) return 'Evento';
  final value = num.tryParse(offer['valor_descuento']?.toString() ?? '');
  if (value == null || !value.isFinite || value <= 0) return 'Promoción';
  final amount = NumberFormat('#,##0.##', 'es_CO').format(value);
  return switch (offer['tipo_descuento']) {
    'porcentaje' => '$amount % de descuento',
    'fijo' => '${priceLabel(value)} de descuento',
    _ => 'Promoción',
  };
}
