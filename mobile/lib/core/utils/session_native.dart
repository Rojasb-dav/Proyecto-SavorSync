import 'dart:io';
import 'package:flutter/services.dart';

const _channel=MethodChannel('savorsync/session');
// Fuera de Android la variante nativa de laboratorio conserva solo memoria.
String? _memory;
Future<String?> readSession() async => Platform.isAndroid
    ? await _channel.invokeMethod<String>('read') : _memory;
Future<void> writeSession(String? value) async {
  if(Platform.isAndroid) {
    await _channel.invokeMethod<void>(value==null?'clear':'write',value);
  }else{
    _memory=value;
  }
}
