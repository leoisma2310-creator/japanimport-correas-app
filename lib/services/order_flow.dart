import 'dart:typed_data';

import '../app/settings.dart';
import '../data/api_client.dart';
import '../data/models.dart';
import 'pdf_service.dart';

typedef StepCallback = void Function(String step);

class FlowResult {
  FlowResult(this.detail, this.pdf, this.kind);
  final OrderDetail detail;
  final Uint8List pdf;
  final ReceiptKind kind;
}

/// Orquesta los pasos con el servidor para que las pantallas solo llamen a
/// una función. Si algo falla a medias, se puede reintentar: el pedido se
/// identifica por clientRequestId y no se duplica.
class OrderFlow {
  OrderFlow(this.api, this.settings);
  final ApiClient api;
  final AppSettings settings;

  /// Nueva correa: guarda el pedido, sube la firma, genera y sube el PDF.
  Future<FlowResult> confirm(OrderDraft draft, Uint8List signaturePng, {required StepCallback onStep}) async {
    onStep('Guardando el pedido en la nube…');
    final order = await api.createOrder(draft);

    onStep('Guardando la firma…');
    await api.uploadFile(order.id, OrderFileKind.confirmSignature, signaturePng);

    onStep('Generando el PDF…');
    final pdf = await PdfService.build(
      kind: ReceiptKind.confirm,
      order: order,
      store: settings,
      confirmSignature: signaturePng,
    );

    onStep('Subiendo el comprobante…');
    final detail = await api.uploadFile(order.id, OrderFileKind.confirmPdf, pdf);
    return FlowResult(detail, pdf, ReceiptKind.confirm);
  }

  /// Entrega: firma de recibido (cierra el pedido) y PDF con las dos firmas.
  Future<FlowResult> deliver(OrderDetail current, String signerName, Uint8List signaturePng, {required StepCallback onStep}) async {
    Uint8List? confirmSig;
    if (current.confirmSignatureUrl != null) {
      onStep('Recuperando la firma del pedido…');
      try {
        confirmSig = await api.download(current.confirmSignatureUrl!);
      } catch (_) {
        confirmSig = null; // el PDF sale igual, sin la primera firma
      }
    }

    onStep('Registrando la entrega…');
    final afterSig = await api.uploadFile(current.order.id, OrderFileKind.receivedSignature, signaturePng, signerName: signerName);

    onStep('Generando el PDF de entrega…');
    final pdf = await PdfService.build(
      kind: ReceiptKind.delivery,
      order: afterSig.order,
      store: settings,
      confirmSignature: confirmSig,
      receivedSignature: signaturePng,
    );

    onStep('Subiendo el comprobante…');
    final detail = await api.uploadFile(current.order.id, OrderFileKind.deliveryPdf, pdf);
    return FlowResult(detail, pdf, ReceiptKind.delivery);
  }

  /// PDF ya guardado en la nube (para reenviarlo desde el detalle).
  Future<Uint8List> storedPdf(OrderDetail d, ReceiptKind kind) async {
    final url = kind == ReceiptKind.delivery ? d.deliveryPdfUrl : d.confirmPdfUrl;
    if (url == null) throw ApiException('Este comprobante todavía no existe.');
    return api.download(url);
  }
}
