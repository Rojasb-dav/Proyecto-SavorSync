import 'dart:async';
import 'package:flutter/widgets.dart';
import 'api_service.dart';
import 'socket_io.dart' if (dart.library.js_interop) 'socket_web.dart';

/// Only invalidations travel on the socket. REST rechecks permissions on every read.
class LiveSync {
  LiveSync._();
  static final _signals = StreamController<void>.broadcast();
  static Stream<void> get changes => _signals.stream;
  static void refresh() => _signals.add(null);
  static int _epoch=0;
  static void Function()? _close;
  static Timer? _heartbeat;

  static void stop(){
    ++_epoch;
    _heartbeat?.cancel();
    _close?.call();
    _close=null;
  }

  static Future<void> start() async {
    stop();
    final epoch=_epoch;
    var retry=1;
    while(epoch==_epoch){
      Timer? watchdog;
      try {
        final response=await ApiService().dio.post('/sync/ticket');
        if(epoch!=_epoch)return;
        final url=Uri.parse('${ApiService.baseUrl}/sync');
        final uri=url.replace(scheme:url.scheme=='https'?'wss':'ws');
        await listenSocket(uri,response.data['ticket'] as String,(signal) async {
          if(epoch!=_epoch)return;
          if(signal=='ready'||signal=='refresh'){
            watchdog?.cancel();
            retry=1;
            try { await ApiService.invalidatePublicFeed(); } catch (_) { /* No private data in this cache. */ }
            if(epoch==_epoch)refresh();
          }
        },(close,ping){
          if(epoch!=_epoch){close();return;}
          _close=close;
          watchdog=Timer(const Duration(seconds:15),close);
          _heartbeat=Timer.periodic(const Duration(seconds:20),(_)=>ping());
        });
      } catch (_) {
        // An HTTP 401 is handled by ApiService. Transport failures retry below.
      } finally {
        watchdog?.cancel();
        if(epoch==_epoch){_heartbeat?.cancel();_close=null;}
      }
      if(epoch!=_epoch)return;
      await Future<void>.delayed(Duration(seconds:retry));
      retry=(retry*2).clamp(1,30);
    }
  }
}

mixin LiveView<T extends StatefulWidget> on State<T> {
  StreamSubscription<void>? _updates;
  bool _reading=false;
  bool _dirty=false;
  Future<void> reloadLive();
  @override
  void initState(){
    super.initState();
    _updates=LiveSync.changes.listen((_) async {
      _dirty=true;
      if(_reading)return;
      _reading=true;
      try {
        while(mounted && _dirty){
          _dirty=false;
          await reloadLive();
        }
      } finally { _reading=false; }
    });
  }
  @override
  void dispose(){_updates?.cancel();super.dispose();}
}
