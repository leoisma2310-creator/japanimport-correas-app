import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:signature/signature.dart';

import 'package:japanimport_correas/ui/widgets/signature_box.dart';

/// Ancho y alto leídos del encabezado IHDR del PNG.
(int, int) _pngSize(Uint8List png) {
  final b = ByteData.sublistView(png);
  return (b.getUint32(16), b.getUint32(20));
}

void main() {
  testWidgets('la firma se exporta recortada al trazo y en alta resolución', (tester) async {
    final c = SignatureBox.newController();
    // Firma pequeña en una esquina de un lienzo grande: 60×20 px.
    c.points = [
      Point(const Offset(300, 150), PointType.tap, 1),
      Point(const Offset(330, 170), PointType.move, 1),
      Point(const Offset(360, 150), PointType.move, 1),
    ];
    final png = await tester.runAsync(() => SignatureBox.export(c));
    expect(png, isNotNull);
    final (w, h) = _pngSize(png!);
    // Se escala hasta ~1000 px de ancho y conserva la proporción del trazo,
    // en lugar de dejarla diminuta en medio de un lienzo blanco.
    expect(w, greaterThan(250));
    expect(h, lessThan(w));
    expect(w / h, closeTo((60 + 2.6 * 6) / (20 + 2.6 * 6), 0.1));
  });

  test('una firma vacía no exporta nada', () async {
    expect(await SignatureBox.export(SignatureController()), isNull);
  });
}
