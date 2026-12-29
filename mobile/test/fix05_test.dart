import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:savorsync/core/services/api_service.dart';
import 'package:savorsync/core/utils/token_storage.dart';
import 'package:savorsync/main.dart';
import 'package:savorsync/models/user_model.dart';
import 'package:savorsync/providers/auth_provider.dart';
import 'package:savorsync/providers/theme_provider.dart';
import 'package:savorsync/screens/admin/pqrs_management_screen.dart';
import 'package:savorsync/screens/auth/auth_body.dart';
import 'package:savorsync/screens/auth/email_verification_screen.dart';
import 'package:savorsync/screens/auth/forgot_password_screen.dart';
import 'package:savorsync/screens/auth/login_screen.dart';
import 'package:savorsync/screens/auth/register_screen.dart';
import 'package:savorsync/screens/shell/role_based_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Session extends AuthProvider {
  _Session([this.role]);
  final String? role;
  @override
  AuthStatus get status => role == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
  @override
  UserModel? get user => role == null
      ? null
      : UserModel.fromJson({'id': 'cuenta', 'email': 'a@example.test', 'username': 'a', 'role': role});
}

/// Servidor sintético en memoria. Ninguna prueba sale a la red.
List<RequestOptions> _serve(FutureOr<Object?> Function(RequestOptions) answer) {
  final calls = <RequestOptions>[];
  final mock = InterceptorsWrapper(onRequest: (request, handler) async {
    calls.add(request);
    try {
      handler.resolve(Response(
          requestOptions: request, statusCode: 200, data: await answer(request)));
    } on DioException catch (error) {
      handler.reject(error);
    }
  });
  ApiService().dio.interceptors.add(mock);
  addTearDown(() => ApiService().dio.interceptors.remove(mock));
  return calls;
}

DioException _refused(RequestOptions request, int status, String message) => DioException(
    requestOptions: request,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: request, statusCode: status, data: {'message': message}));

Future<void> _open(WidgetTester tester, Widget child,
    {Size size = const Size(1366, 768), String? role, Brightness mode = Brightness.light}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Session(role)),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: MaterialApp(theme: savorSyncTheme(mode), home: child)));
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

Map<String, dynamic> _case(String status) => {
      'id': 'caso', 'tipo': 'peticion', 'estado': status,
      'asunto': 'Recuperación de contraseña de restaurante',
      'descripcion': 'Cuenta: Ana Ruiz (@ana), ana@example.test.',
      'customerLabel': 'Ana Ruiz @ana',
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (weight, file) in [('regular', 'regular'), ('500', 'medium'), ('600', 'bold'), ('700', 'bold')]) {
      for (final family in ['Inter_$weight', 'PlayfairDisplay_$weight', 'Roboto']) {
        await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/roboto-$file.ttf'))).load();
      }
    }
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TokenStorage().clear();
  });

  final screens = <String, Widget Function()>{
    'inicio de sesión': () => const LoginScreen(),
    'recuperación': () => const ForgotPasswordScreen(),
    'registro': () => const RegisterScreen(),
    'verificación': () =>
        const EmailVerificationScreen(email: 'ana@example.test', requestedRole: 'foodie'),
  };

  for (final MapEntry(key: name, value: build) in screens.entries) {
    for (final mode in Brightness.values) {
      testWidgets('1 · $name en ${mode.name}: tarjeta en ventana ancha', (tester) async {
        await _open(tester, build(), mode: mode);
        expect(tester.takeException(), isNull);
        final card = tester.getRect(find.byType(Card));
        expect(card.width, AuthBody.cardWidth);
        expect(card.center.dx, 683);
        for (final part in [find.byType(TextField), find.byType(ElevatedButton)]) {
          for (final element in part.evaluate()) {
            final box = tester.getRect(find.byWidget(element.widget));
            expect(box.left, greaterThanOrEqualTo(card.left + 20));
            expect(box.right, lessThanOrEqualTo(card.right - 20));
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('1 · $name en ${mode.name}: el teléfono no cambia', (tester) async {
        for (final size in const [Size(390, 844), Size(844, 390)]) {
          await _open(tester, build(), mode: mode, size: size);
          expect(tester.takeException(), isNull);
          expect(find.byType(Card), findsNothing);
        }
        await _open(tester, build(), mode: mode, size: const Size(390, 844));
        expect(tester.getRect(find.byType(TextField).first).width, 342);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets('1 · Los mensajes de recuperación usan texto blanco legible', (tester) async {
    _serve((_) => <String, dynamic>{});
    await _open(tester, Builder(builder: (context) => Scaffold(body: TextButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ForgotPasswordScreen())),
        child: const Text('Abrir')))), mode: Brightness.dark);
    void readable() {
      final bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect((bar.content as Text).style!.color, Colors.white);
      expect(_contrast(Colors.white, bar.backgroundColor!), greaterThan(4.5));
    }

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    readable();
    await tester.tap(find.text('Ya tengo un código'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(0), 'ana@example.test');
    await tester.enterText(find.byType(TextField).at(1), '123456');
    await tester.enterText(find.byType(TextField).at(2), 'clave-nueva-1');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Contraseña actualizada'), findsOneWidget);
    readable();
    await tester.pumpAndSettle();
  });

  testWidgets('2 · Ya tengo un código cambia la contraseña sin pedir otro', (tester) async {
    final calls = _serve((_) => <String, dynamic>{});
    for (final size in const [Size(390, 844), Size(1366, 768)]) {
      calls.clear();
      await _open(tester, const ForgotPasswordScreen(key: ValueKey('a')), size: size);
      await tester.tap(find.text('Ya tengo un código'));
      await tester.pump();
      expect(find.byType(TextField), findsNWidgets(3));
      expect(tester.takeException(), isNull);
      final save = find.text('Actualizar contraseña');
      await tester.ensureVisible(save);
      await tester.enterText(find.byType(TextField).at(1), '123456');
      await tester.enterText(find.byType(TextField).at(2), 'clave-nueva-1');
      await tester.tap(save);
      await tester.pump();
      expect(find.text('Ingresa un correo válido'), findsOneWidget);
      expect(calls, isEmpty);
      await tester.enterText(find.byType(TextField).at(0), ' ana@example.test ');
      await tester.tap(save);
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls.single.path, '/auth/reset-password');
      expect(calls.single.data, {
        'email': 'ana@example.test', 'code': '123456', 'newPassword': 'clave-nueva-1',
      });
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('2 · Al pedir el código se explica la aprobación de restaurantes', (tester) async {
    final calls = _serve((_) => <String, dynamic>{});
    await _open(tester, const ForgotPasswordScreen());
    await tester.enterText(find.byType(TextField), 'ana@example.test');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump(const Duration(milliseconds: 100));
    expect(calls.single.path, '/auth/forgot-password');
    expect(find.textContaining('Las cuentas de restaurante requieren antes la aprobación de moderación.'),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final role in ['moderador', 'admin_sistema']) {
    for (final (button, confirm, action) in [
      ('Aprobar recuperación', 'Sí, aprobar', 'approve'),
      ('Rechazar', 'Sí, rechazar', 'reject'),
    ]) {
      testWidgets('2 · $role: $button pide confirmación', (tester) async {
        var status = 'recibida';
        final calls = _serve((request) {
          if (request.method == 'GET') return [_case(status)];
          status = action == 'approve' ? 'resuelta' : 'cerrada';
          return _case(status);
        });
        Iterable<String> posts() => calls.where((c) => c.method != 'GET').map((c) => '${c.method} ${c.path}');
        await _open(tester, const PqrsManagementScreen(), role: role);
        expect(find.textContaining('Ana Ruiz @ana'), findsOneWidget);
        expect(find.text('Asignarme'), findsNothing);

        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(posts(), isEmpty);

        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
        await tester.tap(find.text(confirm));
        await tester.pumpAndSettle();
        expect(posts(), ['POST /auth/restaurant-recovery/requests/caso/$action']);
        for (final gone in ['Aprobar recuperación', 'Rechazar', 'Asignarme', 'Resolver', 'Cerrar caso']) {
          expect(find.text(gone), findsNothing, reason: gone);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets('2 · Si otra persona ya decidió, se avisa y se actualiza la bandeja', (tester) async {
    var status = 'recibida';
    _serve((request) {
      if (request.method == 'GET') return [_case(status)];
      status = 'cerrada';
      throw _refused(request, 409, 'La solicitud ya fue atendida.');
    });
    await _open(tester, const PqrsManagementScreen(), role: 'moderador', size: const Size(800, 768));
    await tester.tap(find.text('Aprobar recuperación'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí, aprobar'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('La solicitud ya fue atendida.'), findsOneWidget);
    expect(find.text('Aprobar recuperación'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final role in ['restaurant_admin', 'moderador', 'admin_sistema']) {
    testWidgets('3 · $role cambia la apariencia desde el panel y se conserva', (tester) async {
      _serve((request) => throw _refused(request, 503, 'Sin servidor'));
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Widget app(Key key) => MultiProvider(
            key: key,
            providers: [
              ChangeNotifierProvider<AuthProvider>(create: (_) => _Session(role)),
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ],
            child: Consumer<ThemeProvider>(
              builder: (_, theme, __) => MaterialApp(
                theme: savorSyncTheme(Brightness.light),
                darkTheme: savorSyncTheme(Brightness.dark),
                themeMode: theme.themeMode,
                home: const RoleBasedShell(webPanels: true),
              ),
            ),
          );
      Color bar() => tester
          .widget<AppBar>(find.ancestor(of: find.byTooltip('Configuración'), matching: find.byType(AppBar)))
          .backgroundColor!;
      Future<void> settle() async {
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      await tester.pumpWidget(app(const ValueKey(1)));
      await settle();
      expect(bar(), Colors.white);
      await tester.tap(find.byTooltip('Configuración'));
      await settle();
      expect(find.byType(CheckedPopupMenuItem<ThemeMode>), findsNWidgets(2));
      await tester.tap(find.text('Modo oscuro'));
      await settle();
      expect(bar(), const Color(0xFF1E1E1E));
      expect((await SharedPreferences.getInstance()).getBool('isDarkMode'), isTrue);

      // Recargar crea de nuevo toda la aplicación.
      await tester.pumpWidget(app(const ValueKey(2)));
      await settle();
      expect(bar(), const Color(0xFF1E1E1E));
      await tester.tap(find.byTooltip('Configuración'));
      await settle();
      await tester.tap(find.text('Modo claro'));
      await settle();
      expect(bar(), Colors.white);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
