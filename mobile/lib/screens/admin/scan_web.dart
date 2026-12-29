import 'dart:js_interop';

@JS('window.scanSavorTicket')
external JSPromise<JSString?> _scan();

const scannerAvailable=true;
/// El código leído, el motivo por el que no hubo lectura, o null si se canceló.
Future<String?> scanTicket()async{
  try{return (await _scan().toDart)?.toDart;}
  catch(_){return 'No se pudo usar la cámara. Escribe el código.';}
}
