import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:savorsync/core/services/api_service.dart';
import 'package:savorsync/core/services/auth_service.dart';
import 'package:savorsync/core/services/live_sync.dart';
import 'package:savorsync/core/utils/business_labels.dart';
import 'package:savorsync/core/utils/restaurant_format.dart';
import 'package:savorsync/core/utils/token_storage.dart';
import 'package:savorsync/main.dart';
import 'package:savorsync/models/comment_model.dart';
import 'package:savorsync/models/post_model.dart';
import 'package:savorsync/models/reservation_model.dart';
import 'package:savorsync/models/restaurant_model.dart';
import 'package:savorsync/models/user_model.dart';
import 'package:savorsync/providers/auth_provider.dart';
import 'package:savorsync/screens/admin/hours_dialog.dart';
import 'package:savorsync/screens/admin/menu_management_screen.dart';
import 'package:savorsync/screens/admin/restaurant_profile_screen.dart';
import 'package:savorsync/screens/admin/restaurant_reservations_screen.dart';
import 'package:savorsync/screens/auth/forgot_password_screen.dart';
import 'package:savorsync/screens/auth/login_screen.dart';
import 'package:savorsync/screens/map/restaurant_map_screen.dart';
import 'package:savorsync/screens/restaurants/create_reservation_modal.dart';
import 'package:savorsync/screens/restaurants/reservation_ticket_modal.dart';
import 'package:savorsync/screens/restaurants/restaurant_detail_screen.dart';
import 'package:savorsync/screens/search/search_screen.dart';
import 'package:savorsync/screens/splash/splash_screen.dart';
import 'package:savorsync/widgets/comments_modal.dart';
import 'package:savorsync/widgets/post_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Session extends AuthProvider {
  _Session([this.role = 'foodie']);
  final String role;
  @override
  UserModel? get user => UserModel.fromJson({
        'id': 'cuenta', 'email': 'a@example.test', 'username': 'a', 'role': role,
      });
}

Map<String, dynamic> _venue(Map<String, dynamic> extra) => {
      'id': 'uno', 'name': 'Local', 'address': 'Calle 1', 'category': 'Café',
      'ownerId': 'cuenta', 'status': 'activo', 'latitude': 4.6, 'longitude': -74.0,
      ...extra,
    };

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

void _channel(String name, Future<Object?>? Function(MethodCall) answer) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final channel = MethodChannel(name);
  messenger.setMockMethodCallHandler(channel, answer);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

/// Deja terminar las respuestas pendientes sin adelantar el reloj de forma apreciable.
Future<void> flush(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 1));
  }
}

Future<void> _open(WidgetTester tester, Widget child,
    {Brightness mode = Brightness.light,
    String role = 'foodie',
    Size size = const Size(420, 1100)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>(
      create: (_) => _Session(role),
      child: MaterialApp(theme: savorSyncTheme(mode), home: child)));
  await tester.pumpAndSettle();
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

/// Fondo opaco más cercano por detrás de un texto.
Color _behind(Element text) {
  final layers = <Color>[];
  text.visitAncestorElements((element) {
    final widget = element.widget;
    final color = switch (widget) {
      DecoratedBox(decoration: BoxDecoration(:final color)) => color,
      DecoratedBox(decoration: ShapeDecoration(:final color)) => color,
      ColoredBox(:final color) => color,
      PhysicalModel(:final color) => color,
      PhysicalShape(:final color) => color,
      _ => null,
    };
    if (color != null && color.a > 0) layers.add(color);
    return color == null || color.a < 1;
  });
  return layers.reversed.reduce((below, above) => Color.alphaBlend(above, below));
}

/// Todo texto visible debe distinguirse de su fondo.
void _expectReadable(WidgetTester tester, {Set<String> except = const {}}) {
  var checked = 0;
  for (final element in find.byType(RichText).evaluate()) {
    final render = element.renderObject! as RenderParagraph;
    final span = render.text as TextSpan;
    final text = span.toPlainText().trim();
    final color = span.style?.color;
    if (text.isEmpty || color == null || color.a < 0.5 || except.contains(text)) continue;
    if (text.runes.every((r) => r >= 0xE000)) continue; // Icono.
    final behind = _behind(element);
    checked++;
    expect(_contrast(Color.alphaBlend(color, behind), behind), greaterThan(3),
        reason: '"$text": $color sobre $behind');
  }
  expect(checked, greaterThan(2));
}

PostModel _post([Map<String, dynamic> extra = const {}]) => PostModel.fromJson({
      'id': 'p', 'userId': 'cuenta', 'username': 'ana', 'fullName': 'Ana Ruiz',
      'restaurantName': 'Local', 'content': 'Muy rico todo', 'rating': 4,
      'likesCount': 2, 'commentsCount': 1, 'createdAt': '2026-12-28T20:00:00',
      ...extra,
    });

ReservationModel _booking(Map<String, dynamic> extra) => ReservationModel.fromJson({
      'id': 'r', 'restaurantId': 'uno', 'restaurantName': 'Local',
      'clienteId': 'cuenta', 'clienteNombre': 'María Fernanda Rodríguez Castellanos',
      'numPersonas': 1, 'fechaReserva': '2099-12-29', 'horaReserva': '13:00:00',
      'estado': 'confirmada', 'createdAt': '2026-12-28T20:00:00', ...extra,
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // Sin red no hay fuentes de Google; con Roboto los anchos son realistas.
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

  group('17 · Fechas del servidor', () {
    test('Sin zona es UTC y se muestra en Bogotá sin restar dos veces', () {
      final post = _post();
      expect(post.createdAt, DateTime.utc(2026, 12, 28, 20));
      expect(businessTime(post.createdAt), '28/12/2026 · 15:00');
      for (final same in ['2026-12-28T20:00:00Z', '2026-12-28T15:00:00-05:00']) {
        expect(_post({'createdAt': same}).createdAt, post.createdAt);
      }
      expect(CommentModel.fromJson({'createdAt': '2026-12-28T03:30:00.123456'}).createdAt,
          DateTime.utc(2026, 12, 28, 3, 30, 0, 123, 456));
      expect(_booking({}).createdAt, DateTime.utc(2026, 12, 28, 20));
      expect(serverDate('nada'), isNull);
    });

    test('Editar dura exactamente 24 horas, como en el servidor', () {
      final post = _post();
      final limit = DateTime.utc(2026, 12, 29, 20);
      expect(post.editableAt(limit.subtract(const Duration(microseconds: 1))), isTrue);
      expect(post.editableAt(limit), isFalse);
      expect(_post({'status': 'borrador'}).editableAt(limit), isTrue);
      expect(_post({'status': 'en_revision'}).editableAt(post.createdAt), isFalse);
    });
  });

  group('Textos y formatos', () {
    test('3 · Precios iguales en todas partes', () {
      expect(priceLabel(15000), r'$15.000');
      expect(priceLabel('10000.00'), r'$10.000');
      expect(priceLabel(1050.5), r'$1.050,50');
      expect(priceLabel(null), 'Precio por confirmar');
      expect([for (final t in ['15000', '15.000', r'$ 15.000', '15.000,50', '15000.5', '1500,5']) parsePrice(t)],
          [15000, 15000, 15000, 15000.5, 15000.5, 1500.5]);
      for (final bad in ['', 'abc', '-1', '1.2.3', '1e9', '100000000']) {
        expect(parsePrice(bad), isNull, reason: bad);
      }
    });

    test('15 y 11 · Historial de carta y singulares', () {
      expect(historyTime('2026-12-29T01:11:00.000+00:00'), '28/12/2026, 8:11 p. m.');
      expect(historyTime('2026-12-29T01:11:00'), '28/12/2026, 8:11 p. m.');
      expect([for (final o in ['alta', 'cambio', 'baja']) menuChange(o)],
          ['Plato agregado', 'Plato modificado', 'Plato eliminado']);
      expect(people(1), '1 persona');
      expect(people(2), '2 personas');
      expect(count(1, 'reservado', 'reservados'), '1 reservado');
    });

    test('16 · Borrador para reseñas y Devuelto solo para locales', () {
      expect(businessLabel('borrador'), 'Borrador');
      expect(venueLabel('borrador'), 'Devuelto');
      expect(venueLabel('activo'), 'Activo');
    });

    test('1 · Sin nombre, el cliente es Foodie', () {
      expect(ReservationModel.fromJson({}).clienteNombre, 'Foodie');
    });
  });

  group('14 · Horarios legibles', () {
    test('De lunes a domingo y luego las fechas especiales', () {
      expect(
          scheduleLabels([
            {'dia': '2026-12-31', 'hora_apertura': null, 'hora_cierre': null, 'cerrado': 1},
            {'dia': 'Día 0', 'hora_apertura': null, 'hora_cierre': null, 'cerrado': true},
            {'dia': 'Día 6', 'hora_apertura': '12:00:00', 'hora_cierre': '23:30:00', 'cerrado': 0},
            {'dia': 'Día 1', 'hora_apertura': '08:00:00', 'hora_cierre': '20:00:00', 'cerrado': false},
          ]),
          [
            'Lunes · 8:00 a. m. – 8:00 p. m.',
            'Sábado · 12:00 p. m. – 11:30 p. m.',
            'Domingo · Cerrado',
            '31/12/2026 · Cerrado',
          ]);
      expect(scheduleLabels(const []), isEmpty);
    });
  });

  group('13 · Horarios del dueño', () {
    test('El mensaje dice qué corregir', () {
      String? issue({bool special = false, Set<int> days = const {1}, DateTime? date,
              bool closed = false, TimeOfDay? opens, TimeOfDay? closes}) =>
          hoursIssue(special: special, days: days, date: date, closed: closed, opens: opens, closes: closes);
      const eight = TimeOfDay(hour: 8, minute: 0), nine = TimeOfDay(hour: 9, minute: 0);
      expect(issue(days: {}), contains('al menos un día'));
      expect(issue(special: true), contains('fecha'));
      expect(issue(), contains('apertura'));
      expect(issue(opens: eight), contains('cierre'));
      expect(issue(opens: nine, closes: eight), contains('posterior'));
      expect(issue(opens: eight, closes: eight), contains('posterior'));
      expect(issue(opens: eight, closes: nine), isNull);
      expect(issue(closed: true), isNull);
    });

    testWidgets('Guarda cada día marcado y, si falla, conserva los que faltan', (tester) async {
      final saved = <Map<String, dynamic>>[];
      var failSunday = true;
      await _open(tester, Builder(builder: (context) => Scaffold(body: TextButton(
          onPressed: () => showDialog<bool>(context: context, builder: (_) => HoursDialog(
              special: false,
              save: (body) async {
                if (body['day'] == 0 && failSunday) throw StateError('sin red');
                saved.add(body);
              })),
          child: const Text('Abrir')))));
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pump();
      expect(find.text('Marca al menos un día.'), findsOneWidget);

      for (final day in ['Domingo', 'Lunes', 'Miércoles']) {
        await tester.tap(find.text(day));
      }
      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(find.textContaining('Abre'), findsNothing);
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect([for (final s in saved) s['day']], [1, 3]);
      expect(saved.first, {'day': 1, 'opens': null, 'closes': null, 'closed': true});
      expect(find.textContaining('siguen marcados'), findsOneWidget);

      failSunday = false;
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect([for (final s in saved) s['day']], [1, 3, 0]);
      expect(find.byType(HoursDialog), findsNothing);
    });

    testWidgets('Las horas del selector viajan como las espera el servidor', (tester) async {
      Map<String, dynamic>? body;
      await _open(tester, Scaffold(body: HoursDialog(special: false, save: (b) async => body = b)));
      await tester.tap(find.text('Viernes'));
      for (final label in ['Abre · elegir hora', 'Cierra · elegir hora']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        if (label.startsWith('Cierra')) {
          await tester.tap(find.text('PM'));
          await tester.pump();
        }
        await tester.tap(find.text('Seleccionar'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Abre · 8:00 a. m.'), findsOneWidget);
      expect(find.text('Cierra · 8:00 p. m.'), findsOneWidget);
      await tester.tap(find.text('Guardar'));
      await tester.pump();
      expect(body, {'day': 5, 'opens': '08:00:00', 'closes': '20:00:00', 'closed': false});
      await tester.pumpAndSettle();
    });

    testWidgets('Operación muestra horarios, calendario e historial legibles', (tester) async {
      _serve((r) => r.path == '/restaurants' ? [_venue({})] : {
            'offers': [], 'gallery': [], 'reviews': [], 'replies': [], 'replyHistory': [],
            'hours': [{'dia': 'Día 2', 'hora_apertura': '08:00:00', 'hora_cierre': '20:00:00', 'cerrado': false}],
            'calendar': [{'dia': '2026-12-29', 'hora': '13:00:00', 'estado': 'confirmada', 'reservas': 1, 'personas': 1}],
            'menu': [{'operacion': 'alta', 'nombre': 'Ajiaco', 'categoria': 'Platos Fuertes', 'precio': 10000.0,
              'disponible': true, 'fecha': '2026-12-29T01:11:00.000+00:00'}],
          });
      await _open(tester, const RestaurantProfileScreen(), role: 'restaurant_admin');
      for (final title in ['Horarios y excepciones', 'Calendario · ocupación por horario', 'Historial de carta']) {
        await tester.ensureVisible(find.text(title));
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
      }
      expect(find.text('Martes · 8:00 a. m. – 8:00 p. m.'), findsOneWidget);
      expect(find.text('29 dic 2026 · 1:00 p. m. · Confirmada'), findsOneWidget);
      expect(find.text('1 reserva · 1 persona'), findsOneWidget);
      expect(find.text(r'Plato agregado · Ajiaco · $10.000'), findsOneWidget);
      expect(find.textContaining('28/12/2026, 8:11 p. m.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('27 · Inicio sin conexión', () {
    late List<Completer<Map<String, dynamic>>> attempts;
    late AuthProvider auth;

    Future<void> start(WidgetTester tester) async {
      attempts = [];
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
      dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) async {
        if (request.path != '/auth/me') {
          return handler.resolve(Response(requestOptions: request, statusCode: 200, data: <Object>[]));
        }
        final attempt = Completer<Map<String, dynamic>>();
        attempts.add(attempt);
        try {
          handler.resolve(Response(requestOptions: request, statusCode: 200, data: await attempt.future));
        } catch (_) {
          handler.reject(DioException.connectionError(requestOptions: request, reason: 'sin red'));
        }
      }));
      await TokenStorage().saveToken('guardada');
      auth = AuthProvider(authService: AuthService(dio: dio));
      addTearDown(auth.dispose);
      await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
          value: auth, child: const MaterialApp(home: SplashScreen())));
      unawaited(auth.bootstrap());
      await tester.pump(const Duration(seconds: 2));
      expect(attempts, hasLength(1));
    }

    Future<void> fail(WidgetTester tester) async {
      attempts.last.completeError('sin red');
      await flush(tester);
    }

    testWidgets('Reintenta cada 5 segundos, de uno en uno, sin parpadear ni cerrar la sesión', (tester) async {
      await start(tester);
      await fail(tester);
      final notice = find.textContaining('Sin conexión');
      expect(notice, findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 4900));
      expect(attempts, hasLength(1));
      await tester.pump(const Duration(milliseconds: 200));
      expect(attempts, hasLength(2));

      // Mientras responde: el aviso sigue, y ni el botón ni volver a la app abren otro intento.
      expect(notice, findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 20));
      expect(attempts, hasLength(2));
      expect(notice, findsOneWidget);

      await fail(tester);
      // Al volver a la app no espera los cinco segundos.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await flush(tester);
      expect(attempts, hasLength(3));
      expect(find.byType(LoginScreen), findsNothing);
      expect(await TokenStorage().getToken(), 'guardada');

      _serve((_) => <Object>[]);
      attempts.last.complete({'id': 'cuenta', 'email': 'a@example.test', 'username': 'a', 'role': 'foodie', 'emailVerified': true});
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(auth.status, AuthStatus.authenticated);
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(LoginScreen), findsNothing);
      await tester.pump(const Duration(seconds: 20));
      expect(attempts, hasLength(3));
      LiveSync.stop();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 1));
    });

    testWidgets('Al salir de la pantalla el temporizador queda cancelado', (tester) async {
      await start(tester);
      await fail(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 30));
      expect(attempts, hasLength(1));
    });
  });

  for (final mode in Brightness.values) {
    group('24 · Lectura en modo ${mode == Brightness.dark ? 'oscuro' : 'claro'}', () {
      final card = mode == Brightness.dark ? const Color(0xFF1E1E1E) : Colors.white;
      Color? background(WidgetTester tester, Finder container) =>
          (tester.widget<Container>(container.first).decoration! as BoxDecoration).color;
      Finder inside<T extends Widget>() =>
          find.descendant(of: find.byType(T), matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration && (w.decoration! as BoxDecoration).color != null));

      testWidgets('Tarjeta de reseña', (tester) async {
        await _open(tester, Scaffold(body: SingleChildScrollView(child: PostCard(post: _post()))), mode: mode);
        expect(background(tester, inside<PostCard>()), card);
        // El nombre del local va sobre la foto, con su propio degradado.
        _expectReadable(tester, except: {'Local'});
        final icon = tester.widget<Icon>(find.byIcon(Icons.mode_comment_outlined));
        expect(_contrast(icon.color!, card), greaterThan(4.5));
      });

      testWidgets('Comentarios', (tester) async {
        _serve((_) => [{'id': 'c', 'authorId': 'otra', 'authorName': 'luis', 'content': 'Qué buena pinta'}]);
        await _open(tester, const Scaffold(body: CommentsModal(postId: 'p')), mode: mode);
        expect(find.text('Qué buena pinta'), findsOneWidget);
        expect(background(tester, inside<CommentsModal>()), card);
        _expectReadable(tester);
      });

      testWidgets('Solicitud de reserva', (tester) async {
        await _open(tester, Scaffold(body: CreateReservationModal(restaurant: RestaurantModel.fromJson(_venue({})))), mode: mode);
        expect(background(tester, inside<CreateReservationModal>()), card);
        _expectReadable(tester);
        await tester.tap(find.byIcon(Icons.remove_circle_outline_rounded));
        await tester.pump();
        expect(find.text('1 persona'), findsOneWidget);
      });

      testWidgets('Mapa, con crédito y sin rotación', (tester) async {
        _serve((_) => [_venue({'latitude': 4.6533, 'longitude': -74.0621})]);
        await _open(tester, const RestaurantMapScreen(), mode: mode);
        await tester.tap(find.text('Local'));
        await tester.pumpAndSettle();
        expect(find.text('Calle 1'), findsOneWidget);
        // El botón azul de GPS conserva en claro su diseño actual.
        _expectReadable(tester, except: {if (mode == Brightness.light) ...['Obteniendo GPS…', 'Sin ubicación']});
        expect(find.text('© OpenStreetMap'), findsOneWidget);
        final options = tester.widget<FlutterMap>(find.byType(FlutterMap)).options;
        expect(InteractiveFlag.hasRotate(options.interactionOptions.flags), isFalse);
        expect(InteractiveFlag.hasPinchZoom(options.interactionOptions.flags), isTrue);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      });
    });
  }

  group('Detalle del restaurante', () {
    Object answer(RequestOptions r) => r.path.endsWith('/details')
        ? {'gallery': [], 'replies': [], 'hours': [
            {'dia': 'Día 0', 'hora_apertura': null, 'hora_cierre': null, 'cerrado': true},
            {'dia': 'Día 1', 'hora_apertura': '08:00:00', 'hora_cierre': '20:00:00', 'cerrado': false}]}
        : r.path.endsWith('/menu')
            ? [{'id': 'm', 'restaurantId': 'uno', 'name': 'Ajiaco', 'price': 15000, 'category': 'Platos Fuertes'}]
            : <Object>[];

    Widget detail(Map<String, dynamic> extra) =>
        RestaurantDetailScreen(restaurant: RestaurantModel.fromJson(_venue(extra)));

    testWidgets('25 · Llama al teléfono y, si no se puede, lo copia', (tester) async {
      _serve(answer);
      final opened = <Object?>[];
      var available = true;
      _channel('plugins.flutter.io/url_launcher', (call) async {
        opened.add((call.arguments as Map)['url']);
        return available;
      });
      String? copied;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
        return null;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await _open(tester, detail({'phone': '+57 601 300 0000'}));
      final phone = find.text('+57 601 300 0000');
      expect(tester.getTopLeft(phone).dy, greaterThan(tester.getBottomLeft(find.text('Calle 1')).dy));
      await tester.tap(phone);
      await tester.pump();
      expect(opened, ['tel:+576013000000']);
      expect(copied, isNull);
      available = false;
      await tester.tap(phone);
      await tester.pumpAndSettle();
      expect(copied, '+57 601 300 0000');
      expect(find.textContaining('Número copiado'), findsOneWidget);
    });

    testWidgets('25, 14 y 3 · Sin teléfono no hay línea; horarios y precio legibles', (tester) async {
      _serve(answer);
      await _open(tester, detail({'phone': '  '}));
      expect(find.byIcon(Icons.phone_rounded), findsNothing);
      expect(find.text(r'$15.000'), findsOneWidget);
      await tester.tap(find.text('Horarios y galería'));
      await tester.pumpAndSettle();
      final monday = find.text('Lunes · 8:00 a. m. – 8:00 p. m.');
      expect(tester.getTopLeft(monday).dy, lessThan(tester.getTopLeft(find.text('Domingo · Cerrado')).dy));
    });

    testWidgets('5 · El nombre largo cabe en dos líneas sin tocar los botones, también al bajar', (tester) async {
      _serve(answer);
      const name = 'La Gran Cocina Tradicional de Doña María';
      await _open(tester, detail({'name': name, 'description': 'Texto largo. ' * 60}), size: const Size(360, 700));
      void check() {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(name));
        expect(paragraph.didExceedMaxLines, isFalse, reason: '${paragraph.size}');
        final area = tester.getRect(find.text(name));
        for (final button in [find.byType(BackButton), find.byIcon(Icons.favorite_border_rounded), find.byIcon(Icons.flag_rounded)]) {
          expect(area.overlaps(tester.getRect(button)), isFalse, reason: '$area y ${tester.getRect(button)}');
        }
        expect(area.right, lessThanOrEqualTo(360));
        expect(area.top, greaterThanOrEqualTo(0));
      }
      check();
      await tester.drag(find.byType(NestedScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(FlexibleSpaceBar)).height, 56);
      check();
    });

    testWidgets('26 · El motivo del reporte no pasa bajo la flecha', (tester) async {
      _serve(answer);
      await _open(tester, detail({}), size: const Size(360, 760));
      await tester.tap(find.byTooltip('Reportar Restaurante'));
      await tester.pumpAndSettle();
      final reason = tester.getRect(find.text('Información Inexacta o Incompleta').first);
      final arrow = tester.getRect(find.byIcon(Icons.arrow_drop_down).first);
      expect(reason.right, lessThanOrEqualTo(arrow.left));
      final label = tester.renderObject<RenderParagraph>(find.text('Detalles del reporte'));
      expect(label.didExceedMaxLines, isFalse);
      expect(label.size.width, greaterThanOrEqualTo(label.getMaxIntrinsicWidth(double.infinity) - 0.1));
      expect(tester.takeException(), isNull);
    });
  });

  group('18 y 19 · Búsqueda', () {
    Map<String, Object?> place(double lat) => {
          'latitude': lat, 'longitude': -74.0, 'timestamp': 0, 'accuracy': 1.0, 'altitude': 0.0,
          'altitude_accuracy': 0.0, 'heading': 0.0, 'heading_accuracy': 0.0, 'speed': 0.0, 'speed_accuracy': 0.0,
        };

    Future<void> near(WidgetTester tester, Future<Object?> Function(MethodCall) gps) async {
      _channel('flutter.baseflow.com/geolocator', gps);
      _serve((_) => [_venue({'latitude': 4.61}), _venue({'id': 'dos', 'name': 'Lejano', 'latitude': 5.6})]);
      await _open(tester, const SearchScreen(asVisitor: true), size: const Size(700, 1100));
      await tester.tap(find.text('Distancia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5 km'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('Avisa que busca, usa la última ubicación si tarda y muestra los km', (tester) async {
      await near(tester, (call) => switch (call.method) {
            'isLocationServiceEnabled' => Future.value(true),
            'checkPermission' => Future.value(2),
            'getCurrentPosition' => Completer<Object?>().future,
            _ => Future.value(place(4.6)),
          });
      expect(find.text('Buscando tu ubicación…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('Buscando tu ubicación…'), findsNothing);
      expect(find.textContaining('última conocida'), findsOneWidget);
      expect(find.text('1,1 km'), findsOneWidget);
      expect(find.text('Lejano'), findsNothing);
      expect(find.text('Hasta 5 km'), findsOneWidget);
      await tester.ensureVisible(find.text('Limpiar filtros'));
      await tester.tap(find.text('Limpiar filtros'));
      await tester.pumpAndSettle();
      expect(find.text('Lejano'), findsOneWidget);
      expect(find.text('Limpiar filtros'), findsNothing);
    });

    for (final (reason, enabled, permission, expected) in [
      ('GPS apagado', false, 2, 'apagada'),
      ('permiso negado', true, 0, 'Sin permiso'),
      ('permiso bloqueado', true, 1, 'bloqueado'),
    ]) {
      testWidgets('Distingue $reason', (tester) async {
        await near(tester, (call) async => switch (call.method) {
              'isLocationServiceEnabled' => enabled,
              'checkPermission' || 'requestPermission' => permission,
              _ => throw StateError('no debe pedir la ubicación'),
            });
        await tester.pumpAndSettle();
        expect(find.textContaining(expected), findsOneWidget);
        expect(find.text('Lejano'), findsOneWidget);
      });
    }

    testWidgets('Demora sin ubicación anterior', (tester) async {
      await near(tester, (call) => switch (call.method) {
            'isLocationServiceEnabled' => Future.value(true),
            'checkPermission' => Future.value(2),
            'getCurrentPosition' => Completer<Object?>().future,
            _ => Future.value(null),
          });
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.textContaining('tardando demasiado'), findsOneWidget);
    });

    testWidgets('Estrellas sin filtro, filtro activo resaltado y texto de búsqueda', (tester) async {
      _serve((_) => [_venue({})]);
      await _open(tester, const SearchScreen(asVisitor: true), size: const Size(700, 1100));
      expect(find.text('Buscar por nombre, cocina o dirección'), findsOneWidget);
      expect(find.text('Limpiar filtros'), findsNothing);
      await tester.tap(find.text('Estrellas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 estrella o más'));
      await tester.pumpAndSettle();
      final chip = tester.widget<Chip>(find.widgetWithText(Chip, '1+ estrellas'));
      expect(chip.backgroundColor, isNotNull);
      expect(find.text('Limpiar filtros'), findsOneWidget);
    });
  });

  group('Dueño', () {
    testWidgets('4 · Categoría antigua, errores junto al campo y precio con puntos', (tester) async {
      final calls = _serve((r) => r.path == '/restaurants' ? [_venue({})] : r.method == 'GET'
          ? [{'id': 'm', 'restaurantId': 'uno', 'name': 'Ajiaco', 'price': 15000, 'category': 'Sopas de la casa'}] : {});
      await _open(tester, const MenuManagementScreen(), role: 'restaurant_admin');
      expect(find.text(r'$15.000'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.widgetWithText(DropdownButtonFormField<String>, 'Sopas de la casa'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Ajiaco'), '');
      await tester.enterText(find.widgetWithText(TextFormField, '15000'), 'caro');
      await tester.tap(find.text('Actualizar'));
      await tester.pumpAndSettle();
      expect(find.text('Escribe el nombre del plato.'), findsOneWidget);
      expect(find.text('Escribe solo el valor, por ejemplo 15000.'), findsOneWidget);
      expect(calls.where((r) => r.method == 'PUT'), isEmpty);

      await tester.enterText(find.widgetWithText(TextFormField, 'Nombre del plato'), 'Ajiaco');
      await tester.enterText(find.widgetWithText(TextFormField, 'caro'), '16.500');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      for (final c in ['Entradas', 'Platos Fuertes', 'Postres', 'Bebidas']) {
        expect(find.text(c), findsAtLeast(1));
      }
      await tester.tap(find.text('Postres').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Actualizar'));
      await tester.pumpAndSettle();
      final sent = calls.singleWhere((r) => r.method == 'PUT').data as Map;
      expect([sent['price'], sent['category']], [16500, 'Postres']);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('7 y 11 · Nombre completo en su línea y el ingreso una sola vez', (tester) async {
      _serve((r) => r.path == '/restaurants' ? [_venue({})] : [
            {'id': 'r', 'restaurantId': 'uno', 'restaurantName': 'Local', 'clienteId': 'c',
              'clienteNombre': 'María Fernanda Rodríguez Castellanos', 'numPersonas': 1, 'admitted': true,
              'fechaReserva': '2099-12-29', 'horaReserva': '13:00:00', 'estado': 'confirmada'}]);
      await _open(tester, const RestaurantReservationsScreen(restaurantId: 'uno'), role: 'restaurant_admin');
      final name = find.text('María Fernanda Rodríguez Castellanos');
      expect(tester.renderObject<RenderParagraph>(name).didExceedMaxLines, isFalse);
      expect(tester.getTopLeft(name).dy, greaterThan(tester.getBottomLeft(find.text('Local')).dy - 1));
      expect(find.text('1 persona'), findsOneWidget);
      expect(find.textContaining(RegExp('ingreso registrado', caseSensitive: false)), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  testWidgets('11 · El detalle dice Ingreso registrado una sola vez', (tester) async {
    _serve((_) => [{'id': 'r', 'clienteId': 'cuenta', 'clienteNombre': 'Ana', 'numPersonas': 1, 'admitted': true,
      'fechaReserva': '2099-12-29', 'horaReserva': '13:00:00', 'estado': 'confirmada'}]);
    await _open(tester, Scaffold(body: ReservationTicketModal(reservation: _booking({}))));
    expect(find.text('Ingreso registrado'), findsOneWidget);
    expect(find.text('Ana · 1 persona'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('20 · Contraseña actualizada en verde y los errores en rojo', (tester) async {
    _serve((_) => <String, dynamic>{});
    await _open(tester, Builder(builder: (context) => Scaffold(body: TextButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ForgotPasswordScreen())),
        child: const Text('Abrir')))));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    Color? shown() => tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor;
    await tester.tap(find.byType(ElevatedButton).first);
    await tester.pump();
    expect(shown(), const Color(0xFFD92D20));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'ana@example.test');
    await tester.tap(find.byType(ElevatedButton).first);
    await flush(tester);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '123456');
    await tester.enterText(fields.at(1), 'una-clave-larga');
    final save = find.byType(ElevatedButton).last;
    await tester.ensureVisible(save);
    await tester.tap(save);
    await flush(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Contraseña actualizada'), findsOneWidget);
    // FIX-05: verde más oscuro para que se lea el texto blanco.
    expect(shown(), const Color(0xFF087443));
    await tester.pump(const Duration(seconds: 90));
    await tester.pumpAndSettle();
  });
}
