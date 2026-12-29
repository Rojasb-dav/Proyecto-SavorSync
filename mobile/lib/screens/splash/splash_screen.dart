import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/push_service.dart';
import '../../providers/auth_provider.dart';
import '../auth/login_screen.dart';
import '../shell/role_based_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with WidgetsBindingObserver {
  static const _retryEvery = Duration(seconds: 5);
  AuthProvider? _auth;
  Timer? _introTimer, _retryTimer;
  bool _introComplete = false;
  bool _redirected = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _introTimer = Timer(const Duration(milliseconds: 1400), () {
      _introComplete = true;
      _redirectWhenReady();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthProvider>();
    if (_auth == auth) return;
    _auth?.removeListener(_onAuth);
    _auth = auth..addListener(_onAuth);
    _onAuth();
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _retryTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _auth?.removeListener(_onAuth);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _retry();
  }

  /// Sin conexión vuelve a intentarlo cinco segundos después de cada fallo.
  void _onAuth() {
    _retryTimer?.cancel();
    final auth = _auth;
    if (!_redirected &&
        auth?.status == AuthStatus.unavailable &&
        !auth!.loading) {
      _retryTimer = Timer(_retryEvery, _retry);
    }
    _redirectWhenReady();
  }

  void _retry() {
    // bootstrap ignora la llamada si ya hay un intento en curso.
    if (mounted && _auth?.status == AuthStatus.unavailable) _auth!.bootstrap();
  }

  void _redirectWhenReady() {
    final status = _auth?.status;
    if (!_introComplete ||
        _redirected ||
        (status != AuthStatus.authenticated &&
            status != AuthStatus.unauthenticated)) {
      return;
    }
    final hasPendingVerification = _auth?.pendingVerification != null;
    _open(status == AuthStatus.authenticated || hasPendingVerification
        ? const RoleBasedShell()
        : const LoginScreen());
  }

  void _open(Widget next) {
    if (_redirected) return;
    _redirected = true;
    _retryTimer?.cancel();
    // Sin sesión, tocar un aviso termina en el inicio de sesión.
    if (next is LoginScreen) PushService.instance.opened.value = false;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => next),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1.4),
                ),
                child: const Icon(Icons.restaurant_menu_rounded,
                    color: Colors.white, size: 48),
              )
                  .animate()
                  .fadeIn(duration: 600.ms)
                  .scale(begin: const Offset(0.85, 0.85), curve: Curves.easeOutBack),
              const SizedBox(height: 24),
              Text(
                'SavorSync',
                style: AppTextStyles.display(const TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                )),
              ).animate(delay: 200.ms).fadeIn(duration: 700.ms).slideY(begin: 0.2),
              const SizedBox(height: 8),
              Text(
                'Sabores de Bogotá, en tu bolsillo',
                style: AppTextStyles.sans(TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                )),
              ).animate(delay: 400.ms).fadeIn(duration: 700.ms),
              if (auth.status == AuthStatus.unavailable) ...[
                const SizedBox(height: 24),
                const Text(
                  'Sin conexión con SavorSync. Seguimos intentándolo; revisa tu internet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _retry,
                  child: const Text('Reintentar'),
                ),
                TextButton(
                  onPressed: () => _open(const LoginScreen()),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: const Text('Ir a iniciar sesión'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
