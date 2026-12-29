import 'package:flutter/material.dart';

import '../../core/utils/restaurant_format.dart';
import 'offer_dialog.dart' show offerDate;

/// Qué falta corregir en un horario, o null si se puede guardar.
String? hoursIssue({
  required bool special,
  required Set<int> days,
  required DateTime? date,
  required bool closed,
  required TimeOfDay? opens,
  required TimeOfDay? closes,
}) {
  if (special && date == null) return 'Elige la fecha.';
  if (!special && days.isEmpty) return 'Marca al menos un día.';
  if (closed) return null;
  if (opens == null) return 'Elige la hora de apertura.';
  if (closes == null) return 'Elige la hora de cierre.';
  if (closes.hour * 60 + closes.minute <= opens.hour * 60 + opens.minute) {
    return 'La hora de cierre debe ser posterior a la de apertura, el mismo día.';
  }
  return null;
}

/// Horario de uno o varios días de la semana, o de una fecha especial.
class HoursDialog extends StatefulWidget {
  const HoursDialog({super.key, required this.special, required this.save});
  final bool special;

  /// Guarda un día. Se llama una vez por cada día marcado.
  final Future<void> Function(Map<String, dynamic>) save;

  @override
  State<HoursDialog> createState() => _HoursDialogState();
}

class _HoursDialogState extends State<HoursDialog> {
  final days = <int>{};
  DateTime? date;
  TimeOfDay? opens, closes;
  bool closed = false, saving = false;
  String? message;

  Future<void> pickDate() async {
    final today = DateTime.now();
    final day = await showDatePicker(
        context: context,
        helpText: 'Fecha especial',
        cancelText: 'Cancelar',
        confirmText: 'Seleccionar',
        initialDate: date ?? today,
        firstDate: DateTime(today.year, today.month, today.day),
        lastDate: DateTime(today.year + 5, 12, 31));
    if (mounted && day != null) {
      setState(() {
        date = day;
        message = null;
      });
    }
  }

  Future<void> pickTime(bool first) async {
    final time = await showTimePicker(
        context: context,
        helpText: first ? 'Hora de apertura' : 'Hora de cierre',
        cancelText: 'Cancelar',
        confirmText: 'Seleccionar',
        initialTime: (first ? opens : closes) ??
            opens ??
            const TimeOfDay(hour: 8, minute: 0));
    if (mounted && time != null) {
      setState(() {
        first ? opens = time : closes = time;
        message = null;
      });
    }
  }

  Future<void> submit() async {
    if (saving) return;
    final issue = hoursIssue(
        special: widget.special,
        days: days,
        date: date,
        closed: closed,
        opens: opens,
        closes: closes);
    if (issue != null) {
      setState(() => message = issue);
      return;
    }
    setState(() {
      saving = true;
      message = null;
    });
    String? clock(TimeOfDay? t) => closed || t == null
        ? null
        : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';
    final common = {
      'opens': clock(opens),
      'closes': clock(closes),
      'closed': closed,
    };
    try {
      if (widget.special) {
        await widget
            .save({'date': date!.toIso8601String().substring(0, 10), ...common});
      } else {
        for (final day in _mondayFirst.where(days.contains).toList()) {
          await widget.save({'day': day, ...common});
          // Si algo falla a mitad de camino solo queda marcado lo que falta.
          days.remove(day);
        }
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        message = widget.special
            ? 'No se guardó el horario. Revisa la conexión e inténtalo de nuevo.'
            : 'Los días que siguen marcados no se guardaron. Revisa la conexión e inténtalo de nuevo.';
      });
    }
  }

  static const _mondayFirst = [1, 2, 3, 4, 5, 6, 0];

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(widget.special ? 'Fecha especial' : 'Horario semanal'),
        content: SizedBox(
            width: 400,
            child: AbsorbPointer(
                absorbing: saving,
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.special)
                        OutlinedButton.icon(
                            onPressed: pickDate,
                            icon: const Icon(Icons.calendar_month),
                            label: Text(date == null
                                ? 'Elegir fecha'
                                : offerDate(date!)))
                      else
                        Wrap(spacing: 8, runSpacing: 4, children: [
                          for (final day in _mondayFirst)
                            FilterChip(
                                label: Text(weekDays[day]),
                                selected: days.contains(day),
                                onSelected: (on) => setState(() {
                                      on ? days.add(day) : days.remove(day);
                                      message = null;
                                    })),
                        ]),
                      const SizedBox(height: 8),
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Cerrado'),
                          value: closed,
                          onChanged: (v) => setState(() {
                                closed = v;
                                message = null;
                              })),
                      if (!closed)
                        for (final first in [true, false])
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: OutlinedButton.icon(
                                  onPressed: () => pickTime(first),
                                  icon: const Icon(Icons.access_time),
                                  label: Text(
                                      '${first ? 'Abre' : 'Cierra'} · ${_time(first ? opens : closes)}'))),
                      if (message != null)
                        Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Semantics(
                                liveRegion: true,
                                child: Text(message!,
                                    style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error)))),
                    ]))),
        actions: [
          TextButton(
              onPressed: saving ? null : () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: saving ? null : submit,
              child: Text(saving ? 'Guardando…' : 'Guardar')),
        ],
      ));

  String _time(TimeOfDay? time) =>
      time == null ? 'elegir hora' : clockLabel(time.hour, time.minute);
}
