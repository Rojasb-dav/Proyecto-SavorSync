import '../../core/utils/restaurant_format.dart';
import '../../core/services/live_sync.dart';
import 'package:flutter/material.dart';
import 'venue_panel.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/api_service.dart';
import '../../models/reservation_model.dart';
import '../restaurants/reservation_ticket_modal.dart';

class RestaurantReservationsScreen extends StatefulWidget {
  final String? restaurantId;
  const RestaurantReservationsScreen({super.key, this.restaurantId});

  @override
  State<RestaurantReservationsScreen> createState() =>
      _RestaurantReservationsScreenState();
}

class _RestaurantReservationsScreenState
    extends State<RestaurantReservationsScreen>
    with LiveView<RestaurantReservationsScreen> {
  @override
  Future<void> reloadLive() async {
    await _loadReservations();
  }

  final ApiService _apiService = ApiService();
  List<ReservationModel> _reservations = [];
  bool _loading = true;
  final _pending = <String>{};
  Future<void> _change(ReservationModel r, String next) async {
    if (!_pending.add(r.id)) return;
    setState(() {});
    try {
      if (next == 'cancelada' && !await confirmCancellation(context, r)) return;
      if (!mounted) return;
      await _apiService.updateReservationStatus(r.id, next);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'No se pudo cambiar la reserva. Revisa el estado, la hora y tu conexión.')));
      }
    } finally {
      _pending.remove(r.id);
      if (mounted) {
        setState(() {});
        await _loadReservations();
      }
    }
  }

  String _filterStatus = 'todas';

  @override
  void initState() {
    super.initState();
    _loadReservations();
  }

  Future<void> _loadReservations() async {
    try {
      final list =
          await _apiService.getReservations(restaurantId: widget.restaurantId);
      if (mounted) {
        setState(() {
          _reservations = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body:
            Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    var docs = _reservations;
    if (_filterStatus != 'todas') {
      docs = docs.where((d) => d.estado == _filterStatus).toList();
    }

    return Scaffold(
      appBar: AppBar(
          title: Text('Reservas', style: AppTextStyles.headline),
          actions: [
            TextButton.icon(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            VenuePanel(initial: widget.restaurantId))),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Ingreso y aforo')),
            IconButton(
                onPressed: _loadReservations,
                icon: const Icon(Icons.refresh),
                tooltip: 'Actualizar')
          ]),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Solicitudes de Reserva', style: AppTextStyles.headline),
                const SizedBox(height: 4),
                Text(
                  'Confirma o rechaza reservas enviadas por foodies en tiempo real.',
                  style: AppTextStyles.subtle,
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('todas', 'Todas'),
                      const SizedBox(width: 8),
                      _buildFilterChip('pendiente', 'Pendientes'),
                      const SizedBox(width: 8),
                      _buildFilterChip('confirmada', 'Confirmadas'),
                      const SizedBox(width: 8),
                      _buildFilterChip('cancelada', 'Canceladas'),
                      _buildFilterChip('completada', 'Completadas'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: docs.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.calendar_today_rounded,
                                  size: 54, color: context.faint),
                              const SizedBox(height: 12),
                              Text('No hay reservas en esta sección',
                                  style: AppTextStyles.title),
                              const SizedBox(height: 4),
                              Text(
                                  'Las nuevas reservas recibidas aparecerán automáticamente.',
                                  style: AppTextStyles.subtle),
                            ],
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            int crossAxisCount = 1;
                            if (constraints.maxWidth > 900) {
                              crossAxisCount = 3;
                            } else if (constraints.maxWidth > 600) {
                              crossAxisCount = 2;
                            }

                            return GridView.builder(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                mainAxisExtent:
                                    (constraints.maxWidth / crossAxisCount < 360
                                            ? 338.0
                                            : 300.0) +
                                        (MediaQuery.textScalerOf(context)
                                                    .scale(100) -
                                                100)
                                            .clamp(0.0, 180.0)
                                            .toDouble(),
                              ),
                              itemCount: docs.length,
                              itemBuilder: (context, index) {
                                final res = docs[index];
                                final estado = res.estado;

                                final theme = Theme.of(context);
                                final estadoColor = estado == 'cancelada'
                                    ? theme.colorScheme.error
                                    : estado == 'confirmada'
                                        ? (theme.brightness == Brightness.dark
                                            ? Colors.green.shade200
                                            : Colors.green.shade900)
                                        : theme.colorScheme.onSurface;

                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: theme.cardColor,
                                    borderRadius: BorderRadius.circular(16),
                                    border:
                                        Border.all(color: context.line),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.03),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              res.restaurantName,
                                              style: AppTextStyles.title
                                                  .copyWith(
                                                      fontSize: 16,
                                                      color: theme.colorScheme
                                                          .onSurface),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: estadoColor.withValues(
                                                  alpha: 0.15),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              res.displayStatus.toUpperCase(),
                                              style: TextStyle(
                                                color: estadoColor,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(res.clienteNombre,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                  fontWeight: FontWeight.w600),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(Icons.people_rounded,
                                              size: 16,
                                              color: AppColors.primary),
                                          const SizedBox(width: 6),
                                          Text(people(res.numPersonas),
                                              style:
                                                  theme.textTheme.bodyMedium),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.event_rounded,
                                              size: 16,
                                              color: AppColors.primary),
                                          const SizedBox(width: 6),
                                          Expanded(
                                              child: Text(bookingLabel(
                                                  res.fechaReserva,
                                                  res.horaReserva))),
                                        ],
                                      ),
                                      if (res.notas.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          'Notas: ${res.notas}',
                                          style: theme.textTheme.bodySmall,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                      const Spacer(),
                                      if (res.canCancel || res.canComplete)
                                        Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              if (res.canCancel)
                                                OutlinedButton(
                                                    style: OutlinedButton
                                                        .styleFrom(
                                                            minimumSize:
                                                                const Size(
                                                                    96, 48)),
                                                    onPressed: _pending
                                                            .contains(res.id)
                                                        ? null
                                                        : () => _change(
                                                            res, 'cancelada'),
                                                    child:
                                                        const Text('Cancelar')),
                                              if (estado == 'pendiente' &&
                                                  res.canCancel)
                                                ElevatedButton(
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                            minimumSize:
                                                                const Size(
                                                                    96, 48)),
                                                    onPressed: _pending
                                                            .contains(res.id)
                                                        ? null
                                                        : () => _change(
                                                            res, 'confirmada'),
                                                    child: const Text(
                                                        'Confirmar')),
                                              if (res.canComplete)
                                                FilledButton(
                                                    onPressed: _pending
                                                            .contains(res.id)
                                                        ? null
                                                        : () => _change(
                                                            res, 'completada'),
                                                    child: const Text(
                                                        'Completar reserva')),
                                            ])
                                      else if (res.admitted &&
                                          res.displayStatus !=
                                              'Ingreso registrado')
                                        Text('Ingreso registrado',
                                            style: AppTextStyles.caption
                                                .copyWith(color: estadoColor)),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSel = _filterStatus == key;
    return FilterChip(
      selected: isSel,
      label: Text(label),
      selectedColor: AppColors.primary.withValues(alpha: 0.15),
      checkmarkColor: AppColors.primary,
      labelStyle: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => setState(() => _filterStatus = key),
    );
  }
}
