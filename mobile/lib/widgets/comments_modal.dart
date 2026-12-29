import '../core/utils/image_url.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/colors.dart';
import '../core/constants/text_styles.dart';
import '../core/services/api_service.dart';
import '../models/comment_model.dart';
import '../providers/auth_provider.dart';
import '../screens/profile/profile_screen.dart';

class CommentsModal extends StatefulWidget {
  final String postId;
  final bool asVisitor;
  final ValueChanged<int>? onCount;
  const CommentsModal({super.key, required this.postId, this.onCount, this.asVisitor = false});

  @override
  State<CommentsModal> createState() => _CommentsModalState();
}

class _CommentsModalState extends State<CommentsModal> {
  final TextEditingController _commentCtrl = TextEditingController();
  final ApiService _apiService = ApiService();
  List<CommentModel> _comments = [];
  bool _loading = true, _failed = false;
  bool _sending = false;
  CommentModel? _reply;

  Future<void> _act(CommentModel c, String action) async {
    try {
      if (action == 'delete') {
        await _apiService.dio.delete('/posts/${widget.postId}/comments/${c.id}');
        await _loadComments();
      } else {
        await _apiService.report('comentario', c.id, 'Solicitud de revisión del comentario');
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Reporte registrado')));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No se completó la operación')));
    }
  }

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    try {
      final list = await _apiService.getComments(widget.postId, asVisitor: widget.asVisitor);
      if (mounted) {
        setState(() {
          _failed = false;
          _comments = list;
          widget.onCount?.call(list.length);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() { _loading = false; _failed = true; });
    }
  }

  Future<void> _sendComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty || _sending || widget.asVisitor) return;

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _sending = true);


    try {
      await _apiService.addComment(widget.postId, {
        'content': text,
        if (_reply != null) 'parentId': _reply!.id,
      });

      if (!mounted) return;
      _commentCtrl.clear();
      setState(() => _reply = null);
      await _loadComments();

      if (mounted) {
        setState(() => _sending = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al enviar comentario: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: bottomInset),
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: BoxDecoration(
          color: context.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.isDark ? Colors.grey[700] : Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Text('Comentarios', style: AppTextStyles.headline),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : _failed ? Center(child:TextButton(onPressed:_loadComments,child:const Text('No se pudieron cargar. Reintentar'))) : _comments.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.chat_bubble_outline_rounded, size: 48, color: Colors.grey),
                              const SizedBox(height: 12),
                              Text('Aún no hay comentarios.', style: AppTextStyles.subtle),
                              if (!widget.asVisitor) Text('¡Sé el primero en opinar!', style: AppTextStyles.caption),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _comments.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, i) {
                            final c = _comments[i];
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    if (widget.asVisitor || c.authorId.isEmpty) return;
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ProfileScreen(userId: c.authorId),
                                      ),
                                    );
                                  },
                                  child: CircleAvatar(
                                    radius: 18,
                                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                    backgroundImage: c.authorAvatarUrl != null
                                        ? CachedNetworkImageProvider(displayImage(c.authorAvatarUrl!, 36))
                                        : null,
                                    child: c.authorAvatarUrl == null
                                        ? Text(
                                            c.authorName.isNotEmpty ? c.authorName[0].toUpperCase() : '?',
                                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                                          )
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          if (widget.asVisitor || c.authorId.isEmpty) return;
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => ProfileScreen(userId: c.authorId),
                                            ),
                                          );
                                        },
                                        child: Text('@${c.authorName}', overflow:TextOverflow.ellipsis,maxLines:1,style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
                                      ),
                                      const SizedBox(height: 2),
                                      if (c.parentId!=null) Text('↳ Respuesta a ${_comments.where((p)=>p.id==c.parentId).firstOrNull?.authorName ?? "comentario no disponible"}',maxLines:1,overflow:TextOverflow.ellipsis),
                                      Text(c.content, style: AppTextStyles.body),
                                      if (!widget.asVisitor) Wrap(children:[
                                        if(c.parentId==null || _comments.any((p)=>p.id==c.parentId && p.parentId==null)) TextButton(onPressed:()=>setState(()=>_reply=c),child:const Text('Responder')),
                                        if(c.authorId==context.read<AuthProvider>().user?.id)
                                          TextButton(onPressed:()=>_act(c,'delete'),child:const Text('Eliminar'))
                                        else TextButton(onPressed:()=>_act(c,'report'),child:const Text('Reportar')),
                                      ]),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
            ),
            if (_reply!=null) ListTile(title: Text('Responder a @${_reply!.authorName}',overflow:TextOverflow.ellipsis), trailing: IconButton(icon:const Icon(Icons.close),onPressed:()=>setState(()=>_reply=null))),
            if (!widget.asVisitor) SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentCtrl,
                        maxLength: 200, enabled: !_sending,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendComment(),
                        decoration: const InputDecoration(
                          hintText: 'Escribe un comentario...',
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(12),
                      ),
                      icon: _sending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.send_rounded),
                      onPressed: _sending ? null : _sendComment,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
