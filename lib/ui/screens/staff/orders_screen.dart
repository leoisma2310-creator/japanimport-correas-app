import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../data/api_client.dart';
import '../../../data/models.dart';
import '../../widgets/common.dart';
import '../order_detail_screen.dart';
import 'walk_in_screen.dart';

/// Lista de pedidos de la tienda con búsqueda y filtro por estado.
/// [statuses] limita la lista (p. ej. «Pedidos a proveedores») y [origin]
/// muestra solo los de la tienda o los pedidos en línea.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, required this.title, this.statuses, this.origin, this.initialFilter, this.showBack = false});
  final String title;
  final List<OrderStatus>? statuses;
  final OrderOrigin? origin;
  final OrderStatus? initialFilter;

  /// Abierta desde el panel (con flecha de regreso) en lugar de como pestaña.
  final bool showBack;

  @override
  State<OrdersScreen> createState() => OrdersScreenState();
}

class OrdersScreenState extends State<OrdersScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  late OrderStatus? _filter = widget.initialFilter;
  OrderList? _data;
  Object? _error;
  bool _loading = false;
  int _requestId = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data == null && _error == null && !_loading) _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  /// Recarga la lista (la pestaña la llama al volver a mostrarse).
  Future<void> reload() => _load();

  Future<void> _load() async {
    final scope = AppScope.of(context);
    final id = ++_requestId;
    setState(() => _loading = true);
    try {
      final data = await scope.api.listOrders(
        q: _search.text,
        status: _filter,
        statuses: _filter == null ? widget.statuses : null,
        origin: widget.origin,
      );
      if (!mounted || id != _requestId) return;
      setState(() {
        _data = data;
        _error = null;
      });
    } catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() => _error = e);
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  void _onSearch(String _) {
    setState(() {}); // muestra u oculta el botón de limpiar
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.showBack,
        titleSpacing: widget.showBack ? 0 : 20,
        title: Text(widget.title, style: AppText.serif(context, size: 26)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _open(const WalkInScreen()),
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Cliente presencial'),
      ),
      body: RefreshIndicator(
              color: context.colors.gold,
              onRefresh: _load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _summary()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                      child: TextField(
                        controller: _search,
                        onChanged: _onSearch,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(99),
                            borderSide: BorderSide(color: context.colors.control),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(99),
                            borderSide: BorderSide(color: context.colors.control),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(99),
                            borderSide: BorderSide(color: context.colors.gold, width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          prefixIcon: const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.search)),
                          hintText: 'Folio, cliente, teléfono o marca',
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Limpiar búsqueda',
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    _search.clear();
                                    setState(() {});
                                    _load();
                                  },
                                ),
                        ),
                      ),
                    ),
                  ),
                  // Recarga con datos en pantalla: barra fina en lugar de borrar la lista.
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 12,
                      child: _loading && _data != null
                          ? const Padding(
                              padding: EdgeInsets.fromLTRB(24, 6, 24, 3),
                              child: ClipRRect(
                                borderRadius: BorderRadius.all(Radius.circular(99)),
                                child: LinearProgressIndicator(minHeight: 3),
                              ),
                            )
                          : null,
                    ),
                  ),
                  if (_loading && _data == null)
                    const SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpace.md),
                      sliver: SliverToBoxAdapter(child: OrderListSkeleton()),
                    )
                  else if (_error != null && _data == null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: EmptyState(
                          icon: (_error is ApiException && (_error as ApiException).isAuth) ? Icons.key_off_outlined : Icons.wifi_off,
                          title: 'No se pudo cargar',
                          message: _error.toString(),
                          action: OutlinedButton(onPressed: _load, child: const Text('Reintentar')),
                        ),
                      ),
                    )
                  else if (_data != null && _data!.orders.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: EmptyState(
                          icon: Icons.watch_outlined,
                          title: _search.text.isNotEmpty || _filter != null ? 'Sin resultados' : 'Aún no hay pedidos',
                          message: _search.text.isNotEmpty || _filter != null
                              ? 'Ningún pedido coincide con la búsqueda.'
                              : 'Aquí aparecerán los pedidos de la tienda y las solicitudes en línea.',
                        ),
                      ),
                    )
                  else if (_data != null)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                      sliver: SliverList.builder(
                        itemCount: _data!.orders.length,
                        itemBuilder: (_, i) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: OrderTile(
                            order: _data!.orders[i],
                            onTap: () => _open(OrderDetailScreen(orderId: _data!.orders[i].id)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _summary() {
    final s = _data?.summary;
    Widget tile(String label, int? n, OrderStatus? st, IconData icon) {
      final active = _filter == st;
      final c = context.colors;
      final fg = active ? c.onGold : c.ink;
      return Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Semantics(
          button: true,
          selected: active,
          label: 'Filtrar: $label, ${n ?? 0} pedidos',
          excludeSemantics: true,
          child: AnimatedContainer(
            duration: AppMotion.base(context),
            curve: Curves.easeOutCubic,
            width: 128,
            decoration: AppDepth.card(context, color: active ? c.gold : c.card),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _filter = (active && st != null) ? null : st);
                  _load();
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: active ? c.onGold.withValues(alpha: 0.16) : c.goldSoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Icon(icon, size: 19, color: active ? c.onGold : c.gold),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        n?.toString() ?? '–',
                        style: AppText.mono(context, size: 26, weight: FontWeight.w800, color: fg),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.label(context, color: active ? c.onGold : c.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    IconData iconOf(OrderStatus st) => statusIcon(st);

    // Sin altura fija: toma la del contenido, que cambia según la fuente de
    // cada plataforma y el tamaño de letra del teléfono.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.fromLTRB(16, 8, 6, 4),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tile('Todos', widget.statuses == null ? _data?.total : widget.statuses!.fold<int>(0, (a, st) => a + (s?[st] ?? 0)), null, Icons.view_agenda_outlined),
            for (final st in widget.statuses ?? OrderStatus.values) tile(st.label, s?[st], st, iconOf(st)),
          ],
        ),
      ),
    );
  }
}

/// Ícono de cada estado (mosaicos y panel).
IconData statusIcon(OrderStatus st) => switch (st) {
  OrderStatus.recibida => Icons.mark_email_unread_outlined,
  OrderStatus.confirmado => Icons.assignment_turned_in_outlined,
  OrderStatus.enProceso => Icons.inventory_outlined,
  OrderStatus.enCamino => Icons.local_shipping_outlined,
  OrderStatus.listo => Icons.check_circle_outline,
  OrderStatus.entregado => Icons.inventory_2_outlined,
  OrderStatus.cancelado => Icons.block_outlined,
};

class OrderTile extends StatelessWidget {
  const OrderTile({super.key, required this.order, required this.onTap});
  final StrapOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ready = order.status == OrderStatus.listo;
    final review = order.status == OrderStatus.recibida;
    final owes = (order.balance ?? 0) > 0 && order.status.isOpen;
    final eta = order.status.isOpen && order.estimatedDate != null ? Fmt.short(DateTime.tryParse(order.estimatedDate!)) : null;
    final radius = BorderRadius.circular(AppRadius.lg);
    return DecoratedBox(
      // Lista para entregar o por revisar: borde de color además del texto del estado.
      decoration: AppDepth.card(context).copyWith(
        border: ready
            ? Border.all(color: c.success, width: 1.5)
            : review
            ? Border.all(color: c.info.withValues(alpha: 0.7), width: 1.5)
            : AppDepth.edge(context),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${order.folio}  ·  ${Fmt.short(order.createdAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.mono(context, size: 13, weight: FontWeight.w600, color: c.muted),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusPill(order.status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              order.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2),
                            ),
                          ),
                          if (order.isOnline) ...[
                            const SizedBox(width: 8),
                            Icon(Icons.wifi, size: 15, color: c.gold, semanticLabel: 'Solicitud en línea'),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${order.watchLabel} · ${order.strapSummary}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: c.muted, fontSize: 14),
                      ),
                      if (eta != null || owes) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (eta != null)
                              Flexible(
                                child: _Chip(icon: Icons.event_outlined, text: 'Entrega $eta'),
                              ),
                            if (eta != null && owes) const SizedBox(width: 8),
                            if (owes)
                              _Chip(icon: Icons.payments_outlined, text: 'Saldo ${Fmt.money(order.balance, '').trim()}', strong: true),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                ExcludeSemantics(child: Icon(Icons.chevron_right, color: c.hint)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dato corto en la tarjeta del pedido (fecha de entrega, saldo).
class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, this.strong = false});
  final IconData icon;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: c.mutedBg, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 15, color: c.muted)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: strong ? AppText.mono(context, size: 13, weight: FontWeight.w700) : TextStyle(color: c.ink, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
