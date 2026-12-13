import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/settings.dart';
import '../data/models.dart';

/// Envío al WhatsApp del cliente.
///
/// WhatsApp no permite adjuntar un archivo a un número concreto desde otra
/// app, así que hay dos caminos:
///  1. [openChat]: abre el chat del cliente con el mensaje y el enlace al PDF
///     ya escritos; el vendedor solo pulsa «Enviar». Es el principal.
///  2. [sharePdf]: abre la hoja de compartir del sistema con el PDF adjunto;
///     se elige WhatsApp y el contacto.
/// Para envío 100 % automático hace falta la API de WhatsApp Business (ver README).
class WhatsAppService {
  static String _digits(String phone) => phone.replaceAll(RegExp(r'\D'), '');

  static String confirmMessage(StrapOrder o, AppSettings s) {
    final link = s.receiptLink(o.publicToken, doc: 'confirm');
    final what = o.kind == OrderKind.reserva ? 'reserva' : 'pedido';
    final eta = o.estimatedDate != null ? '\nEntrega estimada: ${Fmt.day(o.estimatedDate)}.' : '';
    return 'Hola ${o.firstName}, gracias por tu $what en ${s.storeName}.\n'
        'Folio: ${o.folio}\n'
        'Correa: ${o.strapSummary} para ${o.watchLabel}.$eta\n\n'
        'Tu comprobante en PDF: $link';
  }

  static String readyMessage(StrapOrder o, AppSettings s) {
    final saldo = (o.balance ?? 0) > 0 ? ' Saldo pendiente: ${Fmt.money(o.balance, o.currency)}.' : '';
    return 'Hola ${o.firstName}, ¡tu correa ya está lista en ${s.storeName}! '
        'Folio ${o.folio}.$saldo Te esperamos para entregártela${s.storeAddress.isNotEmpty ? ' en ${s.storeAddress}' : ''}.';
  }

  static String deliveryMessage(StrapOrder o, AppSettings s) {
    final link = s.receiptLink(o.publicToken, doc: 'delivery');
    return 'Hola ${o.firstName}, gracias por recoger tu correa en ${s.storeName}.\n'
        'Folio: ${o.folio}\n\n'
        'Tu comprobante de entrega en PDF: $link';
  }

  /// Abre el chat del cliente. Devuelve false si no hay WhatsApp ni navegador.
  static Future<bool> openChat(String phone, String message) async {
    final uri = Uri.parse('https://wa.me/${_digits(phone)}?text=${Uri.encodeComponent(message)}');
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<void> sharePdf(Uint8List bytes, {required String filename, required String text}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'application/pdf', name: filename)],
        fileNameOverrides: [filename],
        text: text,
      ),
    );
  }
}
