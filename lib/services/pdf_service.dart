import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../app/settings.dart';
import '../data/models.dart';

enum ReceiptKind { confirm, delivery }

/// Genera el comprobante en PDF (tamaño carta) con el estilo de la ficha
/// de referencia: folio como titular, tablas de filetes y las dos firmas.
class PdfService {
  static const _green = PdfColor.fromInt(0xFF1F4D3A);
  static const _ink = PdfColor.fromInt(0xFF161A17);
  static const _muted = PdfColor.fromInt(0xFF5F655F);
  static const _line = PdfColor.fromInt(0xFFD6D6CD);
  static const _paper = PdfColor.fromInt(0xFFF6F6F2);

  static _Fonts? _fonts;

  /// Tipos con acentos (Archivo / IBM Plex Mono). Se descargan una vez de
  /// Google Fonts y quedan en caché; sin internet se usa Helvetica.
  static Future<_Fonts> _loadFonts() async {
    if (_fonts != null) return _fonts!;
    try {
      _fonts = _Fonts(
        base: await PdfGoogleFonts.archivoRegular(),
        bold: await PdfGoogleFonts.archivoBold(),
        narrow: await PdfGoogleFonts.archivoNarrowBold(),
        mono: await PdfGoogleFonts.iBMPlexMonoMedium(),
      );
    } catch (_) {
      _fonts = _Fonts(base: pw.Font.helvetica(), bold: pw.Font.helveticaBold(), narrow: pw.Font.helveticaBold(), mono: pw.Font.courier());
    }
    return _fonts!;
  }

  static Future<Uint8List> build({
    required ReceiptKind kind,
    required StrapOrder order,
    required AppSettings store,
    Uint8List? confirmSignature,
    Uint8List? receivedSignature,
    String? receivedSignerName,
    DateTime? receivedAt,
  }) async {
    final f = await _loadFonts();
    final doc = pw.Document(
      title: '${kind == ReceiptKind.confirm ? 'Comprobante de pedido' : 'Comprobante de entrega'} ${order.folio}',
      author: store.storeName,
      creator: '${store.storeName} · Pedidos de correas',
    );
    final theme = pw.ThemeData.withFont(base: f.base, bold: f.bold);
    final link = store.receiptLink(order.publicToken, doc: kind == ReceiptKind.confirm ? 'confirm' : 'delivery');

    pw.TextStyle label([PdfColor color = _muted]) => pw.TextStyle(font: f.narrow, fontSize: 7.5, letterSpacing: 1.1, color: color);
    pw.TextStyle mono(double size) => pw.TextStyle(font: f.mono, fontSize: size, color: _ink);

    pw.Widget section(String title, List<(String, String)> rows, {bool monoValues = false}) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text(title.toUpperCase(), style: label()),
        pw.SizedBox(height: 4),
        pw.Container(height: 0.9, color: _ink),
        ...rows.map(
          (r) => pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 4.2),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.6)),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: 108,
                  child: pw.Text(r.$1, style: const pw.TextStyle(fontSize: 8.5, color: _muted)),
                ),
                pw.Expanded(
                  child: pw.Text(r.$2, style: monoValues ? mono(8.8) : const pw.TextStyle(fontSize: 9, color: _ink)),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    pw.Widget signatureBox(String title, Uint8List? png, String? name, DateTime? at, {String empty = 'Pendiente'}) => pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _line, width: 0.8),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            height: 78,
            padding: const pw.EdgeInsets.all(6),
            alignment: pw.Alignment.center,
            child: png != null
                ? pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.contain)
                : pw.Text(empty, style: const pw.TextStyle(fontSize: 8, color: _muted)),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.fromLTRB(8, 5, 8, 6),
            decoration: const pw.BoxDecoration(
              color: _paper,
              border: pw.Border(top: pw.BorderSide(color: _line, width: 0.6)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(title.toUpperCase(), style: label()),
                pw.SizedBox(height: 2),
                pw.Text(name ?? '—', style: pw.TextStyle(font: f.bold, fontSize: 9)),
                pw.Text(at != null ? Fmt.dateTime(at) : '—', style: const pw.TextStyle(fontSize: 7.5, color: _muted)),
              ],
            ),
          ),
        ],
      ),
    );

    final strapRows = <(String, String)>[
      ('Material', order.strapMaterial),
      ('Ancho entre asas', order.lugWidthMm == null ? 'Por medir' : '${Fmt.mm(order.lugWidthMm!)} mm'),
      if (order.buckleWidthMm != null) ('Ancho en hebilla', '${Fmt.mm(order.buckleWidthMm!)} mm'),
      if (order.strapLength != null) ('Largo', order.strapLength!),
      if (order.strapColor != null) ('Color', order.strapColor!),
      if (order.stitchingColor != null) ('Costura', order.stitchingColor!),
      if (order.claspType != null) ('Cierre', order.claspType!),
      if (order.hardwareFinish != null) ('Herrajes', order.hardwareFinish!),
      ('Liberación rápida', order.quickRelease ? 'Sí' : 'No'),
      ('Cantidad', '${order.quantity}'),
      if (order.notes != null) ('Notas', order.notes!),
    ];

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        theme: theme,
        margin: const pw.EdgeInsets.fromLTRB(42, 38, 42, 36),
        header: (ctx) => ctx.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 10),
                child: pw.Text('${store.storeName} · ${order.folio}', style: label()),
              ),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Generado ${Fmt.dateTime(DateTime.now())}', style: const pw.TextStyle(fontSize: 7, color: _muted)),
            pw.Text('Página ${ctx.pageNumber} de ${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 7, color: _muted)),
          ],
        ),
        build: (ctx) => [
          // Encabezado: tienda a la izquierda, folio como titular a la derecha.
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      store.storeName.toUpperCase(),
                      style: pw.TextStyle(font: f.narrow, fontSize: 16, letterSpacing: 2, color: _green),
                    ),
                    if (store.storeAddress.isNotEmpty) pw.Text(store.storeAddress, style: const pw.TextStyle(fontSize: 8, color: _muted)),
                    if (store.storePhone.isNotEmpty || store.storeEmail.isNotEmpty)
                      pw.Text(
                        [store.storePhone, store.storeEmail].where((s) => s.isNotEmpty).join(' · '),
                        style: const pw.TextStyle(fontSize: 8, color: _muted),
                      ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    (kind == ReceiptKind.confirm
                            ? (order.kind == OrderKind.reserva ? 'Comprobante de reserva' : 'Comprobante de pedido')
                            : 'Comprobante de entrega')
                        .toUpperCase(),
                    style: label(_green),
                  ),
                  pw.Text(
                    order.folio,
                    style: pw.TextStyle(font: f.mono, fontSize: 24, color: _ink),
                  ),
                  pw.Text(Fmt.date(order.createdAt), style: const pw.TextStyle(fontSize: 8.5, color: _muted)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(height: 2, color: _ink),
          pw.SizedBox(height: 16),

          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: section('Cliente', [
                  ('Nombre', order.customerName),
                  ('WhatsApp', Fmt.phone(order.customerPhone)),
                  if (order.customerEmail != null) ('Correo', order.customerEmail!),
                ]),
              ),
              pw.SizedBox(width: 20),
              pw.Expanded(
                child: section('Reloj', [
                  ('Marca', order.watchBrand),
                  ('Modelo', order.watchModel ?? '—'),
                  ('Referencia / serie', order.watchReference ?? '—'),
                ]),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          section('Especificaciones de la correa', strapRows),
          pw.SizedBox(height: 16),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: section('Importe', [
                  ('Tipo', order.kind == OrderKind.reserva ? 'Reserva (en tienda)' : 'Pedido a proveedor'),
                  ('Precio', Fmt.money(order.price, order.currency)),
                  ('Anticipo', Fmt.money(order.deposit, order.currency)),
                  ('Saldo', kind == ReceiptKind.delivery ? 'Liquidado al entregar' : Fmt.money(order.balance, order.currency)),
                  ('Entrega estimada', Fmt.day(order.estimatedDate)),
                ]),
              ),
              pw.SizedBox(width: 20),
              pw.Container(
                width: 150,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: _paper,
                  border: pw.Border.all(color: _line, width: 0.6),
                ),
                child: pw.Column(
                  children: [
                    pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: link, width: 88, height: 88, color: _ink),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'Consulta este comprobante en línea',
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 7.5, color: _muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('CONDICIONES', style: label()),
          pw.SizedBox(height: 4),
          pw.Text(store.terms, style: const pw.TextStyle(fontSize: 7.6, color: _muted, lineSpacing: 1.6)),
          pw.SizedBox(height: 18),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: signatureBox(
                  'Firma de conformidad del pedido',
                  confirmSignature,
                  order.confirmSignerName,
                  order.confirmSignedAt ?? order.createdAt,
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: signatureBox(
                  'Firma de recibido',
                  receivedSignature,
                  receivedSignerName ?? order.receivedSignerName,
                  receivedAt ?? order.receivedAt,
                  empty: 'Se firma al entregar la correa',
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return doc.save();
  }
}

class _Fonts {
  _Fonts({required this.base, required this.bold, required this.narrow, required this.mono});
  final pw.Font base;
  final pw.Font bold;
  final pw.Font narrow;
  final pw.Font mono;
}
