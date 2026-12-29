import '../../core/services/live_sync.dart';
import 'package:geolocator/geolocator.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/api_service.dart';
import '../../models/post_model.dart';
import '../../widgets/post_card.dart';
import '../map/restaurant_map_screen.dart';
import '../notifications/notification_center_screen.dart';
import '../posts/create_post_screen.dart';
import '../profile/profile_screen.dart';
import '../search/search_screen.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.asVisitor = false});

  final bool asVisitor;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with LiveView<HomeScreen> {
  @override
  Future<void> reloadLive() async { await _loadPosts(); }

  int _tab = 0;
  final GlobalKey<CurvedNavigationBarState> _navKey = GlobalKey();
  final List<PostModel> _posts = [];
  bool _loading = true;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  int _page=0;
  Position? _position;
  Future<void> _nearby() async {
    try{
      if(_position!=null){_position=null;}else{
        if(await Geolocator.checkPermission()==LocationPermission.denied) await Geolocator.requestPermission();
        _position=await Geolocator.getCurrentPosition(locationSettings:const LocationSettings(timeLimit:Duration(seconds:10)));
      }
      if(mounted)await _loadPosts();
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Ubicación no disponible. Revisa los permisos.')));}
  }
  bool _busy = false, _more = false;

  Future<void> _loadPosts({bool append = false}) async {
    if (_busy) return;
    _busy = true;
    if (!append) setState(() => _loading = true);
    try {
      final posts = await _apiService.getPosts(asVisitor:widget.asVisitor,page:append?_page:0,lat:_position?.latitude,lng:_position?.longitude);
      if (!mounted) return;
      setState(() {
        if (!append) { _posts.clear(); _page=0; }
        _page++;
        _more=posts.length==20 && !_apiService.offlineFeed;
        final known=_posts.map((p)=>p.id).toSet();
        _posts.addAll(posts.where((p)=>known.add(p.id)));
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudieron cargar las publicaciones.')),
      );
    } finally {
      _busy=false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final feed = _FeedTab(
      loading:_loading,nearby:_nearby,located:_position!=null,offline:widget.asVisitor && _apiService.offlineFeed,
      posts: _posts,
      onRefresh: _loadPosts,
      more: _more ? ()=>_loadPosts(append:true) : null,
      asVisitor: widget.asVisitor,
    );
    if (widget.asVisitor) {
      return Scaffold(
        appBar: _tab == 0 ? AppBar(title: const Text('Explorar como visitante')) : null,
        body: _tab == 0 ? feed : const SearchScreen(asVisitor: true),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (index) => setState(() => _tab = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Publicaciones'),
            NavigationDestination(icon: Icon(Icons.search), label: 'Restaurantes'),
          ],
        ),
      );
    }
    final pages = [
      feed,
      const SearchScreen(),
      const _PlaceholderTab(icon: Icons.add_rounded, title: 'Publicar'),
      const RestaurantMapScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.05, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(
          key: ValueKey<int>(_tab),
          child: pages[_tab],
        ),
      ),
      bottomNavigationBar: CurvedNavigationBar(
        key: _navKey,
        index: _tab,
        height: 60,
        backgroundColor: Colors.transparent,
        color: Theme.of(context).cardColor,
        buttonBackgroundColor: AppColors.primary,
        animationDuration: const Duration(milliseconds: 300),
        items: [
          Icon(Icons.home_rounded,
              color: _tab == 0 ? Colors.white : AppColors.primary),
          Icon(Icons.search_rounded,
              color: _tab == 1 ? Colors.white : AppColors.primary),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              boxShadow: [
                if (_tab != 2)
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
              ],
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
          ),
          Icon(Icons.location_on_rounded,
              color: _tab == 3 ? Colors.white : AppColors.primary),
          Icon(Icons.person_rounded,
              color: _tab == 4 ? Colors.white : AppColors.primary),
        ],
        onTap: (i) async {
          if (i == 2) {
            final previousTab = _tab;
            setState(() => _tab = 2);

            final refresh = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreatePostScreen()),
            );

            if (!mounted) return;
            setState(() => _tab = previousTab);
            _navKey.currentState?.setPage(previousTab);

            if (refresh == true) {
              _loadPosts();
            }
          } else {
            setState(() => _tab = i);
          }
        },
      ),
    );
  }
}

class _FeedTab extends StatefulWidget {
  final bool loading;
  final List<PostModel> posts;
  final Future<void> Function() onRefresh;
  final bool asVisitor;

  final VoidCallback? more;
  final VoidCallback nearby;
  final bool located,offline;
  const _FeedTab({required this.nearby,required this.located,required this.offline,
    required this.more,
    required this.loading,
    required this.posts,
    required this.onRefresh,
    required this.asVisitor,
  });

  @override
  State<_FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<_FeedTab> {

  @override
  Widget build(BuildContext context) {
    final posts = widget.posts;
    final loading = widget.loading;
    final asVisitor = widget.asVisitor;
    final onRefresh = widget.onRefresh;
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.restaurant_menu_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 10),
              Expanded(child:Text('SavorSync',overflow:TextOverflow.ellipsis, style: AppTextStyles.headline)),
              IconButton(tooltip:widget.located?'Quitar cercanía':'Priorizar cercanos',onPressed:widget.nearby,icon:Icon(widget.located?Icons.location_on:Icons.location_off_outlined)),
                if (!asVisitor) const NotificationBell(),
                if (!asVisitor) IconButton(
                  icon: const Icon(Icons.settings_outlined, size: 24),
                  tooltip: 'Ajustes y Configuración',
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                  },
                ),
              ],
            ),
          ),
          if(widget.offline) const Text('Sin conexión · Copia del feed público'),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: onRefresh,
              child: loading
                  ? const _FeedSkeleton()
                  : posts.isEmpty
                      ? _EmptyFeedState(asVisitor: asVisitor)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: posts.length + (widget.more==null?0:1),
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, i) {
                            if(i==posts.length) return TextButton(onPressed:widget.more, child:const Text('Más publicaciones'));
                            return PostCard(
                              post: posts[i],
                              onDeleted: onRefresh,
                              asVisitor: asVisitor,
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedSkeleton extends StatelessWidget {
  const _FeedSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Shimmer.fromColors(
          baseColor: context.isDark ? const Color(0xFF1E1E1E) : const Color(0xFFEEEEEE),
          highlightColor: context.isDark ? const Color(0xFF2C2C2C) : const Color(0xFFF8F8F8),
          child: Container(
            height: 320,
            decoration: BoxDecoration(
              color: context.card,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyFeedState extends StatelessWidget {
  const _EmptyFeedState({required this.asVisitor});

  final bool asVisitor;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
        Center(
          child: Column(
            children: [
              Icon(Icons.restaurant_rounded,
                  size: 64, color: context.glyph),
              const SizedBox(height: 16),
              Text('Aún no hay publicaciones', style: AppTextStyles.headline),
              const SizedBox(height: 6),
              if (!asVisitor) Text(
                '¡Sé el primero en compartir tu experiencia!',
                style: AppTextStyles.subtle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  final IconData icon;
  final String title;
  const _PlaceholderTab({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: AppColors.primary),
            const SizedBox(height: 16),
            Text(title, style: AppTextStyles.headline),
          ],
        ),
      ),
    );
  }
}
