import '../core/utils/image_url.dart';
import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';


import '../core/constants/colors.dart';
import '../core/constants/text_styles.dart';
import '../core/services/api_service.dart';
import '../models/post_model.dart';
import '../providers/auth_provider.dart';
import '../screens/profile/profile_screen.dart';
import 'comments_modal.dart';
import '../screens/posts/create_post_screen.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  final VoidCallback? onDeleted;
  final bool asVisitor;

  const PostCard({super.key, required this.post, this.onDeleted, this.asVisitor = false});

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late PostModel _post = widget.post;
  bool _expanded = false;
  bool _likeBurst = false;
  final ApiService _apiService = ApiService();

  @override
  void didUpdateWidget(covariant PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post != widget.post) {
      _post = widget.post;
    }
  }

  Future<void> _toggleLike() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inicia sesión para dar me gusta')),
      );
      return;
    }

    if (_liking) return;
    _liking = true;
    final previous = _post;
    final newLiked = !_post.likedByMe;
    final newCount = newLiked ? _post.likesCount + 1 : _post.likesCount - 1;

    setState(() {
      _post = _post.copyWith(
        likedByMe: newLiked,
        likesCount: newCount < 0 ? 0 : newCount,
      );
      if (newLiked) _likeBurst = true;
    });

    if (_likeBurst) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _likeBurst = false);
      });
    }

    try {
      await _apiService.toggleLikePost(_post.id);
    } catch (e) {
      if (mounted) {
        setState(()=>_post = previous);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No se pudo guardar el cambio.')));
      }
    } finally {
      _liking = false;
    }
  }

  bool _liking = false;

  Future<void> _manage(String action) async {
    final path = '/posts/${_post.id}';
    if(action=='history'){
      try{
        final rows=(await _apiService.dio.get('/social/revisions/${_post.id}')).data as List;
        if(!mounted)return;
        await showModalBottomSheet<void>(context:context,builder:(_)=>SafeArea(child:ListView(children:[
          const ListTile(title:Text('Versiones anteriores')),
          if(rows.isEmpty) const ListTile(title:Text('Aún no hay cambios')),
          for(final r in rows) ListTile(title:Text(r['contenido']),subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('${r["fecha"]} · ${r["calificacion"] ?? "—"} de 5'),
            Wrap(children:[for(final f in jsonDecode(r['fotos'])) Image.network(displayImage(f['url'],56),width:56,height:56,errorBuilder:(_,__,___)=>const Icon(Icons.broken_image_outlined))])
          ]))
        ])));
      }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Historial no disponible.')));}
      return;
    }
    if (action=='edit') {
      final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder:(_)=>CreatePostScreen(original:_post)));
      if(mounted && changed==true) widget.onDeleted?.call();
      return;
    }
    String value = '';
    final accepted = await showDialog<bool>(context: context, builder:(dialog)=>AlertDialog(
      title: Text(switch(action) {
        'public'=>'¿Volver a mostrar la publicación?', 'delete'=>'¿Eliminar la publicación?', 'report'=>'Reportar publicación',
        'publicada'=>'¿Publicar el borrador?', _=>'¿Ocultar la publicación?',
      }),
      content: action=='publicada' ? SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(_post.restaurantName),Text('${_post.rating} de 5'),Text(_post.content),
        for(final url in _post.imageUrls)Image.network(displayImage(url,320),height:120,errorBuilder:(_,__,___)=>const Icon(Icons.broken_image)),
      ])) : action=='report' ? TextFormField(
        initialValue:value, maxLength:100, maxLines:3,
        decoration:const InputDecoration(labelText:'Motivo'),
        onChanged:(text)=>value=text.trim()) : null,
      actions:[
        TextButton(onPressed:()=>Navigator.pop(dialog,false),child:const Text('Cancelar')),
        FilledButton(onPressed:(){
          if (action=='report' && value.isEmpty) return;
          Navigator.pop(dialog,true);
        },child:const Text('Confirmar')),
      ],
    ));
    if (accepted!=true || !mounted) return;
    try {
      if (action=='report') {
        await _apiService.report('publicacion',_post.id,value);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Reporte registrado')));
        return;
      }
      if (action=='delete') {
        await _apiService.deletePost(_post.id);
      } else {
        await _apiService.dio.put(path,data:{'status':action=='public'?'publicada':action});
      }
      if (mounted) widget.onDeleted?.call();
    } catch (_) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No se pudo completar la operación. Comprueba los permisos y el plazo de edición.')));
    }
  }

  void _openComments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CommentsModal(postId: _post.id, asVisitor: widget.asVisitor, onCount:(n){if(mounted)setState(()=>_post=_post.copyWith(commentsCount:n));}),
    );
  }

  String _buildInstagramLikesText() {
    if (_post.likesCount == 0) return widget.asVisitor ? '0 Me gusta' : 'Sé el primero en dar me gusta';
    if (_post.likedByMe) {
      if (_post.likesCount == 1) return 'Les gusta a ti';
      return 'Les gusta a ti y a ${_post.likesCount - 1} personas más';
    } else {
      if (_post.likesCount == 1) return 'Le gusta a 1 persona';
      return 'Le gusta a ${_post.likesCount} personas';
    }
  }

  void _navigateToProfile() {
    if (widget.asVisitor || _post.userId.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(userId: _post.userId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final photos = _post.imageUrls.isNotEmpty ? _post.imageUrls : [if(_post.imageUrl.isNotEmpty) _post.imageUrl];
    final isMe = auth.user?.id == _post.userId;
    final cleanUsername = _post.username.replaceAll('@', '');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.fromLTRB(14, 10, 8, 0),
            leading: GestureDetector(
              onTap: _navigateToProfile,
              child: CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.background,
                backgroundImage: _post.userAvatarUrl != null
                    ? CachedNetworkImageProvider(displayImage(_post.userAvatarUrl!, 44))
                    : null,
                child: _post.userAvatarUrl == null
                    ? Text(
                        cleanUsername.isNotEmpty
                            ? cleanUsername[0].toUpperCase()
                            : '?',
                        style: AppTextStyles.title.copyWith(color: AppColors.primary),
                      )
                    : null,
              ),
            ),
            title: GestureDetector(
              onTap: _navigateToProfile,
              child: Text(_post.fullName.isNotEmpty ? _post.fullName : cleanUsername, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.username),
            ),
            subtitle: GestureDetector(
              onTap: _navigateToProfile,
              child: Text('@$cleanUsername', maxLines:1, overflow:TextOverflow.ellipsis, style: AppTextStyles.caption),
            ),
            trailing: widget.asVisitor ? null : PopupMenuButton<String>(
              onSelected: _manage,
              itemBuilder: (_) => [
                if (!isMe) const PopupMenuItem(value:'report',child:Text('Reportar')),
                if (isMe) ...[
                  if (_post.status=='borrador'||(_post.status=='publicada' && DateTime.now().isBefore(_post.createdAt.add(const Duration(hours:24)))))
                    const PopupMenuItem(value:'edit',child:Text('Editar')),
                  if (_post.status=='borrador') const PopupMenuItem(value:'publicada',child:Text('Publicar')),
                  if (_post.status=='publicada' && _post.isPublic) const PopupMenuItem(value:'oculta',child:Text('Ocultar')),
                  if (_post.status=='publicada' && !_post.isPublic) const PopupMenuItem(value:'public',child:Text('Mostrar de nuevo')),
                    const PopupMenuItem(value:'history',child:Text('Ver historial')),
                  const PopupMenuItem(value:'delete',child:Text('Eliminar')),
                ],
              ],
            ),
          ),
          GestureDetector(
            onDoubleTap: widget.asVisitor ? null : _toggleLike,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  child: SizedBox(
                    width: double.infinity,
                    height: 250,
                    child: photos.isEmpty ? const Center(child:Text('Reseña sin fotografía')) :
                      PageView.builder(itemCount:photos.length,itemBuilder:(_,i)=>Stack(fit:StackFit.expand,children:[
                        CachedNetworkImage(imageUrl:displayImage(photos[i],640),fit:BoxFit.cover,
                          errorWidget:(_,__,___)=>const Center(child:Text('Fotografía no disponible'))),
                        if(photos.length>1) Positioned(right:12,top:12,child:Chip(label:Text('${i+1}/${photos.length}'))),
                      ])),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.35),
                          ],
                          stops: const [0.6, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_rounded,
                          size: 16, color: Colors.white),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _post.restaurantName,
                          style: AppTextStyles.title.copyWith(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      RatingBarIndicator(
                        rating: _post.rating,
                        itemCount: 5,
                        itemSize: 14,
                        unratedColor: Colors.white24,
                        itemBuilder: (_, __) =>
                            const Icon(Icons.star_rounded, color: AppColors.accent),
                      ),
                    ],
                  ),
                ),
                if (_likeBurst)
                  Icon(
                    Icons.favorite_rounded,
                    color: AppColors.primary.withValues(alpha: 0.9),
                    size: 110,
                  )
                      .animate()
                      .scale(
                        begin: const Offset(0.4, 0.4),
                        end: const Offset(1.2, 1.2),
                        duration: 350.ms,
                        curve: Curves.easeOutBack,
                      )
                      .then()
                      .fadeOut(duration: 250.ms),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (!widget.asVisitor) _IconAction(
                      icon: _post.likedByMe
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: _post.likedByMe ? AppColors.primary : AppColors.secondary,
                      onTap: _toggleLike,
                    ),
                    const SizedBox(width: 14),
                    _IconAction(
                      icon: Icons.mode_comment_outlined,
                      onTap: _openComments,
                    ),
                    const SizedBox(width: 6),
                    Text('${_post.commentsCount}', style: AppTextStyles.caption),
                    const Spacer(),
                    if (isMe && !_post.isPublic) Text(_post.status=='publicada'?'Oculta':_post.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _buildInstagramLikesText(),
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.topLeft,
                  child: Text(
                    _post.content,
                    maxLines: _expanded ? null : 3,
                    overflow: _expanded ? null : TextOverflow.ellipsis,
                    style: AppTextStyles.body,
                  ),
                ),
                if (_post.content.length > 100)
                  GestureDetector(
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _expanded ? 'ver menos' : 'ver más',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05, curve: Curves.easeOutCubic);
  }
}

class _IconAction extends StatefulWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _IconAction({
    required this.icon,
    required this.onTap,
    this.color = AppColors.secondary,
  });

  @override
  State<_IconAction> createState() => _IconActionState();
}

class _IconActionState extends State<_IconAction> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.85),
      onTapCancel: () => setState(() => _scale = 1),
      onTapUp: (_) {
        setState(() => _scale = 1);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 150),
        child: Icon(widget.icon, color: widget.color, size: 24),
      ),
    );
  }
}
