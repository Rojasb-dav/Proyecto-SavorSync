import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

String offerDate(DateTime day) =>
    '${day.day.toString().padLeft(2,'0')}/${day.month.toString().padLeft(2,'0')}/${day.year}';

String? discountError(String? input, String kind) {
  final raw=(input??'').trim().replaceAll(',','.');
  if(!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(raw)) {
    return 'Escribe un importe con hasta dos decimales, sin separador de miles.';
  }
  final n=double.parse(raw);
  if(n<=0) return 'El descuento debe ser mayor que cero.';
  if(kind=='porcentaje' && n>100) return 'El porcentaje no puede superar 100.';
  return null;
}

String offerError(Object error) {
  final status=error is DioException ? error.response?.statusCode : null;
  return switch(status) {
    400 => 'Revisa el título, las fechas y el descuento.',
    401 || 403 => 'Tu sesión o tus permisos no permiten este cambio.',
    404 || 409 => 'La oferta ya no está disponible para este cambio. Actualiza el listado.',
    429 => 'Espera un momento antes de volver a intentarlo.',
    _ => 'No se pudo confirmar el cambio. Revisa la conexión y el listado antes de repetirlo.',
  };
}

class OfferDialog extends StatefulWidget {
  const OfferDialog({super.key, required this.event, required this.save});
  final bool event;
  final Future<void> Function(Map<String,dynamic>) save;
  @override
  State<OfferDialog> createState()=>_OfferDialogState();
}

class _OfferDialogState extends State<OfferDialog> {
  final form=GlobalKey<FormState>();
  String title='', description='', amount='', kind='porcentaje';
  DateTime? start,end;
  String? message;
  bool saving=false;

  Future<void> pick(bool first) async {
    final initial=first ? start : end ?? start;
    final day=await showDatePicker(context:context,
      helpText:first?'Inicio':'Fin',cancelText:'Cancelar',confirmText:'Seleccionar',
      initialDate:initial??DateTime.now(),
      firstDate:!first && start!=null ? start! : DateTime(1000),
      lastDate:DateTime(9999,12,31));
    if(!mounted||day==null)return;
    setState((){
      if(first){
        start=day;
        if(end?.isBefore(day)??false) end=null;
      }else{
        end=day;
      }
      message=null;
    });
  }

  Future<void> submit() async {
    if(saving||!form.currentState!.validate())return;
    if(start==null||end==null||end!.isBefore(start!)){
      setState(()=>message='Selecciona inicio y fin en orden cronológico.');
      return;
    }
    setState((){saving=true;message=null;});
    try {
      await widget.save({
        'event':widget.event,'title':title.trim(),'description':description.trim(),
        'kind':kind,'value':widget.event?0:num.parse(amount.trim().replaceAll(',','.')),
        'start':start!.toIso8601String().substring(0,10),
        'end':end!.toIso8601String().substring(0,10),
      });
      if(mounted)Navigator.pop(context,true);
    }catch(error){
      if(mounted)setState((){saving=false;message=offerError(error);});
    }
  }

  @override
  Widget build(BuildContext context)=>PopScope(
    canPop:!saving,
    child:AlertDialog(scrollable:true,
      title:Text(widget.event?'Nuevo evento':'Nueva promoción'),
      content:SizedBox(width:400,child:Form(key:form,child:AbsorbPointer(
        absorbing:saving,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          TextFormField(maxLength:100,decoration:const InputDecoration(labelText:'Título'),
            onChanged:(v)=>title=v,validator:(v)=>(v??'').trim().isEmpty?'Escribe un título.':null),
          TextFormField(decoration:const InputDecoration(labelText:'Descripción (opcional)'),
            maxLines:2,onChanged:(v)=>description=v),
          const SizedBox(height:12),
          for(final first in [true,false])
            Padding(padding:const EdgeInsets.symmetric(vertical:5),child:
              OutlinedButton.icon(style:OutlinedButton.styleFrom(minimumSize:const Size(64,52)),
                onPressed:()=>pick(first),icon:const Icon(Icons.calendar_month),
                label:Text('${first?"Inicio":"Fin"} · ${(first?start:end)==null?"Seleccionar":offerDate((first?start:end)!)}',
                  textAlign:TextAlign.center))),
          const SizedBox(height:10),
          if(!widget.event)...[
            DropdownButtonFormField<String>(initialValue:kind,
              decoration:const InputDecoration(labelText:'Tipo de descuento'),
              items:const [DropdownMenuItem(value:'porcentaje',child:Text('Porcentaje')),
                DropdownMenuItem(value:'fijo',child:Text('Valor fijo'))],
              onChanged:(v)=>setState(()=>kind=v!)),
            TextFormField(keyboardType:const TextInputType.numberWithOptions(decimal:true),
              decoration:InputDecoration(labelText:'Descuento',suffixText:kind=='porcentaje'?'%':'COP',errorMaxLines:3),
              onChanged:(v)=>amount=v,validator:(v)=>discountError(v,kind)),
          ],
          if(message!=null)Semantics(liveRegion:true,child:Text(message!,
            style:TextStyle(color:Theme.of(context).colorScheme.error))),
        ])))),
      actions:[
        TextButton(onPressed:saving?null:()=>Navigator.pop(context),child:const Text('Cancelar')),
        FilledButton(onPressed:saving?null:submit,child:Text(saving?'Guardando…':'Guardar')),
      ],
    ));
}
