import '../../core/utils/image_url.dart';
import '../../core/utils/attempt.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:image_picker/image_picker.dart';


import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/api_service.dart';
import '../../models/restaurant_model.dart';
import '../../models/post_model.dart';

import '../../services/cloudinary_service.dart';

class CreatePostScreen extends StatefulWidget {
  final PostModel? original;
  const CreatePostScreen({super.key,this.original});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();

  final _contentController = TextEditingController();
  final ApiService _apiService = ApiService();

  List<RestaurantModel> _registeredRestaurants = [];
  RestaurantModel? _selectedRestaurant;

  bool _loadingRestaurants = true;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  final _existing = <String>[];
  int get _count => _existing.length+_photos.length;
  final _photos = <XFile>[];
  final _previews = <Uint8List>[];
  final _picker = ImagePicker();
  double _rating = 4.0;
  bool _loading = false;
  final _attempt = Attempt();
  // Reintentar no vuelve a subir las fotos ya recibidas.
  final _uploaded = Map<XFile, String>.identity();

  @override
  void initState() {
    super.initState();
    final original=widget.original;
    if(original!=null) {
      _contentController.text=original.content;
      _rating=original.rating.clamp(1,5).toDouble();
      _existing.addAll(original.imageUrls.isNotEmpty ? original.imageUrls : [if(original.imageUrl.isNotEmpty)original.imageUrl]);
      _loadingRestaurants=false;
    } else {
      _loadRestaurants();
    }
  }

  Future<void> _loadRestaurants() async {
    try {
      final list = await _apiService.getRestaurants();

      if (mounted) {
        setState(() {
          _registeredRestaurants = list;
          if (list.isNotEmpty) {
            _selectedRestaurant = list.first;

          }
          _loadingRestaurants = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {

          _loadingRestaurants = false;
        });
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        if (await pickedFile.length() > 10 * 1024 * 1024 || _count >= 5) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Máximo cinco fotos de 10 MB cada una.')));
          return;
        }
        final bytes = await pickedFile.readAsBytes();
        if (!mounted) return;
        setState(() {
          _photos.add(pickedFile);
          _previews.add(bytes);
        });
      }
    } catch (e) {
      debugPrint('Error al seleccionar imagen: $e');
    }
  }

  Future<void> _submit({bool draft = false}) async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;
    final restaurantName=widget.original?.restaurantName ?? _selectedRestaurant?.name ?? '';

    if (restaurantName.isEmpty && widget.original==null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un restaurante del catálogo para vincular la reseña')),
      );
      return;
    }

    if(!draft) {
      final ok=await showDialog<bool>(context:context,builder:(dialog)=>AlertDialog(
        title:const Text('Vista previa'),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          Text(restaurantName), Text('$_rating de 5'), Text(_contentController.text.trim()),
          for(final url in _existing) Image.network(displayImage(url,320),height:120,errorBuilder:(_,__,___)=>const Icon(Icons.broken_image)),
          for(final bytes in _previews) Image.memory(bytes,height:120,cacheWidth:480),
        ])),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(dialog,false),child:const Text('Volver')),
          FilledButton(onPressed:()=>Navigator.pop(dialog,true),child:Text(widget.original==null?'Publicar':'Guardar')),
        ],
      ));
      if(!mounted || ok!=true)return;
    }
    setState(() => _loading = true);
    try {
      final urls = [..._existing];
      for (final file in _photos) {
        urls.add(_uploaded[file] ??= await CloudinaryService.uploadImageXFile(file));
      }
      final changes = {
        'content': _contentController.text.trim(),
        'rating': _rating,
        'imageUrls': urls,
      };
      if(widget.original==null){
        final id=_attempt.idFor([draft,_selectedRestaurant!.id,changes]);
        await _apiService.createPost({...changes,'id':id,'restaurantId':_selectedRestaurant!.id,'status':draft?'borrador':'publicada'});
      }else{
        await _apiService.dio.put('/posts/${widget.original!.id}',data:changes);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.original!=null?'Cambios guardados':draft ? 'Borrador guardado' : '¡Reseña publicada exitosamente!'), backgroundColor: Colors.green),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se guardó la reseña. Verifica la conexión y las fotos JPEG o PNG.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.original==null?'Nueva reseña':'Editar reseña'),
        actions: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _submit,
              child: const Text(
                'Vista previa',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary),
              ),
            ),
        ],
      ),
      body: AbsorbPointer(absorbing: _loading, child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if(_existing.isNotEmpty) Wrap(children:[
                for(final url in _existing) Stack(children:[
                  Image.network(displayImage(url,100),width:100,height:100,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const SizedBox(width:100,height:100,child:Icon(Icons.broken_image))),
                  IconButton.filled(tooltip:'Quitar foto',onPressed:()=>setState(()=>_existing.remove(url)),icon:const Icon(Icons.close)),
                ])
              ]),
              if (_photos.isNotEmpty) Wrap(spacing: 6, children: [
                for (int i=0; i<_photos.length; i++) Stack(children: [
                  Image.memory(_previews[i],width:100,height:100,fit:BoxFit.cover,cacheWidth:300),
                  IconButton.filled(tooltip:'Quitar foto', icon:const Icon(Icons.close),onPressed:_loading ? null : (){
                    setState(() { _photos.removeAt(i); _previews.removeAt(i); });
                  }),
                ]),
              ]),
              OutlinedButton.icon(onPressed: _loading || _count>=5 ? null : _showPickerOptions,
                icon: const Icon(Icons.add_a_photo),label:Text('Añadir foto ($_count/5)')),
              if(widget.original==null) TextButton(onPressed:_loading ? null : ()=>_submit(draft:true),child:const Text('Guardar borrador')),
              const SizedBox(height: 16),

              Text('Restaurante Gastronómico', style: AppTextStyles.title),
              const SizedBox(height: 8),
              if(widget.original!=null) Text(widget.original!.restaurantName)
              else if (_loadingRestaurants)
                const LinearProgressIndicator(color: AppColors.primary)
              else if (_registeredRestaurants.isEmpty)
                TextButton(onPressed: _loadRestaurants, child: const Text('Sin restaurantes disponibles. Reintentar'))
              else DropdownButtonFormField<RestaurantModel>(
                initialValue: _selectedRestaurant,
                isExpanded: true,
                items: [for (final r in _registeredRestaurants) DropdownMenuItem(
                  value:r,child:Text('${r.name} · ${r.address}',overflow:TextOverflow.ellipsis))],
                onChanged: _loading ? null : (value)=>setState(()=>_selectedRestaurant=value),
              ),
              const SizedBox(height:16),

              Text('Calificación de la Experiencia', style: AppTextStyles.title),
              const SizedBox(height: 8),
              Row(
                children: [
                  RatingBar.builder(
                    initialRating: _rating,
                    minRating: 1,
                    direction: Axis.horizontal,
                    allowHalfRating: false,
                    itemCount: 5,
                    itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                    itemBuilder: (context, _) => const Icon(
                      Icons.star_rounded,
                      color: AppColors.accent,
                    ),
                    onRatingUpdate: (rating) => setState(() => _rating = rating),
                  ),
                  const SizedBox(width: 12),
                  Text('$_rating de 5', style: AppTextStyles.title.copyWith(color: AppColors.accent)),
                ],
              ),
              const SizedBox(height: 16),

              Text('Comentario & Reseña', style: AppTextStyles.title),
              const SizedBox(height: 8),
              TextFormField(
                controller: _contentController,
                  maxLength: 500,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Cuéntale a la comunidad de Bogotá qué tal estuvo la atención, los sabores y el ambiente...',
                ),
                validator: (v) => v!.trim().isEmpty ? 'Ingresa tu comentario sobre la experiencia' : null,
              ),
            ],
          ),
        ),
      )),
    );
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
              title: const Text('Galería de fotos'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
              title: const Text('Tomar foto con cámara'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }
}
