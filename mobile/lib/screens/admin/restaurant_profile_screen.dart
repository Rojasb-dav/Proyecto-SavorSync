import '../../core/utils/image_url.dart';
import '../../core/utils/venue_status.dart';
import '../../core/utils/venue_selection.dart';
import '../../core/utils/business_labels.dart';
import 'dart:async';
import 'offer_dialog.dart';
import '../../core/services/live_sync.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/cloudinary_service.dart';
import '../../core/services/api_service.dart';
import '../../models/restaurant_model.dart';
import '../../providers/auth_provider.dart';

class RestaurantProfileScreen extends StatefulWidget {
  const RestaurantProfileScreen({super.key});
  @override
  State<RestaurantProfileScreen> createState()=>_OperationState();
}

class _OperationState extends State<RestaurantProfileScreen> with LiveView<RestaurantProfileScreen> {
  @override
  Future<void> reloadLive() async { await refresh(); }

  final api=ApiService();
  List<RestaurantModel> owned=[];
  String? id;
  Map? data;
  bool busy=false,failed=false;
  bool pendingRefresh=false;
  String get path=>'/business/$id';

  @override
  void initState(){super.initState();refresh();}
  Future<void> refresh([Future<dynamic> Function()? action])async{
    if(busy){if(action==null)pendingRefresh=true;return;}
    final owner=context.read<AuthProvider>().user?.id;
    setState(()=>busy=true);
    try{
      await action?.call();
      final restaurants=(await api.getRestaurants()).where((r)=>r.ownerId==owner).toList();
      if(owner==null)return;
      id=await VenueSelection.resolve(owner,restaurants.map((r)=>r.id),current:id);
      final result=id==null?null:(await api.dio.get(path)).data as Map;
      if(mounted)setState((){owned=restaurants;data=result;failed=false;});
    }catch(_){if(mounted)setState(()=>failed=true);}
    finally{
      if(mounted){
        setState(()=>busy=false);
        if(pendingRefresh){pendingRefresh=false;await refresh();}
      }
    }
  }

  Future<Map<String,String>?> form(String title,Map<String,String> fields)async{
    final values=<String,String>{};
    return showDialog<Map<String,String>>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(title),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        for(final f in fields.entries)TextFormField(decoration:InputDecoration(labelText:f.value),onChanged:(v)=>values[f.key]=v.trim())
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,values),child:const Text('Guardar'))]));
  }

  Future<void> offer(bool event) async {
    final target='$path/offers';
    final created=await showDialog<bool>(context:context,barrierDismissible:false,
      builder:(_)=>OfferDialog(event:event,save:(body) async {
        await api.dio.post(target,data:body);
      }));
    if(created==true && mounted) await refresh();
  }

  Future<void> changeOffer(Map row,String action) async {
    if(busy)return;
    final target='$path/offers/${row["id"]}';
    final params={'revision':row['revision']??'legacy'};
    if(action=='archive'){
      final ok=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(
        title:const Text('¿Eliminar la promoción?'),
        content:Text('«${row["titulo"]}» se retirará del listado. No podrás reactivarla.'),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancelar')),
          FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Eliminar')),
        ]));
      if(ok!=true||!mounted)return;
    }
    if(busy) {await refresh();return;}
    await refresh(()async{
      try{
        if(action=='reactivate'){
          await api.dio.put('$target/reactivate',queryParameters:params);
        }else if(action=='archive'){
          await api.dio.delete('$target/archive',queryParameters:params);
        }else{
          await api.dio.delete(target);
        }
      }catch(error){
        if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(offerError(error))));
      }
    });
  }

  Future<void> schedule(bool special)async{
    final target=path;
    final v=await form(special?'Horario especial':'Horario semanal',{
      if(special)'date':'Fecha AAAA-MM-DD' else 'day':'Día 0 domingo a 6 sábado',
      'opens':'Abre HH:mm','closes':'Cierra HH:mm','closed':'Escribe sí si no abre'});
    if(v==null||!mounted)return;
    refresh(()=>api.dio.put('$target/hours',data:{...v,'day':int.tryParse(v['day']??''),
      'closed':['si','sí'].contains(v['closed']?.toLowerCase()),for(final k in ['opens','closes']) k:v[k]?.isNotEmpty==true?'${v[k]}:00':null}));
  }

  @override
  Widget build(BuildContext context){
    final user=context.watch<AuthProvider>().user;
    return Scaffold(appBar:AppBar(title:const Text('Operación del establecimiento'),actions:[IconButton(onPressed:()=>refresh(),icon:const Icon(Icons.refresh))]),
      body:ListView(padding:const EdgeInsets.all(20),children:[
        Text('Cuenta administradora · @${user?.username}'),
      // Keep ListView positions stable during socket refreshes.
      if(busy)const LinearProgressIndicator() else const SizedBox(height:4),
      if(failed)const Text('No se pudo completar la operación. Comprueba los datos y actualiza.') else const SizedBox.shrink(),
      if(!busy&&!failed&&owned.isEmpty)const Text('Registra un restaurante en Mi Local.') else const SizedBox.shrink(),
        if(owned.isNotEmpty) DropdownButton<String>(value:id,isExpanded:true,items:[
          for(final r in owned) DropdownMenuItem(value:r.id,child:Text('${r.name} · ${VenueStatus.of(r.status).label}'))
        ],onChanged:busy?null:(v){
          if(user!=null&&v!=null)VenueSelection.save(user.id,v);
          setState((){id=v;data=null;});refresh();}),
        if(data!=null) AbsorbPointer(key:ValueKey(id),absorbing:busy,child:Column(children:[
          ExpansionTile(title:const Text('Promociones y eventos'),children:[
            Wrap(children:[for(final event in [false,true])TextButton(onPressed:()=>offer(event),child:Text(event?'Crear evento':'Crear promoción'))]),
            for(final o in data!['offers']) _OfferRow(
              key:ValueKey(o['id']), row:o,
              change:(action)=>changeOffer(o,action),expired:()=>refresh()),
          ]),
          ExpansionTile(title:const Text('Horarios y excepciones'),children:[
            Wrap(children:[for(final special in [false,true])TextButton(onPressed:()=>schedule(special),child:Text(special?'Por fecha':'Por día de la semana'))]),
            for(final h in data!['hours'])ListTile(title:Text(h['dia']),subtitle:Text(h['hora_apertura']==null?'Cerrado':'${h["hora_apertura"]} – ${h["hora_cierre"]}'))
          ]),
          ExpansionTile(title:const Text('Galería'),children:[
            TextButton(onPressed:()async{
              final target=path;
              final file=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:82);
              if(file!=null&&mounted)refresh(()async=>api.dio.post('$target/gallery',data:{'url':await CloudinaryService.uploadImageXFile(file)}));
            },child:const Text('Añadir foto')),
            for(final g in data!['gallery'])ListTile(leading:Image.network(displayImage(g['url'],80),width:80,errorBuilder:(_,__,___)=>const Icon(Icons.broken_image)),
              trailing:IconButton(icon:const Icon(Icons.remove_circle_outline),tooltip:'Desvincular',onPressed:(){final target=path;refresh(()=>api.dio.delete('$target/gallery/${g["id"]}'));}))
          ]),
          ExpansionTile(title:const Text('Reseñas públicas'),children:[
            for(final p in data!['reviews'])ListTile(title:Text('${p["calificacion"]} de 5 · ${p["contenido"]}'),
              subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                for(final r in data!['replies'])if(r['publicacion_id']==p['id'])Text(r['respuesta']),
                if((data!['replyHistory'] as List?)?.any((h)=>h['publicacion_id']==p['id'])==true)
                  ExpansionTile(title:const Text('Respuestas anteriores'),children:[
                    for(final h in data!['replyHistory'])if(h['publicacion_id']==p['id'])
                      ListTile(title:Text(h['respuesta']),subtitle:Text(businessTime(h['fecha'])))])
              ]),
              trailing:IconButton(icon:const Icon(Icons.reply),tooltip:'Responder públicamente',onPressed:()async{
                final target=path;
                final v=await form('Respuesta pública',{'text':'Respuesta de hasta 500 caracteres'});
                if(v!=null&&mounted) refresh(()=>api.dio.put('$target/reviews/${p["id"]}',data:v));
              }))
          ]),
          ExpansionTile(title:const Text('Calendario · ocupación por horario'),children:[
            for(final c in data!['calendar'])ListTile(title:Text('${c["dia"]} · ${c["hora"]} · ${c["estado"]}'),
              subtitle:Text('${c["reservas"]} reservas · ${c["personas"]} personas'))
          ]),
          ExpansionTile(title:const Text('Historial de carta'),children:[
            for(final m in data!['menu'])ListTile(title:Text('${m["operacion"]} · ${m["nombre"]} · ${m["precio"]} COP'),
              subtitle:Text('${m["fecha"]} · ${m["categoria"]} · ${m["disponible"]==true||m["disponible"]==1?"disponible":"no disponible"}'))
          ])
        ]))
      ]));
  }
}

class _OfferRow extends StatefulWidget {
  const _OfferRow({super.key,required this.row,required this.change,required this.expired});
  final Map row;
  final ValueChanged<String> change;
  final VoidCallback expired;
  @override
  State<_OfferRow> createState()=>_OfferRowState();
}

class _OfferRowState extends State<_OfferRow>{
  Timer? ticker;
  final elapsed=Stopwatch();
  int? window;
  bool flag(dynamic v)=>v==true||v==1;
  @override
  void initState(){super.initState();reset();}
  @override
  void didUpdateWidget(_OfferRow old){
    super.didUpdateWidget(old);
    if(widget.row!=old.row)reset();
  }
  void reset(){
    ticker?.cancel();
    window=(widget.row['remainingMs'] as num?)?.toInt();
    elapsed..reset()..start();
    if(window!=null){
      ticker=Timer.periodic(const Duration(seconds:1),(timer){
        if(elapsed.elapsedMilliseconds>=window!){
          timer.cancel();
          widget.expired();
        }
        if(mounted)setState((){});
      });
    }
  }
  @override
  void dispose(){ticker?.cancel();super.dispose();}
  String durationLabel(int millis){
    final d=Duration(seconds:(millis/1000).ceil());
    String two(int n)=>n.toString().padLeft(2,'0');
    return '${two(d.inHours)}:${two(d.inMinutes%60)}:${two(d.inSeconds%60)}';
  }
  @override
  Widget build(BuildContext context){
    final row=widget.row;
    final active=flag(row['activa']);
    final left=window==null?null:window!-elapsed.elapsedMilliseconds;
    if(left!=null&&left<=0)return const SizedBox.shrink();
    String date(String key)=>offerDate(DateTime.parse(row[key].toString()));
    return ListTile(
      title:Text(row['titulo']),
      subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('${date("fecha_inicio")} – ${date("fecha_fin")}'),
        if(active)
          TextButton(onPressed:()=>widget.change('stop'),child:const Text('Desactivar'))
        else if(flag(row['evento']))const Text('Evento inactivo')
        else ...[
          Text(left==null?'Inactiva · sin fecha de baja':'Inactiva · retiro en ${durationLabel(left)}'),
          Wrap(children:[
            if(left!=null&&flag(row['eligible']))
              TextButton(onPressed:()=>widget.change('reactivate'),child:const Text('Reactivar')),
            TextButton(onPressed:()=>widget.change('archive'),child:const Text('Eliminar')),
          ]),
        ],
      ]));
  }
}
