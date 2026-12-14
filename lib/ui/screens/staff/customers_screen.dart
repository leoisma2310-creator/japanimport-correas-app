import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../data/models.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../new_order_screen.dart';
import 'walk_in_screen.dart';

/// Directorio de clientes (presenciales y con cuenta).
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _q = TextEditingController();
  Timer? _debounce;
  List<Customer>? _list;
  Object? _error;
  int _req = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  @override
  void dispose() {
    _q.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final id = ++_req;
    try {
      final r = await AppScope.of(context).api.searchCustomers(_q.text);
      if (mounted && id == _req) setState(() { _list = r; _error = null; });
    } catch (e) {
      if (mounted && id == _req) setState(() => _error = e);
    }
  }

  Future<void> _actions(Customer cu) async {
    final scope = AppScope.of(context);
    final isAdmin = scope.session.user?.role == UserRole.admin;
    final wa = cu.phone.replaceAll(RegExp(r'\D'), '');
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(cu.name, style: AppText.serif(context, size: 24)),
              const SizedBox(height: 4),
              Text(
                [Fmt.phone(cu.phone), ?cu.email].join(' · '),
                style: TextStyle(color: context.colors.muted),
              ),
              const SizedBox(height: 16),
              MenuCard(
                children: [
                  MenuRow(
                    icon: Icons.add_circle_outline,
                    title: 'Nuevo pedido para este cliente',
                    onTap: () {
                      Navigator.pop(sheet);
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => NewOrderScreen(customer: cu)));
                    },
                  ),
                  MenuRow(
                    icon: Icons.chat_outlined,
                    title: 'Escribir por WhatsApp',
                    onTap: () => launchUrl(Uri.parse('https://wa.me/$wa'), mode: LaunchMode.externalApplication),
                  ),
                  if (isAdmin && cu.userId != null)
                    MenuRow(
                      icon: Icons.key_outlined,
                      title: 'Restablecer contraseña',
                      subtitle: 'Para cuando el cliente la olvidó',
                      onTap: () async {
                        Navigator.pop(sheet);
                        await _resetPassword(cu);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _resetPassword(Customer cu) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('¿Restablecer contraseña?'),
        content: Text('${cu.name} recibirá una contraseña temporal y elegirá una nueva al entrar. Se cerrará su sesión en sus teléfonos.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Restablecer')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final temp = await AppScope.of(context).api.updateAccount(cu.userId!, resetPassword: true);
      if (mounted && temp != null) await showTemporaryPassword(context, name: cu.name, password: temp, whatsapp: cu.phone);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Scaffold(
      appBar: AppBar(title: Text('Clientes', style: AppText.serif(context, size: 24))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalkInScreen()));
          if (mounted) _load();
        },
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Cliente presencial'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _q,
              textInputAction: TextInputAction.search,
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 300), _load);
              },
              decoration: const InputDecoration(labelText: 'Buscar por teléfono, nombre o correo', prefixIcon: Icon(Icons.search)),
            ),
          ),
          Expanded(
            child: list == null
                ? (_error == null
                      ? const Padding(padding: EdgeInsets.all(20), child: OrderListSkeleton(rows: 4))
                      : Center(
                          child: EmptyState(
                            icon: Icons.wifi_off,
                            title: 'No se pudo cargar',
                            message: _error.toString(),
                            action: OutlinedButton(onPressed: _load, child: const Text('Reintentar')),
                          ),
                        ))
                : list.isEmpty
                ? const Center(child: EmptyState(icon: Icons.people_outline, title: 'Sin clientes', message: 'Nadie coincide con la búsqueda.'))
                : RefreshIndicator(
                    color: context.colors.gold,
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => CustomerTile(
                        customer: list[i],
                        onTap: () => _actions(list[i]),
                        trailing: Icon(Icons.more_vert, color: context.colors.hint),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Muestra una contraseña temporal una sola vez, con copiar y enviar por WhatsApp.
Future<void> showTemporaryPassword(BuildContext context, {required String name, required String password, String? whatsapp, String? email}) {
  final c = context.colors;
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (d) => AlertDialog(
      title: Text('Contraseña temporal de $name'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Compártela solo con esa persona. Al entrar elegirá una propia. No se vuelve a mostrar.',
            style: TextStyle(color: c.muted, height: 1.4),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: c.goldSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: c.gold.withValues(alpha: 0.5)),
            ),
            child: SelectableText(password, textAlign: TextAlign.center, style: AppText.mono(context, size: 24, color: c.gold)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: password));
            showInfo(context, 'Contraseña copiada');
          },
          child: const Text('Copiar'),
        ),
        if (whatsapp != null)
          TextButton(
            onPressed: () {
              final text = Uri.encodeComponent(
                'Hola $name, tu contraseña temporal para la app de correas de JapanImport es: $password${email != null ? '\nEntra con tu correo $email.' : ''}\nAl entrar te pedirá elegir una nueva.',
              );
              launchUrl(Uri.parse('https://wa.me/${whatsapp.replaceAll(RegExp(r'\D'), '')}?text=$text'), mode: LaunchMode.externalApplication);
            },
            child: const Text('Enviar por WhatsApp'),
          ),
        FilledButton(onPressed: () => Navigator.pop(d), child: const Text('Listo')),
      ],
    ),
  );
}
