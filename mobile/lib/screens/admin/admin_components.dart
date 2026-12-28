import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MetricCard extends StatelessWidget {
  const MetricCard(this.title, this.value,
      {super.key, this.detail, this.selected = false, this.onTap});
  final String title, value;
  final String? detail;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return SizedBox(
        width: 186,
        child: Card(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                    color: selected ? t.colorScheme.primary : t.dividerColor,
                    width: selected ? 2 : 1)),
            child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: t.textTheme.labelLarge),
                          const SizedBox(height: 8),
                          Text(value,
                              style: t.textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          if (detail != null)
                            Text(detail!, style: t.textTheme.bodySmall),
                        ])))));
  }
}

String civilDate(Object? value) {
  final day = value is DateTime ? value : DateTime.tryParse('$value');
  return day == null ? 'Sin fecha' : DateFormat('dd/MM/yyyy').format(day);
}

DateTime get businessToday {
  final d = DateTime.now().toUtc().subtract(const Duration(hours: 5));
  return DateTime(d.year, d.month, d.day);
}

Future<DateTimeRange?> selectPeriod(
    BuildContext context, DateTimeRange? initial) {
  final end = businessToday;
  var a = initial?.start ?? end.subtract(const Duration(days: 6)),
      b = initial?.end ?? end;
  var month = DateTime(b.year, b.month);
  bool start = true;
  const months = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre'
  ];
  return showDialog<DateTimeRange>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
            final valid = !a.isAfter(b) && b.difference(a).inDays <= 366;
            return AlertDialog(
                scrollable: true,
                insetPadding: const EdgeInsets.all(12),
                title: const Text('Periodo del informe'),
                content: SizedBox(
                    width: 352,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Wrap(spacing: 8, children: [
                        for (final v in [true, false])
                          ChoiceChip(
                              label: Text(
                                  '${v ? "Desde" : "Hasta"} ${civilDate(v ? a : b)}'),
                              selected: v == start,
                              onSelected: (_) => update(() {
                                    start = v;
                                    final d = v ? a : b;
                                    month = DateTime(d.year, d.month);
                                  }))
                      ]),
                      Row(children: [
                        IconButton(
                            tooltip: 'Mes anterior',
                            onPressed: month.isAfter(DateTime(2020))
                                ? () => update(() => month =
                                    DateTime(month.year, month.month - 1))
                                : null,
                            icon: const Icon(Icons.chevron_left)),
                        Expanded(
                            child: Text(
                                '${months[month.month - 1]} ${month.year}',
                                textAlign: TextAlign.center)),
                        IconButton(
                            tooltip: 'Mes siguiente',
                            onPressed:
                                month.isBefore(DateTime(end.year, end.month))
                                    ? () => update(() => month =
                                        DateTime(month.year, month.month + 1))
                                    : null,
                            icon: const Icon(Icons.chevron_right))
                      ]),
                      Row(children: [
                        for (final l in [
                          'Lu',
                          'Ma',
                          'Mi',
                          'Ju',
                          'Vi',
                          'Sá',
                          'Do'
                        ])
                          Expanded(child: Center(child: Text(l)))
                      ]),
                      for (int w = 0; w < 6; w++)
                        Row(children: [
                          for (int i = 0; i < 7; i++)
                            Expanded(child: Builder(builder: (_) {
                              final d = DateTime(month.year, month.month,
                                  2 - month.weekday + 7 * w + i);
                              if (d.month != month.month)
                                return const SizedBox(height: 42);
                              final mark = d == a || d == b;
                              return Semantics(
                                  label: civilDate(d),
                                  selected: mark,
                                  child: TextButton(
                                      style: TextButton.styleFrom(
                                          minimumSize: const Size(0, 42),
                                          padding: EdgeInsets.zero,
                                          backgroundColor: mark
                                              ? Theme.of(ctx)
                                                  .colorScheme
                                                  .primaryContainer
                                              : null),
                                      onPressed: d.isAfter(end)
                                          ? null
                                          : () => update(() {
                                                if (start) {
                                                  a = d;
                                                  start = false;
                                                } else {
                                                  b = d;
                                                }
                                              }),
                                      child: Text('${d.day}')));
                            }))
                        ]),
                      if (!valid)
                        const Text(
                            'Ordena las fechas y selecciona hasta 367 días.'),
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: valid
                          ? () => Navigator.pop(
                              ctx, DateTimeRange(start: a, end: b))
                          : null,
                      child: const Text('Aplicar'))
                ]);
          }));
}

Future<String?> confirmDecision(
    BuildContext context, String title, String explanation,
    {bool reason = false}) {
  String text = '';
  return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
          builder: (_, set) => AlertDialog(
                  scrollable: true,
                  title: Text(title),
                  content: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(explanation),
                    if (reason)
                      Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: TextField(
                              maxLength: 500,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                  labelText: 'Justificación obligatoria'),
                              onChanged: (v) => set(() => text = v.trim())))
                  ]),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancelar')),
                    FilledButton(
                        onPressed: reason && text.isEmpty
                            ? null
                            : () => Navigator.pop(ctx, text),
                        child: const Text('Confirmar'))
                  ])));
}
