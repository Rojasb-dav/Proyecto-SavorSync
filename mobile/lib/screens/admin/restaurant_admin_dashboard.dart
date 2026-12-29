import 'legal_documents.dart';
import '../../core/utils/image_url.dart';
import '../../core/utils/venue_status.dart';
import '../../core/utils/venue_selection.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/api_service.dart';
import '../../models/restaurant_model.dart';
import '../../widgets/map_credit.dart';
import '../../providers/auth_provider.dart';
import '../../services/cloudinary_service.dart';
import 'analytics_dashboard.dart';

class RestaurantAdminDashboard extends StatefulWidget {
  const RestaurantAdminDashboard({super.key});

  @override
  State<RestaurantAdminDashboard> createState() => _RestaurantAdminDashboardState();
}

class _RestaurantAdminDashboardState extends State<RestaurantAdminDashboard> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  List<RestaurantModel> _owned=[];
  int _price=1;
  final ApiService _apiService = ApiService();

  RestaurantModel? _restaurant;
  XFile? _pickedImage;
  String? _imageUrl;
  double? _latitude;
  double? _longitude;
  bool _loading = true;
  bool _saving = false;
  bool _gettingLocation = false;

  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _loadRestaurant();
  }

  Future<void> _loadRestaurant() async {
    try {
      final owner=context.read<AuthProvider>().user?.id;
      final list=(await _apiService.getRestaurants()).where((r)=>r.ownerId==owner).toList();
      if(!mounted)return;
      _owned=list;
      if (list.isNotEmpty && owner!=null) {
        final id=await VenueSelection.resolve(owner,list.map((r)=>r.id),current:_restaurant?.id);
        if(!mounted)return;
        _setRestaurantData(list.firstWhere((r)=>r.id==id));
      } else {
        if (mounted) setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _setRestaurantData(RestaurantModel res) {
    setState(() {
      _restaurant = res;
      _nameCtrl.text = res.name;
      _addressCtrl.text = res.address;
      _categoryCtrl.text = res.category;
      _descCtrl.text = res.description;
      _phoneCtrl.text = res.phone;
      _pickedImage=null;
      _price=res.priceRange??1;
      _imageUrl=res.imageUrl;
      _latitude = res.hasLocation ? res.latitude : null;
      _longitude = res.hasLocation ? res.longitude : null;
      _loading = false;
    });
  }

  Future<void> _fetchCurrentGpsAddress() async {
    setState(() => _gettingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Por favor activa los servicios de ubicación GPS en tu dispositivo')),
          );
        }
        setState(() => _gettingLocation = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _gettingLocation = false);
          return;
        }
      }

      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      _latitude = pos.latitude;
      _longitude = pos.longitude;

      _mapController.move(LatLng(pos.latitude, pos.longitude), 15.0);

      if(const bool.fromEnvironment('LOCAL_DEMO')) {
        if(mounted)setState(()=>_gettingLocation=false);
        return;
      }
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=${pos.latitude}&lon=${pos.longitude}&zoom=18&addressdetails=1',
      );
      final response = await http.get(url, headers: {'User-Agent': 'SavorSync-App/1.0 (co.edu.umb.savorsync)'});

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final addressObj = data['address'] as Map<String, dynamic>?;
        final road = addressObj?['road'] ?? addressObj?['pedestrian'] ?? addressObj?['suburb'] ?? '';
        final houseNumber = addressObj?['house_number'] ?? '';
        final neighbourhood = addressObj?['neighbourhood'] ?? addressObj?['suburb'] ?? addressObj?['city_district'] ?? 'Bogotá';

        String formattedAddress = data['display_name'] ?? '';
        if (road.isNotEmpty) {
          formattedAddress = '$road $houseNumber, $neighbourhood, Bogotá'.replaceAll(' ,', ',');
        }

        if (mounted) {
          setState(() {
            _addressCtrl.text = formattedAddress;
            _gettingLocation = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Dirección y coordenadas GPS capturadas con éxito'), backgroundColor: Colors.green),
          );
        }
      } else {
        if (mounted) {
          setState(() {
            _gettingLocation = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _gettingLocation = false);
      }
    }
  }

  Future<void> _geocodeAddressIfNeeded(String address) async {
    try {
      if(const bool.fromEnvironment('LOCAL_DEMO')) return;
      final queryUrl = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent('$address, Bogotá, Colombia')}&format=json&limit=1',
      );
      final response = await http.get(queryUrl, headers: {'User-Agent': 'SavorSync-App/1.0 (co.edu.umb.savorsync)'});
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        if (list.isNotEmpty) {
          final first = list.first as Map<String, dynamic>;
          final lat = double.tryParse(first['lat'] as String? ?? '');
          final lon = double.tryParse(first['lon'] as String? ?? '');
          if (lat != null && lon != null) {
            setState(() {
              _latitude = lat;
              _longitude = lon;
            });
            _mapController.move(LatLng(lat, lon), 15.0);
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _pickCoverImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) {
      setState(() => _pickedImage = picked);
    }
  }

  Future<void> _saveRestaurant() async {
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    // El destino y los datos se fijan antes de cualquier espera.
    final current=_restaurant;
    final picked=_pickedImage;
    final data = <String,dynamic>{
      'name': _nameCtrl.text.trim(),
      'address': _addressCtrl.text.trim(),
      'category': _categoryCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'priceRange':_price,
    };
    setState(() => _saving = true);
    try {
      if (picked != null) {
        data['imageUrl'] = await CloudinaryService.uploadImageXFile(picked);
      }

      if (_latitude == null || _longitude == null) {
        await _geocodeAddressIfNeeded(data['address']);
      }
      data['latitude'] = _latitude;
      data['longitude'] = _longitude;

      final result=current==null?await _apiService.dio.post('/restaurants',data:data):
        await _apiService.dio.put('/restaurants/${current.id}',data:data);
      if(!mounted)return;
      final saved=RestaurantModel.fromJson(Map<String,dynamic>.from(result.data));
      _owned=[for(final r in _owned)if(r.id!=saved.id)r,saved];
      _setRestaurantData(saved);
      await VenueSelection.save(user.id,saved.id);
      await _loadRestaurant();

      if (!mounted) return;
      setState(() {
        _pickedImage=null;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Información del local actualizada con éxito'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se guardó el establecimiento. Revisa los datos y tu conexión.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
    }

    final currentLatLng = LatLng(_latitude ?? 4.6669, _longitude ?? -74.0545);

    return Scaffold(
      appBar: AppBar(
        title: DropdownButton<String>(isExpanded:true,value:_restaurant?.id,hint:const Text('Registrar establecimiento'),
          items:[for(final r in _owned)DropdownMenuItem(value:r.id,child:Text(r.name)),const DropdownMenuItem(value:'new',child:Text('+ Nuevo restaurante'))],
          onChanged:_saving?null:(id){
            if(id=='new'){
              setState((){
                _restaurant=null;_latitude=null;_longitude=null;_imageUrl=null;_pickedImage=null;_price=1;
                for(final c in [_nameCtrl,_addressCtrl,_categoryCtrl,_descCtrl,_phoneCtrl]){c.clear();}
              });
            }else if(id!=null){
              _setRestaurantData(_owned.firstWhere((r)=>r.id==id));
              final owner=context.read<AuthProvider>().user?.id;
              if(owner!=null)VenueSelection.save(owner,id);
            }
          }),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics_rounded, color: AppColors.primary),
            tooltip: 'Analítica BI',
            onPressed: () async {
              if (_restaurant == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Guarda tu restaurante primero')),
                );
                return;
              }
              final owner=context.read<AuthProvider>().user?.id;
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AnalyticsDashboard(restaurant: _restaurant!),
                ),
              );
              // Si allí se eligió otro local, el panel lo sigue. Si no, conserva lo escrito.
              if(owner==null || !mounted)return;
              final id=await VenueSelection.resolve(owner,_owned.map((r)=>r.id));
              if(mounted && !_saving && id!=null && id!=_restaurant?.id) {
                _setRestaurantData(_owned.firstWhere((r)=>r.id==id));
              }
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  VenueStatusCard(name:_restaurant?.name??'Nuevo restaurante',status:_restaurant?.status),
                  const SizedBox(height: 24),

                  Text('Foto de Portada HD (Cloudinary)', style: AppTextStyles.title),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _pickCoverImage,
                    child: Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: context.blank,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.line),
                        image: _pickedImage != null
                            ? DecorationImage(image: NetworkImage(_pickedImage!.path), fit: BoxFit.cover)
                            : (_imageUrl != null && _imageUrl!.isNotEmpty
                                ? DecorationImage(image: NetworkImage(displayImage(_imageUrl!,1200)), fit: BoxFit.cover)
                                : null),
                      ),
                      child: (_pickedImage == null && (_imageUrl == null || _imageUrl!.isEmpty))
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.cloud_upload_outlined, size: 48, color: AppColors.primary),
                                const SizedBox(height: 8),
                                Text('Haz clic para cambiar o subir imagen de portada', style: AppTextStyles.caption),
                              ],
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 24),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth > 700;
                      return Column(
                        children: [
                          if (isWide)
                            Row(
                              children: [
                                Expanded(
                                  child: _buildFormField('Nombre del Establecimiento *', _nameCtrl, 'Ej. Andrés Carne de Res'),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildFormField('Categoría Gastronómica *', _categoryCtrl, 'Ej. Parrilla, Postres, Italiana'),
                                ),
                              ],
                            )
                          else ...[
                            _buildFormField('Nombre del Establecimiento *', _nameCtrl, 'Ej. Andrés Carne de Res'),
                            const SizedBox(height: 16),
                            _buildFormField('Categoría Gastronómica *', _categoryCtrl, 'Ej. Parrilla, Postres, Italiana'),
                          ],
                          const SizedBox(height: 16),

                          if (isWide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildFormField('Dirección en Bogotá *', _addressCtrl, 'Ej. Calle 82 # 12-21, Zona T'),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        children: [
                                          TextButton.icon(
                                            onPressed: _gettingLocation ? null : _fetchCurrentGpsAddress,
                                            icon: _gettingLocation
                                                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                                                : const Icon(Icons.my_location_rounded, size: 16, color: AppColors.primary),
                                            label: Text(
                                              _gettingLocation ? 'Buscando GPS...' : 'Autocompletar por mi GPS',
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          TextButton.icon(
                                            onPressed: () => _geocodeAddressIfNeeded(_addressCtrl.text.trim()),
                                            icon: const Icon(Icons.search_rounded, size: 16, color: Colors.blue),
                                            label: const Text('Ubicar en el mapa', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue)),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildFormField('Teléfono de Contacto', _phoneCtrl, 'Ej. +57 601 3000000', keyboardType: TextInputType.phone),
                                ),
                              ],
                            )
                          else ...[
                            _buildFormField('Dirección en Bogotá *', _addressCtrl, 'Ej. Calle 82 # 12-21, Zona T'),
                            const SizedBox(height: 6),
                            Wrap(
                              children: [
                                TextButton.icon(
                                  onPressed: _gettingLocation ? null : _fetchCurrentGpsAddress,
                                  icon: _gettingLocation
                                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                                      : const Icon(Icons.my_location_rounded, size: 16, color: AppColors.primary),
                                  label: Text(
                                    _gettingLocation ? 'Buscando GPS...' : 'Autocompletar por mi GPS',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: () => _geocodeAddressIfNeeded(_addressCtrl.text.trim()),
                                  icon: const Icon(Icons.search_rounded, size: 16, color: Colors.blue),
                                  label: const Text('Ubicar en el mapa', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _buildFormField('Teléfono de Contacto', _phoneCtrl, 'Ej. +57 601 3000000', keyboardType: TextInputType.phone),
                          ],
                          const SizedBox(height: 16),

                          Text('Ubicación Exacta en el Mapa (Toca el mapa para mover el pin)', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              height: 220,
                              width: double.infinity,
                              decoration: BoxDecoration(border: Border.all(color: context.line)),
                              child: FlutterMap(
                                mapController: _mapController,
                                options: MapOptions(
                                  initialCenter: currentLatLng,
                                  initialZoom: 15.0,
                                  interactionOptions: fixedNorth,
                                  onTap: (tapPosition, point) {
                                    setState(() {
                                      _latitude = point.latitude;
                                      _longitude = point.longitude;
                                    });
                                  },
                                ),
                                children: [
                                  if (const bool.fromEnvironment('LOCAL_DEMO') == false) TileLayer(
                                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                    userAgentPackageName: 'co.edu.umb.savorsync',
                                  ),
                                  MarkerLayer(
                                    markers: [
                                      if(_latitude!=null && _longitude!=null) Marker(
                                        point: currentLatLng,
                                        width: 50,
                                        height: 50,
                                        child: const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 40),
                                      ),
                                    ],
                                  ),
                                  const MapCredit(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                    DropdownButtonFormField<int>(key:ValueKey(_restaurant?.id),initialValue:_price,
                      decoration:const InputDecoration(labelText:'Nivel de precios'),
                      items:[for(int i=1;i<=4;i++)DropdownMenuItem(value:i,child:Text('Nivel $i'))],
                      onChanged:(v)=>_price=v??1),
                          const SizedBox(height: 16),

                          Text('Descripción / Propuesta Gastronómica', style: AppTextStyles.title),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _descCtrl,
                            maxLines: 4,
                            decoration: const InputDecoration(hintText: 'Describe el ambiente, los platos estrella y la experiencia culinaria...'),
                          ),
                          const SizedBox(height: 28),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                minimumSize: const Size.fromHeight(52),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: _saving ? null : _saveRestaurant,
                              icon: _saving
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.save_rounded, color: Colors.white),
                              label: const Text('Guardar Información del Local', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if(_restaurant!=null)LegalDocuments(venue:_restaurant!.id,status:_restaurant!.status)
            else const Text('Guarda el local para adjuntar su documentación legal.'),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildFormField(String label, TextEditingController controller, String hint, {TextInputType keyboardType = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.title),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(hintText: hint),
          validator: (v) => label.contains('*') && (v == null || v.trim().isEmpty) ? 'Campo requerido' : null,
        ),
      ],
    );
  }
}
