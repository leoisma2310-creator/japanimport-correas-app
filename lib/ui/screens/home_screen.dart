import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/api_client.dart';
import '../../data/models.dart';
import '../widgets/common.dart';
import 'new_order_screen.dart';
import 'order_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  OrderStatus? _filter;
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

  Future<void> _load() async {
    final scope = AppScope.of(context);
    if (!scope.settings.value.isConfigured) {
      setState(() => _error = null);
      return;
    }
    final id = ++_requestId;
    setState(() => _loading = true);
    try {
      final data = await scope.api.listOrders(q: _search.text, status: _filter);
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
    final settings = AppScope.of(context).settings.value;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(settings.storeName.toUpperCase(), style: AppText.label(context, color: context.colors.green, size: 11)),
            const SizedBox(height: 2),
            Text('Correas', style: AppText.display(context, size: 28)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ajustes',
            icon: const Icon(Icons.tune),
            onPressed: () => _open(const SettingsScreen()),
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(2),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(color: context.colors.ink, thickness: 2, height: 2),
          ),
        ),
      ),
      floatingActionButton: settings.isConfigured
          ? FloatingActionButton.extended(
              onPressed: () => _open(const NewOrderScreen()),
              icon: const Icon(Icons.add),
              label: const Text('Nueva correa', style: TextStyle(fontWeight: FontWeight.w600)),
            )
          : null,
      body: !settings.isConfigured
          ? Center(
              child: EmptyState(
                icon: Icons.cloud_sync_outlined,
                title: 'Conecta la app con la nube',
                message: 'Pega la dirección del servidor y la llave de este equipo. Las llaves se crean en el panel web, '
                    'pestaña «Dispositivos».',
                action: FilledButton.icon(
                  onPressed: () => _open(const SettingsScreen()),
                  icon: const Icon(Icons.tune),
                  label: const Text('Abrir ajustes'),
                ),
              ),
            )
          : RefreshIndicator(
              color: context.colors.green,
              onRefresh: _load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _summary()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: TextField(
                        controller: _search,
                        onChanged: _onSearch,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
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
                      height: 3,
                      child: _loading && _data != null ? const LinearProgressIndicator(minHeight: 3) : null,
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
                              : 'Registra la primera correa con el botón «Nueva correa».',
                        ),
                      ),
                    )
                  else if (_data != null)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                      sliver: SliverList.builder(
                        itemCount: _data!.orders.length,
                        itemBuilder: (_, i) => _OrderTile(
                          order: _data!.orders[i],
                          onTap: () => _open(OrderDetailScreen(orderId: _data!.orders[i].id)),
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
    Widget tile(String label, int? n, OrderStatus? st) {
      final active = _filter == st;
      return Semantics(
        button: true,
        selected: active,
        label: 'Filtrar: $label, ${n ?? 0} pedidos',
        excludeSemantics: true,
        child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _filter = (active && st != null) ? null : st);
          _load();
        },
        child: AnimatedContainer(
          duration: AppMotion.fast(context),
          width: 124,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(color: context.colors.line),
              bottom: BorderSide(color: active ? context.colors.green : Colors.transparent, width: 2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.label(context, color: active ? context.colors.green : context.colors.muted)),
              const SizedBox(height: AppSpace.xs),
              Text(n?.toString() ?? '·', style: AppText.mono(context, size: 26, weight: FontWeight.w500, color: active ? context.colors.green : context.colors.ink)),
            ],
          ),
        ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.colors.line))),
      // Sin altura fija: toma la del contenido, que cambia según las métricas
      // de la fuente en cada plataforma y el tamaño de letra del teléfono.
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              tile('Todos', _data?.total, null),
              for (final st in OrderStatus.values) tile(st.label, s?[st], st),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.onTap});
  final StrapOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ready = order.status == OrderStatus.listo;
    final owes = (order.balance ?? 0) > 0 && order.status.isOpen;
    final eta = order.status.isOpen && order.estimatedDate != null ? Fmt.short(DateTime.tryParse(order.estimatedDate!)) : null;
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.colors.line))),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Filete verde: lista para entregar (además del texto del estado).
              Container(width: 3, color: ready ? context.colors.green : Colors.transparent),
              SizedBox(width: ready ? 12 : 0),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(order.folio, style: AppText.mono(context, size: 14, color: context.colors.muted)),
                                StatusPill(order.status),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(order.customerName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(
                              '${order.watchLabel} · ${order.strapSummary}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: context.colors.muted, fontSize: 14),
                            ),
                            if (eta != null) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  ExcludeSemantics(child: Icon(Icons.event_outlined, size: 16, color: context.colors.muted)),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text('Entrega estimada: $eta',
                                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.colors.muted, fontSize: 13)),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(Fmt.short(order.createdAt), style: TextStyle(color: context.colors.muted, fontSize: 13)),
                          if (owes) ...[
                            const SizedBox(height: 10),
                            Text('SALDO', style: AppText.label(context)),
                            Text(Fmt.money(order.balance, '').trim(), style: AppText.mono(context, size: 15, weight: FontWeight.w600)),
                          ],
                        ],
                      ),
                      const SizedBox(width: 4),
                      ExcludeSemantics(
                        child: Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.chevron_right, color: context.colors.hint),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
