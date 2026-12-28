/// Dirección para mostrar una imagen de Cloudinary en formato y calidad
/// automáticos. [width] es el ancho en pantalla; se pide el doble para pantallas
/// densas, en pocos tamaños fijos para aprovechar la caché. La URL guardada no cambia.
String displayImage(String url, double width) {
  const marker = '/image/upload/';
  final uri = Uri.tryParse(url);
  final at = url.indexOf(marker);
  if (uri == null || uri.host != 'res.cloudinary.com' || at < 0) return url;
  final rest = url.substring(at + marker.length);
  // Una URL firmada o ya transformada se respeta.
  if (rest.startsWith('s--') || RegExp(r'^[a-z]{1,3}_[^/]*/').hasMatch(rest)) {
    return url;
  }
  const sizes = [160, 320, 480, 640, 960, 1280, 1920];
  final target = sizes.firstWhere((s) => s >= width * 2, orElse: () => 1920);
  return '${url.substring(0, at + marker.length)}f_auto,q_auto,c_limit,w_$target/$rest';
}
