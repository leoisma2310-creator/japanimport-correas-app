import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../widgets/common.dart';
import 'client_home_screen.dart';
import 'client_shell.dart';
import 'new_request_screen.dart';

/// Todas las solicitudes del cliente: en curso arriba, terminadas abajo.
class MyRequestsScreen extends StatelessWidget {
  const MyRequestsScreen({super.key, required this.orders});
  final MyOrders orders;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Mis solicitudes', style: AppText.serif(context, size: 24))),
      body: ListenableBuilder(
        listenable: orders,
        builder: (context, _) {
          final list = orders.orders;
          if (list == null && orders.loading) {
            return const Padding(padding: EdgeInsets.all(20), child: OrderListSkeleton(rows: 3));
          }
          if (list == null) {
            return Center(
              child: EmptyState(
                icon: Icons.wifi_off,
                title: 'No se pudo cargar',
                message: orders.error?.toString() ?? '',
                action: OutlinedButton(onPressed: () => orders.load(context), child: const Text('Reintentar')),
              ),
            );
          }
          if (list.isEmpty) {
            return Center(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Aún no tienes solicitudes',
                message: 'Pide tu primera correa y sigue su avance aquí.',
                action: FilledButton(
                  onPressed: () async {
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewRequestScreen()));
                    if (context.mounted) await orders.load(context);
                  },
                  child: const Text('Solicitar una correa'),
                ),
              ),
            );
          }
          final open = list.where((o) => o.status.isOpen).toList();
          final closed = list.where((o) => !o.status.isOpen).toList();
          return RefreshIndicator(
            color: context.colors.gold,
            onRefresh: () => orders.load(context),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                if (open.isNotEmpty) ...[
                  SectionLabel('En curso (${open.length})'),
                  const SizedBox(height: 10),
                  for (final o in open) ...[RequestCard(order: o, onChanged: () => orders.load(context)), const SizedBox(height: 12)],
                ],
                if (closed.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SectionLabel('Historial (${closed.length})'),
                  const SizedBox(height: 10),
                  for (final o in closed) ...[RequestCard(order: o, onChanged: () => orders.load(context)), const SizedBox(height: 12)],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
