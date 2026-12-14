import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../data/models.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import 'customers_screen.dart' show showTemporaryPassword;

/// Cuentas del personal (solo administradores).
class StaffAccountsScreen extends StatefulWidget {
  const StaffAccountsScreen({super.key});

  @override
  State<StaffAccountsScreen> createState() => _StaffAccountsScreenState();
}

class _StaffAccountsScreenState extends State<StaffAccountsScreen> {
  List<StaffAccount>? _list;
  Object? _error;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final r = await AppScope.of(context).api.staff();
      if (mounted) setState(() { _list = r; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _create() async {
    final created = await showModalBottomSheet<(String, String, String)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _NewStaffSheet(),
    );
    if (created != null && mounted) {
      await showTemporaryPassword(context, name: created.$1, password: created.$3, email: created.$2);
      _load();
    }
  }

  Future<void> _actions(StaffAccount a) async {
    final me = AppScope.of(context).session.user;
    final self = me?.id == a.id;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(a.name, style: AppText.serif(context, size: 24)),
              Text('${a.role.label} · ${a.email}', style: TextStyle(color: context.colors.muted)),
              const SizedBox(height: 16),
              MenuCard(
                children: [
                  MenuRow(icon: Icons.key_outlined, title: 'Restablecer contraseña', onTap: () => Navigator.pop(sheet, 'reset')),
                  if (!self)
                    MenuRow(
                      icon: a.disabled ? Icons.lock_open : Icons.block,
                      title: a.disabled ? 'Activar cuenta' : 'Desactivar cuenta',
                      danger: !a.disabled,
                      onTap: () => Navigator.pop(sheet, 'toggle'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    final api = AppScope.of(context).api;
    try {
      if (action == 'reset') {
        final temp = await api.updateAccount(a.id, resetPassword: true);
        if (mounted && temp != null) await showTemporaryPassword(context, name: a.name, password: temp, email: a.email);
      } else {
        await api.updateAccount(a.id, disabled: !a.disabled);
        if (mounted) showInfo(context, a.disabled ? 'Cuenta activada' : 'Cuenta desactivada');
      }
      _load();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final list = _list;
    return Scaffold(
      appBar: AppBar(title: Text('Personal', style: AppText.serif(context, size: 24))),
      floatingActionButton: FloatingActionButton.extended(onPressed: _create, icon: const Icon(Icons.add), label: const Text('Nueva cuenta')),
      body: list == null
          ? (_error == null
                ? const Padding(padding: EdgeInsets.all(20), child: OrderListSkeleton(rows: 3))
                : Center(
                    child: EmptyState(
                      icon: Icons.wifi_off,
                      title: 'No se pudo cargar',
                      message: _error.toString(),
                      action: OutlinedButton(onPressed: _load, child: const Text('Reintentar')),
                    ),
                  ))
          : RefreshIndicator(
              color: c.gold,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                children: [
                  Text(
                    'El administrador ve todo y gestiona cuentas. El empleado registra clientes y actualiza pedidos.',
                    style: TextStyle(color: c.muted, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  MenuCard(
                    children: [
                      for (final a in list)
                        MenuRow(
                          icon: a.role == UserRole.admin ? Icons.admin_panel_settings_outlined : Icons.badge_outlined,
                          title: a.disabled ? '${a.name} (desactivada)' : a.name,
                          subtitle: '${a.role.label} · ${a.email}\nÚltimo acceso: ${a.lastLoginAt == null ? 'nunca' : Fmt.dateTime(a.lastLoginAt)}',
                          onTap: () => _actions(a),
                        ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

class _NewStaffSheet extends StatefulWidget {
  const _NewStaffSheet();

  @override
  State<_NewStaffSheet> createState() => _NewStaffSheetState();
}

class _NewStaffSheetState extends State<_NewStaffSheet> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  UserRole _role = UserRole.empleado;
  bool _busy = false;
  bool _showErrors = false;
  String? _serverError;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  bool get _emailOk => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim());

  Future<void> _save() async {
    if (_name.text.trim().length < 2 || !_emailOk) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() {
      _busy = true;
      _serverError = null;
    });
    try {
      final temp = await AppScope.of(context).api.createStaff(name: _name.text, email: _email.text, role: _role);
      if (mounted) Navigator.pop(context, (_name.text.trim(), _email.text.trim(), temp));
    } catch (e) {
      if (mounted) setState(() => _serverError = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Nueva cuenta del personal', style: AppText.serif(context, size: 24)),
            const SizedBox(height: 16),
            if (_serverError != null) FormErrorBanner.message(_serverError!),
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: 'Nombre', errorText: _showErrors && _name.text.trim().length < 2 ? 'Escribe el nombre' : null),
            ),
            const SizedBox(height: AppSpace.field),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(labelText: 'Correo', errorText: _showErrors && !_emailOk ? 'Correo no válido' : null),
            ),
            const SizedBox(height: AppSpace.field),
            SegmentedButton<UserRole>(
              segments: const [
                ButtonSegment(value: UserRole.empleado, label: Text('Empleado'), icon: Icon(Icons.badge_outlined)),
                ButtonSegment(value: UserRole.admin, label: Text('Administrador'), icon: Icon(Icons.admin_panel_settings_outlined)),
              ],
              selected: {_role},
              onSelectionChanged: (s) => setState(() => _role = s.first),
            ),
            const SizedBox(height: 20),
            GoldButton(label: 'Crear cuenta', loading: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
