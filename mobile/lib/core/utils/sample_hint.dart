int _n(Map sample, String key) => (sample[key] as num?)?.toInt() ?? 0;

String _missing(int n, String one, String many) =>
    n == 1 ? 'Falta 1 $one' : 'Faltan $n $many';

/// Explica qué falta para la demografía sin revelar ningún grupo pequeño.
String audienceHint(Map sample) {
  final need = _n(sample, 'peopleNeeded'), have = _n(sample, 'people');
  if (need == 0) return 'Sin grupos de al menos cinco personas con reservas completadas.';
  final rule =
      'Por privacidad, cada grupo se muestra desde $need personas con consentimiento y reserva completada en el periodo.';
  return have < need
      ? '$rule Hay $have. ${_missing(need - have, 'persona', 'personas')} como mínimo para el primer grupo.'
      : '$rule Hay $have en total, pero ningún grupo de edad, zona o género llega a $need.';
}

String peersHint(Map sample) {
  final need = _n(sample, 'ownersNeeded'), have = _n(sample, 'owners');
  if (need == 0) return 'Muestra insuficiente. Se requieren otros tres propietarios activos en la categoría.';
  final gap = need - have;
  return 'La comparativa necesita $need propietarios distintos, además de ti, con locales activos en tu categoría. '
      'Hay $have.${gap > 0 ? ' ${_missing(gap, 'propietario', 'propietarios')}.' : ''}';
}
