import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savorsync/core/services/api_service.dart';
import 'package:savorsync/core/utils/token_storage.dart';
import 'package:savorsync/main.dart';
import 'package:savorsync/screens/auth/email_verification_screen.dart';
import 'package:savorsync/screens/auth/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App opens login when there is no stored session', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await TokenStorage().clear();
    await tester.pumpWidget(const SavorSyncApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Visitors can explore without sending a stored session',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await TokenStorage().clear();
    final calls = <String>[];
    final api = ApiService();
    final mock = InterceptorsWrapper(onRequest: (request, handler) {
      expect(request.method, 'GET');
      expect(request.headers, isNot(contains('Authorization')));
      calls.add(request.path);
      handler.resolve(Response(requestOptions: request, data: <Object>[]));
    });
    api.dio.interceptors.add(mock);
    addTearDown(() => api.dio.interceptors.remove(mock));

    await tester.pumpWidget(const SavorSyncApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();
    await TokenStorage().saveToken('unrestored-token');

    final enter = find.text('Explorar como visitante');
    await tester.ensureVisible(enter);
    await tester.tap(enter);
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay publicaciones'), findsOneWidget);
    expect(find.byTooltip('Ajustes y Configuración'), findsNothing);
    expect(find.text('Publicar'), findsNothing);

    await tester.tap(find.text('Restaurantes'));
    await tester.pumpAndSettle();
    expect(find.text('Descubre Restaurantes'), findsOneWidget);
    expect(find.text('Explorar como visitante'), findsNothing);
    expect(find.byType(BackButton), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Visitante');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.byType(InputChip), findsNothing);
    expect(calls, ['/posts', '/restaurants']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('App resumes pending restaurant verification on startup',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await TokenStorage().clear();
    await TokenStorage().savePendingVerification(
      email: 'restaurant@example.test',
      challengeId: 'pending-challenge',
      expiresInMs: 900000,
      requestedRole: 'restaurant_admin',
    );

    await tester.pumpWidget(const SavorSyncApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    final screen = tester.widget<EmailVerificationScreen>(
      find.byType(EmailVerificationScreen),
    );
    expect(screen.email, 'restaurant@example.test');
    expect(screen.requestedRole, 'restaurant_admin');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
