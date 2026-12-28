import 'admin_components.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/services/api_service.dart';
import '../../core/services/auth_service.dart';
import '../../models/user_model.dart';

class UserGovernanceScreen extends StatefulWidget {
  const UserGovernanceScreen({super.key});

  @override
  State<UserGovernanceScreen> createState() => _UserGovernanceScreenState();
}

class _UserGovernanceScreenState extends State<UserGovernanceScreen> {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();
  List<UserModel> _users = [];
  List<UserModel> _filteredUsers = [];
  bool _loading = true;
  String _searchQuery = '', _filter = '';
  Set<String> _holds = {};
  String _state(UserModel user) => _holds.contains(user.id)
      ? 'Suspendida temporalmente'
      : user.isActive
          ? 'Activa'
          : 'Desactivada';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _loading = true);
    try {
      final response = await _apiService.dio.get('/users');
      final list = response.data as List;
      final rows = (await _apiService.dio.get('/staff/sanctions')).data as List;
      if (!mounted) return;
      _holds = rows
          .where((r) => r['finalizada'] == null)
          .map((r) => r['cliente_id'].toString())
          .toSet();
      final parsed = list
          .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      setState(() {
        _users = parsed;
        _applySearch();
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _applySearch() {
    if (_searchQuery.trim().isEmpty) {
      _filteredUsers = List.from(_users);
    } else {
      final q = _searchQuery.toLowerCase().trim();
      _filteredUsers = _users.where((u) {
        final fn = (u.fullName ?? '').toLowerCase();
        final un = u.username.toLowerCase();
        final em = u.email.toLowerCase();
        final rl = (u.role ?? '').toLowerCase();
        return fn.contains(q) ||
            un.contains(q) ||
            em.contains(q) ||
            rl.contains(q);
      }).toList();
    }
    if (_filter.isNotEmpty)
      _filteredUsers.removeWhere((u) => _state(u) != _filter);
  }

  Future<void> _toggleUserStatus(UserModel user) async {
    if (_holds.contains(user.id) ||
        await confirmDecision(
                context,
                user.isActive ? 'Desactivar cuenta' : 'Activar cuenta',
                'Actualizar el acceso de @${user.username}. Las sesiones revocadas no se recuperan.') ==
            null ||
        !mounted) return;
    try {
      await _apiService.dio.put('/users/${user.id}/status');
      _loadUsers();
      if (!mounted) return;
      final name = user.fullName ?? user.username;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Estado de $name actualizado')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'No se pudo cambiar el estado. Revisa los bloqueos vigentes.'),
            backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _deleteUser(UserModel user) async {
    final name = user.fullName ?? user.username;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Registrar baja y revocar sesiones'),
        content: Text(
            '¿Seguro que deseas eliminar definitivamente a $name (@${user.username})?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _apiService.dio.delete('/users/${user.id}');
      _loadUsers();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Usuario $name eliminado')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Error al eliminar usuario: $e'),
            backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _showCreateModeratorDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final usernameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDlgState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.shield_rounded,
                  color: AppColors.primary, size: 26),
              const SizedBox(width: 10),
              Text('Crear Nuevo Moderador', style: AppTextStyles.title),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nombre completo'),
                    validator: (v) => v!.trim().isEmpty ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: usernameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Nombre de usuario (@moderador)'),
                    validator: (v) =>
                        v!.trim().length < 3 ? 'Mínimo 3 caracteres' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration:
                        const InputDecoration(labelText: 'Correo electrónico'),
                    validator: (v) =>
                        !v!.contains('@') ? 'Correo inválido' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Contraseña'),
                    validator: (v) =>
                        v!.length < 6 ? 'Mínimo 6 caracteres' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Cancelar')),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDlgState(() => isSaving = true);
                      try {
                        await _authService.createModerator(
                          email: emailCtrl.text.trim(),
                          username: usernameCtrl.text.trim(),
                          password: passwordCtrl.text,
                          fullName: nameCtrl.text.trim(),
                        );

                        if (!mounted) return;
                        Navigator.pop(dialogCtx);
                        _loadUsers();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('¡Moderador creado con éxito!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } catch (e) {
                        setDlgState(() => isSaving = false);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Error al crear moderador: $e')),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Crear Moderador',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSystemAdmin =
        context.watch<AuthProvider>().user?.role == 'admin_sistema';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de Usuarios & Moderadores'),
        actions: [
          if (isSystemAdmin && MediaQuery.sizeOf(context).width < 650)
            IconButton(
                tooltip: 'Crear moderador',
                onPressed: _showCreateModeratorDialog,
                icon: const Icon(Icons.person_add_rounded))
          else if (isSystemAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(64, 48)),
                onPressed: _showCreateModeratorDialog,
                icon: const Icon(Icons.person_add_rounded,
                    color: Colors.white, size: 18),
                label: const Text('+ Crear Nuevo Moderador',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Buscador
            TextField(
              decoration: const InputDecoration(
                hintText:
                    'Buscar usuario por nombre, @username, correo o rol...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                  _applySearch();
                });
              },
            ),
            const SizedBox(height: 20),

            Wrap(spacing: 6, children: [
              for (final s in [
                '',
                'Activa',
                'Suspendida temporalmente',
                'Desactivada'
              ])
                ChoiceChip(
                    label: Text(s.isEmpty ? 'Todas' : s),
                    selected: s == _filter,
                    onSelected: (_) => setState(() {
                          _filter = s;
                          _applySearch();
                        }))
            ]),
            Expanded(
              child: _loading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary))
                  : _filteredUsers.isEmpty
                      ? const Center(child: Text('No se encontraron usuarios.'))
                      : ListView.separated(
                          itemCount: _filteredUsers.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (ctx, index) {
                            final user = _filteredUsers[index];
                            final roleStr = (user.role ?? '').toLowerCase();
                            final isMod = roleStr == 'moderador' ||
                                roleStr == 'admin_sistema';
                            final isAdminRest = roleStr == 'restaurant_admin';

                            Color roleBg = Colors.blue.withValues(alpha: 0.1);
                            Color roleColor = Colors.blue;
                            String roleLabel = 'Foodie';

                            if (isMod) {
                              roleBg = Colors.purple.withValues(alpha: 0.1);
                              roleColor = Colors.purple;
                              roleLabel = 'Moderador';
                            } else if (isAdminRest) {
                              roleBg = Colors.orange.withValues(alpha: 0.1);
                              roleColor = Colors.orange;
                              roleLabel = 'Admin Restaurante';
                            }

                            final nameStr = (user.fullName != null &&
                                    user.fullName!.isNotEmpty)
                                ? user.fullName!
                                : user.username;
                            final displayInitial = nameStr.isNotEmpty
                                ? nameStr[0].toUpperCase()
                                : 'U';

                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: roleBg,
                                child: Text(
                                  displayInitial,
                                  style: TextStyle(
                                      color: roleColor,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(nameStr,
                                      style: AppTextStyles.title
                                          .copyWith(fontSize: 15)),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                        color: roleBg,
                                        borderRadius: BorderRadius.circular(8)),
                                    child: Text(roleLabel,
                                        style: TextStyle(
                                            color: roleColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                  '@${user.username} · ${_state(user)}',
                                  style: AppTextStyles.caption),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (!_holds.contains(user.id) &&
                                      (isSystemAdmin ||
                                          roleStr == 'foodie' ||
                                          roleStr == 'restaurant_admin'))
                                    TextButton(
                                        onPressed: () =>
                                            _toggleUserStatus(user),
                                        child: Text(user.isActive
                                            ? 'Desactivar'
                                            : 'Activar')),
                                  if (isSystemAdmin)
                                    IconButton(
                                      icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppColors.error),
                                      tooltip:
                                          'Registrar baja y revocar sesiones',
                                      onPressed: () => _deleteUser(user),
                                    ),
                                ],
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
