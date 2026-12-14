import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../data/models.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../order_detail_screen.dart';
import 'customers_screen.dart';
import 'orders_screen.dart';
import 'reports_screen.dart';
import 'walk_in_screen.dart';

/// «Panel administrativo»: cifras del día y accesos rápidos.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onOpenTab});

  /// Cambia de pestaña (1 = Solicitudes, 2 = Pedidos).
  final ValueChanged<int> onOpenTab;

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  Dashboard? _data;
  Object? _error;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      reload();
    }
  }

  Future<void> reload() async {
    try {
      final d = await AppScope.of(context).api.dashboard();
      if (mounted) setState(() { _data = d; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) reload();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final user = AppScope.of(context).session.user;
    final d = _data;
    return RefreshIndicator(
      color: c.gold,
      onRefresh: reload,
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 18, 20, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('JAPANIMPORT · ${user?.role.label.toUpperCase() ?? ''}', style: AppText.brand(context, size: 11)),
                    const SizedBox(height: 8),
                    Text('Panel de la tienda', style: AppText.serif(context, size: 28)),
                    const SizedBox(height: 2),
                    Text('Hola, ${user?.firstName ?? ''}', style: TextStyle(color: c.muted, fontSize: 15)),
                  ],
                ),
              ),
              const BrandLogo(height: 60),
            ],
          ),
          const SizedBox(height: 22),
          if (_error != null && d == null)
            AppCard(
              child: Row(
                children: [
                  Icon(Icons.wifi_off, color: c.error),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_error.toString())),
                  TextButton(onPressed: reload, child: const Text('Reintentar')),
                ],
              ),
            ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              StatTile(icon: Icons.receipt_long_outlined, value: d?.open, label: 'Solicitudes activas', onTap: () => widget.onOpenTab(1)),
              StatTile(
                icon: Icons.mark_email_unread_outlined,
                value: d?.pending,
                label: 'Por revisar',
                highlight: (d?.pending ?? 0) > 0,
                onTap: () => _push(const OrdersScreen(title: 'Por revisar', statuses: [OrderStatus.recibida], showBack: true)),
              ),
              StatTile(icon: Icons.local_shipping_outlined, value: d?.withSupplier, label: 'Con proveedor', onTap: () => widget.onOpenTab(2)),
              StatTile(icon: Icons.people_outline, value: d?.customers, label: 'Clientes', onTap: () => _push(const CustomersScreen())),
            ],
          ),
          const SizedBox(height: 18),
          GoldButton(label: 'Registrar cliente presencial', icon: Icons.person_add_alt_1_outlined, onPressed: () => _push(const WalkInScreen())),
          if (d != null && d.ready > 0) ...[
            const SizedBox(height: 14),
            AppCard(
              onTap: () => _push(const OrdersScreen(title: 'Listas para entregar', statuses: [OrderStatus.listo], showBack: true)),
              color: Color.alphaBlend(c.success.withValues(alpha: 0.12), c.card),
              child: Row(
                children: [
                  Icon(Icons.inventory_2_outlined, color: c.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      d.ready == 1 ? '1 correa lista para entregar' : '${d.ready} correas listas para entregar',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: c.hint),
                ],
              ),
            ),
          ],
          if (d != null && d.latestPending.isNotEmpty) ...[
            const SizedBox(height: 26),
            SectionLabel(
              'Solicitudes en línea por revisar',
              trailing: TextButton(
                onPressed: () => _push(const OrdersScreen(title: 'Por revisar', statuses: [OrderStatus.recibida], showBack: true)),
                child: const Text('Ver todas'),
              ),
            ),
            const SizedBox(height: 6),
            for (final o in d.latestPending) ...[
              OrderTile(order: o, onTap: () => _push(OrderDetailScreen(orderId: o.id))),
              const SizedBox(height: 10),
            ],
          ],
          const SizedBox(height: 22),
          const SectionLabel('Otras opciones'),
          const SizedBox(height: 10),
          MenuCard(
            children: [
              MenuRow(
                icon: Icons.wifi,
                title: 'Solicitudes en línea',
                subtitle: 'Las que hacen los clientes desde la app',
                onTap: () => _push(const OrdersScreen(title: 'En línea', origin: OrderOrigin.enLinea, showBack: true)),
              ),
              MenuRow(
                icon: Icons.local_shipping_outlined,
                title: 'Pedidos a proveedores',
                subtitle: 'Confirmados, pedidos y en camino',
                onTap: () => widget.onOpenTab(2),
              ),
              MenuRow(icon: Icons.people_outline, title: 'Clientes', onTap: () => _push(const CustomersScreen())),
              MenuRow(icon: Icons.insights_outlined, title: 'Reportes', onTap: () => _push(const ReportsScreen())),
            ],
          ),
        ],
      ),
    );
  }
}
