import 'package:shared_preferences/shared_preferences.dart';

import 'session_native.dart' if (dart.library.js_interop) 'session_web.dart' as vault;

class TokenStorage {
  TokenStorage({Future<String?> Function()? read, Future<void> Function(String?)? write})
      : _read=read??vault.readSession,_write=write??vault.writeSession;
  final Future<String?> Function() _read;
  final Future<void> Function(String?) _write;
  static Future<void>? _tail;
  static Future<T> _serial<T>(Future<T> Function() task) {
    // Keep a predecessor only while a vault operation is pending. A completed
    // queue must not retain the first caller's async zone indefinitely.
    final current = (_tail ?? Future<void>.value()).then((_) => task());
    late final Future<void> gate;
    void release() {
      if (identical(_tail, gate)) _tail = null;
    }
    gate = current.then<void>((_) => release(), onError: (Object _) => release());
    _tail = gate;
    return current;
  }
  static const String _tokenKey = 'auth_token';
  static const String _userIdKey = 'auth_user_id';
  static const String _favoritesKey = 'user_favorite_restaurant_ids';
  static const String _pendingVerificationEmailKey = 'pending_verification_email';
  static const String _pendingVerificationChallengeKey = 'pending_verification_challenge';
  static const String _pendingVerificationExpiryKey = 'pending_verification_expires_ms';
  static const String _pendingVerificationRoleKey = 'pending_verification_requested_role';

  Future<void> saveToken(String token) => _serial(() async {
    if(token.isEmpty) throw StateError('Sesión vacía');
    final prefs=await SharedPreferences.getInstance();
    await _persist(token,prefs);
    await prefs.remove(_favoritesKey);
  });

  Future<void> _persist(String value,SharedPreferences prefs) async {
    await _write(value);
    if(await _read()!=value) throw StateError('No se pudo verificar la sesión guardada.');
    if(prefs.containsKey(_tokenKey) && !await prefs.remove(_tokenKey)){
      throw StateError('No se pudo retirar la sesión anterior.');
    }
  }

  Future<String?> _current(SharedPreferences prefs) async {
    final secure=await _read();
    final legacy=prefs.getString(_tokenKey);
    if(legacy==null||legacy.isEmpty) return secure;
    await _persist(secure??legacy,prefs);
    return secure??legacy;
  }

  Future<String?> getToken()=>_serial(() async=>_current(await SharedPreferences.getInstance()));

  Future<void> savePendingVerification({
    required String email,
    required String challengeId,
    required int expiresInMs,
    String? requestedRole,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingVerificationEmailKey, email);
    await prefs.setString(_pendingVerificationChallengeKey, challengeId);
    await prefs.setInt(_pendingVerificationExpiryKey, expiresInMs);
    if (requestedRole == null || requestedRole.isEmpty) {
      await prefs.remove(_pendingVerificationRoleKey);
    } else {
      await prefs.setString(_pendingVerificationRoleKey, requestedRole);
    }
  }

  Future<Map<String, Object>?> getPendingVerification() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_pendingVerificationEmailKey);
    final challengeId = prefs.getString(_pendingVerificationChallengeKey);
    final expiresInMs = prefs.getInt(_pendingVerificationExpiryKey);
    if (email == null || challengeId == null || expiresInMs == null) return null;
    return {
      'email': email,
      'challengeId': challengeId,
      'expiresInMs': expiresInMs,
      'requestedRole': prefs.getString(_pendingVerificationRoleKey) ?? '',
    };
  }

  Future<void> clearPendingVerification() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_pendingVerificationEmailKey),
      prefs.remove(_pendingVerificationChallengeKey),
      prefs.remove(_pendingVerificationExpiryKey),
      prefs.remove(_pendingVerificationRoleKey),
    ]);
  }

  // GESTIÓN REAL DE RESTAURANTES FAVORITOS DEL USUARIO
  Future<List<String>> getFavoriteRestaurantIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_favoritesKey) ?? [];
  }

  Future<void> saveFavoriteRestaurantIds(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, ids);
  }

  Future<bool> toggleFavoriteRestaurant(String restaurantId) async {
    final current = await getFavoriteRestaurantIds();
    final list = List<String>.from(current);
    bool isFav = false;
    if (list.contains(restaurantId)) {
      list.remove(restaurantId);
      isFav = false;
    } else {
      list.add(restaurantId);
      isFav = true;
    }
    await saveFavoriteRestaurantIds(list);
    return isFav;
  }

  Future<bool> isRestaurantFavorite(String restaurantId) async {
    final current = await getFavoriteRestaurantIds();
    return current.contains(restaurantId);
  }

  Future<void> clear()=>_serial(()async=>_clear(await SharedPreferences.getInstance()));

  Future<bool> clearIfCurrentToken(String token)=>_serial(() async {
    final prefs=await SharedPreferences.getInstance();
    if(await _current(prefs)!=token) return false;
    await _clear(prefs);
    return true;
  });

  Future<void> _clear(SharedPreferences prefs) async {
    await _write(null);
    final removed = await Future.wait([
      prefs.remove(_tokenKey),
      prefs.remove(_userIdKey),
      prefs.remove(_favoritesKey),
    ]);
    if (removed.contains(false)) {
      throw StateError('No se pudo limpiar la sesión almacenada.');
    }
  }
}
