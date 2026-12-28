import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savorsync/core/utils/booking_feedback.dart';
import 'package:savorsync/core/utils/business_labels.dart';
import 'package:savorsync/screens/admin/admin_components.dart';
import 'package:savorsync/screens/admin/analytics_dashboard.dart';

void main() {
  test('La falta de aforo conserva el dato de cupos y no expone otros errores',
      () {
    final request = RequestOptions(path: '/reservations');
    String feedback(int status) => bookingFeedback(DioException(
        requestOptions: request,
        response: Response(requestOptions: request, statusCode: status, data: {
          'code': 'CAPACITY_EXCEEDED',
          'available': 2,
          'message': 'privado'
        })));
    expect(feedback(409), contains('Cupos disponibles: 2'));
    expect(feedback(403), isNot(contains('privado')));
    expect(feedback(403), isNot(contains('2')));
    expect(bookingFeedback(DioException(requestOptions: request)),
        contains('conexión'));
  });
  test('Diferencias y bases vacías', () {
    expect(metricChange(3, 2), '+1 · 50 %');
    expect(metricChange(1, 0), contains('sin base'));
    expect(metricChange(null, 2), 'Sin comparación');
    expect(metricValue(4.5), '4,50');
  });
  test('Bogotá, fechas civiles y etiquetas', () {
    expect(civilDate('2026-12-22'), '22/12/2026');
    expect(businessTime('2026-12-22T02:15:00Z'), '21/12/2026 · 21:15');
    expect(businessLabel('moderacion'), 'Moderación');
    expect(businessLabel('equipo'), 'Equipo e invitaciones');
  });
  testWidgets('Una decisión sensible exige justificar y se puede cancelar',
      (tester) async {
    String? result = 'pendiente';
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async {
                      result = await confirmDecision(
                          context, 'Suspensión', 'Revisar',
                          reason: true);
                    },
                    child: const Text('Abrir'))))));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    await tester.enterText(find.byType(TextField), 'Decisión revisada');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });
  testWidgets('Periodo de informe usa calendario en español', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => selectPeriod(
                        context,
                        DateTimeRange(
                            start: DateTime(2024, 2),
                            end: DateTime(2024, 2, 29))),
                    child: const Text('Fechas'))))));
    await tester.tap(find.text('Fechas'));
    await tester.pumpAndSettle();
    expect(find.text('Febrero 2024'), findsOneWidget);
    expect(find.text('29'), findsOneWidget);
    expect(find.text('Aplicar'), findsOneWidget);
  });
}
