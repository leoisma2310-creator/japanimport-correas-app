import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../data/models.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';

/// Reportes rápidos calculados con los últimos pedidos (hasta 300).
/// Para el detalle completo está la exportación a Excel del panel web.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  OrderList? _data;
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
      final d = await AppScope.of(context).api.listOrders();
      if (mounted) setState(() { _data = d; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Reportes', style: AppText.serif(context, size: 24))),
      body: _data == null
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
          : RefreshIndicator(color: context.colors.gold, onRefresh: _load, child: _body(context, _data!)),
    );
  }

  Widget _body(BuildContext context, OrderList data) {
    final c = context.colors;
    final now = DateTime.now();
    final month = data.orders.where((o) => o.createdAt.year == now.year && o.createdAt.month == now.month).toList();
    final delivered = data.orders.where((o) => o.status == OrderStatus.entregado && o.receivedAt != null).toList();
    final deliveredMonth = delivered.where((o) => o.receivedAt!.year == now.year && o.receivedAt!.month == now.month).toList();
    final sales = deliveredMonth.fold<double>(0, (a, o) => a + (o.price ?? 0));
    final open = data.orders.where((o) => o.status.isOpen).toList();
    final owed = open.fold<double>(0, (a, o) => a + (o.balance ?? 0));
    final online = month.where((o) => o.isOnline).length;

    final brands = <String, int>{};
    for (final o in data.orders) {
      brands.update(o.watchBrand, (v) => v + 1, ifAbsent: () => 1);
    }
    final topBrands = brands.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final materials = <String, int>{};
    for (final o in data.orders) {
      materials.update(o.strapMaterial, (v) => v + 1, ifAbsent: () => 1);
    }
    final topMaterials = materials.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final monthName = Fmt.monthName(now);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Text('Este mes · $monthName', style: AppText.label(context, color: c.gold, size: 13)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.35,
          children: [
            StatTile(icon: Icons.receipt_long_outlined, value: month.length, label: 'Pedidos nuevos'),
            StatTile(icon: Icons.wifi, value: online, label: 'En línea'),
            StatTile(icon: Icons.verified_outlined, value: deliveredMonth.length, label: 'Entregados'),
            StatTile(icon: Icons.pending_actions_outlined, value: open.length, label: 'En curso (total)'),
          ],
        ),
        const SizedBox(height: 12),
        SpecTable([
          ('Ventas entregadas del mes', Fmt.money(sales)),
          ('Saldo por cobrar (en curso)', Fmt.money(owed)),
        ], monoKeys: const {'Ventas entregadas del mes', 'Saldo por cobrar (en curso)'}),
        const SizedBox(height: 26),
        const SectionLabel('Pedidos por estado'),
        const SizedBox(height: 10),
        AppCard(
          child: _Bars(
            items: [
              for (final st in OrderStatus.values)
                if ((data.summary[st] ?? 0) > 0) (st.label, data.summary[st]!, StatusPill.colorOf(context, st)),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const SectionLabel('Marcas más pedidas'),
        const SizedBox(height: 10),
        AppCard(child: _Bars(items: [for (final e in topBrands.take(6)) (e.key, e.value, c.gold)])),
        const SizedBox(height: 26),
        const SectionLabel('Tipos de correa'),
        const SizedBox(height: 10),
        AppCard(child: _Bars(items: [for (final e in topMaterials.take(6)) (e.key, e.value, c.gold)])),
        const SizedBox(height: 16),
        Text(
          'Calculado con los últimos ${data.orders.length} pedidos. Para el detalle completo exporta a Excel desde el panel web.',
          style: TextStyle(color: c.hint, fontSize: 13),
        ),
      ],
    );
  }
}

/// Barras horizontales con etiqueta y cifra (la cifra siempre va escrita).
class _Bars extends StatelessWidget {
  const _Bars({required this.items});
  final List<(String, int, Color)> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (items.isEmpty) return Text('Sin datos todavía', style: TextStyle(color: c.muted));
    final max = items.map((e) => e.$2).reduce((a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final (label, n, color) in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Semantics(
              label: '$label: $n',
              excludeSemantics: true,
              child: Row(
                children: [
                  SizedBox(width: 118, child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: (box.maxWidth * n / max).clamp(6, box.maxWidth),
                          height: 10,
                          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(width: 30, child: Text('$n', textAlign: TextAlign.right, style: AppText.mono(context, size: 14))),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
