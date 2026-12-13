import 'package:flutter_test/flutter_test.dart';

import 'package:japanimport_correas/data/models.dart';

void main() {
  test('el borrador calcula el saldo y serializa el teléfono y la fecha', () {
    final d = OrderDraft()
      ..clientRequestId = '7b0f6a52-3c1e-4f43-9a51-0c3b7f2a9e11'
      ..customerName = '  Ana López '
      ..customerPhone = '+525512345678'
      ..watchBrand = 'Seiko'
      ..strapMaterial = 'Piel'
      ..lugWidthMm = 20
      ..price = 1200
      ..deposit = 500
      ..estimatedDate = DateTime(2026, 12, 28)
      ..confirmSignerName = 'Ana López';
    expect(d.balance, 700);
    final j = d.toJson();
    expect(j['customerName'], 'Ana López');
    expect(j['estimatedDate'], '2026-12-28');
    expect(j['customerEmail'], isNull);
    expect(j['kind'], 'pedido');
  });

  test('estados: en_proceso se traduce al valor del servidor', () {
    expect(OrderStatus.parse('en_proceso'), OrderStatus.enProceso);
    expect(OrderStatus.enProceso.api, 'en_proceso');
    expect(OrderStatus.entregado.isOpen, isFalse);
  });

  test('formato de teléfono de México', () {
    expect(Fmt.phone('+525512345678'), '+52 55 1234 5678');
  });
}
