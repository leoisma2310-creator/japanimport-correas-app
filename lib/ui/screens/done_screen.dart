import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../services/order_flow.dart';
import '../../services/pdf_service.dart';
import '../../services/whatsapp_service.dart';
import '../widgets/common.dart';
import 'pdf_preview_screen.dart';

/// Pedido confirmado o entregado: enviar el PDF al cliente.
class DoneScreen extends StatelessWidget {
  const DoneScreen({super.key, required this.result});
  final FlowResult result;

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings.value;
    final o = result.detail.order;
    final delivery = result.kind == ReceiptKind.delivery;
    final message = delivery ? WhatsAppService.deliveryMessage(o, settings) : WhatsAppService.confirmMessage(o, settings);
    final filename = '${delivery ? 'entrega' : 'pedido'}-${o.folio}.pdf';

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: context.colors.greenSoft, shape: BoxShape.circle),
                  child: Icon(delivery ? Icons.handshake_outlined : Icons.check_rounded, color: context.colors.green, size: 34),
                ),
                const SizedBox(height: 18),
                Text(
                  delivery ? 'Entrega registrada' : (o.kind == OrderKind.reserva ? 'Reserva confirmada' : 'Pedido confirmado'),
                  style: AppText.label(context, color: context.colors.green, size: 15).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(o.folio, style: AppText.mono(context, size: 32, weight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('${o.customerName} · ${Fmt.phone(o.customerPhone)}', style: TextStyle(color: context.colors.muted, fontSize: 15)),
                const SizedBox(height: 24),
                const SectionLabel('Enviar el comprobante'),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () async {
                    final ok = await WhatsAppService.openChat(o.customerPhone, message);
                    if (!ok && context.mounted) showError(context, 'No se pudo abrir WhatsApp en este equipo.');
                  },
                  icon: const Icon(Icons.chat),
                  label: const Text('Enviar por WhatsApp'),
                ),
                const SizedBox(height: 6),
                Text(
                  'Se abre el chat del cliente con el mensaje y el enlace al PDF ya escritos. Solo pulsa enviar.',
                  style: TextStyle(color: context.colors.muted, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Builder(
                  builder: (button) => OutlinedButton.icon(
                    onPressed: () => WhatsAppService.sharePdf(result.pdf, filename: filename, text: message, anchor: button),
                    icon: const Icon(Icons.ios_share),
                    label: const Text('Compartir el archivo PDF'),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PdfPreviewScreen(bytes: result.pdf, filename: filename),
                    ),
                  ),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Ver o imprimir el PDF'),
                ),
                const SizedBox(height: 28),
                TextButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: const Text('Volver al inicio')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
