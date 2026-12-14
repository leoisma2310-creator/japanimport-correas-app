import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../widgets/brand.dart';
import 'auth/change_password_screen.dart';

/// Perfil de la cuenta (clientes y personal) con la opción de salir.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.extra = const []});

  /// Filas adicionales (el personal agrega Ajustes, Personal, etc.).
  final List<Widget> extra;

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Para volver a entrar necesitarás tu correo y tu contraseña.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Cerrar sesión')),
        ],
      ),
    );
    if (ok == true && context.mounted) await AppScope.of(context).session.logout();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final scope = AppScope.of(context);
    final user = scope.session.user;
    final wa = scope.settings.value.storeWhatsApp;
    final initials = (user?.name ?? '?').trim().split(RegExp(r'\s+')).take(2).map((w) => w.isEmpty ? '' : w[0].toUpperCase()).join();
    return Scaffold(
      appBar: AppBar(title: Text(user?.role == UserRole.cliente ? 'Perfil' : 'Más', style: AppText.serif(context, size: 24))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          DecoratedBox(
            decoration: AppDepth.feature(context),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, gradient: AppGradients.gold(context)),
                    child: Text(initials, style: TextStyle(color: c.onGold, fontWeight: FontWeight.w800, fontSize: 20)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.name ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(user?.email ?? '', style: TextStyle(color: c.muted)),
                        if (user?.phone != null) Text(Fmt.phone(user!.phone!), style: TextStyle(color: c.muted)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(color: c.goldSoft, borderRadius: BorderRadius.circular(99)),
                          child: Text(user?.role.label ?? '', style: AppText.label(context, color: c.gold, size: 12)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (extra.isNotEmpty) ...[MenuCard(children: extra), const SizedBox(height: 16)],
          MenuCard(
            children: [
              MenuRow(
                icon: Icons.lock_outline,
                title: 'Cambiar contraseña',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
              ),
              if (user?.role == UserRole.cliente && wa.isNotEmpty)
                MenuRow(
                  icon: Icons.chat_outlined,
                  title: 'Escribir a la tienda',
                  subtitle: 'Por WhatsApp',
                  onTap: () => launchUrl(Uri.parse('https://wa.me/$wa'), mode: LaunchMode.externalApplication),
                ),
              MenuRow(icon: Icons.logout, title: 'Cerrar sesión', danger: true, onTap: () => _logout(context)),
            ],
          ),
          const SizedBox(height: 28),
          Center(child: Text('JAPANIMPORT', style: AppText.brand(context, size: 11, color: c.hint))),
        ],
      ),
    );
  }
}
