import '../../core/utils/image_url.dart';
import '../../core/utils/restaurant_format.dart';
import '../../core/utils/venue_selection.dart';
import '../../core/services/live_sync.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/api_service.dart';
import '../../models/menu_item_model.dart';
import '../../models/restaurant_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/cloudinary_service.dart';

class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen> with LiveView<MenuManagementScreen> {
  @override
  Future<void> reloadLive() async { await _loadData(); }

  RestaurantModel? _restaurant;
  List<MenuItemModel> _menuItems = [];
  bool _loading = true;
  String _selectedCategory = 'Todas';
  final ApiService _apiService = ApiService();

  static const List<String> _categories = [
    'Todas',
    'Entradas',
    'Platos Fuertes',
    'Postres',
    'Bebidas',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  List<RestaurantModel> _owned=[];
  int _generation=0;
  Future<void> _loadData([String? selected]) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    // Una consulta anterior que termina tarde no puede devolver la pantalla a otro local.
    final generation=++_generation;

    try {
      final list = (await _apiService.getRestaurants()).where((r)=>r.ownerId==user.id).toList();
      if(list.isNotEmpty){
        if(selected!=null)await VenueSelection.save(user.id,selected);
        final id=await VenueSelection.resolve(user.id,list.map((r)=>r.id),current:selected??_restaurant?.id);
        final myRest=list.firstWhere((r)=>r.id==id);
        final menu = await _apiService.getMenu(myRest.id);
        if (mounted && generation==_generation) {
          setState(() {
            _owned=list;
            _restaurant = myRest;
            _menuItems = menu;
            _loading = false;
          });
        }
      } else {
        if (mounted) setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (_restaurant == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.storefront_outlined, size: 64, color: context.faint),
                const SizedBox(height: 16),
                Text('Primero debes registrar tu restaurante', style: AppTextStyles.title),
                const SizedBox(height: 8),
                Text(
                  'Dirígete a la pestaña "Mi Restaurante" para registrar los datos iniciales de tu establecimiento.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.subtle,
                ),
              ],
            ),
          ),
        ),
      );
    }

    List<MenuItemModel> items = _menuItems;
    if (_selectedCategory != 'Todas') {
      items = items.where((i) => i.category == _selectedCategory).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: DropdownButton<String>(value:_restaurant!.id,items:[for(final r in _owned) DropdownMenuItem(value:r.id,child:Text('Menú · ${r.name}'))],
          onChanged:(v){if(v!=null){_selectedCategory='Todas';_loadData(v);}}),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Agregar Plato'),
        onPressed: () => _showAddEditDialog(context),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
                children: {..._categories,..._menuItems.map((m)=>m.category)}.map((cat) {
                final selected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : context.ink,
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.restaurant_menu_rounded, size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text('No hay platos en esta categoría', style: AppTextStyles.subtle),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final item = items[i];
                      return Container(
                        decoration: BoxDecoration(
                          color: context.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: context.line),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 60,
                              height: 60,
                              child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                                  ? Image.network(displayImage(item.imageUrl!,60), fit: BoxFit.cover)
                                  : Container(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      child: const Icon(Icons.fastfood_rounded, color: AppColors.primary),
                                    ),
                            ),
                          ),
                          title: Text(item.name, style: AppTextStyles.title.copyWith(fontSize: 15)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (item.description.isNotEmpty)
                                Text(item.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.caption),
                              const SizedBox(height: 4),
                              Text(
                                priceLabel(item.price),
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 14),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: item.isAvailable,
                                activeThumbColor: AppColors.primary,
                      onChanged:(val)async{
                        try{
                          await _apiService.dio.put('/restaurants/${item.restaurantId}/menu/${item.id}',data:{'isAvailable':val});
                          if(mounted)await _loadData();
                        }catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No se actualizó el plato.')));}
                      },
                              ),
                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert_rounded),
                                onSelected: (val) {
                                  if (val == 'edit') {
                                    _showAddEditDialog(context, item: item);
                                  } else if (val == 'delete') {
                                    _deleteItem(item);
                                  }
                                },
                                itemBuilder: (ctx) => [
                                  const PopupMenuItem(value: 'edit', child: Text('Editar')),
                                  const PopupMenuItem(value: 'delete', child: Text('Eliminar', style: TextStyle(color: Colors.red))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _deleteItem(MenuItemModel item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar plato'),
        content: Text('¿Deseas eliminar "${item.name}" del menú?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed:()async{
                try{
                  await _apiService.dio.delete('/restaurants/${item.restaurantId}/menu/${item.id}');
                  if(ctx.mounted)Navigator.pop(ctx);
                  if(mounted)await _loadData();
                }catch(_){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content:Text('No se eliminó el plato.')));}
              },
            child: const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAddEditDialog(BuildContext context, {MenuItemModel? item}) {
    // El formulario guarda en el local con el que se abrió, aunque la pantalla se actualice.
    final path='/restaurants/${item?.restaurantId??_restaurant!.id}/menu';
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    final descCtrl = TextEditingController(text: item?.description ?? '');
    final priceCtrl = TextEditingController(text: item == null ? '' : item.price.toStringAsFixed(item.price % 1 == 0 ? 0 : 2));
    final formKey = GlobalKey<FormState>();
    String? cat = item == null ? 'Platos Fuertes' : item.category.trim().isEmpty ? null : item.category;
    XFile? pickedFile;
    String? existingUrl = item?.imageUrl;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setStateModal) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx2).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(key: formKey, child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item == null ? 'Nuevo Plato' : 'Editar Plato', style: AppTextStyles.headline),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () async {
                    final p = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
                    if (p != null) setStateModal(() => pickedFile = p);
                  },
                  child: Container(
                    height: 100,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: context.blank,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.line),
                    ),
                    child: pickedFile != null
                        ? Image.network(pickedFile!.path, fit: BoxFit.cover)
                        : (existingUrl != null && existingUrl.isNotEmpty
                            ? Image.network(displayImage(existingUrl,480), fit: BoxFit.cover)
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
                                  SizedBox(height: 4),
                                  Text('Seleccionar imagen'),
                                ],
                              )),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nombre del plato'),
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe el nombre del plato.' : null),
                const SizedBox(height: 12),
                TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Descripción')),
                const SizedBox(height: 12),
                TextFormField(controller: priceCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Precio (\$)', errorMaxLines: 2),
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe el precio.' : parsePrice(v!) == null ? 'Escribe solo el valor, por ejemplo 15000.' : null),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(initialValue:cat,isExpanded:true,decoration:const InputDecoration(labelText:'Categoría'),
                  items:[
                    // Un plato antiguo conserva su categoría aunque ya no esté en la lista.
                    for(final c in {..._categories.skip(1),if(cat!=null)cat!})DropdownMenuItem(value:c,child:Text(c)),
                  ],
                  validator:(v)=>v==null?'Elige una categoría.':null,
                  onChanged:(v)=>cat=v),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                    onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                      try {
                      final price=parsePrice(priceCtrl.text)!;
                        String? finalUrl = existingUrl;

                        if (pickedFile != null) {
                          finalUrl = await CloudinaryService.uploadImageXFile(pickedFile!);
                        }

                      final data={'name':nameCtrl.text.trim(),'description':descCtrl.text.trim(),'price':price,
                        'category':cat,if(finalUrl!=null && finalUrl.isNotEmpty)'imageUrl':finalUrl};
                      if(item==null){await _apiService.dio.post(path,data:data);}
                      else{await _apiService.dio.put('$path/${item.id}',data:data);}
                      if(mounted)await _loadData();
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (error) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('No se guardó el plato. Comprueba los datos.')),
                          );
                        }
                      }
                    },
                    child: Text(item == null ? 'Guardar Plato' : 'Actualizar', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            )),
          ),
        ),
      ),
    );
  }
}
