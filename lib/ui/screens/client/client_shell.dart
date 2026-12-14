import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../data/models.dart';
import '../profile_screen.dart';
import 'client_home_screen.dart';
import 'my_requests_screen.dart';

/// Solicitudes del cliente, compartidas por las pestañas Inicio y Solicitudes.
class MyOrders extends ChangeNotifier {
  List<StrapOrder>? orders;
  Object? error;
  bool loading = false;

  Future<void> load(BuildContext context) async {
    final api = AppScope.of(context).api;
    loading = true;
    notifyListeners();
    try {
      orders = await api.myOrders();
      error = null;
    } catch (e) {
      error = e;
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}

/// Área del cliente: Inicio · Solicitudes · Perfil.
class ClientShell extends StatefulWidget {
  const ClientShell({super.key});

  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  final _orders = MyOrders();
  int _tab = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _orders.load(context);
    }
  }

  @override
  void dispose() {
    _orders.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          ClientHomeScreen(orders: _orders, onSeeAll: () => setState(() => _tab = 1)),
          MyRequestsScreen(orders: _orders),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i < 2) _orders.load(context);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Solicitudes'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}
