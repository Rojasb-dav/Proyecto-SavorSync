import 'dart:async';
import 'package:flutter/services.dart';
import '../../core/utils/restaurant_format.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/reservation_model.dart';
import '../../core/services/api_service.dart';
import '../../core/services/live_sync.dart';

Future<bool> confirmCancellation(
        BuildContext context, ReservationModel r) async =>
    await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: const Text('¿Cancelar la reserva?'),
              content: Text(
                  '${r.restaurantName}\n${bookingLabel(r.fechaReserva, r.horaReserva)}\nEsta acción es definitiva.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: const Text('Conservar')),
                FilledButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: const Text('Sí, cancelar')),
              ],
            )) ??
    false;

class EntryQr extends StatelessWidget {
  const EntryQr({super.key, required this.code});
  final String code;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: 190,
      height: 190,
      child: QrImageView(
          data: code,
          size: 190,
          backgroundColor: Colors.white,
          semanticsLabel: 'Código de reserva confirmada'));
}

class ReservationTicketModal extends StatefulWidget {
  const ReservationTicketModal({super.key, required this.reservation});
  final ReservationModel reservation;
  @override
  State<ReservationTicketModal> createState() => _TicketState();
}

class _TicketState extends State<ReservationTicketModal>
    with LiveView<ReservationTicketModal> {
  ReservationModel? current;
  bool loading = true;
  int revision = 0;
  Timer? expiry;
  @override
  void dispose() {
    expiry?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    reloadLive();
  }

  @override
  Future<void> reloadLive() async {
    final attempt = ++revision;
    setState(() {
      loading = true;
      current = null;
    });
    ReservationModel? value;
    try {
      final initial = widget.reservation;
      final list =
          await ApiService().getReservations(userId: initial.clienteId);
      value = list.firstWhere((r) => r.id == initial.id);
    } catch (_) {
      // No presentar un QR en caché si no se pudo confirmar el estado.
    }
    if (!mounted || attempt != revision) return;
    expiry?.cancel();
    setState(() {
      current = value;
      loading = false;
    });
    if (value?.showTicket == true) {
      final end = value!.instant!.add(const Duration(minutes: 30));
      expiry = Timer(end.difference(DateTime.now()), () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = current;
    return AlertDialog(
      scrollable: true,
      title: Text(r?.restaurantName ?? 'Detalle de la reserva'),
      content: loading
          ? const LinearProgressIndicator()
          : r == null
              ? const Text(
                  'No pudimos comprobar la reserva. Vuelve a intentarlo.')
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(r.displayStatus,
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(bookingLabel(r.fechaReserva, r.horaReserva)),
                  Text('${r.clienteNombre} · ${people(r.numPersonas)}'),
                  if (r.showTicket && r.entryCode != null) ...[
                    EntryQr(code: r.entryCode!),
                    TextButton.icon(
                        icon: const Icon(Icons.copy),
                        label: const Text('Copiar código de ingreso'),
                        onPressed: () async {
                          if (!r.showTicket) return;
                          await Clipboard.setData(
                              ClipboardData(text: r.entryCode!));
                          if (context.mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Código copiado. Compártelo solo en recepción.')));
                        }),
                    const Text(
                        'Ingreso desde 30 minutos antes hasta 30 minutos después. Muestra este código solo en recepción.'),
                  ] else if (r.admitted) ...[
                    // El estado de arriba ya lo dice, salvo en una reserva completada.
                    if (r.displayStatus != 'Ingreso registrado')
                      const Text('Ingreso registrado')
                  ] else
                    Text(r.estado == 'pendiente' && r.canCancel
                        ? 'El QR se habilita al confirmar la reserva.'
                        : 'Esta reserva no habilita el ingreso.'),
                ]),
      actions: [
        if (!loading)
          TextButton(onPressed: reloadLive, child: const Text('Actualizar')),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar')),
      ],
    );
  }
}
