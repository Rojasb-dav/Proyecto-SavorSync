import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';

import 'push_service.dart';

PushGateway? platformPush() => Platform.isAndroid ? _FirebaseGateway() : null;

class _FirebaseGateway implements PushGateway {
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  // Sin google-services.json esta llamada falla y la app sigue sin push.
  @override
  Future<void> start() async => Firebase.initializeApp();

  @override
  String? errorCode(Object error) => switch (error) {
        FirebaseException(:final code) => code,
        PlatformException(:final code) => code,
        _ => null,
      };

  @override
  Future<bool> askPermission() async {
    final settings = await _messaging.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized;
  }

  @override
  Future<String?> token() => _messaging.getToken();

  @override
  Future<void> deleteToken() => _messaging.deleteToken();

  @override
  Stream<void> get renewed => _messaging.onTokenRefresh;

  @override
  Stream<void> get opened => FirebaseMessaging.onMessageOpenedApp;

  @override
  Future<bool> openedApp() async => await _messaging.getInitialMessage() != null;
}
