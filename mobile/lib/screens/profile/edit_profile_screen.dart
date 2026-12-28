import '../../core/utils/image_url.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/api_service.dart';
import '../../core/services/auth_service.dart';
import '../../providers/auth_provider.dart';
import '../../services/cloudinary_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();
  final _restaurantDescription = TextEditingController();
  bool _identityBusy = false;
  late TextEditingController _nameController;
  late TextEditingController _bioController;
  late TextEditingController _usernameController;
  late TextEditingController _phoneController;

  XFile? _avatarFile;
  Uint8List? _avatarPreview;
  String? _avatarUrl;
  bool _loading = false;

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nameController = TextEditingController(text: user?.fullName ?? user?.username ?? '');
    _bioController = TextEditingController(text: user?.bio ?? '');
    _usernameController = TextEditingController(text: user?.username ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _avatarUrl = user?.avatarUrl;
    _privacy();
  }

  bool? _private;
  bool _privacyChanged=false;
  bool _privacyFailed=false;
  Future<void> _privacy() async{
    try{
      final state=(await _apiService.dio.get('/social/privacy')).data;
      if(mounted)setState((){_private=state['privateAccount'] as bool;_privacyFailed=false;});
    }catch(_){if(mounted)setState(()=>_privacyFailed=true);}
  }

  Future<void> _pickAvatar() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1600, maxHeight: 1600);
      if (picked == null) return;
      if (await picked.length() > 10 * 1024 * 1024) throw StateError('size');
      final bytes = await picked.readAsBytes();
      if (mounted) setState(() { _avatarFile = picked; _avatarPreview = bytes; });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona una foto JPEG o PNG de hasta 10 MB.')));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _restaurantDescription.dispose();
    super.dispose();
  }

  Future<void> _identityAction(Future<String> Function() operation) async {
    if (_identityBusy) return;
    setState(() => _identityBusy = true);
    try {
      final message = await operation();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (error) {
      if (mounted) {
        final message = error.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _identityBusy = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _loading = true);
    try {
      String? finalAvatarUrl = _avatarUrl;

      if (_avatarFile != null) {
        finalAvatarUrl = await CloudinaryService.uploadImageXFile(_avatarFile!);
      }

      final updateData = {
        'fullName': _nameController.text.trim(),
        'username': _usernameController.text.trim(),
        'bio': _bioController.text.trim(),
        'phone': _phoneController.text.trim(),
        'avatarUrl': finalAvatarUrl,
        if(_privacyChanged && _private!=null)'privateAccount':_private,
      };

      final response = await _apiService.dio.put('/users/${user.id}', data: updateData);

      if (!mounted) return;
      if (response.data != null) {
        context.read<AuthProvider>().updateUser(Map<String, dynamic>.from(response.data));
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil actualizado correctamente'), backgroundColor: Colors.green),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se guardó el perfil. Comprueba el usuario y los datos.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final isFoodie = user?.role == 'foodie' || user?.role == 'FOODIE';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar Perfil'),
        actions: [
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
              ),
            )
          else
            TextButton(
              onPressed: _save,
              child: const Text('Guardar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                if(_privacyFailed) TextButton(onPressed:_privacy,child:const Text('Reintentar consulta de privacidad')),
                SwitchListTile(title:const Text('Cuenta privada'),
                  subtitle:const Text('Los seguidores actuales se conservan. Al volver a pública se cancelan las solicitudes pendientes.'),
                  value:_private??false,onChanged:_private==null?null:(value)=>setState((){_private=value;_privacyChanged=true;})),
              Center(
                child: GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 46,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        backgroundImage: _avatarFile != null
                            ? MemoryImage(_avatarPreview!)
                            : (_avatarUrl != null && _avatarUrl!.isNotEmpty ? NetworkImage(displayImage(_avatarUrl!, 92)) : null),
                        child: (_avatarFile == null && (_avatarUrl == null || _avatarUrl!.isEmpty))
                            ? const Icon(Icons.person, size: 48, color: AppColors.primary)
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Text('Nombre completo', style: AppTextStyles.title),
              TextFormField(controller:_nameController,maxLength:100,
                validator:(v)=>(v??'').trim().isEmpty?'Escribe tu nombre':null),
              Text('Nombre de usuario',style:AppTextStyles.title),
              TextFormField(controller:_usernameController,maxLength:50,
                validator:(v)=>(v??'').trim().length<3?'Mínimo tres caracteres':null),

              Text('Teléfono de contacto', style: AppTextStyles.title),
              const SizedBox(height: 8),
              TextFormField(
                controller: _phoneController, maxLength:20,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: 'Ej. +57 300 1234567',
                  prefixIcon: Icon(Icons.phone_outlined, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 16),

              Text('Biografía', style: AppTextStyles.title),
              const SizedBox(height: 8),
              TextFormField(
                controller: _bioController, maxLength:1000,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Cuéntale a la comunidad foodie sobre tus gustos culinarios...',
                  prefixIcon: Icon(Icons.edit_note_rounded, color: AppColors.primary),
                ),
              ),

              if (user != null) ...[
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 12),
                Text('Verificación de correo', style: AppTextStyles.title),
                const SizedBox(height: 6),
                Text(
                  user.emailVerified ? 'Correo verificado' : 'Verifica el correo de tu cuenta.',
                  style: AppTextStyles.subtle,
                ),
                if (isFoodie && user.emailVerified) ...[
                  const SizedBox(height: 24),
                  Text('Administración de restaurante', style: AppTextStyles.title),
                  Text(
                    'Describe el establecimiento que deseas administrar. El acceso administrativo se habilitará después de la aprobación.',
                    style: AppTextStyles.subtle,
                  ),
                  TextField(
                    controller: _restaurantDescription,
                    onChanged: (_) => setState(() {}),
                    maxLines: 3,
                    maxLength: 2000,
                    decoration: const InputDecoration(labelText: 'Describe tu solicitud'),
                  ),
                  OutlinedButton(
                    onPressed: _identityBusy || _restaurantDescription.text.trim().isEmpty
                        ? null
                        : () => _identityAction(() async {
                              await _authService.requestRestaurantAdmin(
                                _restaurantDescription.text,
                              );
                              return 'Solicitud registrada. Puedes seguirla en PQRS.';
                            }),
                    child: const Text('Solicitar administración de restaurante'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
