import 'dart:math';

/// UUID v4 aleatorio.
String newUuid([Random? source]) {
  final random = source ?? Random.secure();
  final b = List<int>.generate(16, (_) => random.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final hex = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// Un identificador por intento: reintentar lo mismo lo reutiliza y cambiar el
/// contenido inicia otro, para no recibir como guardado algo distinto.
class Attempt {
  String? _id, _content;
  String idFor(Object content) {
    final value = content.toString();
    if (_id == null || value != _content) {
      _id = newUuid();
      _content = value;
    }
    return _id!;
  }
}
