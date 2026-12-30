import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:savorsync/core/constants/colors.dart';
import 'package:savorsync/core/services/api_service.dart';
import 'package:savorsync/core/utils/token_storage.dart';
import 'package:savorsync/main.dart';
import 'package:savorsync/models/restaurant_model.dart';
import 'package:savorsync/models/user_model.dart';
import 'package:savorsync/providers/auth_provider.dart';
import 'package:savorsync/providers/theme_provider.dart';
import 'package:savorsync/screens/admin/menu_management_screen.dart';
import 'package:savorsync/screens/admin/pqrs_management_screen.dart';
import 'package:savorsync/screens/admin/restaurant_reservations_screen.dart';
import 'package:savorsync/screens/admin/user_governance_screen.dart';
import 'package:savorsync/screens/pqrs/create_pqrs_screen.dart';
import 'package:savorsync/screens/profile/profile_screen.dart';
import 'package:savorsync/screens/restaurants/restaurant_detail_screen.dart';
import 'package:savorsync/screens/search/search_screen.dart';
import 'package:savorsync/screens/shell/role_based_shell.dart';
import 'package:savorsync/widgets/comments_modal.dart';
import 'package:savorsync/widgets/smart_recommendation_modal.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Session extends AuthProvider {
  _Session(this.role);
  final String role;
  @override
  AuthStatus get status => AuthStatus.authenticated;
  @override
  UserModel? get user => UserModel.fromJson(
      {'id': 'cuenta', 'email': 'a@example.test', 'username': 'a', 'role': role});
}

const _venue = {
  'id': 'local', 'name': 'Local de prueba', 'address': 'Zona T', 'category': 'Parrilla',
  'priceRange': 1, 'ownerId': 'cuenta', 'status': 'aprobado', 'ratingAverage': 4.5,
};
const _post = {
  'id': 'resena', 'userId': 'otra', 'username': 'ana', 'restaurantId': 'local',
  'restaurantName': 'Local de prueba', 'content': 'Muy rico', 'rating': 4,
  'createdAt': '2026-01-02T10:00:00Z',
};

/// Servidor sintético en memoria. Ninguna prueba sale a la red.
Object? _answer(RequestOptions request) => switch (request.path) {
      '/pqrs' => [
          for (var i = 0; i < 12; i++)
            {
              'id': 'caso$i', 'tipo': 'queja', 'asunto': 'Asunto $i', 'descripcion': 'Detalle $i',
              'estado': const ['recibida', 'en_gestion', 'resuelta', 'cerrada'][i % 4],
              'respuesta': i.isOdd ? 'Respuesta $i' : null, 'createdAt': '2026-01-02T10:00:00Z',
            },
        ],
      '/reservations' => [
          for (final (i, state) in ['pendiente', 'confirmada', 'cancelada', 'completada'].indexed)
            {
              'id': 'reserva$i', 'restaurantId': 'local', 'restaurantName': 'Local de prueba',
              'clienteNombre': 'Ana', 'numPersonas': 2, 'fechaReserva': '2099-01-0${i + 1}',
              'horaReserva': '19:00', 'notas': 'Ventana', 'estado': state,
              'createdAt': '2026-01-02T10:00:00Z',
            },
        ],
      '/restaurants' => [_venue],
      '/restaurants/local/menu' => [
          for (var i = 0; i < 3; i++)
            {
              'id': 'plato$i', 'restaurantId': 'local', 'name': 'Plato $i', 'description': 'Con papa',
              'price': 20000, 'category': 'Postres', 'isAvailable': i != 1,
            },
        ],
      '/restaurants/local/promotions' => [
          {'id': 'oferta', 'titulo': 'Oferta', 'descripcion': 'Dos por uno'},
        ],
      '/restaurants/local/details' => <String, dynamic>{},
      '/posts' || '/posts/user/cuenta' => [_post],
      '/posts/resena/comments' => [
          {'id': 'c1', 'postId': 'resena', 'authorId': 'otra', 'authorName': 'ana', 'content': 'Hola'},
        ],
      '/favorites' => ['local'],
      '/users' => [
          {'id': 'u1', 'email': 'b@example.test', 'username': 'b', 'fullName': 'Beto', 'role': 'foodie'},
        ],
      '/users/cuenta' => {'id': 'cuenta', 'email': 'a@example.test', 'username': 'a', 'role': 'foodie'},
      _ => throw DioException(
          requestOptions: request,
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: request, statusCode: 404)),
    };

List<String> _serve() {
  final calls = <String>[];
  final mock = InterceptorsWrapper(onRequest: (request, handler) {
    calls.add('${request.method} ${request.path}');
    if (request.path == '/staff/sanctions') {
      return handler.resolve(Response(requestOptions: request, statusCode: 200, data: []));
    }
    try {
      handler.resolve(Response(requestOptions: request, statusCode: 200, data: _answer(request)));
    } on DioException catch (error) {
      handler.reject(error);
    }
  });
  ApiService().dio.interceptors.add(mock);
  addTearDown(() => ApiService().dio.interceptors.remove(mock));
  return calls;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// La misma configuración de temas de la aplicación, con [home] constante como en los paneles.
Future<void> _open(WidgetTester tester, Widget home, String role, ThemeMode mode) async {
  SharedPreferences.setMockInitialValues({'isDarkMode': mode == ThemeMode.dark});
  tester.view.physicalSize = const Size(1366, 768);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // El tema se carga antes de montar la pantalla, como hace la portada. Si no, nacería en claro.
  final theme = ThemeProvider();
  addTearDown(theme.dispose);
  await _settle(tester);
  expect(theme.themeMode, mode);
  await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Session(role)),
        ChangeNotifierProvider.value(value: theme),
      ],
      child: Consumer<ThemeProvider>(
          builder: (_, theme, __) => MaterialApp(
              theme: savorSyncTheme(Brightness.light),
              darkTheme: savorSyncTheme(Brightness.dark),
              themeMode: theme.themeMode,
              home: home))));
  await _settle(tester);
}

Future<void> _switch(WidgetTester tester, ThemeMode mode) async {
  tester.element(find.byType(Navigator).first).read<ThemeProvider>().setThemeMode(mode);
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  await _settle(tester);
}

/// Colores que se ven en las listas: fondos, bordes, textos e iconos.
List<String> _colors(WidgetTester tester) {
  final seen = <String>[];
  void visit(RenderObject node) {
    if (node is RenderDecoratedBox) {
      final d = node.decoration;
      if (d is BoxDecoration) seen.add('caja ${d.color} ${d.border?.top.color}');
      if (d is ShapeDecoration) seen.add('forma ${d.color} ${d.shape}');
    } else if (node is RenderPhysicalShape) {
      seen.add('material ${node.color}');
    } else if (node is RenderParagraph) {
      seen.add('${node.text.toPlainText()} ${node.text.style?.color}');
    }
    node.visitChildrenForSemantics(visit);
  }

  for (final list in find.byType(SliverList).evaluate().followedBy(find.byType(SliverGrid).evaluate())) {
    visit(list.renderObject!);
  }
  return seen;
}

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

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await _settle(tester);
  }

  final restaurant = RestaurantModel.fromJson(Map<String, dynamic>.from(_venue));
  final screens = <String, (Widget, String, Future<void> Function(WidgetTester)?)>{
    'PQRS del panel': (const PqrsManagementScreen(), 'moderador', null),
    'reservas del local': (const RestaurantReservationsScreen(), 'restaurant_admin', null),
    'menú del local': (const MenuManagementScreen(), 'restaurant_admin', null),
    'usuarios': (const UserGovernanceScreen(), 'admin_sistema', null),
    'mis casos': (const CreatePqrsScreen(history: true), 'foodie', null),
    for (final (i, tab) in ['reseñas', 'favoritos', 'reservas'].indexed)
      'perfil, $tab': (const ProfileScreen(), 'foodie', (t) => tap(t, find.byType(Tab).at(i))),
    for (final (i, tab) in ['menú', 'reseñas', 'promociones'].indexed)
      'restaurante, $tab': (
        RestaurantDetailScreen(restaurant: restaurant), 'foodie', (t) => tap(t, find.byType(Tab).at(i))
      ),
    'búsqueda': (const SearchScreen(), 'foodie', null),
    'comentarios': (const Scaffold(body: CommentsModal(postId: 'resena')), 'foodie', null),
    'recomendaciones': (
      const Scaffold(body: SmartRecommendationModal()), 'foodie',
      (t) => tap(t, find.byType(ElevatedButton))
    ),
  };

  for (final MapEntry(key: name, value: (home, role, prepare)) in screens.entries) {
    for (final (from, to) in [(ThemeMode.light, ThemeMode.dark), (ThemeMode.dark, ThemeMode.light)]) {
      testWidgets('$name: de ${from.name} a ${to.name} queda como recién abierta', (tester) async {
        _serve();
        await _open(tester, home, role, to);
        await prepare?.call(tester);
        final fresh = _colors(tester);
        expect(fresh, isNotEmpty);

        await _open(tester, home, role, from);
        await prepare?.call(tester);
        expect(_colors(tester), isNot(fresh));
        await _switch(tester, to);
        expect(_colors(tester), fresh);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  for (final (from, to, label) in [
    (ThemeMode.light, ThemeMode.dark, 'Modo oscuro'),
    (ThemeMode.dark, ThemeMode.light, 'Modo claro'),
  ]) {
    testWidgets('PQRS con el engranaje del panel: $label sin volver a abrir', (tester) async {
      final calls = _serve();
      await _open(tester, const RoleBasedShell(webPanels: true), 'moderador', from);
      await tap(tester, find.text('PQRS'));
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await _settle(tester);

      final screen = tester.state(find.byType(PqrsManagementScreen));
      final position = tester
          .state<ScrollableState>(find.ancestor(of: find.byType(SliverList), matching: find.byType(Scrollable)).first)
          .position;
      final offset = position.pixels;
      expect(offset, greaterThan(0));
      int loads() => calls.where((c) => c == 'GET /pqrs').length;
      final before = loads();

      void check(ThemeMode mode) {
        final dark = mode == ThemeMode.dark;
        final details = find.textContaining(RegExp(r'^Detalle \d+$'));
        expect(details, findsWidgets);
        for (final detail in details.evaluate()) {
          // Del texto hacia afuera: primero el recuadro y después la tarjeta.
          final boxes = find
              .ancestor(of: find.byWidget(detail.widget), matching: find.byType(DecoratedBox))
              .evaluate()
              .take(2)
              .map((e) => (e.widget as DecoratedBox).decoration as BoxDecoration)
              .toList();
          expect(boxes[0].color, dark ? const Color(0xFF2C2C2C) : AppColors.background);
          expect(boxes[1].color, dark ? const Color(0xFF1E1E1E) : Colors.white);
          expect(boxes[1].border!.top.color, dark ? Colors.grey.shade800 : AppColors.divider);
        }
      }

      check(from);
      await tap(tester, find.byTooltip('Configuración'));
      await tap(tester, find.text(label));
      check(to);
      expect(tester.state(find.byType(PqrsManagementScreen)), same(screen));
      expect(position.pixels, offset);
      expect(loads(), before);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      // Vence el reintento de sincronización que deja el panel al cerrarse.
      await tester.pump(const Duration(seconds: 31));
    });
  }
}
