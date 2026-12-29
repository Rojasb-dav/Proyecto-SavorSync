import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/token_storage.dart';
import 'api_service.dart';
import 'push_native.dart' if (dart.library.js_interop) 'push_web.dart';

/// [unsupported]: web y equipos que no son Android. [startFailed]: Firebase no arrancó.
enum PushState { unsupported, off, denied, active, failed, startFailed }

/// Lo único que la app necesita de Firebase. Las pruebas usan una versión simulada.
abstract interface class PushGateway {
  Future<void> start();

  /// Código del error de Firebase, si lo tiene. Nunca su mensaje.
  String? errorCode(Object error);
  Future<bool> askPermission();
  Future<String?> token();
  Future<void> deleteToken();
  Stream<void> get renewed;

  /// Aviso tocado con la app en segundo plano.
  Stream<void> get opened;

  /// Aviso tocado con la app cerrada.
  Future<bool> openedApp();
}

/// Registro de este teléfono para avisos. Ningún fallo sale de aquí: push nunca impide entrar ni salir.
class PushService {
  PushService({PushGateway? gateway, Dio? dio, TokenStorage? storage})
      : _gateway = gateway,
        _customDio = dio,
        _storage = storage ?? TokenStorage(),
        state = ValueNotifier(
            gateway == null ? PushState.unsupported : PushState.off);

  static PushService instance = PushService(gateway: platformPush());

  static const _installationKey = 'push_installation';
  static const _patience = Duration(seconds: 5);

  final PushGateway? _gateway;
  final Dio? _customDio;
  final TokenStorage _storage;
  final ValueNotifier<PushState> state;

  /// Hay un aviso tocado que todavía no abrió la bandeja.
  final ValueNotifier<bool> opened = ValueNotifier(false);

  Dio get _dio => _customDio ?? ApiService().dio;
  Future<bool>? _started;
  StreamSubscription<void>? _renewals;
  Future<void> _work = Future.value();
  String? _registered;
  int _epoch = 0;

  Future<bool> _ready() => _started ??= () async {
        try {
          await _gateway!.start();
          unawaited(_listen(_gateway));
          return true;
        } catch (error) {
          debugPrint('Push: Firebase no inició. ${error.runtimeType}, '
              'código ${_gateway!.errorCode(error) ?? 'sin código'}');
          // El fallo no se guarda: el siguiente intento vuelve a iniciar Firebase.
          _started = null;
          state.value = PushState.startFailed;
          return false;
        }
      }();

  /// Escucha los avisos tocados. Se llama una vez al abrir la app.
  Future<void> watch() async {
    if (_gateway != null) await _ready();
  }

  Future<void> _listen(PushGateway gateway) async {
    try {
      gateway.opened.listen((_) => opened.value = true);
      if (await gateway.openedApp()) opened.value = true;
    } catch (_) {
      // Sin este dato la app abre de forma normal.
    }
  }

  /// Pide permiso y registra el teléfono para la sesión actual de un foodie.
  Future<void> activate() {
    final gateway = _gateway;
    if (gateway == null) return Future.value();
    final epoch = ++_epoch;
    return _work = _work.then((_) => _activate(gateway, epoch));
  }

  Future<void> _activate(PushGateway gateway, int epoch) async {
    try {
      if (epoch != _epoch || !await _ready()) return;
      final allowed = await gateway.askPermission();
      if (epoch != _epoch) return;
      if (!allowed) {
        state.value = PushState.denied;
        return;
      }
      _renewals ??= gateway.renewed.listen((_) => _renew(gateway));
      await _register(gateway, epoch);
    } catch (_) {
      if (epoch == _epoch) state.value = PushState.failed;
    }
  }

  void _renew(PushGateway gateway) {
    final epoch = _epoch;
    _work = _work.then((_) async {
      // El primer registro también emite este evento; solo importa un token distinto.
      if (epoch != _epoch || _registered == null) return;
      try {
        await _register(gateway, epoch, onlyIfChanged: true);
      } catch (_) {
        if (epoch == _epoch) state.value = PushState.failed;
      }
    });
  }

  Future<void> _register(PushGateway gateway, int epoch,
      {bool onlyIfChanged = false}) async {
    var token = await _token(gateway);
    if (onlyIfChanged && token == _registered) return;
    try {
      await _send(token, epoch);
    } on DioException catch (error) {
      if (error.response?.statusCode != 409 || epoch != _epoch) rethrow;
      // La instalación o el token siguen a nombre de otra cuenta: ambos se renuevan, una sola vez.
      await _forgetInstallation();
      await gateway.deleteToken().timeout(const Duration(seconds: 20));
      token = await _token(gateway);
      await _send(token, epoch);
    }
    if (epoch != _epoch) return;
    _registered = token;
    state.value = PushState.active;
  }

  Future<String> _token(PushGateway gateway) async {
    final token = await gateway.token().timeout(const Duration(seconds: 30));
    if (token == null || token.isEmpty) throw StateError('Sin registro push');
    return token;
  }

  Future<void> _send(String token, int epoch) async {
    final session = await _storage.getToken();
    final installation = await _installation();
    if (epoch != _epoch) return;
    if (session == null) throw StateError('Sin sesión');
    // Con la sesión explícita, un rechazo de push no cierra la sesión de la app.
    await _dio.put('/inbox/devices/$installation',
        options: ApiService.authRequestOptions(session),
        data: {'token': token});
  }

  /// Da de baja el teléfono. Debe llamarse antes de revocar la sesión.
  Future<void> release() async {
    final gateway = _gateway;
    if (gateway == null) return;
    final pending = _work;
    _stop();
    try {
      final session = await _storage.getToken();
      final installation = await _forgetInstallation();
      if (session == null || installation == null) return;
      await () async {
        await pending;
        await _dio.delete('/inbox/devices/$installation',
            options: ApiService.authRequestOptions(session));
      }()
          .timeout(_patience);
    } catch (_) {
      // Revocar la sesión también da de baja el equipo. Sin red, se invalida el token local.
      _work = _work.then((_) async {
        try {
          await gateway.deleteToken().timeout(const Duration(seconds: 20));
        } catch (_) {}
      });
    }
  }

  /// La sesión ya terminó en el servidor, que dio de baja el equipo.
  Future<void> forget() async {
    if (_gateway == null) return;
    _stop();
    try {
      await _forgetInstallation();
    } catch (_) {}
  }

  void _stop() {
    _epoch++;
    _registered = null;
    state.value = PushState.off;
  }

  Future<String> _installation() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_installationKey);
    if (saved != null) return saved;
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = bytes[6] & 0x0f | 0x40;
    bytes[8] = bytes[8] & 0x3f | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final id = '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
    await prefs.setString(_installationKey, id);
    return id;
  }

  /// Olvida el identificador; el siguiente registro crea uno nuevo.
  Future<String?> _forgetInstallation() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_installationKey);
    await prefs.remove(_installationKey);
    return saved;
  }
}
