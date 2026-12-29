import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:savorsync/core/services/api_service.dart';
import 'package:savorsync/core/services/auth_service.dart';
import 'package:savorsync/core/services/live_sync.dart';
import 'package:savorsync/core/services/push_service.dart';
import 'package:savorsync/core/utils/token_storage.dart';
import 'package:savorsync/main.dart';
import 'package:savorsync/models/user_model.dart';
import 'package:savorsync/providers/auth_provider.dart';
import 'package:savorsync/screens/auth/login_screen.dart';
import 'package:savorsync/screens/notifications/notification_center_screen.dart';
import 'package:savorsync/screens/shell/role_based_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Firebase implements PushGateway {
  bool configured = true, allowed = true, launched = false;
  int asked = 0, deleted = 0, starts = 0;
  String current = 'token-1';
  final renewals = StreamController<void>.broadcast();
  final taps = StreamController<void>.broadcast();

  @override
  String? errorCode(Object error) => 'channel-error';

  @override
  Future<void> start() async {
    starts++;
    if (!configured) throw StateError('Falta google-services.json');
  }

  @override
  Future<bool> askPermission() async {
    asked++;
    return allowed;
  }

  @override
  Future<String?> token() async => current;
  @override
  Future<void> deleteToken() async {
    deleted++;
    current = 'token-nuevo-$deleted';
  }

  @override
  Stream<void> get renewed => renewals.stream;
  @override
  Stream<void> get opened => taps.stream;
  @override
  Future<bool> openedApp() async => launched;
}

/// Servidor sintético con la misma regla real: 409 si la instalación es de otra cuenta.
class _Server {
  _Server() {
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      calls.add('${request.method} ${request.path}');
      final path = request.path;
      var status = 200;
      Object? data = <String, dynamic>{};
      if (path == '/auth/login') {
        user = (request.data['email'] as String).split('@').first;
        data = {
          'token': 'sesion-$user', 'tokenType': 'Bearer', 'expiresInMs': 840000, 'user': json(user),
        };
      } else if (path == '/auth/me') {
        data = json(user);
      } else if (path.startsWith('/inbox/devices/')) {
        expect(request.headers['Authorization'], 'Bearer sesion-$user');
        final id = path.split('/').last;
        status = deviceStatus;
        if (request.method == 'PUT' && status == 200) {
          if (owners.putIfAbsent(id, () => user) != user) status = 409;
          if (status == 200) tokens.add(request.data['token'] as String);
        }
      }
      if (status == 200) {
        handler.resolve(Response(requestOptions: request, statusCode: 200, data: data));
      } else {
        handler.reject(DioException(
            requestOptions: request,
            type: DioExceptionType.badResponse,
            response: Response(requestOptions: request, statusCode: status)));
      }
    }));
  }

  final dio = Dio();
  final calls = <String>[];
  final owners = <String, String>{};
  final tokens = <String>[];
  String user = 'ana', role = 'foodie';
  int deviceStatus = 200;

  Map<String, dynamic> json(String id) => {
        'id': id, 'email': '$id@example.test', 'username': id,
        'role': role, 'isActive': true, 'emailVerified': true,
      };
  List<String> get devices => calls.where((c) => c.contains('/inbox/devices/')).toList();
}

class _Foodie extends AuthProvider {
  @override
  AuthStatus get status => AuthStatus.authenticated;
  @override
  UserModel? get user => UserModel.fromJson(const {
        'id': 'ana', 'email': 'ana@example.test', 'username': 'ana', 'role': 'foodie',
      });
}

Future<void> _settle() => pumpEventQueue(times: 200);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Firebase firebase;
  late _Server server;
  late PushService push;
  final storage = TokenStorage();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await storage.clear();
    firebase = _Firebase();
    server = _Server();
    push = PushService(gateway: firebase, dio: server.dio);
  });

  AuthProvider session({bool isWeb = false}) {
    final auth = AuthProvider(
        authService: AuthService(dio: server.dio, isWeb: isWeb), push: push);
    addTearDown(auth.dispose);
    return auth;
  }

  test('registra al foodie al entrar y otra vez al abrir con la sesión guardada', () async {
    expect(await session().login('ana@example.test', 'clave'), isTrue);
    await _settle();
    expect(push.state.value, PushState.active);
    expect(server.owners.keys.single, matches(RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));

    await session().bootstrap();
    await _settle();
    expect(server.tokens, ['token-1', 'token-1']);
    expect(server.owners, hasLength(1));
  });

  test('vuelve a registrar solo cuando Firebase cambia el token', () async {
    await session().login('ana@example.test', 'clave');
    await _settle();
    firebase.renewals.add(null);
    await _settle();
    expect(server.tokens, ['token-1']);
    firebase.current = 'token-2';
    firebase.renewals.add(null);
    await _settle();
    expect(server.tokens, ['token-1', 'token-2']);
  });

  test('sin Firebase configurado la app entra y sale igual', () async {
    firebase.configured = false;
    final auth = session();
    expect(await auth.login('ana@example.test', 'clave'), isTrue);
    await _settle();
    expect(push.state.value, PushState.startFailed);
    await auth.logout();
    expect(auth.status, AuthStatus.unauthenticated);
    expect(firebase.asked, 0);
    expect(server.devices, isEmpty);
  });

  test('si Firebase falla lo registra sin el mensaje y el siguiente intento lo inicia', () async {
    final logs = <String?>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message);
    addTearDown(() => debugPrint = original);
    firebase.configured = false;
    await push.watch();
    await session().login('ana@example.test', 'clave');
    await _settle();
    expect(push.state.value, PushState.startFailed);
    expect(logs.first, 'Push: Firebase no inició. StateError, código channel-error');
    expect(logs.join(), isNot(contains('google-services')));

    firebase.configured = true;
    final before = firebase.starts;
    await push.activate();
    await push.activate();
    expect(firebase.starts, before + 1);
    expect(push.state.value, PushState.active);
    // Los avisos tocados se escuchan una sola vez, también tras el reintento.
    firebase.taps.add(null);
    await _settle();
    expect(push.opened.value, isTrue);
  });

  test('con el permiso negado la app sigue y no registra el teléfono', () async {
    firebase.allowed = false;
    final auth = session();
    expect(await auth.login('ana@example.test', 'clave'), isTrue);
    await _settle();
    expect(push.state.value, PushState.denied);
    expect(server.devices, isEmpty);
    firebase.allowed = true;
    await push.activate();
    expect(push.state.value, PushState.active);
  });

  test('al salir da de baja el teléfono antes de revocar y la otra cuenta usa otro UUID', () async {
    final auth = session();
    await auth.login('ana@example.test', 'clave');
    await _settle();
    final first = server.owners.keys.single;
    await auth.logout();
    expect(server.calls.sublist(server.calls.length - 2),
        ['DELETE /inbox/devices/$first', 'POST /auth/logout']);

    await auth.login('beto@example.test', 'clave');
    await _settle();
    expect(server.owners, hasLength(2));
    expect(server.owners[first], 'ana');
    expect(server.owners.values.last, 'beto');
    expect(push.state.value, PushState.active);
  });

  test('una sesión vencida también olvida el UUID', () async {
    final auth = session();
    await auth.login('ana@example.test', 'clave');
    await _settle();
    auth.forceLogout();
    await _settle();
    await auth.login('beto@example.test', 'clave');
    await _settle();
    expect(server.owners, hasLength(2));
    expect(server.devices, hasLength(2));
  });

  test('ante un 409 renueva UUID y token una sola vez', () async {
    const taken = '11111111-1111-4111-8111-111111111111';
    SharedPreferences.setMockInitialValues({'push_installation': taken});
    server.owners[taken] = 'ana';
    await session().login('beto@example.test', 'clave');
    await _settle();
    expect(server.devices, hasLength(2));
    expect(server.owners.values, ['ana', 'beto']);
    expect(server.tokens, ['token-nuevo-1']);
    expect(push.state.value, PushState.active);

    server.calls.clear();
    server.deviceStatus = 409;
    await push.activate();
    expect(server.devices, hasLength(2));
    expect(push.state.value, PushState.failed);
  });

  for (final status in [401, 503]) {
    test('un error $status de push no impide entrar ni salir', () async {
      server.deviceStatus = status;
      final auth = session();
      expect(await auth.login('ana@example.test', 'clave'), isTrue);
      await _settle();
      expect(push.state.value, PushState.failed);
      expect(auth.status, AuthStatus.authenticated);
      expect(await storage.getToken(), 'sesion-ana');
      await auth.logout();
      expect(auth.status, AuthStatus.unauthenticated);
      expect(server.calls.last, 'POST /auth/logout');
      expect(await storage.getToken(), isNull);
    });
  }

  test('solo se activa para foodie', () async {
    server.role = 'restaurant_admin';
    expect(await session(isWeb: true).login('ana@example.test', 'clave'), isTrue);
    await _settle();
    expect(firebase.asked, 0);
    expect(server.devices, isEmpty);
  });

  test('la web no incluye Firebase y fuera de Android no hay push', () async {
    expect(PushService.instance.state.value, PushState.unsupported);
    await PushService.instance.activate();
    await PushService.instance.release();
    final users = Directory('lib').listSync(recursive: true).whereType<File>()
        .where((f) => f.path.endsWith('.dart') && f.readAsStringSync().contains('package:firebase_'))
        .map((f) => f.uri.pathSegments.last);
    expect(users, ['push_native.dart']);
    expect(File('lib/core/services/push_service.dart').readAsStringSync(),
        contains("if (dart.library.js_interop) 'push_web.dart'"));
  });

  group('aviso tocado', () {
    late PushService previous;
    setUp(() {
      previous = PushService.instance;
      PushService.instance = push;
    });
    tearDown(() => PushService.instance = previous);

    for (final launched in [true, false]) {
      testWidgets('con sesión abre la bandeja (${launched ? 'app cerrada' : 'segundo plano'})',
          (tester) async {
        final mock = InterceptorsWrapper(onRequest: (request, handler) => handler.resolve(
            Response(requestOptions: request, statusCode: 200, data: const [])));
        ApiService().dio.interceptors.add(mock);
        addTearDown(() => ApiService().dio.interceptors.remove(mock));
        firebase.launched = launched;
        final auth = _Foodie();
        addTearDown(auth.dispose);
        await push.watch();
        await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
            value: auth, child: const MaterialApp(home: RoleBasedShell())));
        if (!launched) {
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byType(NotificationCenterScreen), findsNothing);
          firebase.taps.add(null);
        }
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(NotificationCenterScreen), findsOneWidget);
        expect(push.opened.value, isFalse);
        await tester.pumpWidget(const SizedBox.shrink());
        LiveSync.stop();
        await tester.pump(const Duration(seconds: 40));
      });
    }

    testWidgets('sin sesión lleva al inicio de sesión', (tester) async {
      firebase.launched = true;
      await tester.pumpWidget(const SavorSyncApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(push.opened.value, isFalse);

      await tester.ensureVisible(find.text('Regístrate'));
      await tester.tap(find.text('Regístrate'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsNothing);
      firebase.taps.add(null);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    for (final android in [true, false]) {
      testWidgets(android
          ? 'si Firebase falla en Android, Comprobar vuelve a intentarlo'
          : 'solo la web y otros equipos dicen que no reciben avisos', (tester) async {
        final mock = InterceptorsWrapper(onRequest: (request, handler) => handler.resolve(
                Response(requestOptions: request, statusCode: 200, data: {
              'types': ['like'], 'channels': ['in_app', 'push'], 'preferences': [],
            })));
        ApiService().dio.interceptors.add(mock);
        addTearDown(() => ApiService().dio.interceptors.remove(mock));
        if (android) {
          await storage.saveToken('sesion-ana');
          firebase.configured = false;
          await push.watch();
        } else {
          PushService.instance = PushService();
        }
        await tester.pumpWidget(const MaterialApp(home: DeliveryPreferences()));
        await tester.pumpAndSettle();
        const failed = 'No se pudieron iniciar los avisos en este teléfono.';
        expect(find.text(failed), android ? findsOneWidget : findsNothing);
        expect(find.textContaining('Este equipo no los recibe'),
            android ? findsNothing : findsOneWidget);
        expect(find.text('Comprobar'), android ? findsOneWidget : findsNothing);
        if (!android) return;
        firebase.configured = true;
        await tester.runAsync(() async {
          await tester.tap(find.text('Comprobar'));
          await _settle();
        });
        await tester.pumpAndSettle();
        expect(find.text(failed), findsNothing);
        expect(push.state.value, PushState.active);
      });
    }

    testWidgets('las preferencias muestran el permiso real del teléfono', (tester) async {
      final mock = InterceptorsWrapper(onRequest: (request, handler) => handler.resolve(
              Response(requestOptions: request, statusCode: 200, data: {
            'types': ['like'], 'channels': ['in_app', 'push'],
            'preferences': [{'type': 'like', 'channel': 'push', 'enabled': 1}],
          })));
      ApiService().dio.interceptors.add(mock);
      addTearDown(() => ApiService().dio.interceptors.remove(mock));
      push.state.value = PushState.denied;
      await tester.pumpWidget(const MaterialApp(home: DeliveryPreferences()));
      await tester.pumpAndSettle();
      expect(find.textContaining('todavía no está disponible'), findsNothing);
      expect(find.textContaining('tiene bloqueadas las notificaciones'), findsOneWidget);
      await tester.tap(find.byType(ExpansionTile));
      await tester.pumpAndSettle();
      expect(find.text('Bloqueado en este teléfono'), findsOneWidget);
      push.state.value = PushState.active;
      await tester.pump();
      expect(find.textContaining('Este teléfono está registrado para recibir avisos push'), findsOneWidget);
    });
  });
}
