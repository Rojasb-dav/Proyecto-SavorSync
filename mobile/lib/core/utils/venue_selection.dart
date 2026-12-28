import 'package:shared_preferences/shared_preferences.dart';

/// Restaurante elegido por cada cuenta propietaria. Solo guarda el identificador;
/// siempre se comprueba contra los locales que el servidor devuelve para esa cuenta.
class VenueSelection {
  static String _key(String owner) => 'owner.venue.$owner';

  static Future<void> save(String owner, String venue) async =>
      (await SharedPreferences.getInstance()).setString(_key(owner), venue);

  /// [current] es el local abierto en la pantalla. Si dejó de estar disponible se
  /// usa el recordado y, por último, el primero. Solo decide qué se muestra: cada
  /// guardado conserva el identificador con el que se abrió su formulario.
  static Future<String?> resolve(String owner, Iterable<String> available,
      {String? current}) async {
    if (current != null && available.contains(current)) return current;
    final saved = (await SharedPreferences.getInstance()).getString(_key(owner));
    if (saved != null && available.contains(saved)) return saved;
    return available.isEmpty ? null : available.first;
  }
}
