import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../services/order_flow.dart';
import '../../services/pdf_service.dart';
import '../../services/whatsapp_service.dart';
import '../widgets/common.dart';
import 'delivery_screen.dart';
import 'pdf_preview_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  OrderDetail? _detail;
  Object? _error;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_detail == null && _error == null) _load();
  }

  Future<void> _load() async {
    try {
      final d = await AppScope.of(context).api.getOrder(widget.orderId);
      if (mounted) {
        setState(() {
          _detail = d;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _setStatus(OrderStatus s) async {
    if (s == OrderStatus.cancelado) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('¿Cancelar este pedido?'),
          content: const Text('El pedido quedará cancelado y ya no se podrá entregar desde la app.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Sí, cancelar', style: TextStyle(color: context.colors.error)),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final d = await AppScope.of(context).api.setStatus(widget.orderId, s);
      if (!mounted) return;
      setState(() => _detail = d);
      showInfo(context, 'Estado: ${s.label}');
      if (s == OrderStatus.listo) _offerReadyMessage(d.order);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _offerReadyMessage(StrapOrder o) {
    final settings = AppScope.of(context).settings.value;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('¿Avisar al cliente que ya está lista?'),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: 'WHATSAPP',

          onPressed: () => WhatsAppService.openChat(o.customerPhone, WhatsAppService.readyMessage(o, settings)),
        ),
      ),
    );
  }

  Future<void> _pdf(ReceiptKind kind, {required bool share, BuildContext? anchor}) async {
    final d = _detail!;
    final scope = AppScope.of(context);
    setState(() => _busy = true);
    try {
      final bytes = await OrderFlow(scope.api, scope.settings.value).storedPdf(d, kind);
      if (!mounted) return;
      final filename = '${kind == ReceiptKind.delivery ? 'entrega' : 'pedido'}-${d.order.folio}.pdf';
      if (share) {
        final msg = kind == ReceiptKind.delivery
            ? WhatsAppService.deliveryMessage(d.order, scope.settings.value)
            : WhatsAppService.confirmMessage(d.order, scope.settings.value);
        await WhatsAppService.sharePdf(bytes, filename: filename, text: msg, anchor: anchor ?? context);
      } else {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PdfPreviewScreen(bytes: bytes, filename: filename),
          ),
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    return Scaffold(
      appBar: AppBar(
        title: Text(d?.order.folio ?? 'Pedido', style: AppText.mono(context, size: 19, weight: FontWeight.w800)),
        actions: [
          if (d != null && d.order.status.isOpen)
            PopupMenuButton<OrderStatus>(
              tooltip: 'Cambiar estado',
              enabled: !_busy,
              icon: const Icon(Icons.more_vert),
              onSelected: _setStatus,
              itemBuilder: (_) => [
                for (final s in [OrderStatus.confirmado, OrderStatus.enProceso, OrderStatus.listo, OrderStatus.cancelado])
                  if (s != d.order.status)
                    PopupMenuItem(
                      value: s,
                      child: Text(
                        s == OrderStatus.cancelado ? 'Cancelar pedido' : 'Marcar: ${s.label}',
                        style: TextStyle(color: s == OrderStatus.cancelado ? context.colors.error : null),
                      ),
                    ),
              ],
            ),
        ],
        bottom: _busy
            ? PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2, color: context.colors.green),
              )
            : null,
      ),
      bottomNavigationBar: d != null && d.order.status.isOpen ? _deliverBar(d) : null,
      body: d == null
          ? Center(
              child: _error == null
                  ? CircularProgressIndicator(color: context.colors.green)
                  : EmptyState(
                      icon: Icons.wifi_off,
                      title: 'No se pudo abrir el pedido',
                      message: _error.toString(),
                      action: OutlinedButton(
                        onPressed: () {
                          setState(() => _error = null);
                          _load();
                        },
                        child: const Text('Reintentar'),
                      ),
                    ),
            )
          : RefreshIndicator(color: context.colors.green, onRefresh: _load, child: _body(d)),
    );
  }

  Widget _deliverBar(OrderDetail d) => SafeArea(
    child: Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.line)),
      ),
      child: FilledButton.icon(
        onPressed: _busy
            ? null
            : () async {
                final updated = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => DeliveryScreen(detail: d)));
                if (updated == true && mounted) _load();
              },
        icon: const Icon(Icons.draw_outlined),
        label: const Text('Registrar entrega con firma'),
      ),
    ),
  );

  Widget _body(OrderDetail d) {
    final o = d.order;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  StatusPill(o.status),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      '${o.kind.label} · ${Fmt.short(o.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context.colors.muted, fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(o.customerName, style: AppText.display(context, size: 26)),
              const SizedBox(height: AppSpace.xs),
              Text(
                Fmt.phone(o.customerPhone),
                style: AppText.mono(context, size: 15, weight: FontWeight.w500, color: context.colors.muted),
              ),
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => WhatsAppService.openChat(
                        o.customerPhone,
                        'Hola ${o.firstName}, te escribimos de ${AppScope.of(context).settings.value.storeName} sobre tu correa (folio ${o.folio}).',
                      ),
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('WhatsApp'),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md - 4),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => launchUrl(Uri(scheme: 'tel', path: o.customerPhone)),
                      icon: const Icon(Icons.call_outlined),
                      label: const Text('Llamar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        _tracker(o),
        const SizedBox(height: AppSpace.lg),
        const SectionLabel('Reloj'),
        const SizedBox(height: 10),
        SpecTable(
          [('Marca', o.watchBrand), ('Modelo', o.watchModel ?? '—'), ('Referencia', o.watchReference ?? '—')],
          monoKeys: const {'Referencia'},
        ),
        const SizedBox(height: 24),
        const SectionLabel('Correa'),
        const SizedBox(height: 10),
        SpecTable(
          [
            ('Material', o.strapMaterial),
            ('Ancho asas', '${Fmt.mm(o.lugWidthMm)} mm'),
            if (o.buckleWidthMm != null) ('Ancho hebilla', '${Fmt.mm(o.buckleWidthMm!)} mm'),
            if (o.strapLength != null) ('Largo', o.strapLength!),
            if (o.strapColor != null) ('Color', o.strapColor!),
            if (o.stitchingColor != null) ('Costura', o.stitchingColor!),
            if (o.claspType != null) ('Cierre', o.claspType!),
            if (o.hardwareFinish != null) ('Herrajes', o.hardwareFinish!),
            ('Liberación rápida', o.quickRelease ? 'Sí' : 'No'),
            ('Cantidad', '${o.quantity}'),
            if (o.notes != null) ('Notas', o.notes!),
          ],
          monoKeys: const {'Ancho asas', 'Ancho hebilla', 'Cantidad'},
        ),
        const SizedBox(height: 24),
        const SectionLabel('Importe'),
        const SizedBox(height: 10),
        SpecTable(
          [
            ('Precio', Fmt.money(o.price, o.currency)),
            ('Anticipo', Fmt.money(o.deposit, o.currency)),
            ('Saldo', Fmt.money(o.balance, o.currency)),
            ('Entrega estimada', Fmt.day(o.estimatedDate)),
          ],
          monoKeys: const {'Precio', 'Anticipo', 'Saldo'},
        ),
        const SizedBox(height: 24),
        const SectionLabel('Firmas'),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _sig('Confirmación', d.confirmSignatureUrl, o.confirmSignerName, o.confirmSignedAt)),
            const SizedBox(width: 12),
            Expanded(child: _sig('Recibido', d.receivedSignatureUrl, o.receivedSignerName, o.receivedAt, empty: 'Pendiente')),
          ],
        ),
        const SizedBox(height: 24),
        const SectionLabel('Comprobantes PDF'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
          child: Column(
            children: [
              _pdfRow('Pedido', o.hasConfirmPdf, ReceiptKind.confirm, last: !o.hasDeliveryPdf),
              if (o.hasDeliveryPdf) _pdfRow('Entrega', true, ReceiptKind.delivery, last: true),
            ],
          ),
        ),
        if (o.hasConfirmPdf) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              final s = AppScope.of(context).settings.value;
              final msg = o.hasDeliveryPdf ? WhatsAppService.deliveryMessage(o, s) : WhatsAppService.confirmMessage(o, s);
              WhatsAppService.openChat(o.customerPhone, msg);
            },
            icon: const Icon(Icons.chat),
            label: const Text('Reenviar comprobante por WhatsApp'),
          ),
        ],
        const SizedBox(height: 28),
        const SectionLabel('Historial'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Column(
            children: [
              for (var i = 0; i < d.events.length; i++)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Línea de tiempo: punto y trazo hacia el siguiente evento.
                      SizedBox(
                        width: 20,
                        child: Column(
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == 0 ? context.colors.green : context.colors.card,
                                border: Border.all(color: i == 0 ? context.colors.green : context.colors.control, width: 1.5),
                              ),
                            ),
                            if (i < d.events.length - 1) Expanded(child: Container(width: 1.5, color: context.colors.line)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${d.events[i].event}${d.events[i].actor != null ? ' · ${d.events[i].actor}' : ''}',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                Fmt.dateTime(d.events[i].createdAt),
                                style: AppText.mono(context, size: 12, weight: FontWeight.w500, color: context.colors.muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static const _flow = [OrderStatus.confirmado, OrderStatus.enProceso, OrderStatus.listo, OrderStatus.entregado];
  static const _flowShort = ['Confirmado', 'En proceso', 'Lista', 'Entregada'];

  /// Siguiente estado manual del flujo (la entrega se registra con firma, aparte).
  OrderStatus? _nextStatus(OrderStatus s) => switch (s) {
    OrderStatus.confirmado => OrderStatus.enProceso,
    OrderStatus.enProceso => OrderStatus.listo,
    _ => null,
  };

  /// Avance del pedido: dónde está y cuál es el siguiente paso.
  Widget _tracker(StrapOrder o) {
    if (o.status == OrderStatus.cancelado) {
      return Container(
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(color: context.colors.mutedBg, borderRadius: BorderRadius.circular(AppRadius.lg)),
        child: Row(
          children: [
            Icon(Icons.block, color: context.colors.muted),
            SizedBox(width: 12),
            Expanded(child: Text('Pedido cancelado. Ya no se puede entregar desde la app.', style: TextStyle(fontSize: 15))),
          ],
        ),
      );
    }
    final current = _flow.indexOf(o.status);
    final next = _nextStatus(o.status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Avance'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: 'Avance: paso ${current + 1} de ${_flow.length}, ${o.status.label}',
                excludeSemantics: true,
                child: Row(
                  children: [
                    for (var i = 0; i < _flow.length; i++)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AnimatedContainer(
                                  duration: AppMotion.slow(context),
                                  width: 26,
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: i <= current ? context.colors.green : context.colors.card,
                                    border: Border.all(color: i <= current ? context.colors.green : context.colors.control, width: 1.5),
                                  ),
                                  child: i < current || (i == current && o.status == OrderStatus.entregado)
                                      ? Icon(Icons.check, size: 14, color: context.colors.onGreen)
                                      : (i == current
                                            ? Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(color: context.colors.onGreen, shape: BoxShape.circle),
                                              )
                                            : null),
                                ),
                                if (i < _flow.length - 1)
                                  Expanded(
                                    child: Container(
                                      height: 3,
                                      margin: const EdgeInsets.symmetric(horizontal: 4),
                                      decoration: BoxDecoration(
                                        color: i < current ? context.colors.green : context.colors.line,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _flowShort[i],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: i == current ? FontWeight.w700 : FontWeight.w400,
                                color: i <= current ? context.colors.ink : context.colors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (next != null) ...[
                const SizedBox(height: AppSpace.md),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _setStatus(next),
                  icon: Icon(next == OrderStatus.listo ? Icons.inventory_outlined : Icons.construction_outlined),
                  label: Text(next == OrderStatus.listo ? 'Marcar lista para entrega' : 'Marcar en proceso'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _sig(String title, String? url, String? name, DateTime? at, {String empty = 'Sin firma'}) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      border: Border.all(color: context.colors.line),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      color: PaperColors.paper,
      boxShadow: AppDepth.soft(context),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 96,
          child: url == null
              ? Center(
                  child: Text(empty, style: const TextStyle(color: PaperColors.hint, fontSize: 15)),
                )
              : Padding(
                  padding: const EdgeInsets.all(8),
                  child: Semantics(
                    image: true,
                    label: 'Firma de ${name ?? title}',
                    child: Image.network(
                      url,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, color: PaperColors.hint),
                    ),
                  ),
                ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: BoxDecoration(
            color: context.colors.surface,
            border: Border(top: BorderSide(color: context.colors.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.label(context, size: 12)),
              Text(
                name ?? '—',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(Fmt.dateTime(at), style: TextStyle(color: context.colors.muted, fontSize: 12)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _pdfRow(String label, bool available, ReceiptKind kind, {bool last = false}) => Container(
    padding: const EdgeInsets.symmetric(vertical: 6),
    decoration: last
        ? null
        : BoxDecoration(
            border: Border(bottom: BorderSide(color: context.colors.line)),
          ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: context.colors.greenSoft, borderRadius: BorderRadius.circular(AppRadius.sm)),
          child: Icon(Icons.picture_as_pdf_outlined, color: context.colors.green, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Comprobante de ${label.toLowerCase()}', style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(available ? 'PDF listo' : 'Aún no generado', style: TextStyle(color: context.colors.muted, fontSize: 13)),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Ver',
          onPressed: available && !_busy ? () => _pdf(kind, share: false) : null,
          icon: const Icon(Icons.visibility_outlined),
        ),
        Builder(
          builder: (button) => IconButton(
            tooltip: 'Compartir',
            onPressed: available && !_busy ? () => _pdf(kind, share: true, anchor: button) : null,
            icon: const Icon(Icons.ios_share),
          ),
        ),
      ],
    ),
  );
}
