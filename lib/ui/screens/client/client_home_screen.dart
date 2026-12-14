import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../data/models.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import 'client_shell.dart';
import 'new_request_screen.dart';
import 'request_detail_screen.dart';

class ClientHomeScreen extends StatelessWidget {
  const ClientHomeScreen({super.key, required this.orders, required this.onSeeAll});
  final MyOrders orders;
  final VoidCallback onSeeAll;

  Future<void> _newRequest(BuildContext context) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewRequestScreen()));
    if (context.mounted) await orders.load(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final user = AppScope.of(context).session.user;
    return ListenableBuilder(
      listenable: orders,
      builder: (context, _) {
        final list = orders.orders;
        final active = list?.where((o) => o.status.isOpen).toList() ?? const <StrapOrder>[];
        final ready = active.where((o) => o.status == OrderStatus.listo).length;
        return RefreshIndicator(
          color: c.gold,
          onRefresh: () => orders.load(context),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverSafeArea(
                bottom: false,
                sliver: SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('JAPANIMPORT', style: AppText.brand(context, size: 12)),
                              const SizedBox(height: 8),
                              Text('Hola, ${user?.firstName ?? ''}', style: AppText.serif(context, size: 30)),
                              const SizedBox(height: 4),
                              Text('¿Qué correa buscas hoy?', style: TextStyle(color: c.muted, fontSize: 15)),
                            ],
                          ),
                        ),
                        const BrandLogo(height: 64),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                sliver: SliverToBoxAdapter(child: _RequestCard(onTap: () => _newRequest(context))),
              ),
              if (ready > 0)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: AppCard(
                      color: Color.alphaBlend(c.success.withValues(alpha: 0.14), c.card),
                      child: Row(
                        children: [
                          Icon(Icons.storefront_outlined, color: c.success),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              ready == 1 ? 'Tienes 1 correa lista para recoger en tienda.' : 'Tienes $ready correas listas para recoger en tienda.',
                              style: TextStyle(color: c.ink, fontWeight: FontWeight.w600, height: 1.35),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 28, 12, 10),
                sliver: SliverToBoxAdapter(
                  child: SectionLabel(
                    'Mis solicitudes',
                    trailing: list != null && list.isNotEmpty ? TextButton(onPressed: onSeeAll, child: const Text('Ver todas')) : null,
                  ),
                ),
              ),
              if (list == null && orders.loading)
                const SliverPadding(padding: EdgeInsets.symmetric(horizontal: 20), sliver: SliverToBoxAdapter(child: OrderListSkeleton(rows: 2)))
              else if (list == null && orders.error != null)
                SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.wifi_off,
                    title: 'No se pudo cargar',
                    message: orders.error.toString(),
                    action: OutlinedButton(onPressed: () => orders.load(context), child: const Text('Reintentar')),
                  ),
                )
              else if (active.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverToBoxAdapter(
                    child: AppCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(Icons.watch_outlined, size: 30, color: c.gold),
                          const SizedBox(height: 10),
                          Text('Sin solicitudes en curso', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(
                            'Cuando pidas una correa verás aquí en qué va.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  sliver: SliverList.separated(
                    itemCount: active.length > 3 ? 3 : active.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => RequestCard(order: active[i], onChanged: () => orders.load(context)),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        );
      },
    );
  }
}

/// Tarjeta principal: «Solicitar una correa».
class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: AppDepth.feature(context, radius: AppRadius.xl),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(gradient: AppGradients.gold(context), borderRadius: BorderRadius.circular(AppRadius.md)),
                  child: Icon(Icons.watch, color: c.onGold, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Solicitar una correa', style: AppText.serif(context, size: 22)),
                      const SizedBox(height: 2),
                      Text('Desde casa, sin ir a la tienda', style: TextStyle(color: c.muted, fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Dinos tu reloj y la correa que buscas. La tienda la consigue y te avisa por WhatsApp cuando esté lista.',
              style: TextStyle(color: c.ink.withValues(alpha: 0.86), height: 1.45),
            ),
            const SizedBox(height: 18),
            GoldButton(label: 'Solicitar ahora', icon: Icons.arrow_forward, trailingIcon: true, onPressed: onTap),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta de una solicitud con su seguimiento.
class RequestCard extends StatelessWidget {
  const RequestCard({super.key, required this.order, required this.onChanged});
  final StrapOrder order;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      onTap: () async {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => RequestDetailScreen(orderId: order.id, folio: order.folio)));
        onChanged();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Folio ${order.folio}',
                  style: AppText.mono(context, size: 13, color: c.gold),
                ),
              ),
              Text(Fmt.short(order.createdAt), style: AppText.label(context, size: 12)),
            ],
          ),
          const SizedBox(height: 8),
          Text(order.watchLabel, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            [order.strapMaterial, ?order.strapColor, order.lugLabel].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: c.muted, fontSize: 14),
          ),
          const SizedBox(height: 18),
          StatusTracker(status: order.status, compact: true),
        ],
      ),
    );
  }
}
