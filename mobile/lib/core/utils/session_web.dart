import 'dart:js_interop';

@JS('sessionStorage.getItem')
external JSString? _read(JSString key);
@JS('sessionStorage.setItem')
external void _write(JSString key, JSString value);
@JS('sessionStorage.removeItem')
external void _remove(JSString key);

const key='savorsync.session';
Future<String?> readSession() async => _read(key.toJS)?.toDart;
Future<void> writeSession(String? value) async {
  if(value==null){_remove(key.toJS);}else{_write(key.toJS,value.toJS);}
}
