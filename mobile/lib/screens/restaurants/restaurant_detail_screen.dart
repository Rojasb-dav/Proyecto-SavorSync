import 'dish_detail.dart';
import '../../core/utils/image_url.dart';
import '../../core/utils/restaurant_format.dart';
import '../../core/services/live_sync.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/api_service.dart';

import '../../models/menu_item_model.dart';
import '../../models/post_model.dart';
import '../../models/restaurant_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/post_card.dart';
import 'create_reservation_modal.dart';

class RestaurantDetailScreen extends StatefulWidget {
  final RestaurantModel restaurant;
  const RestaurantDetailScreen({super.key, required this.restaurant, this.asVisitor = false});

  final bool asVisitor;

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> with SingleTickerProviderStateMixin, LiveView<RestaurantDetailScreen> {
  @override
  Future<void> reloadLive() async { await _loadData(); }

  bool _isFavorite = false;
  List<PostModel> _communityReviews = [];
  List<Map<String,dynamic>> _officialPosts = [];
  Map _details={};
  bool _visited=false;
  Future<void> _visit() async{
    try{await _apiService.dio.post('/restaurants/${widget.restaurant.id}/visit',options:ApiService.authRequestOptions());}
    catch(_){ /* El contador no bloquea la consulta. */ }
  }
  List<MenuItemModel> _menuItems = [];
  bool _loadingPosts = true;
  final ApiService _apiService = ApiService();
  bool _changing = false, _failed = false;
  late TabController _tabController;

  Future<void> _call(String phone) async {
    var opened = false;
    try {
      opened = await launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^0-9+*#]'), '')));
    } catch (_) { /* Sin aplicación de llamadas se copia el número. */ }
    if (opened) return;
    await Clipboard.setData(ClipboardData(text: phone));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir el marcador. Número copiado.')));
  }

  void _openDish(MenuItemModel item) {
    if (!widget.asVisitor && context.read<AuthProvider>().user?.role=='foodie') {
      // El registro no bloquea la consulta. El servidor cuenta una vez por persona y día.
      _apiService.dio.post('/restaurants/${widget.restaurant.id}/menu/${item.id}/view').then((_){},onError:(_){});
    }
    showModalBottomSheet<void>(context:context,isScrollControlled:true,builder:(_)=>DishDetail(item:item));
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    if (!widget.asVisitor) _checkFavoriteStatus();
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _checkFavoriteStatus() async {
    try {
      final ids = await _apiService.favorites();
      if (mounted) setState(() => _isFavorite = ids.contains(widget.restaurant.id));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudieron consultar los favoritos.')));
    }
  }

  Future<void> _toggleFavorite() async {
    if (_changing) return;
    setState(() => _changing = true);
    try {
      await _apiService.favorite(widget.restaurant.id, !_isFavorite);
      if (mounted) setState(() => _isFavorite = !_isFavorite);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se guardó el cambio.')));
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  double get _mean => _communityReviews.isEmpty ? 0 : _communityReviews.fold<double>(0, (sum,p) => sum+p.rating)/_communityReviews.length;

  Future<void> _loadData() async {
    try {
      final posts = await _apiService.getPosts(asVisitor: widget.asVisitor);
      final menu = await _apiService.getMenu(widget.restaurant.id, asVisitor: widget.asVisitor);

      final matching = posts.where((p) => p.restaurantId == widget.restaurant.id && p.status == 'publicada' && p.isPublic).toList();
      final offers = await _apiService.promotions(widget.restaurant.id);
      final extra=(await _apiService.dio.get('/restaurants/${widget.restaurant.id}/details',options:ApiService.authRequestOptions())).data as Map;
      if(!mounted)return;
      _details=extra;
      if(!_visited){_visited=true;_visit();}

      if (!mounted) return;
      setState(() {
        _communityReviews = matching;
        _officialPosts = offers;
        _failed = false;
        _menuItems = menu;
        _loadingPosts = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() { _loadingPosts = false; _failed = true; });
    }
  }

  Future<void> _showReportRestaurantModal() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inicia sesión para enviar un reporte')),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final descCtrl = TextEditingController();
    String selectedMotivo = 'Información Inexacta o Incompleta';
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.report_problem_rounded, color: Colors.red, size: 26),
              const SizedBox(width: 10),
              Expanded(child: Text('Reportar Restaurante', style: AppTextStyles.title)),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Indica la razón de tu reporte sobre ${widget.restaurant.name}:', style: AppTextStyles.caption),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedMotivo,
                    // El motivo ocupa las líneas que necesite, sin pasar bajo la flecha.
                    isExpanded: true,
                    isDense: false,
                    itemHeight: null,
                    decoration: const InputDecoration(labelText: 'Motivo del reporte *'),
                    items: const [
                      DropdownMenuItem(value: 'Información Inexacta o Incompleta', child: Text('Información Inexacta o Incompleta')),
                      DropdownMenuItem(value: 'Establecimiento Inexistente / Cerrado', child: Text('Establecimiento Inexistente / Cerrado')),
                      DropdownMenuItem(value: 'Mal Servicio o Problemas de Higiene', child: Text('Mal Servicio o Problemas de Higiene')),
                      DropdownMenuItem(value: 'Precios Incorrectos en el Menú', child: Text('Precios Incorrectos en el Menú')),
                      DropdownMenuItem(value: 'Contenido / Fotos Inapropiadas', child: Text('Contenido / Fotos Inapropiadas')),
                    ],
                    onChanged: (val) {
                      if (val != null) setDlgState(() => selectedMotivo = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Detalles del reporte',
                      helperText: 'Opcional',
                      alignLabelWithHint: true,
                      hintMaxLines: 3,
                      hintText: 'Describe brevemente lo sucedido para que el equipo de moderación pueda investigarlo...',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDlgState(() => isSaving = true);
                      try {
                        await _apiService.report('restaurante', widget.restaurant.id, selectedMotivo, descCtrl.text.trim());

                        if (!mounted) return;
                        Navigator.pop(dialogCtx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Reporte enviado con éxito al equipo de moderación. ¡Gracias por tu colaboración!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } catch (e) {
                        setDlgState(() => isSaving = false);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error al enviar reporte: $e')),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Enviar Reporte', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.restaurant;
    final cardColor = Theme.of(context).cardColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.textPrimary;

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            backgroundColor:const Color(0xff342219),
            foregroundColor:Colors.white,
            surfaceTintColor:Colors.transparent,
            leading: const Center(child: CircleAvatar(backgroundColor: Colors.black87, child: BackButton(color: Colors.white))),
            expandedHeight: 240,
            pinned: true,
            flexibleSpace: LayoutBuilder(builder: (context, box) {
              // Desplegada, el nombre usa todo el ancho; recogida, cabe entre los botones.
              final folded = MediaQuery.paddingOf(context).top + kToolbarHeight;
              final open = ((box.maxHeight - folded) / (240 - kToolbarHeight)).clamp(0.0, 1.0);
              return FlexibleSpaceBar(
              expandedTitleScale: 1.2,
              titlePadding: EdgeInsets.only(left: 60 - 40 * open, right: (widget.asVisitor ? 16 : 104) * (1 - open) + 20 * open, bottom: 4),
              title: SizedBox(height: 48, child: Align(alignment: Alignment.centerLeft,
                child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15,
                  child: Text(r.name,maxLines:2,overflow:TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: r.name.length > 34 ? 14 + 3 * open : 17, height: 1.15))))),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (r.imageUrl.isNotEmpty) CachedNetworkImage(
                    imageUrl: displayImage(r.imageUrl,960),
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: AppColors.divider),
                    errorWidget: (_, __, ___) => Container(color: AppColors.divider),
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87],
                      ),
                    ),
                  ),
                ],
              ),
            );}),
            actions: [
              if (!widget.asVisitor) IconButton(
                icon: Icon(
                  _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: _isFavorite ? AppColors.primary : Colors.white,
                ),
                onPressed: _changing ? null : _toggleFavorite,
              ),
              if (!widget.asVisitor) IconButton(
                icon: const Icon(Icons.flag_rounded, color: Colors.white),
                tooltip: 'Reportar Restaurante',
                onPressed: _showReportRestaurantModal,
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          r.category,
                          style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const Spacer(),
                      RatingBarIndicator(
                        rating: _loadingPosts ? r.ratingAverage : _mean,
                        itemBuilder: (context, index) => const Icon(
                          Icons.star_rounded,
                          color: AppColors.accent,
                        ),
                        itemCount: 5,
                        itemSize: 20.0,
                      ),
                      const SizedBox(width: 6),
                      Text(_loadingPosts ? 'Cargando…' : '${_mean.toStringAsFixed(1)} (${_communityReviews.length})', style: AppTextStyles.caption.copyWith(color: textColor)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (r.description.isNotEmpty) ...[
                    Text(r.description, style: AppTextStyles.body.copyWith(color: textColor)),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(r.address, style: AppTextStyles.subtle.copyWith(color: textColor.withValues(alpha: 0.7)))),
                    ],
                  ),
                  if (r.phone.trim().isNotEmpty) Semantics(button: true, hint: 'Llamar al restaurante', child: InkWell(
                    onTap: () => _call(r.phone.trim()),
                    child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Row(
                      children: [
                        const Icon(Icons.phone_rounded, color: AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        Expanded(child: Text(r.phone.trim(), style: AppTextStyles.subtle.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600))),
                      ],
                    )),
                  )),
                if(_details.isNotEmpty) ExpansionTile(title:const Text('Horarios y galería'),children:[
                  for(final label in scheduleLabels(_details['hours']))ListTile(title:Text(label)),
                  Wrap(children:[for(final img in _details['gallery'])Image.network(displayImage(img['url'],120),width:120,height:100,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const Icon(Icons.broken_image_outlined))]),
                  if((_details['hours'] as List).isEmpty&&(_details['gallery'] as List).isEmpty)const Text('Sin horarios ni fotos adicionales')
                ]),

                  TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                    controller: _tabController,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: textColor.withValues(alpha: 0.6),
                    indicatorColor: AppColors.primary,
                    tabs: [
                      const Tab(icon: Icon(Icons.restaurant_menu_rounded), text: 'Menú / Carta'),
                      Tab(icon: const Icon(Icons.rate_review_rounded), text: 'Reseñas (${_communityReviews.length})'),
                      Tab(icon: const Icon(Icons.campaign_rounded), text: 'Promociones (${_officialPosts.length})'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        body: _failed ? Center(child: TextButton(onPressed: _loadData, child: const Text('No se pudo cargar el detalle. Reintentar'))) : TabBarView(
          controller: _tabController,
          children: [
            _menuItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.restaurant_menu_rounded, size: 54, color: context.glyph),
                        const SizedBox(height: 12),
                        Text('Todavía no hay platos disponibles', style: AppTextStyles.title.copyWith(color: textColor)),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _menuItems.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final item = _menuItems[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _openDish(item),
                        child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.divider.withValues(alpha: 0.3)),
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: (item.imageUrl??'').isEmpty ? const SizedBox(width:80,height:80,child:Icon(Icons.restaurant)) : CachedNetworkImage(
                                errorWidget: (_,__,___)=>const Icon(Icons.restaurant),
                                imageUrl: displayImage(item.imageUrl!,80),
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(child: Text(item.name, style: AppTextStyles.title.copyWith(fontSize: 15, color: textColor))),
                                      if (!item.isAvailable)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(6)),
                                          child: const Text('Agotado', style: TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(item.category, style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                                  if (item.description.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(item.description, style: AppTextStyles.caption.copyWith(color: textColor.withValues(alpha: 0.7)), maxLines: 2, overflow: TextOverflow.ellipsis),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    priceLabel(item.price),
                                    style: AppTextStyles.title.copyWith(color: AppColors.primary, fontSize: 15, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ));
                    },
                  ),

            _loadingPosts
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _communityReviews.isEmpty
                    ? Center(child: Text('Sé el primero en calificar este restaurante', style: TextStyle(color: textColor)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _communityReviews.length,
                        itemBuilder: (context, i) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child:Column(children:[
                            PostCard(post:_communityReviews[i],onDeleted:_loadData,asVisitor:widget.asVisitor),
                            for(final reply in _details['replies']??[]) if(reply['publicacion_id']==_communityReviews[i].id)
                              ListTile(leading:const Icon(Icons.store),title:const Text('Respuesta del local'),subtitle:Text(reply['respuesta']))
                          ]),
                        ),
                      ),

            _loadingPosts
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _officialPosts.isEmpty
                    ? Center(child: Text('El restaurante aún no ha publicado promociones u ofertas especiales', style: TextStyle(color: textColor), textAlign: TextAlign.center))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _officialPosts.length,
                        itemBuilder: (context, i) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(child: ListTile(
                            title: Text(_officialPosts[i]['titulo'].toString()),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if ((_officialPosts[i]['descripcion'] ?? '').toString().trim().isNotEmpty)
                                  Text(_officialPosts[i]['descripcion'].toString()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFE6D5),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      child: Text(offerLabel(_officialPosts[i]),
                                        style: const TextStyle(color: Color(0xFF8C320D), fontWeight: FontWeight.w700)),
                                    ),
                                  ),
                                ),
                                Text("Hasta el ${restaurantDate(_officialPosts[i]['fecha_fin'])}"),
                              ],
                            ),
                          )),
                        ),
                      ),
          ],
        ),
      ),
      bottomNavigationBar: widget.asVisitor ? null : SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.table_restaurant_rounded, color: Colors.white),
            label: const Text('Solicitar Reserva', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            onPressed: () {
              final user = context.read<AuthProvider>().user;
              if (user == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Inicia sesión para reservar')),
                );
                return;
              }
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => CreateReservationModal(restaurant: r),
              );
            },
          ),
        ),
      ),
    );
  }
}
