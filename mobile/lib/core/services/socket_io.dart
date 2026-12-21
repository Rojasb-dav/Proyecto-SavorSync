import 'dart:io';

Future<void> listenSocket(Uri uri, String ticket, void Function(String) receive,
    void Function(void Function(),void Function()) attach) async {
  final socket = await WebSocket.connect(uri.toString(), protocols: ['savorsync',ticket])
      .timeout(const Duration(seconds: 10));
  attach(() => socket.close(), () => socket.add('ping'));
  try {
    await for(final message in socket) {
      if(message is String) receive(message);
    }
  } finally {
    await socket.close();
  }
}
