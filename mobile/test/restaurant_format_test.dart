import 'package:flutter_test/flutter_test.dart';
import 'package:savorsync/core/utils/restaurant_format.dart';

void main() {
  test('La vigencia conserva el día publicado', () {
    expect(restaurantDate('2026-12-31T00:00:00.000+00:00'),
        '31 de diciembre de 2026');
    expect(restaurantDate('2026-02-30'), 'Fecha por confirmar');
  });
  test('Reservas a medianoche, mediodía y en la tarde', () {
    expect(bookingLabel('2026-12-22', '00:00'), '22 dic 2026 · 12:00 a. m.');
    expect(bookingLabel('2026-12-22', '12:00:00'), '22 dic 2026 · 12:00 p. m.');
    expect(bookingLabel('2026-12-22', '15:05'), '22 dic 2026 · 3:05 p. m.');
  });
  test('Porcentajes, pesos y eventos', () {
    expect(offerLabel({'tipo_descuento': 'porcentaje', 'valor_descuento': 25.0}),
        '25 % de descuento');
    expect(offerLabel({'tipo_descuento': 'porcentaje', 'valor_descuento': '12.50'}),
        '12,5 % de descuento');
    expect(offerLabel({'tipo_descuento': 'fijo', 'valor_descuento': 15000}),
        '15.000 COP de descuento');
    expect(offerLabel({'evento': 1}), 'Evento');
  });
}
