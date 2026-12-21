import '../../core/services/live_sync.dart';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_service.dart';
import '../../models/restaurant_model.dart';
import '../../providers/auth_provider.dart';
import 'report_download.dart' if (dart.library.js_interop) 'report_download_web.dart';

class AnalyticsDashboard extends StatefulWidget {
  final RestaurantModel? restaurant;
  const AnalyticsDashboard({super.key,this.restaurant});
  @override
  State<AnalyticsDashboard> createState()=>_AnalyticsState();
}

class _AnalyticsState extends State<AnalyticsDashboard> with LiveView<AnalyticsDashboard> {
  @override
  Future<void> reloadLive() async { await load(); }

  final api=ApiService();
  String? id;
  List<RestaurantModel> owned=[];
  Map? result;
  bool busy=false,failed=false;
  String metric='visitas';
  DateTime from=DateTime.now().subtract(const Duration(days:29)),to=DateTime.now();
  String day(DateTime d)=>d.toIso8601String().substring(0,10);
  Map<String,String> get period=>{'from':day(from),'to':day(to)};

  @override
  void initState(){super.initState();id=widget.restaurant?.id;load();}

  Future<void> load([String? frequency])async{
    if(busy)return;
    final owner=context.read<AuthProvider>().user?.id;
    setState((){busy=true;failed=false;result=null;});
    try{
      final rows=(await api.getRestaurants()).where((r)=>r.ownerId==owner).toList();
      if(!rows.any((r)=>r.id==id)) id=rows.firstOrNull?.id;
      if(frequency!=null&&id!=null)await api.dio.put('/business/$id/schedule',queryParameters:{'frequency':frequency});
      final response=id==null?null:await api.dio.get('/business/$id/analytics',queryParameters:period);
      if(mounted)setState((){owned=rows;result=response?.data as Map?;});
    }catch(_){if(mounted)setState(()=>failed=true);}
    finally{if(mounted)setState(()=>busy=false);}
  }

  Future<void> export(String format,[Map? file])async{
    final params=file==null?period:{'from':file['desde'],'to':file['hasta'],'archive':true};
    try{
      final res=await api.dio.get<List<int>>('/business/$id/export',queryParameters:{...params,'format':format},
        options:Options(responseType:ResponseType.bytes));
      final bytes=Uint8List.fromList(res.data!);
      if(bytes.length<64||!String.fromCharCodes(bytes.take(5)).startsWith(format=='pdf'?'%PDF-':'PK'))throw const FormatException();
      await download(bytes,'SavorSync-${params["from"]}-${params["to"]}.$format');
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No se pudo descargar el informe.')));
    }
  }

  @override
  Widget build(BuildContext context){
    final current=result?['current'] as Map? ?? {};
    final trend=result?['trend'] as List? ?? [];
    final max=trend.fold<double>(1,(m,row)=>((row[metric]??0) as num)>m?(row[metric] as num).toDouble():m);
    return Scaffold(appBar:AppBar(title:const Text('Analítica del restaurante'),actions:[IconButton(icon:const Icon(Icons.refresh),onPressed:()=>load())]),
      body:ListView(padding:const EdgeInsets.all(20),children:[
        if(busy) const LinearProgressIndicator(),
        if(failed) const Text('No se pudo consultar el informe. Vuelve a intentarlo.'),
        if(!busy&&!failed&&owned.isEmpty) const Text('Sin restaurantes propios.'),
        if(result!=null)...[
          DropdownButton<String>(isExpanded:true,value:id,items:[for(final r in owned) DropdownMenuItem(value:r.id,child:Text(r.name))],
            onChanged:(v){id=v;load();}),
          Wrap(spacing:10,runSpacing:8,children:[
            OutlinedButton.icon(icon:const Icon(Icons.date_range),label:Text('${day(from)} – ${day(to)}'),onPressed:()async{
              final range=await showDateRangePicker(context:context,firstDate:DateTime(2000),lastDate:DateTime.now(),initialDateRange:DateTimeRange(start:from,end:to));
              if(range!=null&&mounted){from=range.start;to=range.end;load();}
            }),
            if(kIsWeb)for(final fmt in ['pdf','xlsx'])FilledButton.icon(onPressed:()=>export(fmt),icon:const Icon(Icons.download),label:Text(fmt.toUpperCase())),
          ]),
          const SizedBox(height:16),
          const Text('Comparación con el intervalo anterior de igual duración'),
          Wrap(spacing:10,children:[for(final k in current.keys)ChoiceChip(selected:metric==k,
            label:Text('$k · ${current[k]??"—"}   anterior ${result!["previous"][k]??"—"}'),onSelected:(_)=>setState(()=>metric=k))]),
          const SizedBox(height:14),
          Text('Tendencia de $metric · días con actividad',style:Theme.of(context).textTheme.titleMedium),
          if(trend.isEmpty)const Text('Sin actividad en estas fechas.'),
          for(final row in trend)ListTile(title:Text(row['dia'].toString()),trailing:Text('${row[metric]??"—"}'),
            subtitle:LinearProgressIndicator(value:((row[metric]??0) as num).toDouble()/max)),
          if(current[metric]!=null&&result!['previous'][metric]!=null)
            Text('Variación absoluta de $metric · ${((current[metric] as num)-(result!["previous"][metric] as num)).toStringAsFixed(2)}'),
          const Text('Visita = apertura del detalle cargado. Las interacciones se cuentan por fecha de creación mientras sigan activas. Las reservas excluyen cancelaciones.'),
          const Divider(),
          const Text('Informes PDF programados'),
          for(final s in result!['schedule'])Text('${s["frecuencia"]} · próximo ${s["siguiente"]}'),
          Wrap(children:[for(final f in ['semanal','mensual','off']) TextButton(onPressed:()=>load(f),child:Text(f=='off'?'Desactivar':f))]),
          for(final f in result!['files'])ListTile(title:Text('${f["desde"]} – ${f["hasta"]}'),trailing:kIsWeb?IconButton(onPressed:()=>export('pdf',f),icon:const Icon(Icons.download)):null)
        ]
      ]));
  }
}
