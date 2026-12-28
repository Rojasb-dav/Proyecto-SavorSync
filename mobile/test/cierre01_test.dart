import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:savorsync/core/services/api_service.dart';
import 'package:savorsync/core/services/live_sync.dart';
import 'package:savorsync/core/utils/attempt.dart';
import 'package:savorsync/core/utils/image_url.dart';
import 'package:savorsync/core/utils/sample_hint.dart';
import 'package:savorsync/core/utils/token_storage.dart';
import 'package:savorsync/core/utils/venue_selection.dart';
import 'package:savorsync/core/utils/venue_status.dart';
import 'package:savorsync/models/menu_item_model.dart';
import 'package:savorsync/models/restaurant_model.dart';
import 'package:savorsync/models/user_model.dart';
import 'package:savorsync/providers/auth_provider.dart';
import 'package:savorsync/screens/admin/analytics_dashboard.dart';
import 'package:savorsync/screens/admin/legal_documents.dart';
import 'package:savorsync/screens/admin/menu_management_screen.dart';
import 'package:savorsync/screens/admin/restaurant_admin_dashboard.dart';
import 'package:savorsync/screens/admin/restaurant_approvals_screen.dart';
import 'package:savorsync/screens/admin/restaurant_profile_screen.dart';
import 'package:savorsync/screens/posts/create_post_screen.dart';
import 'package:savorsync/screens/restaurants/restaurant_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Session extends AuthProvider {
  _Session(this.role);
  final String role;
  @override
  UserModel? get user => UserModel.fromJson(
      {'id': 'cuenta', 'email': 'a@example.test', 'username': 'a', 'role': role});
}

Map<String, dynamic> _venue(String id, [String status = 'activo']) => {
      'id': id, 'name': 'Local $id', 'address': 'Calle', 'category': 'Café',
      'ownerId': 'cuenta', 'status': status, 'latitude': 4.6, 'longitude': -74.0,
    };

Map<String, dynamic> _analytics({List dishes = const [], Map? sample}) => {
      'current': {'visitas': 0}, 'previous': {'visitas': 0}, 'peers': {},
      'audience': [], 'trend': [], 'schedule': [], 'bookings': [], 'files': [],
      'dishes': dishes,
      'sample': sample ?? {'people': 0, 'peopleNeeded': 5, 'owners': 0, 'ownersNeeded': 3},
    };

/// Servidor sintético en memoria. Ninguna prueba sale a la red.
class _Server {
  _Server(this.answer);
  final FutureOr<Object?> Function(RequestOptions) answer;
  final calls = <RequestOptions>[];
  Iterable<String> get writes => calls
      .where((r) => r.method != 'GET')
      .map((r) => '${r.method} ${r.path}');

  void start(WidgetTester tester) {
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
    tester.view.physicalSize = const Size(1400, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
}

Future<void> _open(WidgetTester tester, Widget screen,
    {String role = 'restaurant_admin'}) async {
  await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>(
      key: UniqueKey(),
      create: (_) => _Session(role),
      child: MaterialApp(home: Scaffold(body: screen))));
  await _settle(tester, screen);
}

/// El mapa del panel reintenta sus teselas y nunca queda en reposo sin red.
Future<void> _settle(WidgetTester tester, Widget screen) async {
  if (screen is! RestaurantAdminDashboard) {
    await tester.pumpAndSettle();
    return;
  }
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Object? _owner(RequestOptions r) {
  if (r.path == '/restaurants') return [_venue('uno'), _venue('dos')];
  if (r.path.endsWith('/menu')) {
    final id = r.path.split('/')[2];
    return [
      {'id': 'plato-$id', 'restaurantId': id, 'name': 'Plato $id', 'price': 1}
    ];
  }
  if (r.path.endsWith('/legal')) return {};
  if (r.path.endsWith('/analytics')) return _analytics();
  return {'offers': [], 'hours': [], 'gallery': [], 'reviews': [], 'replies': [],
    'replyHistory': [], 'calendar': [], 'menu': []};
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TokenStorage().clear();
  });

  group('UX-102', () {
    testWidgets('Cada estado muestra su propio texto', (tester) async {
      const labels = {
        null: 'Sin registrar',
        'activo': 'Aprobado y activo',
        'pendiente': 'Pendiente de aprobación',
        'borrador': 'Borrador / devuelto',
        'suspendido': 'Suspendido',
      };
      for (final entry in labels.entries) {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: VenueStatusCard(name: 'Local', status: entry.key))));
        for (final label in labels.values) {
          expect(find.text(label),
              label == entry.value ? findsOneWidget : findsNothing);
        }
      }
    });

    testWidgets('El panel usa el estado que envía el servidor', (tester) async {
      _Server((r) => r.path == '/restaurants'
          ? [_venue('uno', 'suspendido')]
          : _owner(r)).start(tester);
      await _open(tester, const RestaurantAdminDashboard());
      expect(find.text('Suspendido'), findsOneWidget);
      expect(find.text('Pendiente de aprobación'), findsNothing);
    });
  });

  group('UX-106', () {
    test('La selección es por cuenta y se valida contra sus locales', () async {
      await VenueSelection.save('ana', 'dos');
      expect(await VenueSelection.resolve('ana', ['uno', 'dos']), 'dos');
      expect(await VenueSelection.resolve('ana', ['uno', 'dos'], current: 'uno'), 'uno');
      expect(await VenueSelection.resolve('luis', ['uno', 'dos']), 'uno');
      expect(await VenueSelection.resolve('ana', ['tres']), 'tres');
      expect(await VenueSelection.resolve('ana', const []), isNull);
    });

    testWidgets('Se conserva entre menú, analítica, operación y panel',
        (tester) async {
      final server = _Server(_owner)..start(tester);
      await _open(tester, const MenuManagementScreen());
      expect(find.text('Plato uno'), findsOneWidget);
      await tester.tap(find.text('Menú · Local uno'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Menú · Local dos').last);
      await tester.pumpAndSettle();
      expect(find.text('Plato dos'), findsOneWidget);

      await _open(tester, const AnalyticsDashboard());
      expect(server.calls.last.path, '/business/dos/analytics');
      await _open(tester, const RestaurantProfileScreen());
      expect(server.calls.last.path, '/business/dos');
      await _open(tester, const RestaurantAdminDashboard());
      expect(find.widgetWithText(TextFormField, 'Local dos'), findsOneWidget);

      final save = find.text('Guardar Información del Local');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await _settle(tester, const RestaurantAdminDashboard());
      expect(server.writes, ['PUT /restaurants/dos']);
    });

    testWidgets('Un formulario abierto guarda en su local aunque la lista cambie',
        (tester) async {
      var rows = [_venue('uno'), _venue('dos')];
      final server = _Server((r) => r.path == '/restaurants' ? rows : _owner(r))
        ..start(tester);
      await _open(tester, const MenuManagementScreen());
      await tester.tap(find.text('Agregar Plato'));
      await tester.pumpAndSettle();
      rows = [_venue('dos')];
      LiveSync.refresh();
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Nombre del plato'), 'Arepa');
      await tester.enterText(find.widgetWithText(TextField, 'Precio (\$)'), '5000');
      await tester.tap(find.text('Guardar Plato'));
      await tester.pumpAndSettle();
      expect(server.writes, ['POST /restaurants/uno/menu']);
    });
  });

  group('B-DUP', () {
    test('El mismo contenido conserva el UUID y uno distinto lo cambia', () {
      final attempt = Attempt();
      final first = attempt.idFor(['a', 4]);
      expect(first, matches(RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      expect(attempt.idFor(['a', 4]), first);
      expect(attempt.idFor(['b', 4]), isNot(first));
      expect(newUuid(), isNot(newUuid()));
    });

    testWidgets('Reintentar tras un corte envía el mismo UUID', (tester) async {
      var fail = true;
      final server = _Server((r) {
        if (r.path == '/restaurants') return [_venue('uno')];
        if (fail) throw DioException.connectionTimeout(
            timeout: Duration.zero, requestOptions: r);
        return {'id': r.data['id']};
      })..start(tester);
      await _open(tester, const CreatePostScreen(), role: 'foodie');
      await tester.enterText(find.byType(TextFormField).last, 'Buen café');
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Vista previa'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Publicar'));
        await tester.pumpAndSettle();
        fail = false;
      }
      final ids = server.calls.where((r) => r.path == '/posts').map((r) => r.data['id']).toList();
      expect(ids, hasLength(2));
      expect(ids.first, isNotEmpty);
      expect(ids.toSet(), hasLength(1));
    });
  });

  group('Documentación legal', () {
    test('NIT con o sin puntos y dígito de verificación', () {
      for (final ok in ['900123456-7', '900.123.456-7', '900123456']) {
        expect(nitError(ok), isNull);
      }
      for (final bad in [null, '', 'ABC', '123', '900123456-77']) {
        expect(nitError(bad), isNotNull);
      }
    });

    testWidgets('No se envía incompleta y se bloquea una vez aprobada',
        (tester) async {
      var saved = <String, dynamic>{};
      final server = _Server((r) => saved)..start(tester);
      await _open(tester, LegalDocuments(venue: 'uno', status: 'pendiente'));
      await tester.tap(find.text('Guardar documentación'));
      await tester.pumpAndSettle();
      expect(find.text('Escribe la razón social'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'Sabores SAS');
      await tester.enterText(find.byType(TextFormField).last, '900123456-7');
      await tester.tap(find.text('Guardar documentación'));
      await tester.pumpAndSettle();
      expect(find.text('Adjunta la imagen del documento.'), findsOneWidget);
      expect(server.writes, isEmpty);
      saved = {'businessName': 'Sabores SAS', 'taxId': '900123456-7', 'documentUrl': 'https://example.test/d.png'};
      await _open(tester, LegalDocuments(venue: 'uno', status: 'activo'));
      expect(find.text('Guardar documentación'), findsNothing);
      expect(find.text('Sabores SAS'), findsOneWidget);
    });

    testWidgets('Sin documentos no se puede aprobar', (tester) async {
      Map<String, dynamic> row(String id, String? doc) => {
            'id': id, 'nombre': 'Local $id', 'estado': 'pendiente', 'categoria': 'Café',
            'username': 'a', 'razon_social': 'Sabores SAS', 'nit': '900123456-7', 'documento_url': doc,
          };
      _Server((_) => {'venues': [row('uno', null), row('dos', 'https://example.test/d.png')], 'history': []})
          .start(tester);
      await _open(tester, const RestaurantApprovalsScreen(), role: 'moderador');
      for (final (id, enabled) in [('uno', false), ('dos', true)]) {
        await tester.tap(find.text('Local $id'));
        await tester.pumpAndSettle();
        final button = tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Aprobar local'));
        expect(button.onPressed != null, enabled);
        await tester.tap(find.text('Local $id'));
        await tester.pumpAndSettle();
      }
    });
  });

  group('Platos e indicadores', () {
    for (final (role, visitor, expected) in [('foodie', false, 1), ('foodie', true, 0), ('restaurant_admin', false, 0)]) {
      testWidgets('Abrir un plato como $role${visitor ? ' visitante' : ''} registra $expected', (tester) async {
        final server = _Server((r) {
          if (r.path.endsWith('/menu')) return [const MenuItemModel(id: 'p', name: 'Ajiaco', description: 'Con pollo', price: 20000, category: 'Sopas').toJson()];
          if (r.path.endsWith('/details')) return {'hours': [], 'gallery': [], 'replies': []};
          return <Object>[];
        })..start(tester);
        await _open(tester, RestaurantDetailScreen(restaurant: RestaurantModel.fromJson(_venue('uno')), asVisitor: visitor), role: role);
        await tester.tap(find.text('Ajiaco'));
        await tester.pumpAndSettle();
        expect(find.text('Cerrar'), findsOneWidget);
        expect(server.writes.where((w) => w == 'POST /restaurants/uno/menu/p/view'), hasLength(expected));
      });
    }

    testWidgets('La analítica muestra los platos y explica lo que falta', (tester) async {
      _Server((r) => r.path == '/restaurants' ? [_venue('uno')] : _analytics(
          dishes: [{'nombre': 'Ajiaco', 'categoria': 'Sopas', 'aperturas': 3}],
          sample: {'people': 4, 'peopleNeeded': 5, 'owners': 1, 'ownersNeeded': 3})).start(tester);
      await _open(tester, const AnalyticsDashboard());
      expect(find.text('Ajiaco'), findsOneWidget);
      expect(find.text('3 aperturas'), findsOneWidget);
      expect(find.textContaining('Falta 1 persona'), findsOneWidget);
      expect(find.textContaining('Faltan 2 propietarios'), findsOneWidget);
    });

    test('Los avisos no cambian los umbrales', () {
      expect(audienceHint({'people': 9, 'peopleNeeded': 5}), contains('ningún grupo'));
      expect(peersHint({'owners': 3, 'ownersNeeded': 3}), isNot(contains('Falta')));
      expect(audienceHint(const {}), isNotEmpty);
      expect(peersHint(const {}), isNotEmpty);
    });
  });

  test('Cloudinary se optimiza solo al mostrar', () {
    const base = 'https://res.cloudinary.com/demo/image/upload/';
    expect(displayImage('${base}v12/savorsync/a.jpg', 80), '${base}f_auto,q_auto,c_limit,w_160/v12/savorsync/a.jpg');
    expect(displayImage('${base}v12/a.jpg', 5000), contains('w_1920'));
    for (final same in ['', 'https://example.test/image/upload/v1/a.jpg', '${base}w_20/v1/a.jpg', '${base}s--abc--/v1/a.jpg']) {
      expect(displayImage(same, 80), same);
    }
    final shown = displayImage('${base}v12/a.jpg', 80);
    expect(displayImage(shown, 80), shown);
  });
}
