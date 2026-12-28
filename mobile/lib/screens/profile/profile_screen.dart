import '../../core/utils/image_url.dart';
import '../../core/utils/restaurant_format.dart';
import '../../core/services/live_sync.dart';
import '../settings/settings_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/api_service.dart';

import '../../models/post_model.dart';
import '../../models/reservation_model.dart';
import '../../core/utils/business_labels.dart';
import '../../models/restaurant_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../admin/restaurant_admin_dashboard.dart';
import '../posts/post_detail_screen.dart';
import '../restaurants/reservation_ticket_modal.dart';
import '../restaurants/restaurant_detail_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;
  const ProfileScreen({super.key, this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin, LiveView<ProfileScreen> {
  @override
  Future<void> reloadLive() async {
    await _loadData();
  }

  UserModel? _user;
  List<PostModel> _posts = [];
  List<RestaurantModel> _favorites = [];
  final _pendingBookings = <String>{};
  Future<void> _change(ReservationModel r, String next) async {
    if (!_pendingBookings.add(r.id)) return;
    setState(() {});
    try {
      if (next == 'cancelada' && !await confirmCancellation(context, r)) return;
      if (!mounted) return;
      await _apiService.updateReservationStatus(r.id, next);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'No se pudo cambiar la reserva. Revisa el estado, la hora y tu conexión.')));
      }
    } finally {
      _pendingBookings.remove(r.id);
      if (mounted) {
        setState(() {});
        await _loadData();
      }
    }
  }

  List<ReservationModel> _reservations = [];
  bool _isFollowing = false;
  bool _pending = false;
  bool _changing = false;
  int _version = 0;
  bool _loading = true;
  final ApiService _apiService = ApiService();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final version = ++_version;
    if (_user == null) setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    final currentUserId = auth.user?.id;
    final targetId = widget.userId ?? currentUserId;

    if (targetId == null) return;

    try {
      final userObj = await _apiService.dio.get('/users/$targetId');
      final outgoing = targetId == currentUserId
          ? const []
          : (await _apiService.dio.get('/social/privacy')).data['outgoing']
              as List;
      final fetchedUser =
          UserModel.fromJson(Map<String, dynamic>.from(userObj.data));
      final postsList = await _apiService.getUserPosts(targetId);
      final resList = targetId == currentUserId
          ? await _apiService.getReservations(userId: targetId)
          : <ReservationModel>[];
      final allRestaurants = await _apiService.getRestaurants();

      final favoriteIds = targetId == currentUserId
          ? await _apiService.favorites()
          : <String>[];
      final userFavorites =
          allRestaurants.where((r) => favoriteIds.contains(r.id)).toList();

      final restMap = {for (var r in allRestaurants) r.id: r.name};

      final enrichedReservations = resList.map((r) {
        final realName = restMap[r.restaurantId] ??
            (r.restaurantName.isNotEmpty && r.restaurantName != 'Restaurante'
                ? r.restaurantName
                : 'Establecimiento no disponible');
        return ReservationModel(
          id: r.id,
          restaurantId: r.restaurantId,
          restaurantName: realName,
          clienteId: r.clienteId,
          clienteNombre: r.clienteNombre,
          numPersonas: r.numPersonas,
          fechaReserva: r.fechaReserva,
          horaReserva: r.horaReserva,
          notas: r.notas,
          estado: r.estado,
          entryCode: r.entryCode,
          admitted: r.admitted,
          createdAt: r.createdAt,
        );
      }).toList();

      if (!mounted) return;
      if (!mounted || version != _version) return;
      setState(() {
        _user = fetchedUser;
        _posts = postsList;
        final now = DateTime.now();
        _reservations = enrichedReservations
          ..sort((a, b) => ReservationModel.order(a, b, now));
        _favorites = userFavorites;
        _isFollowing = fetchedUser.isFollowing ?? false;
        _pending = outgoing.any((row) => row['id'] == targetId);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (version != _version) return;
        _posts = [];
        _user = targetId == currentUserId ? auth.user : null;
        _loading = false;
      });
    }
  }

  Future<void> _toggleFollow() async {
    if (_user == null) return;

    final targetId = _user!.id;
    if (_changing) return;
    final newFollowing = !_isFollowing && !_pending;
    setState(() => _changing = true);
    try {
      if (newFollowing) {
        await _apiService.dio.post('/follows/$targetId');
      } else {
        await _apiService.dio.delete('/follows/$targetId');
      }
      await _loadData();
      if (mounted && newFollowing && !_isFollowing) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Solicitud pendiente de aprobación.')));
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No se pudo actualizar el seguimiento.')));
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Widget _buildRoleBadge(String? role) {
    if (role == 'RESTAURANT_ADMIN' || role == 'restaurant_admin') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        margin: const EdgeInsets.only(top: 6),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.storefront_rounded, color: AppColors.primary, size: 14),
            SizedBox(width: 4),
            Text(
              'Administrador de Restaurante',
              style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 11),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, color: AppColors.primary, size: 14),
          SizedBox(width: 4),
          Text(
            'Foodie Crítico de Bogotá',
            style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 11),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isMe = widget.userId == null || widget.userId == auth.user?.id;
    final user = _user ?? (isMe ? auth.user : null);
    final cardColor = Theme.of(context).cardColor;
    final textColor =
        Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.textPrimary;

    if (_loading && user == null) {
      return const Scaffold(
          body: Center(
              child: CircularProgressIndicator(color: AppColors.primary)));
    }

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Usuario no encontrado')));
    }

    final cleanUsername = user.username.replaceAll('@', '');

    return Scaffold(
      body: SafeArea(
          child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverToBoxAdapter(
            child: Column(
              children: [
                Stack(
                  children: [
                    Container(
                      height: 140,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                      ),
                      child: const Center(
                        child: Icon(Icons.restaurant_rounded,
                            color: Colors.white24, size: 60),
                      ),
                    ),
                    if (isMe)
                      Positioned(
                        top: 16,
                        right: 16,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.settings_outlined,
                                color: Colors.white),
                            tooltip: 'Configuración',
                            onPressed: () async {
                              await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const SettingsScreen()));
                              if (mounted) await _loadData();
                            },
                          ),
                        ),
                      ),
                  ],
                ),
                Transform.translate(
                  offset: const Offset(0, -40),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cardColor,
                        ),
                        child: CircleAvatar(
                          radius: 46,
                          backgroundColor: cardColor,
                          backgroundImage: (user.avatarUrl != null &&
                                  user.avatarUrl!.isNotEmpty)
                              ? CachedNetworkImageProvider(
                                  displayImage(user.avatarUrl!, 92))
                              : null,
                          child: (user.avatarUrl == null ||
                                  user.avatarUrl!.isEmpty)
                              ? Text(
                                  cleanUsername.isNotEmpty
                                      ? cleanUsername[0].toUpperCase()
                                      : '?',
                                  style: AppTextStyles.displayMedium
                                      .copyWith(color: AppColors.primary),
                                )
                              : null,
                        ),
                      )
                          .animate()
                          .fadeIn(duration: 350.ms)
                          .scale(begin: const Offset(0.85, 0.85)),
                      const SizedBox(height: 8),
                      Text(user.fullName ?? cleanUsername,
                          style: AppTextStyles.headline
                              .copyWith(color: textColor)),
                      Text('@$cleanUsername',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.subtle.copyWith(
                              color: textColor.withValues(alpha: 0.7))),
                      _buildRoleBadge(user.role),
                      if (user.bio != null && user.bio!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            user.bio!,
                            textAlign: TextAlign.center,
                            style:
                                AppTextStyles.body.copyWith(color: textColor),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _Stat(
                              label: 'Publicaciones',
                              value: '${_posts.length}',
                              textColor: textColor),
                          _Stat(
                              label: 'Seguidores',
                              value: '${user.followersCount}',
                              textColor: textColor),
                          _Stat(
                              label: 'Seguidos',
                              value: '${user.followingCount}',
                              textColor: textColor),
                        ],
                      ).animate(delay: 150.ms).fadeIn().slideY(begin: 0.1),
                      const SizedBox(height: 16),
                      if (isMe) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            children: [
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                      color: Theme.of(context).dividerColor),
                                  foregroundColor: textColor,
                                  minimumSize: const Size.fromHeight(42),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () async {
                                  final updated = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const EditProfileScreen()),
                                  );
                                  if (updated == true) _loadData();
                                },
                                child: Text('Editar perfil & Portada',
                                    style: TextStyle(
                                        color: textColor,
                                        fontWeight: FontWeight.bold)),
                              ),
                              if (user.role == 'restaurant_admin' ||
                                  user.role == 'RESTAURANT_ADMIN') ...[
                                const SizedBox(height: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    minimumSize: const Size.fromHeight(42),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const RestaurantAdminDashboard()),
                                    );
                                  },
                                  icon: const Icon(Icons.storefront_rounded,
                                      color: Colors.white, size: 18),
                                  label: const Text('Panel de Mi Restaurante',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ] else
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isFollowing
                                  ? Colors.grey.shade400
                                  : AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(44),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _changing ? null : _toggleFollow,
                            child: Text(
                                _pending
                                    ? 'Pendiente · Cancelar solicitud'
                                    : _isFollowing
                                        ? 'Dejar de seguir'
                                        : 'Seguir',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                          ),
                        ),
                      const SizedBox(height: 16),
                      TabBar(
                        controller: _tabController,
                        labelColor: AppColors.primary,
                        unselectedLabelColor: textColor.withValues(alpha: 0.6),
                        indicatorColor: AppColors.primary,
                        tabs: const [
                          Tab(
                              icon: Icon(Icons.grid_on_rounded),
                              text: 'Reseñas'),
                          Tab(
                              icon: Icon(Icons.favorite_rounded),
                              text: 'Favoritos'),
                          Tab(
                              icon: Icon(Icons.confirmation_number_rounded),
                              text: 'Reservas QR'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _posts.isEmpty
                ? Center(
                    child: Text('Aún no hay reseñas publicadas',
                        style: TextStyle(color: textColor)))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _posts.length,
                    itemBuilder: (context, i) => InkWell(
                      onTap: () async {
                        final deleted = await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  PostDetailScreen(post: _posts[i])),
                        );
                        if (deleted == true) _loadData();
                      },
                      child: Card(
                          child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      Expanded(
                                          child: Text(
                                              _posts[i].restaurantName.isEmpty
                                                  ? 'Publicación'
                                                  : _posts[i].restaurantName,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium)),
                                      if (_posts[i].rating > 0) ...[
                                        const Icon(Icons.star_rounded,
                                            color: Colors.orange),
                                        Text(
                                            _posts[i].rating.toStringAsFixed(1))
                                      ],
                                      const Icon(Icons.chevron_right)
                                    ]),
                                    if (_posts[i].imageUrl.isNotEmpty)
                                      ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: CachedNetworkImage(
                                              imageUrl:
                                                  displayImage(_posts[i].imageUrl, 640),
                                              width: double.infinity,
                                              height: 155,
                                              fit: BoxFit.cover,
                                              errorWidget: (_, __, ___) =>
                                                  const Icon(Icons
                                                      .broken_image_outlined))),
                                    Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 10),
                                        child: Text(_posts[i].content,
                                            maxLines: 4,
                                            overflow: TextOverflow.ellipsis)),
                                    Wrap(spacing: 6, children: [
                                      Icon(
                                          _posts[i].isPublic
                                              ? Icons.public
                                              : Icons.lock_outline,
                                          size: 16),
                                      Text(businessLabel(_posts[i].status)),
                                      Text(businessTime(_posts[i].createdAt))
                                    ])
                                  ]))),
                    )
                        .animate(delay: Duration(milliseconds: 30 * i))
                        .fadeIn(duration: 200.ms),
                  ),
            _favorites.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.favorite_border_rounded,
                              size: 54, color: AppColors.primary),
                          const SizedBox(height: 12),
                          Text('Aún no tienes restaurantes en favoritos',
                              style: AppTextStyles.title
                                  .copyWith(color: textColor)),
                          const SizedBox(height: 4),
                          Text(
                              'Explora la app y toca el corazón en la ficha del restaurante para guardarlo aquí.',
                              style: AppTextStyles.caption.copyWith(
                                  color: textColor.withValues(alpha: 0.7)),
                              textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _favorites.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final r = _favorites[i];
                      return ListTile(
                        contentPadding: const EdgeInsets.all(8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                                color: Theme.of(context).dividerColor)),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: r.imageUrl.isEmpty
                              ? const Icon(Icons.storefront)
                              : Image.network(displayImage(r.imageUrl, 54),
                                  width: 54,
                                  height: 54,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.storefront)),
                        ),
                        title: Text(r.name,
                            style:
                                AppTextStyles.title.copyWith(color: textColor)),
                        subtitle: Text(
                            '${r.category} • ${r.ratingAverage} de 5',
                            style: TextStyle(
                                color: textColor.withValues(alpha: 0.7))),
                        onTap: () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      RestaurantDetailScreen(restaurant: r)));
                          if (mounted) await _loadData();
                        },
                      );
                    },
                  ),
            _reservations.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.confirmation_number_outlined,
                            size: 54, color: AppColors.secondary),
                        const SizedBox(height: 12),
                        Text('Aún no registras solicitudes de reserva',
                            style:
                                AppTextStyles.title.copyWith(color: textColor)),
                        const SizedBox(height: 4),
                        Text(
                            'Tus tickets digitales con código QR aparecerán aquí.',
                            style: AppTextStyles.caption.copyWith(
                                color: textColor.withValues(alpha: 0.7))),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _reservations.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final res = _reservations[i];
                      final isConfirmed = res.estado == 'confirmada';
                      final isCanceled = res.estado == 'cancelada';

                      Color estadoColor =
                          Theme.of(context).colorScheme.onSurface;
                      if (isConfirmed)
                        estadoColor =
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.green.shade200
                                : Colors.green.shade900;
                      if (isCanceled)
                        estadoColor = Theme.of(context).colorScheme.error;
                      if (res.expiredAt(DateTime.now()))
                        estadoColor =
                            Theme.of(context).colorScheme.onSurfaceVariant;
                      if (res.estado == 'completada')
                        estadoColor = Theme.of(context).colorScheme.primary;

                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: estadoColor.withValues(alpha: 0.4),
                              width: 1.5),
                          boxShadow: const [
                            BoxShadow(
                                color: Colors.black12,
                                blurRadius: 6,
                                offset: Offset(0, 2))
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.confirmation_number_rounded,
                                    color: AppColors.primary, size: 28),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(res.restaurantName,
                                      style: AppTextStyles.title.copyWith(
                                          fontSize: 16, color: textColor)),
                                ),
                                Chip(
                                  label: Text(res.displayStatus,
                                      style: TextStyle(
                                          color: estadoColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 10)),
                                  backgroundColor:
                                      estadoColor.withValues(alpha: 0.15),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                                '${bookingLabel(res.fechaReserva, res.horaReserva)} (${res.numPersonas} personas)',
                                style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: textColor)),
                            if (res.notas.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('Notas: ${res.notas}',
                                    style: AppTextStyles.caption.copyWith(
                                        color:
                                            textColor.withValues(alpha: 0.7))),
                              ),
                            const Divider(height: 20),
                            Wrap(spacing: 8, runSpacing: 6, children: [
                              if (res.canCancel)
                                OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(100, 48)),
                                    onPressed: _pendingBookings.contains(res.id)
                                        ? null
                                        : () => _change(res, 'cancelada'),
                                    child: const Text('Cancelar reserva')),
                              ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                      minimumSize: const Size(120, 48)),
                                  onPressed: () => showDialog(
                                      context: context,
                                      builder: (_) => ReservationTicketModal(
                                          reservation: res)),
                                  icon: Icon(res.showTicket
                                      ? Icons.qr_code_2
                                      : Icons.receipt_long_outlined),
                                  label: Text(res.showTicket
                                      ? 'Ver ticket QR'
                                      : 'Ver detalle')),
                            ]),
                          ],
                        ),
                      );
                    },
                  ),
          ],
        ),
      )),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color textColor;
  const _Stat(
      {required this.label, required this.value, required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: AppTextStyles.title.copyWith(color: textColor)),
        const SizedBox(height: 2),
        Text(label,
            style: AppTextStyles.caption
                .copyWith(color: textColor.withValues(alpha: 0.7))),
      ],
    );
  }
}
