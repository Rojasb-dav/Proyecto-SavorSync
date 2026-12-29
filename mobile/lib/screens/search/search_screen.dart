import '../../core/utils/image_url.dart';
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../profile/profile_screen.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/location.dart';
import '../../core/utils/restaurant_format.dart';
import '../../models/restaurant_model.dart';
import '../../widgets/smart_recommendation_modal.dart';
import '../restaurants/restaurant_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.asVisitor = false});

  final bool asVisitor;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ApiService _apiService = ApiService();
  List<RestaurantModel> _allRestaurants = [];
  List<RestaurantModel> _filteredRestaurants = [];
  String _selectedCategory = 'Todos';
  bool _loading = true;

  int _limit = 20, _price = 0, _stars = 0, _radius = 0;
  String _order = 'Relevancia';
  Position? _position;
  bool _offline = false;
  List<String> _recent = [];
  String? _key;
  Future<void> _history(String q, {bool remove=false}) async {
    final key=_key;
    if (key==null || q.isEmpty || widget.asVisitor) return;
    setState(()=>_recent=[if(!remove)q,..._recent.where((v)=>v!=q)].take(10).toList());
    await (await SharedPreferences.getInstance()).setStringList(key,_recent);
  }
  List<String> get _categories => ['Todos', ..._allRestaurants.map((r)=>r.category).toSet()];

  double _distance(RestaurantModel r) => !r.hasLocation || _position == null ? double.infinity :
      Geolocator.distanceBetween(_position!.latitude,_position!.longitude,r.latitude,r.longitude)/1000;

  bool _locating = false;
  Future<void> _nearby(int km) async {
    if (_locating) return;
    if (km>0) {
      setState(()=>_locating=true);
      final found=await findLocation();
      if(!mounted)return;
      setState(()=>_locating=false);
      final message=found.issue ?? (found.isLast ? 'La ubicación actual tarda. Usamos la última conocida.' : null);
      if(message!=null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));
      if(found.position==null)return;
      _position=found.position;
    }
    _radius=km;
    _applyFilters();
  }

  bool get _filtered => _price!=0 || _stars!=0 || _radius!=0 || _selectedCategory!='Todos';
  void _clearFilters() {
    _price=_stars=_radius=0;
    _selectedCategory='Todos';
    _applyFilters();
  }

  Widget _filterChip(String label, bool active) => Padding(
    padding:const EdgeInsets.only(right:6),
    child:Chip(
      label:Text(label,style:active?const TextStyle(color:Colors.white,fontWeight:FontWeight.bold):null),
      backgroundColor:active?AppColors.primary:null,
    ));

  Future<void> _people() async {
    try {
      final list=(await _apiService.dio.get('/suggestions')).data as List;
      if(!mounted)return;
      showModalBottomSheet<void>(context:context,builder:(sheet)=>SafeArea(child:list.isEmpty
        ? const ListTile(title:Text('Sin sugerencias nuevas'))
        : ListView(children:[for(final person in list) ListTile(title:Text('@${person["username"]}'),subtitle:Text(person['pending']==1?'Solicitud enviada':person['private_account']==true||person['private_account']==1?'Cuenta privada':'Cuenta pública'),onTap:(){
          Navigator.pop(sheet);
          Navigator.push(context,MaterialPageRoute(builder:(_)=>ProfileScreen(userId:person['id'] as String)));
        })])));
    } catch (_) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No se pudieron cargar sugerencias.')));
    }
  }

  @override
  void initState() {
    super.initState();
    _loadRestaurants();
  }

  Future<void> _loadRestaurants() async {
    final id=widget.asVisitor?null:context.read<AuthProvider>().user?.id;
    final prefs=await SharedPreferences.getInstance();
    if(!mounted)return;
    _key=id==null?null:'search.$id';
    _recent=_key==null?[]:prefs.getStringList(_key!)??[];
    try {
      final list = await _apiService.getRestaurants(asVisitor:true);
      if(!mounted)return;
      _allRestaurants=list;
      _loading=false;
      _offline=false;
      _applyFilters();
      await prefs.setString('public.catalog.v1',jsonEncode([for(final r in list) {
        'id':r.id,'name':r.name,'category':r.category,'address':r.address,
        'latitude':r.latitude,'longitude':r.longitude,'hasLocation':r.hasLocation,
        'ratingAverage':r.ratingAverage,'reviewsCount':r.reviewsCount,'priceRange':r.priceRange,
        'imageUrl':r.imageUrl,'status':r.status,'phone':r.phone
      }]));
    } catch (_) {
      if(!mounted)return;
      _offline=true;
      _loading=false;
      try {
        _allRestaurants=(jsonDecode(prefs.getString('public.catalog.v1')??'[]') as List)
          .map((r)=>RestaurantModel.fromJson(r as Map<String,dynamic>)).toList();
      } catch (_) { _allRestaurants=[]; }
      _applyFilters();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final query = _searchCtrl.text.toLowerCase().trim();
    setState(() {
      _filteredRestaurants = _allRestaurants.where((r) {
        final matchesQuery = query.isEmpty ||
            r.name.toLowerCase().contains(query) ||
            r.address.toLowerCase().contains(query) ||
            r.category.toLowerCase().contains(query);
        final matchesCategory =
            _selectedCategory == 'Todos' || r.category == _selectedCategory;
        return matchesQuery && matchesCategory && (_price==0||r.priceRange==_price)
            && r.ratingAverage>=_stars && (_radius==0||_distance(r)<=_radius);
      }).toList();
      _limit=20;
      _filteredRestaurants.sort((a,b)=> switch(_order){
        'Relevancia'=>a.name.toLowerCase().startsWith(query)==b.name.toLowerCase().startsWith(query)
            ? b.ratingAverage.compareTo(a.ratingAverage)
            : a.name.toLowerCase().startsWith(query)?-1:1,
          'Calificación'=>b.ratingAverage.compareTo(a.ratingAverage),
        'Precio'=>(a.priceRange??5).compareTo(b.priceRange??5),
        'Distancia'=>_distance(a).compareTo(_distance(b)),
        _=>a.name.compareTo(b.name),
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.textPrimary;

    return Scaffold(
      appBar: AppBar(
        title: Text('Descubre Restaurantes', style: TextStyle(color: textColor)),
        actions: [
          if (!widget.asVisitor) IconButton(icon:const Icon(Icons.people_outline),tooltip:'Foodies sugeridos',onPressed:_people),
          if (!widget.asVisitor) IconButton(
            icon: const Icon(Icons.auto_awesome_rounded, color: AppColors.primary),
            tooltip: 'Recomendaciones por preferencias',
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const SmartRecommendationModal(),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextFormField(
                controller: _searchCtrl,
                onChanged: (_) => _applyFilters(),
                onFieldSubmitted:(s){
                  final q=s.trim();
                  _history(q);
                },
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, cocina o dirección',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            _applyFilters();
                          },
                        )
                      : null,
                ),
              ),
            ),
            if(_offline) TextButton(onPressed:_loadRestaurants, child:const Text('Sin conexión · Catálogo guardado · Reintentar')),
            if(_locating) const Padding(padding:EdgeInsets.symmetric(horizontal:16,vertical:6),child:Row(children:[
              SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)),
              SizedBox(width:10),
              Expanded(child:Text('Buscando tu ubicación…')),
            ])),
            SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[
              PopupMenuButton<int>(onSelected:(v){_price=v;_applyFilters();},itemBuilder:(_)=>[for(int i=0;i<=4;i++)PopupMenuItem(value:i,child:Text(i==0?'Todos los precios':'Nivel $i'))],child:_filterChip(_price==0?'Precio':'Nivel $_price',_price!=0)),
              PopupMenuButton<int>(onSelected:(v){_stars=v;_applyFilters();},itemBuilder:(_)=>[for(int i=0;i<=5;i++)PopupMenuItem(value:i,child:Text(i==0?'Todas las calificaciones':'${count(i,'estrella','estrellas')} o más'))],child:_filterChip(_stars==0?'Estrellas':'$_stars+ estrellas',_stars!=0)),
              PopupMenuButton<int>(enabled:!_locating,onSelected:_nearby,itemBuilder:(_)=>[for(final i in [0,1,5,10,20])PopupMenuItem(value:i,child:Text(i==0?'Sin límite':'$i km'))],child:_filterChip(_radius==0?'Distancia':'Hasta $_radius km',_radius!=0)),
              PopupMenuButton<String>(onSelected:(v){_order=v;_applyFilters();},itemBuilder:(_)=>[for(final s in ['Relevancia','Nombre','Precio','Calificación',if(_position!=null)'Distancia'])PopupMenuItem(value:s,child:Text(s))],child:_filterChip('Orden: $_order',false)),
              if(_filtered) TextButton.icon(onPressed:_clearFilters,icon:const Icon(Icons.filter_alt_off,size:18),label:const Text('Limpiar filtros')),
              for(final s in _recent) InputChip(label:Text(s),onPressed:(){_searchCtrl.text=s;_applyFilters();},onDeleted:()=>_history(s,remove:true)),
            ])),
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final cat = _categories[i];
                  final isSelected = cat == _selectedCategory;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : textColor,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    backgroundColor: cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedCategory = cat);
                        _applyFilters();
                      }
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : _filteredRestaurants.isEmpty
                      ? Center(child: Text('No se encontraron restaurantes', style: TextStyle(color: textColor)))
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                    itemCount: _filteredRestaurants.length>_limit ? _limit+1 : _filteredRestaurants.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, i) {
                      if(i==_limit)return TextButton(onPressed:()=>setState(()=>_limit+=20),child:const Text('Ver más restaurantes'));
                      final r = _filteredRestaurants[i];
                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RestaurantDetailScreen(restaurant: r, asVisitor: widget.asVisitor),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.divider.withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: r.imageUrl.isEmpty ? const SizedBox(width:84,height:84,child:Icon(Icons.storefront)) : CachedNetworkImage(
                                        errorWidget: (_,__,___)=>const Icon(Icons.storefront),
                                        imageUrl: displayImage(r.imageUrl, 84),
                                        width: 84,
                                        height: 84,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(r.name, style: AppTextStyles.title.copyWith(color: textColor)),
                                          const SizedBox(height: 2),
                                          Text(r.category, style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 4),
                                          Text(r.address, style: AppTextStyles.caption.copyWith(color: textColor.withValues(alpha: 0.7)), maxLines: 1, overflow: TextOverflow.ellipsis),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 6,
                                            crossAxisAlignment: WrapCrossAlignment.center,
                                            children: [
                                              RatingBarIndicator(
                                                rating: r.ratingAverage,
                                                itemBuilder: (context, index) => const Icon(
                                                  Icons.star_rounded,
                                                  color: AppColors.accent,
                                                ),
                                                itemCount: 5,
                                                itemSize: 16.0,
                                              ),
                                              Text('${r.ratingAverage.toStringAsFixed(1)} (${r.reviewsCount})', style: AppTextStyles.caption.copyWith(color: textColor)),
                                              if (_distance(r).isFinite)
                                                Text(distanceLabel(_distance(r)), style: AppTextStyles.caption.copyWith(color: textColor, fontWeight: FontWeight.bold)),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(Icons.arrow_forward_ios_rounded, size: 16, color: textColor.withValues(alpha: 0.5)),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
