import '../../core/services/live_sync.dart';
import 'package:flutter/material.dart';
import '../../core/services/api_service.dart';
import 'profile_screen.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});
  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> with LiveView<PrivacyScreen> {
  @override
  Future<void> reloadLive() async { await refresh(); }

  final api = ApiService().dio;
  Map? data;
  bool busy = false;
  bool failed = false;
  @override
  void initState(){ super.initState(); refresh(); }

  Future<void> refresh([Future<dynamic> Function()? action]) async {
    if(busy) return;
    setState(()=>busy=true);
    try {
      await action?.call();
      final result=await api.get('/social/privacy');
      if(mounted) setState(() { data=result.data as Map; failed=false; });
    } catch(_){
      if(mounted) setState(()=>failed=true);
    } finally { if(mounted) setState(()=>busy=false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar:AppBar(title:const Text('Privacidad y seguimiento')),
    body:ListView(children:[
      if(busy) const LinearProgressIndicator(),
      if(failed) ListTile(title:const Text('No se pudo actualizar. Volver a consultar'),onTap:()=>refresh()),
      if(data!=null)...[
        SwitchListTile(title:const Text('Cuenta privada'),subtitle:const Text('Al hacerla pública se cancelan las solicitudes pendientes. Se conservan los seguidores.'),
          value:data!['privateAccount']==true,onChanged:busy?null:(v)=>refresh(()=>api.put('/social/privacy',queryParameters:{'enabled':v}))),
        const ListTile(title:Text('Solicitudes pendientes')),
        if((data!['incoming'] as List).isEmpty) const ListTile(title:Text('Sin solicitudes')),
        for(final user in data!['incoming']) ListTile(title:Text('@${user["username"]}'),
          trailing:Wrap(children:[for(final approve in [true,false])
            IconButton(icon:Icon(approve?Icons.check:Icons.close),tooltip:approve?'Aceptar':'Rechazar',
              onPressed:busy?null:()=>refresh(()=>api.put('/social/requests/${user["id"]}',queryParameters:{'approve':approve}))) ])),
        const ListTile(title:Text('Solicitudes enviadas')),
        for(final user in data!['outgoing']) ListTile(title:Text('@${user["username"]}'),subtitle:const Text('Pendiente'),
          trailing:TextButton(onPressed:busy?null:()=>refresh(()=>api.delete('/follows/${user["id"]}')),child:const Text('Cancelar solicitud'))),
        const ListTile(title:Text('Siguiendo')),
        for(final user in data!['following']) ListTile(title:Text('@${user["username"]}'),
          onTap:()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>ProfileScreen(userId:user['id'])));if(mounted) refresh();},
          trailing:TextButton(onPressed:busy?null:()=>refresh(()=>api.delete('/follows/${user["id"]}')),child:const Text('Dejar de seguir'))),
      ]
    ]),
  );
}
