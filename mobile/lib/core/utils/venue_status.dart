import 'package:flutter/material.dart';

enum VenueTone { ok, waiting, action, blocked }

/// Estado real del establecimiento, tal como lo decide el servidor.
class VenueStatus {
  const VenueStatus._(this.label, this.detail, this.icon, this.tone);
  final String label, detail;
  final IconData icon;
  final VenueTone tone;

  MaterialColor get color => switch (tone) {
        VenueTone.ok => Colors.green,
        VenueTone.waiting => Colors.amber,
        VenueTone.action => Colors.orange,
        VenueTone.blocked => Colors.red,
      };

  static VenueStatus of(String? status) => switch (status) {
        null => const VenueStatus._(
            'Sin registrar',
            'Completa los datos y la documentación legal para solicitar la aprobación.',
            Icons.add_business_outlined,
            VenueTone.action),
        'activo' || 'active' => const VenueStatus._(
            'Aprobado y activo',
            'Tu restaurante es visible públicamente en el mapa y recibe reservas.',
            Icons.verified_rounded,
            VenueTone.ok),
        'pendiente' || 'pending' => const VenueStatus._(
            'Pendiente de aprobación',
            'El equipo de SavorSync está revisando tu solicitud. Aún no es visible para el público.',
            Icons.pending_actions_rounded,
            VenueTone.waiting),
        'borrador' => const VenueStatus._(
            'Borrador / devuelto',
            'La solicitud fue devuelta. Consulta el motivo en Avisos, corrige los datos y guarda la información del local para reenviarla.',
            Icons.assignment_return_outlined,
            VenueTone.action),
        'suspendido' => const VenueStatus._(
            'Suspendido',
            'El establecimiento no es visible para el público. Consulta el motivo en Avisos.',
            Icons.pause_circle_outline,
            VenueTone.blocked),
        _ => const VenueStatus._(
            'Estado no reconocido',
            'Actualiza la página para consultar el estado del establecimiento.',
            Icons.help_outline,
            VenueTone.waiting),
      };
}

class VenueStatusCard extends StatelessWidget {
  const VenueStatusCard({super.key, required this.name, required this.status});
  final String name;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final s = VenueStatus.of(status);
    return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: s.color.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: s.color.shade300)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(s.icon, size: 32, color: s.color.shade800),
                Text(name,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87)),
                Chip(
                    label: Text(s.label,
                        style: TextStyle(
                            color: s.color.shade900,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                    backgroundColor: s.color.shade100),
              ]),
          const SizedBox(height: 8),
          Text(s.detail,
              style: const TextStyle(fontSize: 13, color: Colors.black87)),
        ]));
  }
}
