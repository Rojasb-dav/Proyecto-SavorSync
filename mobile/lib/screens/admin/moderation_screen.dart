import '../../core/services/live_sync.dart';
import '../../core/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/auth_service.dart';

class ModerationScreen extends StatefulWidget {
  const ModerationScreen({super.key});

  @override
  State<ModerationScreen> createState() => _ModerationScreenState();
}

class _ModerationScreenState extends State<ModerationScreen> with LiveView<ModerationScreen> {
  @override
  Future<void> reloadLive() async { await refresh(); }

  final AuthService _authService = AuthService();

  Future<void> _showCreateInternalModeratorDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final usernameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    bool loading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.admin_panel_settings_rounded, color: AppColors.primary, size: 26),
              const SizedBox(width: 10),
              Text('Crear Moderador Interno', style: AppTextStyles.title),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre completo'),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: usernameCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre de usuario'),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(labelText: 'Correo electrónico'),
                    validator: (v) => !v!.contains('@') ? 'Correo inválido' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Contraseña'),
                    validator: (v) => v!.length < 6 ? 'Mínimo 6 caracteres' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: loading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDlgState(() => loading = true);
                      try {
                        await _authService.createModerator(
                          email: emailCtrl.text.trim(),
                          username: usernameCtrl.text.trim(),
                          password: passwordCtrl.text,
                          fullName: nameCtrl.text.trim(),
                        );

                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Cuenta de moderador creada con éxito'), backgroundColor: Colors.green),
                        );
                      } catch (e) {
                        setDlgState(() => loading = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error al crear moderador: $e')),
                        );
                      }
                    },
              child: loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Crear Moderador', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  final api=ApiService().dio;
  Map? data;
  List staff=[];
  bool loading=false,failed=false;

  @override
  void initState(){super.initState(); refresh();}

  Future<void> refresh([Future<dynamic> Function()? action]) async{
    if(loading)return;
    final admin=context.read<AuthProvider>().user?.role=='admin_sistema';
    setState(()=>loading=true);
    try{
      await action?.call();
      final result=(await api.get('/staff')).data as Map;
      final people=admin?(await api.get('/personnel')).data as List:[];
      if(mounted)setState((){data=result;staff=people;failed=false;});
    } catch(_){if(mounted)setState(()=>failed=true);}
    finally{if(mounted)setState(()=>loading=false);}
  }

  Future<String?> prompt(String label,[String value='']) async{
    String text=value;
    return showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(label),content:TextFormField(initialValue:value,onChanged:(v)=>text=v,maxLength:value.isEmpty?1000:100),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:(){if(text.trim().isNotEmpty) Navigator.pop(ctx,text.trim());},child:const Text('Confirmar'))]));
  }

  @override
  Widget build(BuildContext context){
    final admin=context.watch<AuthProvider>().user?.role=='admin_sistema';
    return Scaffold(appBar:AppBar(title:const Text('Moderación'),actions:[
      if(admin) FilledButton.icon(onPressed:()async{await _showCreateInternalModeratorDialog(context);if(mounted)refresh();},
        icon:const Icon(Icons.person_add_alt),label:const Text('Crear moderador')),
      IconButton(onPressed:()=>refresh(),icon:const Icon(Icons.refresh))
    ]), body:ListView(padding:const EdgeInsets.all(18),children:[
      if(loading) const LinearProgressIndicator(),
      if(failed) const Text('No se pudo completar la operación. Actualiza la cola.'),
      if(data!=null)...[
        Wrap(spacing:12,children:[for(final metric in (data!['metrics'] as Map).entries)
          Chip(label:Text('${metric.key} · ${metric.value}'))]),
        if(admin) ExpansionTile(title:Text('Moderadores (${staff.length})'),children:[
          for(final p in staff) ListTile(title:Text(p['full_name']),subtitle:Text('@${p["username"]}'),
            onTap:()async{
              final name=await prompt('Editar nombre',p['full_name']);
              if(name!=null&&mounted)refresh(()=>api.put('/personnel/${p["id"]}',data:{'name':name,'active':p['is_active']==true||p['is_active']==1}));
            },
            trailing:Switch(value:p['is_active']==true||p['is_active']==1,onChanged:loading?null:(v)=>refresh(()=>api.put('/personnel/${p["id"]}',data:{'name':p['full_name'],'active':v}))))
        ]),
        const ListTile(title:Text('Reportes pendientes')),
        if((data!['reports'] as List).isEmpty)const Text('No hay reportes pendientes.'),
        for(final r in data!['reports']) Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${r["tipo_contenido"]} · ${r["motivo"]}',style:AppTextStyles.title),
          if(r['spam']==1) const Chip(label:Text('Posible spam por repetición')),
          Text(r['descripcion']??''),SelectableText(r['contenido']??'Contenido retirado'),
          Wrap(children:[for(final a in ['aprobado','advertido','oculto',if(r['tipo_contenido']!='restaurante')'eliminado'])
            TextButton(onPressed:loading?null:()async{
              final note=await prompt('Nota interna · $a');
              if(note!=null&&mounted)refresh(()=>api.put('/staff/${r["id"]}',data:{'action':a,'note':note}));
            },child:Text(a))])
        ]))),
        ExpansionTile(title:const Text('Historial de actuaciones'),children:[
          for(final h in data!['history']) ListTile(title:Text('${h["accion"]} · ${h["username"]}'),subtitle:Text('${h["created_at"]} · ${h["reporte_id"]}\n${h["notas"]}'))
        ])
      ]
    ]));
  }
}
