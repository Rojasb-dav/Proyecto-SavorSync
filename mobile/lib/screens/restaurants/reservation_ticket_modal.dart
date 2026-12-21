import '../../core/utils/restaurant_format.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/reservation_model.dart';
import '../../core/services/api_service.dart';
import '../../core/services/live_sync.dart';

Future<bool> confirmCancellation(BuildContext context, ReservationModel r) async =>
    await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
      title: const Text('¿Cancelar la reserva?'),
      content: Text('${r.restaurantName}\n${bookingLabel(r.fechaReserva, r.horaReserva)}\nEsta acción es definitiva.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Conservar')),
        FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Sí, cancelar')),
      ],
    )) ?? false;

class ReservationTicketModal extends StatefulWidget {
  const ReservationTicketModal({super.key, required this.reservation});
  final ReservationModel reservation;
  @override
  State<ReservationTicketModal> createState() => _TicketState();
}

class _TicketState extends State<ReservationTicketModal> with LiveView<ReservationTicketModal> {
  ReservationModel? current;
  bool loading = true;
  int revision = 0;
  @override
  void initState(){
    super.initState();
    reloadLive();
  }
  @override
  Future<void> reloadLive() async {
    final attempt = ++revision;
    setState(() { loading = true; current = null; });
    ReservationModel? value;
    try {
      final initial = widget.reservation;
      final list = await ApiService().getReservations(userId: initial.clienteId);
      value = list.firstWhere((r) => r.id == initial.id);
    } catch (_) {
      // No presentar un QR en caché si no se pudo confirmar el estado.
    }
    if (mounted && attempt == revision) setState(() { current = value; loading = false; });
  }
  @override
  Widget build(BuildContext context) {
    final r = current;
    return AlertDialog(
      scrollable: true,
      title: Text(r?.restaurantName ?? 'Detalle de la reserva'),
      content: loading ? const LinearProgressIndicator() : r == null
        ? const Text('No pudimos comprobar la reserva. Vuelve a intentarlo.')
        : Column(mainAxisSize: MainAxisSize.min, children: [
          Text(r.statusLabel, style: Theme.of(context).textTheme.titleMedium),
          Text(bookingLabel(r.fechaReserva, r.horaReserva)),
          Text('${r.clienteNombre} · ${r.numPersonas} personas'),
          if(r.showTicket) Padding(padding: const EdgeInsets.only(top:16),
            child: SizedBox(
              width: 190,
              height: 190,
              child: QrImageView(
                size: 190,
                backgroundColor: Colors.white,
              data:'SAVORSYNC-TICKET|${r.id}|${r.restaurantName}|${r.clienteNombre}|${r.fechaReserva}|${r.horaReserva}|${r.numPersonas}',
              semanticsLabel:'Código de reserva confirmada')))
          else Text(r.estado == 'pendiente' && r.canCancel
              ? 'El QR se habilita al confirmar la reserva.' : 'Esta reserva no habilita el ingreso.'),
        ]),
      actions: [
        if(!loading) TextButton(onPressed: reloadLive, child: const Text('Actualizar')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
      ],
    );
  }
}
