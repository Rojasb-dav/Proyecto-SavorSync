import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:savorsync/core/services/auth_service.dart';
import 'package:savorsync/core/utils/token_storage.dart';
import 'package:savorsync/models/user_model.dart';
import 'package:savorsync/providers/auth_provider.dart';
import 'package:savorsync/screens/auth/email_verification_screen.dart';
import 'package:savorsync/screens/auth/login_screen.dart';
import 'package:savorsync/screens/shell/role_based_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _message = 'Esta cuenta se usa desde la aplicación web de SavorSync.';
const _webRoles = ['restaurant_admin', 'moderador', 'admin_sistema'];

Map<String, dynamic> _user(String role) => {
      'id': 'u', 'email': 'a@example.test', 'username': 'a',
      'role': role, 'isActive': true, 'emailVerified': true,
    };

Map<String, dynamic> _session(String role) => {
      'token': 'emitido', 'tokenType': 'Bearer', 'expiresInMs': 840000, 'user': _user(role),
    };

/// Servidor sintético. Un número responde como error HTTP con [message].
(AuthService, List<String>) _service(Map<String, Object> answers,
    {bool isWeb = false, String message = _message}) {
  final calls = <String>[];
  final dio = Dio();
  dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
    calls.add(request.path);
    final answer = answers[request.path];
    if (answer is Map) {
      handler.resolve(Response(requestOptions: request, statusCode: 200, data: answer));
    } else {
      final status = answer is int ? answer : 503;
      handler.reject(DioException(
        requestOptions: request,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: request, statusCode: status, data: {'message': message}),
      ));
    }
  }));
  return (AuthService(dio: dio, isWeb: isWeb), calls);
}

class _Owner extends AuthProvider {
  @override
  AuthStatus get status => AuthStatus.authenticated;
  @override
  UserModel? get user => UserModel.fromJson(_user('restaurant_admin'));
}

Future<void> _pump(WidgetTester tester, AuthProvider auth, Widget screen) async {
  await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: auth, child: MaterialApp(home: screen)));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final storage = TokenStorage();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await storage.clear();
  });

  AuthProvider provider(AuthService service) {
    final auth = AuthProvider(authService: service);
    addTearDown(auth.dispose);
    return auth;
  }

  for (final role in ['foodie', ..._webRoles]) {
    test('la web conserva el acceso de $role al entrar y al volver', () async {
      final (service, _) = _service(
          {'/auth/login': _session(role), '/auth/me': _user(role)}, isWeb: true);
      expect(await provider(service).login('a@example.test', 'clave'), isTrue);
      final reopened = provider(service);
      await reopened.bootstrap();
      expect(reopened.status, AuthStatus.authenticated);
      expect(reopened.user?.role, role);
    });
  }

  test('el móvil admite al foodie al entrar y al volver', () async {
    final (service, calls) = _service(
        {'/auth/login': _session('foodie'), '/auth/me': _user('foodie')});
    expect(await provider(service).login('a@example.test', 'clave'), isTrue);
    final reopened = provider(service);
    await reopened.bootstrap();
    expect(reopened.user?.role, 'foodie');
    expect(calls, isNot(contains('/auth/logout')));
  });

  for (final role in _webRoles) {
    test('el móvil no abre sesión a $role aunque el servidor la entregue', () async {
      final (service, calls) = _service(
          {'/auth/login': _session(role), '/auth/logout': <String, dynamic>{}});
      final auth = provider(service);
      expect(await auth.login('a@example.test', 'clave'), isFalse);
      expect(auth.error, _message);
      expect(auth.user, isNull);
      expect(calls, ['/auth/login', '/auth/logout']);
      expect(await storage.getToken(), isNull);
    });

    for (final (logout, name) in [(<String, dynamic>{}, 'con'), (503, 'sin')]) {
      test('el móvil cierra la sesión guardada de $role $name respuesta del servidor', () async {
        await storage.saveToken('guardado');
        final (service, calls) =
            _service({'/auth/me': _user(role), '/auth/logout': logout});
        final auth = provider(service);
        await auth.bootstrap();
        expect(auth.status, AuthStatus.unauthenticated);
        expect(auth.user, isNull);
        expect(auth.sessionNotice, _message);
        expect(calls, ['/auth/me', '/auth/logout']);
        expect(await storage.getToken(), isNull);
      });
    }
  }

  test('la contraseña incorrecta conserva el error genérico', () async {
    final (service, _) =
        _service({'/auth/login': 401}, message: 'Credenciales inválidas.');
    final auth = provider(service);
    expect(await auth.login('a@example.test', 'clave'), isFalse);
    expect(auth.error, 'Credenciales inválidas.');
  });

  testWidgets('el 403 del servidor se muestra sin pedir verificar el correo', (tester) async {
    final (service, calls) = _service({'/auth/login': 403});
    await _pump(tester, provider(service), const LoginScreen());
    await tester.enterText(find.byType(TextFormField).first, 'a@example.test');
    await tester.enterText(find.byType(TextFormField).last, 'clave-segura');
    await tester.ensureVisible(find.text('Iniciar sesión'));
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text(_message), findsOneWidget);
    expect(find.byType(EmailVerificationScreen), findsNothing);
    expect(calls, ['/auth/login']);
  });

  testWidgets('verificar desde el móvil una cuenta web lleva al inicio con el aviso',
      (tester) async {
    await storage.savePendingVerification(
        email: 'a@example.test', challengeId: 'reto', expiresInMs: 900000);
    final (service, _) = _service({'/auth/email/verify': 403});
    final auth = provider(service);
    await auth.bootstrap();
    await _pump(tester, auth, const RoleBasedShell());
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('Verificar y continuar'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(_message), findsOneWidget);
    expect(auth.pendingVerification, isNull);
    expect(await storage.getPendingVerification(), isNull);
  });

  testWidgets('un aviso anterior no saca al foodie que escribe mal su código', (tester) async {
    final (service, _) = _service({
      '/auth/me': _user('restaurant_admin'),
      '/auth/logout': <String, dynamic>{},
      '/auth/email/verification': {'challengeId': 'reto', 'expiresInMs': 900000, 'requestedRole': 'foodie'},
      '/auth/email/verify': 400,
    }, message: 'El código no es válido o expiró.');
    final auth = provider(service);
    await tester.runAsync(() async {
      await storage.saveToken('guardado');
      await auth.bootstrap();
      expect(auth.sessionNotice, _message);
      expect(await auth.beginEmailVerification('b@example.test', 'clave'), isTrue);
    });
    await _pump(tester, auth,
        const EmailVerificationScreen(email: 'b@example.test', requestedRole: 'foodie'));
    await tester.enterText(find.byType(TextField), '000000');
    await tester.tap(find.text('Verificar y continuar'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(EmailVerificationScreen), findsOneWidget);
    expect(find.text('El código no es válido o expiró.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('el móvil nunca muestra un panel administrativo', (tester) async {
    final auth = _Owner();
    addTearDown(auth.dispose);
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth, child: const MaterialApp(home: RoleBasedShell())));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    // Deja vencer el reintento pendiente de la sincronización.
    await tester.pump(const Duration(seconds: 3));
  });
}
