import 'dart:js_interop';

@JS('window.scanSavorTicket')
external JSPromise<JSString?> _scan();

@JS('window.savorCanScan')
external JSBoolean? get _supported;

bool get scannerAvailable=>_supported?.toDart??false;
Future<String?> scanTicket()async{
  try{return (await _scan().toDart)?.toDart;}catch(_){return null;}
}
