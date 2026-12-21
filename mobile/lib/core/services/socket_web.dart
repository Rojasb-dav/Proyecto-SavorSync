import 'dart:async';
import 'dart:js_interop';

@JS('WebSocket')
extension type _Socket._(JSObject _) implements JSObject {
  external _Socket(String url, JSArray<JSString> protocols);
  external set onmessage(JSFunction callback);
  external set onerror(JSFunction callback);
  external set onclose(JSFunction callback);
  external void close();
  external void send(String message);
  external int get readyState;
}

extension type _Message(JSObject _) implements JSObject {
  external JSString get data;
}

Future<void> listenSocket(Uri uri, String ticket, void Function(String) receive,
    void Function(void Function(),void Function()) attach) async {
  final socket=_Socket(uri.toString(),['savorsync'.toJS,ticket.toJS].toJS);
  final done=Completer<void>();
  void finish(){if(!done.isCompleted) done.complete();}
  socket.onmessage=((_Message message)=>receive(message.data.toDart)).toJS;
  socket.onclose=finish.toJS;
  socket.onerror=finish.toJS;
  attach(()=>socket.close(),(){if(socket.readyState==1) socket.send('ping');});
  try { await done.future; } finally { socket.close(); }
}
