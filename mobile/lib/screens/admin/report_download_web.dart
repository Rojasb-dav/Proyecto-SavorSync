import 'dart:js_interop';
import 'dart:typed_data';

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external _Blob(JSArray<JSUint8Array> parts);
}
@JS('URL.createObjectURL')
external String _objectUrl(_Blob blob);
@JS('URL.revokeObjectURL')
external void _release(String url);
@JS('document.createElement')
external _Link _element(String name);
extension type _Link._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external void click();
}
Future<void> download(Uint8List data,String name) async{
  final url=_objectUrl(_Blob([data.toJS].toJS));
  try{
    _element('a')..href=url..download=name..click();
  }finally{
    Future<void>.delayed(const Duration(seconds:30),()=>_release(url));
  }
}
