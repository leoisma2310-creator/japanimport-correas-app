import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../data/models.dart';
import '../../widgets/brand.dart';
import '../profile_screen.dart';
import '../settings_screen.dart';
import 'customers_screen.dart';
import 'dashboard_screen.dart';
import 'orders_screen.dart';
import 'reports_screen.dart';
import 'staff_accounts_screen.dart';

/// Pedidos con el proveedor: pedidos y en camino.
const supplierStatuses = [OrderStatus.confirmado, OrderStatus.enProceso, OrderStatus.enCamino];

/// Área de la tienda (administradores y empleados):
/// Inicio · Solicitudes · Pedidos · Más.
class StaffShell extends StatefulWidget {
  const StaffShell({super.key});

  @override
  State<StaffShell> createState() => _StaffShellState();
}

class _StaffShellState extends State<StaffShell> {
  int _tab = 0;
  final _dashboard = GlobalKey<DashboardScreenState>();
  final _requests = GlobalKey<OrdersScreenState>();
  final _supplier = GlobalKey<OrdersScreenState>();

  void _go(int tab) {
    setState(() => _tab = tab);
    switch (tab) {
      case 0:
        _dashboard.currentState?.reload();
      case 1:
        _requests.currentState?.reload();
      case 2:
        _supplier.currentState?.reload();
    }
  }

  void _push(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final isAdmin = AppScope.of(context).session.user?.role == UserRole.admin;
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          DashboardScreen(key: _dashboard, onOpenTab: _go),
          OrdersScreen(key: _requests, title: 'Solicitudes'),
          OrdersScreen(key: _supplier, title: 'Pedidos a proveedores', statuses: supplierStatuses),
          ProfileScreen(
            extra: [
              MenuRow(icon: Icons.people_outline, title: 'Clientes', onTap: () => _push(const CustomersScreen())),
              MenuRow(icon: Icons.insights_outlined, title: 'Reportes', onTap: () => _push(const ReportsScreen())),
              if (isAdmin)
                MenuRow(icon: Icons.badge_outlined, title: 'Personal', subtitle: 'Cuentas de administradores y empleados', onTap: () => _push(const StaffAccountsScreen())),
              MenuRow(icon: Icons.storefront_outlined, title: 'Ajustes de la tienda', subtitle: 'Datos del PDF y WhatsApp', onTap: () => _push(const SettingsScreen())),
            ],
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _go,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Solicitudes'),
          NavigationDestination(icon: Icon(Icons.local_shipping_outlined), selectedIcon: Icon(Icons.local_shipping), label: 'Pedidos'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Más'),
        ],
      ),
    );
  }
}
