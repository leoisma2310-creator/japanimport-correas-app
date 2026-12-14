import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../data/models.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';

/// Lo que ve el cliente de una solicitud: avance, datos, importe y comprobantes.
class RequestDetailScreen extends StatefulWidget {
  const RequestDetailScreen({super.key, required this.orderId, required this.folio});
  final String orderId;
  final String folio;

  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends State<RequestDetailScreen> {
  OrderDetail? _d;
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
      final d = await AppScope.of(context).api.myOrder(widget.orderId);
      if (mounted) setState(() { _d = d; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Folio ${widget.folio}')),
      body: _d == null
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
          : RefreshIndicator(color: context.colors.gold, onRefresh: _load, child: _body(context, _d!)),
    );
  }

  Widget _body(BuildContext context, OrderDetail d) {
    final c = context.colors;
    final o = d.order;
    final settings = AppScope.of(context).settings.value;
    final wa = settings.storeWhatsApp;
    final hasPdf = o.hasConfirmPdf || o.hasDeliveryPdf;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        DecoratedBox(
          decoration: AppDepth.feature(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(o.watchLabel, style: AppText.serif(context, size: 24))),
                    StatusPill(o.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Solicitada el ${Fmt.date(o.createdAt)}', style: TextStyle(color: c.muted)),
                const SizedBox(height: 22),
                StatusTracker(status: o.status),
                const SizedBox(height: 16),
                Text(_explain(o), style: TextStyle(color: c.ink.withValues(alpha: 0.88), height: 1.45)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const SectionLabel('Tu correa'),
        const SizedBox(height: 10),
        SpecTable([
          ('Tipo', o.strapMaterial),
          ('Medida', o.lugWidthMm == null ? 'La medimos en tienda' : '${Fmt.mm(o.lugWidthMm!)} mm'),
          if (o.strapColor != null) ('Color', o.strapColor!),
          if (o.strapLength != null) ('Largo', o.strapLength!),
          if (o.claspType != null) ('Cierre', o.claspType!),
          ('Origen', o.origin == OrderOrigin.enLinea ? 'Cliente · En línea' : 'En tienda'),
        ]),
        if (d.photoUrl != null) ...[
          const SizedBox(height: 24),
          const SectionLabel('Foto que enviaste'),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.network(
                d.photoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(color: c.mutedBg, child: Icon(Icons.broken_image_outlined, color: c.muted)),
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        const SectionLabel('Precio y entrega'),
        const SizedBox(height: 10),
        if (o.price == null)
          AppCard(
            child: Row(
              children: [
                Icon(Icons.schedule, color: c.gold),
                const SizedBox(width: 12),
                Expanded(child: Text('La tienda te confirmará el precio y la fecha por WhatsApp.', style: TextStyle(color: c.ink, height: 1.4))),
              ],
            ),
          )
        else
          SpecTable([
            ('Precio', Fmt.money(o.price)),
            if (o.deposit != null) ('Anticipo', Fmt.money(o.deposit)),
            ('Saldo', Fmt.money(o.balance)),
            if (o.estimatedDate != null) ('Entrega estimada', Fmt.day(o.estimatedDate)),
          ], monoKeys: const {'Precio', 'Anticipo', 'Saldo'}),
        if (hasPdf) ...[
          const SizedBox(height: 24),
          const SectionLabel('Comprobantes'),
          const SizedBox(height: 10),
          MenuCard(
            children: [
              if (o.hasConfirmPdf)
                MenuRow(
                  icon: Icons.picture_as_pdf_outlined,
                  title: 'Comprobante del pedido',
                  onTap: () => launchUrl(Uri.parse(settings.receiptLink(o.publicToken, doc: 'confirm')), mode: LaunchMode.externalApplication),
                ),
              if (o.hasDeliveryPdf)
                MenuRow(
                  icon: Icons.verified_outlined,
                  title: 'Comprobante de entrega',
                  onTap: () => launchUrl(Uri.parse(settings.receiptLink(o.publicToken, doc: 'delivery')), mode: LaunchMode.externalApplication),
                ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        const SectionLabel('Historial'),
        const SizedBox(height: 10),
        AppCard(
          child: Column(
            children: [
              for (var i = d.events.length - 1; i >= 0; i--)
                Padding(
                  padding: EdgeInsets.only(bottom: i == 0 ? 0 : 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 5),
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: i == d.events.length - 1 ? c.gold : c.lineStrong),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.events[i].event, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(Fmt.dateTime(d.events[i].createdAt), style: TextStyle(color: c.muted, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (wa.isNotEmpty) ...[
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () {
              final text = Uri.encodeComponent('Hola, tengo una pregunta sobre mi solicitud de correa ${o.folio}.');
              launchUrl(Uri.parse('https://wa.me/$wa?text=$text'), mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.chat_outlined),
            label: const Text('Preguntar a la tienda'),
          ),
        ],
      ],
    );
  }

  String _explain(StrapOrder o) => switch (o.status) {
    OrderStatus.recibida => 'La tienda está revisando tu solicitud. Te escribiremos por WhatsApp para confirmar precio y fecha.',
    OrderStatus.confirmado => 'Tu solicitud está confirmada. En breve la pediremos al proveedor.',
    OrderStatus.enProceso => 'Ya pedimos tu correa al proveedor.',
    OrderStatus.enCamino => 'Tu correa viene en camino a la tienda.',
    OrderStatus.listo => '¡Tu correa está lista! Pasa a la tienda a recogerla; la colocamos en tu reloj.',
    OrderStatus.entregado => 'Entregada${o.receivedAt != null ? ' el ${Fmt.date(o.receivedAt)}' : ''}. ¡Gracias por tu compra!',
    OrderStatus.cancelado => 'Esta solicitud se canceló. Si tienes dudas, escríbenos.',
  };
}
