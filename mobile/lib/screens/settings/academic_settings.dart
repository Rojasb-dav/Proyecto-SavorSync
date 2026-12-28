import 'package:flutter/material.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/business_labels.dart';

const academicSections = {
  '01   Condiciones de uso':
      'SavorSync es una demostración académica. Usa tu propia cuenta, protege tus claves y reporta accesos desconocidos. El registro requiere aceptar estas condiciones. La analítica y las comunicaciones opcionales se eligen por separado.',
  '02   Datos y privacidad':
      'Usamos los datos de registro, sesión, reservas, contenido e interacciones para autenticarte, atender solicitudes y proteger la comunidad. El restaurante recibe los datos necesarios para gestionar tus reservas. El personal autorizado puede revisar incidencias.',
  '03   Publicaciones y visibilidad':
      'Comparte solo material autorizado. No publiques datos privados de terceros. Un perfil básico puede localizarse aun con cuenta privada. Esa configuración restringe las publicaciones a seguidores aprobados. Las copias ya descargadas en dispositivos sin conexión pueden persistir.',
  '04   Moderación y revisión':
      'Puedes reportar contenido abusivo o engañoso. Una revisión puede resultar en advertencia, ocultamiento, retirada o suspensión temporal. Solicita revisión por Soporte / PQRS indicando la publicación o el momento del aviso. Nunca incluyas contraseñas ni códigos.',
  '05   Reservas':
      'La solicitud está sujeta al horario, cupos y confirmación del restaurante. Puedes cancelar antes de la hora reservada. Presenta tu código únicamente al personal autorizado. Se valida una sola vez dentro de la ventana indicada.',
  '06   Analítica opcional':
      'Si autorizas la segmentación, los campos elegidos se usan en estadísticas agregadas de reservas completadas, con un mínimo de cinco personas por grupo. Puedes retirar la autorización en Configuración. Los informes ya descargados no se modifican.',
  '07   Conservación':
      'Las publicaciones eliminadas pasan a retención restringida de siete días antes de su depuración. Los registros necesarios para atender reservas, reportes y solicitudes pueden conservarse para trazabilidad. Los demás plazos se deben definir antes de cualquier uso público.',
  '08   Consultas y derechos':
      'En Configuración → Soporte / PQRS puedes solicitar acceso, corrección o eliminación de información, consultar su uso y solicitar revisión de decisiones. Conserva el radicado para consultar el trámite.',
};

Future<void> showAcademicTerms(BuildContext context,
    {bool signedIn = false}) async {
  final receipt = signedIn
      ? ApiService()
          .dio
          .get('/social/analytics-consent/terms')
          .then<Map>((r) => r.data as Map)
          .catchError((Object _) => <String, dynamic>{'unavailable': true})
      : null;
  await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
              title: const Text('Términos y privacidad'),
              scrollable: true,
              content: SizedBox(
                  width: 540,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                            'DEMO-2026-01 · Borrador académico sujeto a revisión jurídica. Fecha de vigencia formal pendiente de aprobación.'),
                        if (receipt != null)
                          FutureBuilder<Map>(
                              future: receipt,
                              builder: (_, snap) {
                                final row = snap.data;
                                return Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    child: Text(row == null
                                        ? 'Consultando tu aceptación…'
                                        : row['unavailable'] == true
                                            ? 'No se pudo consultar la aceptación'
                                            : row['version'] == null
                                                ? 'Sin constancia de aceptación'
                                                : 'Aceptaste ${row["version"]} · ${businessTime(row["epoch"])}'));
                              }),
                        for (final s in academicSections.entries) ...[
                          Padding(
                              padding:
                                  const EdgeInsets.only(top: 18, bottom: 6),
                              child: Text(s.key,
                                  style: Theme.of(ctx).textTheme.titleMedium)),
                          SelectableText(s.value),
                        ]
                      ])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cerrar'))
              ]));
}

class AnalyticsConsent extends StatefulWidget {
  const AnalyticsConsent({super.key});
  @override
  State<AnalyticsConsent> createState() => _ConsentState();
}

class _ConsentState extends State<AnalyticsConsent> {
  static const path = '/social/analytics-consent';
  static const choices = {
    'age': ['18-24', '25-34', '35-49', '50+'],
    'zone': ['Norte', 'Sur', 'Oriente', 'Occidente', 'Centro'],
    'gender': ['Mujer', 'Hombre', 'Otro']
  };
  static const names = {
    'age': 'Rango de edad',
    'zone': 'Zona de Bogotá',
    'gender': 'Género'
  };
  final api = ApiService().dio;
  final values = <String, String?>{};
  bool busy = false, granted = false, agree = false, loaded = false;
  String? error;
  @override
  void initState() {
    super.initState();
    run();
  }

  Future<void> run([bool? save]) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (save == true) {
        await api.put(path, data: {'consent': true, ...values});
      }
      if (save == false) {
        await api.delete(path);
      }
      final row = (await api.get(path)).data as Map;
      if (!mounted) return;
      granted = row['consent'] == true || row['consent'] == 1;
      for (final k in choices.keys) {
        values[k] = row[k];
      }
      loaded = true;
      agree = false;
      if (save != null)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                granted ? 'Autorización guardada' : 'Autorización retirada')));
    } catch (_) {
      error = 'No fue posible confirmar tus preferencias. Vuelve a consultar.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Analítica opcional')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text(
            'Los restaurantes pueden ver grupos de cinco o más personas con reservas completadas. Elige solo los datos que quieras compartir. Puedes retirar el permiso en cualquier momento para futuros cálculos.'),
        if (busy) const LinearProgressIndicator(),
        if (error != null)
          TextButton(onPressed: () => run(), child: Text(error!)),
        if (loaded) ...[
          Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                  avatar: Icon(
                      granted ? Icons.verified_outlined : Icons.lock_outline),
                  label: Text(granted
                      ? 'Consentimiento activo'
                      : 'Consentimiento inactivo'))),
          if (granted)
            const Text(
                'La autorización vigente se mantiene hasta que guardes cambios o la revoques.'),
          for (final k in choices.keys)
            Padding(
                padding: const EdgeInsets.only(top: 20),
                child: DropdownButtonFormField<String>(
                    key: ValueKey('$k-${values[k]}'),
                    initialValue: values[k] ?? '',
                    decoration: InputDecoration(labelText: names[k]),
                    items: [
                      const DropdownMenuItem(
                          value: '', child: Text('Sin indicar')),
                      for (final v in choices[k]!)
                        DropdownMenuItem(value: v, child: Text(v))
                    ],
                    onChanged: busy
                        ? null
                        : (v) =>
                            setState(() => values[k] = v == '' ? null : v))),
          CheckboxListTile(
              value: agree,
              title: Text(granted
                  ? 'Autorizo reemplazar mi selección con estos cambios'
                  : 'Autorizo el uso estadístico de los datos elegidos'),
              onChanged:
                  busy ? null : (v) => setState(() => agree = v == true)),
          FilledButton(
              onPressed: busy || !agree || !values.values.any((v) => v != null)
                  ? null
                  : () => run(true),
              child: const Text('Guardar autorización')),
          if (granted)
            TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        final revoke = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                                    title: const Text('¿Retirar autorización?'),
                                    content: const Text(
                                        'Eliminaremos tus datos demográficos opcionales y dejaremos de usarlos en futuros cálculos. No afecta tu cuenta.'),
                                    actions: [
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child: const Text('Cancelar')),
                                      FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child:
                                              const Text('Revocar y eliminar'))
                                    ]));
                        if (revoke == true && mounted) await run(false);
                      },
                child: const Text('Revocar y eliminar datos opcionales')),
        ]
      ]));
}
