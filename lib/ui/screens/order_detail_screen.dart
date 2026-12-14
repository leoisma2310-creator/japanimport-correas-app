import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../services/order_flow.dart';
import '../../services/pdf_service.dart';
import '../../services/whatsapp_service.dart';
import '../../data/catalog.dart';
import '../widgets/brand.dart';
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
        persist: false,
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
            IconButton(tooltip: 'Completar datos', onPressed: _busy ? null : () => _editData(d), icon: const Icon(Icons.edit_note)),
          if (d != null && d.order.status.isOpen)
            PopupMenuButton<OrderStatus>(
              tooltip: 'Cambiar estado',
              enabled: !_busy,
              icon: const Icon(Icons.more_vert),
              onSelected: _setStatus,
              itemBuilder: (_) => [
                for (final s in [
                  OrderStatus.recibida,
                  OrderStatus.confirmado,
                  OrderStatus.enProceso,
                  OrderStatus.enCamino,
                  OrderStatus.listo,
                  OrderStatus.cancelado,
                ])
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
                child: LinearProgressIndicator(minHeight: 2, color: context.colors.gold),
              )
            : null,
      ),
      bottomNavigationBar: d != null && d.order.status.isOpen ? _deliverBar(d) : null,
      body: d == null
          ? Center(
              child: _error == null
                  ? CircularProgressIndicator(color: context.colors.gold)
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
          : RefreshIndicator(color: context.colors.gold, onRefresh: _load, child: _body(d)),
    );
  }

  Widget _deliverBar(OrderDetail d) => d.order.status == OrderStatus.recibida
      ? SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: context.colors.surface,
              border: Border(top: BorderSide(color: context.colors.line)),
            ),
            child: GoldButton(
              label: 'Completar datos y confirmar',
              icon: Icons.task_alt,
              onPressed: _busy ? null : () => _editData(d, confirm: true),
            ),
          ),
        )
      : SafeArea(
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
              if (o.isOnline) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: context.colors.goldSoft, borderRadius: BorderRadius.circular(99)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.wifi, size: 14, color: context.colors.gold),
                        const SizedBox(width: 6),
                        Text('Solicitud en línea del cliente', style: AppText.label(context, color: context.colors.gold, size: 12)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(o.customerName, style: AppText.serif(context, size: 26)),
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
            ('Ancho asas', o.lugWidthMm == null ? 'Por medir' : '${Fmt.mm(o.lugWidthMm!)} mm'),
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
        if (d.photoUrl != null) ...[
          const SizedBox(height: 24),
          const SectionLabel('Foto del cliente'),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => Dialog.fullscreen(
                backgroundColor: Colors.black,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: InteractiveViewer(child: Image.network(d.photoUrl!, fit: BoxFit.contain)),
                    ),
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topRight,
                        child: IconButton(
                          tooltip: 'Cerrar',
                          color: Colors.white,
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.network(
                  d.photoUrl!,
                  fit: BoxFit.cover,
                  semanticLabel: 'Foto del reloj enviada por el cliente',
                  errorBuilder: (_, _, _) => ColoredBox(
                    color: context.colors.mutedBg,
                    child: Icon(Icons.broken_image_outlined, color: context.colors.muted),
                  ),
                ),
              ),
            ),
          ),
        ],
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
                                color: i == 0 ? context.colors.gold : context.colors.card,
                                border: Border.all(color: i == 0 ? context.colors.gold : context.colors.control, width: 1.5),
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

  /// Siguiente estado manual del flujo (la entrega se registra con firma, aparte).
  static (OrderStatus, String, IconData)? _nextStatus(OrderStatus s) => switch (s) {
    OrderStatus.confirmado => (OrderStatus.enProceso, 'Marcar pedida al proveedor', Icons.inventory_outlined),
    OrderStatus.enProceso => (OrderStatus.enCamino, 'Marcar en camino', Icons.local_shipping_outlined),
    OrderStatus.enCamino => (OrderStatus.listo, 'Marcar lista para entrega', Icons.check_circle_outline),
    _ => null,
  };

  /// Avance del pedido: dónde está y cuál es el siguiente paso.
  Widget _tracker(StrapOrder o) {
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
              StatusTracker(status: o.status),
              if (o.status == OrderStatus.recibida) ...[
                const SizedBox(height: 14),
                Text(
                  'Revisa la solicitud, acuerda precio y fecha con el cliente por WhatsApp y confírmala.',
                  style: TextStyle(color: context.colors.muted, height: 1.4),
                ),
              ],
              if (next != null) ...[
                const SizedBox(height: AppSpace.md),
                OutlinedButton.icon(onPressed: _busy ? null : () => _setStatus(next.$1), icon: Icon(next.$3), label: Text(next.$2)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Hoja «Completar datos»: precio, anticipo, fecha y medida.
  /// Con [confirm] además pasa la solicitud a «Confirmado».
  Future<void> _editData(OrderDetail d, {bool confirm = false}) async {
    final patch = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditDataSheet(order: d.order, confirm: confirm),
    );
    if (patch == null || !mounted) return;
    final api = AppScope.of(context).api;
    setState(() => _busy = true);
    try {
      var updated = await api.updateOrder(widget.orderId, patch);
      if (confirm) updated = await api.setStatus(widget.orderId, OrderStatus.confirmado);
      if (!mounted) return;
      setState(() => _detail = updated);
      showInfo(context, confirm ? 'Solicitud confirmada' : 'Datos guardados');
      if (confirm) {
        final o = updated.order;
        final store = AppScope.of(context).settings.value.storeName;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('¿Avisar al cliente por WhatsApp?'),
            duration: const Duration(seconds: 8),
            persist: false,
            action: SnackBarAction(
              label: 'AVISAR',
              onPressed: () => WhatsAppService.openChat(
                o.customerPhone,
                'Hola ${o.firstName}, en $store confirmamos tu solicitud de correa (folio ${o.folio}).'
                '${o.price != null ? ' Precio: ${Fmt.money(o.price, o.currency)}.' : ''}'
                '${o.estimatedDate != null ? ' Entrega estimada: ${Fmt.day(o.estimatedDate)}.' : ''}'
                ' Te avisamos cuando esté lista.',
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
          decoration: BoxDecoration(color: context.colors.goldSoft, borderRadius: BorderRadius.circular(AppRadius.sm)),
          child: Icon(Icons.picture_as_pdf_outlined, color: context.colors.gold, size: 22),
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

class _EditDataSheet extends StatefulWidget {
  const _EditDataSheet({required this.order, required this.confirm});
  final StrapOrder order;
  final bool confirm;

  @override
  State<_EditDataSheet> createState() => _EditDataSheetState();
}

class _EditDataSheetState extends State<_EditDataSheet> {
  late final _price = TextEditingController(text: _num(widget.order.price));
  late final _deposit = TextEditingController(text: _num(widget.order.deposit));
  late double? _lug = widget.order.lugWidthMm;
  late DateTime? _date = widget.order.estimatedDate == null ? null : DateTime.tryParse(widget.order.estimatedDate!);
  bool _showErrors = false;

  static String _num(double? v) => v == null ? '' : (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2));

  @override
  void dispose() {
    _price.dispose();
    _deposit.dispose();
    super.dispose();
  }

  double? _parse(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '').trim());

  String? get _priceError {
    if (_price.text.trim().isEmpty) return widget.confirm ? 'Escribe el precio para confirmar' : null;
    final v = _parse(_price);
    return v == null || v < 0 ? 'Precio no válido' : null;
  }

  String? get _depositError {
    if (_deposit.text.trim().isEmpty) return null;
    final v = _parse(_deposit);
    if (v == null || v < 0) return 'Anticipo no válido';
    final p = _parse(_price);
    if (p != null && v > p) return 'El anticipo no puede ser mayor al precio';
    return null;
  }

  void _save() {
    if (_priceError != null || _depositError != null) {
      HapticFeedback.mediumImpact();
      setState(() => _showErrors = true);
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'price': _parse(_price),
      'deposit': _parse(_deposit),
      'estimatedDate': _date == null ? null : DateFormat('yyyy-MM-dd').format(_date!),
      'lugWidthMm': _lug,
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.confirm ? 'Confirmar solicitud' : 'Completar datos', style: AppText.serif(context, size: 24)),
            const SizedBox(height: 4),
            Text('Folio ${widget.order.folio} · ${widget.order.watchLabel}', style: TextStyle(color: c.muted)),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                    onChanged: (_) => _showErrors ? setState(() {}) : null,
                    decoration: InputDecoration(
                      labelText: 'Precio',
                      prefixText: r'$ ',
                      suffixText: 'MXN',
                      errorText: _showErrors ? _priceError : null,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _deposit,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                    onChanged: (_) => _showErrors ? setState(() {}) : null,
                    decoration: InputDecoration(labelText: 'Anticipo', prefixText: r'$ ', errorText: _showErrors ? _depositError : null),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.field),
            InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date ?? now.add(const Duration(days: 7)),
                  firstDate: DateTime(now.year, now.month, now.day),
                  lastDate: now.add(const Duration(days: 365)),
                );
                if (picked != null) setState(() => _date = picked);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Entrega estimada',
                  prefixIcon: const Icon(Icons.event_outlined),
                  suffixIcon: _date == null
                      ? null
                      : IconButton(tooltip: 'Quitar fecha', icon: const Icon(Icons.close), onPressed: () => setState(() => _date = null)),
                ),
                child: Text(
                  _date == null ? 'Sin fecha' : Fmt.date(_date),
                  style: TextStyle(color: _date == null ? c.hint : c.ink, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.field),
            Text('Ancho entre asas', style: AppText.label(context)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in Catalog.lugWidths)
                  ChoiceChip(label: Text('${Fmt.mm(w)} mm'), selected: _lug == w, onSelected: (_) => setState(() => _lug = w)),
                ChoiceChip(label: const Text('Por medir'), selected: _lug == null, onSelected: (_) => setState(() => _lug = null)),
              ],
            ),
            const SizedBox(height: 22),
            GoldButton(label: widget.confirm ? 'Guardar y confirmar' : 'Guardar', icon: Icons.check, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
