import '../core/utils/business_labels.dart';

class ReservationModel {
  final String id;
  final String restaurantId;
  final String restaurantName;
  final String clienteId;
  final String clienteNombre;
  final int numPersonas;
  final String fechaReserva;
  final String horaReserva;
  final String notas;
  final String
      estado; // 'pendiente' | 'confirmada' | 'cancelada' | 'completada'
  final DateTime createdAt;
  final String? entryCode;
  final bool admitted;

  // El contrato de reservas usa la hora civil de Colombia.
  DateTime? get instant =>
      DateTime.tryParse('${fechaReserva}T$horaReserva-05:00');
  bool eligibleAt(DateTime now) =>
      (estado == 'pendiente' || estado == 'confirmada') &&
      (instant?.isAfter(now) ?? false);
  bool get canCancel => !admitted && eligibleAt(DateTime.now());
  bool get canComplete =>
      estado == 'confirmada' &&
      instant != null &&
      !instant!.isAfter(DateTime.now());
  bool ticketAt(DateTime now) =>
      !admitted &&
      estado == 'confirmada' &&
      (instant?.add(const Duration(minutes: 30)).isAfter(now) ?? false);
  bool get showTicket => ticketAt(DateTime.now());
  bool expiredAt(DateTime now) =>
      !admitted &&
      instant != null &&
      ((estado == 'pendiente' && !instant!.isAfter(now)) ||
          (estado == 'confirmada' && !ticketAt(now)));
  String get displayStatus => admitted && estado == 'confirmada'
      ? 'Ingreso registrado'
      : expiredAt(DateTime.now())
          ? 'Vencida'
          : statusLabel;
  bool upcomingAt(DateTime now) =>
      !admitted && (eligibleAt(now) || ticketAt(now));
  static int order(ReservationModel a, ReservationModel b, DateTime now) {
    final active = a.upcomingAt(now);
    if (active != b.upcomingAt(now)) return active ? -1 : 1;
    final comparison =
        (a.instant ?? a.createdAt).compareTo(b.instant ?? b.createdAt);
    return active ? comparison : -comparison;
  }

  String get statusLabel =>
      const {
        'pendiente': 'Pendiente',
        'confirmada': 'Confirmada',
        'completada': 'Completada',
        'cancelada': 'Cancelada',
      }[estado] ??
      'Sin verificar';

  const ReservationModel({
    required this.id,
    required this.restaurantId,
    required this.restaurantName,
    required this.clienteId,
    required this.clienteNombre,
    required this.numPersonas,
    required this.fechaReserva,
    required this.horaReserva,
    required this.notas,
    required this.estado,
    this.entryCode,
    this.admitted = false,
    required this.createdAt,
  });

  factory ReservationModel.fromJson(Map<String, dynamic> json) {
    final createdAtField = json['createdAt'] ?? json['created_at'];
    DateTime dt = DateTime.now();
    if (createdAtField is String) {
      dt = serverDate(createdAtField) ?? DateTime.now();
    }

    return ReservationModel(
      id: json['id'] as String? ?? '',
      restaurantId:
          (json['restaurantId'] ?? json['restaurante_id']) as String? ?? '',
      restaurantName:
          (json['restaurantName'] ?? json['restaurante_nombre']) as String? ??
              'Restaurante',
      clienteId: (json['clienteId'] ?? json['cliente_id']) as String? ?? '',
      clienteNombre:
          (json['clienteNombre'] ?? json['cliente_nombre']) as String? ??
              'Foodie',
      numPersonas:
          ((json['numPersonas'] ?? json['num_personas']) as num?)?.toInt() ?? 2,
      fechaReserva:
          (json['fechaReserva'] ?? json['fecha_reserva']) as String? ?? '',
      horaReserva:
          (json['horaReserva'] ?? json['hora_reserva']) as String? ?? '',
      notas: json['notas'] as String? ?? '',
      estado: (json['estado'] ?? json['status']) as String? ?? '',
      entryCode: json['entryCode'] as String?,
      admitted: json['admitted'] == true,
      createdAt: dt,
    );
  }

  Map<String, dynamic> toJson() => {
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'clienteId': clienteId,
        'clienteNombre': clienteNombre,
        'numPersonas': numPersonas,
        'fechaReserva': fechaReserva,
        'horaReserva': horaReserva,
        'notas': notas,
        'estado': estado,
        'createdAt': createdAt.toIso8601String(),
      };
}
