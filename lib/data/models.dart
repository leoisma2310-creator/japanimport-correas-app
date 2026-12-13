import 'package:intl/intl.dart';

enum OrderKind {
  reserva('Reserva', 'La correa está en tienda y se aparta'),
  pedido('Pedido', 'Se solicita al proveedor');

  const OrderKind(this.label, this.description);
  final String label;
  final String description;

  static OrderKind parse(String v) => OrderKind.values.firstWhere((e) => e.name == v, orElse: () => OrderKind.pedido);
}

enum OrderStatus {
  confirmado('Confirmado'),
  enProceso('En proceso'),
  listo('Lista para entrega'),
  entregado('Entregado'),
  cancelado('Cancelado');

  const OrderStatus(this.label);
  final String label;

  /// Valor tal como lo guarda el servidor.
  String get api => this == OrderStatus.enProceso ? 'en_proceso' : name;

  static OrderStatus parse(String v) =>
      OrderStatus.values.firstWhere((e) => e.api == v, orElse: () => OrderStatus.confirmado);

  bool get isOpen => this != OrderStatus.entregado && this != OrderStatus.cancelado;
}

/// Tipos de archivo que guarda el servidor para cada pedido.
enum OrderFileKind { confirmSignature, receivedSignature, confirmPdf, deliveryPdf }

extension OrderFileKindApi on OrderFileKind {
  String get api => switch (this) {
        OrderFileKind.confirmSignature => 'confirm_signature',
        OrderFileKind.receivedSignature => 'received_signature',
        OrderFileKind.confirmPdf => 'confirm_pdf',
        OrderFileKind.deliveryPdf => 'delivery_pdf',
      };
}

double? _d(dynamic v) => v == null ? null : (v as num).toDouble();
DateTime? _t(dynamic v) => v == null ? null : DateTime.parse(v as String).toLocal();

class StrapOrder {
  StrapOrder({
    required this.id,
    required this.folio,
    required this.kind,
    required this.status,
    required this.customerName,
    required this.customerPhone,
    required this.customerEmail,
    required this.whatsappConsent,
    required this.watchBrand,
    required this.watchModel,
    required this.watchReference,
    required this.strapMaterial,
    required this.strapColor,
    required this.stitchingColor,
    required this.lugWidthMm,
    required this.buckleWidthMm,
    required this.strapLength,
    required this.claspType,
    required this.hardwareFinish,
    required this.quickRelease,
    required this.quantity,
    required this.notes,
    required this.price,
    required this.deposit,
    required this.balance,
    required this.currency,
    required this.estimatedDate,
    required this.confirmSignerName,
    required this.confirmSignedAt,
    required this.hasConfirmSignature,
    required this.hasConfirmPdf,
    required this.receivedSignerName,
    required this.receivedAt,
    required this.hasReceivedSignature,
    required this.hasDeliveryPdf,
    required this.publicToken,
    required this.createdByDevice,
    required this.createdAt,
  });

  final String id;
  final String folio;
  final OrderKind kind;
  final OrderStatus status;
  final String customerName;
  final String customerPhone;
  final String? customerEmail;
  final bool whatsappConsent;
  final String watchBrand;
  final String? watchModel;
  final String? watchReference;
  final String strapMaterial;
  final String? strapColor;
  final String? stitchingColor;
  final double lugWidthMm;
  final double? buckleWidthMm;
  final String? strapLength;
  final String? claspType;
  final String? hardwareFinish;
  final bool quickRelease;
  final int quantity;
  final String? notes;
  final double? price;
  final double? deposit;
  final double? balance;
  final String currency;

  /// Fecha de calendario (sin hora), formato AAAA-MM-DD.
  final String? estimatedDate;
  final String? confirmSignerName;
  final DateTime? confirmSignedAt;
  final bool hasConfirmSignature;
  final bool hasConfirmPdf;
  final String? receivedSignerName;
  final DateTime? receivedAt;
  final bool hasReceivedSignature;
  final bool hasDeliveryPdf;
  final String publicToken;
  final String? createdByDevice;
  final DateTime createdAt;

  String get firstName => customerName.trim().split(RegExp(r'\s+')).first;

  String get watchLabel => [watchBrand, watchModel].whereType<String>().where((s) => s.isNotEmpty).join(' ');

  String get strapSummary => [
        strapMaterial,
        '${Fmt.mm(lugWidthMm)} mm',
        ?strapColor,
      ].join(' · ');

  factory StrapOrder.fromJson(Map<String, dynamic> j) => StrapOrder(
        id: j['id'] as String,
        folio: j['folio'] as String,
        kind: OrderKind.parse(j['kind'] as String),
        status: OrderStatus.parse(j['status'] as String),
        customerName: j['customerName'] as String,
        customerPhone: j['customerPhone'] as String,
        customerEmail: j['customerEmail'] as String?,
        whatsappConsent: j['whatsappConsent'] as bool? ?? false,
        watchBrand: j['watchBrand'] as String,
        watchModel: j['watchModel'] as String?,
        watchReference: j['watchReference'] as String?,
        strapMaterial: j['strapMaterial'] as String,
        strapColor: j['strapColor'] as String?,
        stitchingColor: j['stitchingColor'] as String?,
        lugWidthMm: _d(j['lugWidthMm']) ?? 0,
        buckleWidthMm: _d(j['buckleWidthMm']),
        strapLength: j['strapLength'] as String?,
        claspType: j['claspType'] as String?,
        hardwareFinish: j['hardwareFinish'] as String?,
        quickRelease: j['quickRelease'] as bool? ?? false,
        quantity: (j['quantity'] as num?)?.toInt() ?? 1,
        notes: j['notes'] as String?,
        price: _d(j['price']),
        deposit: _d(j['deposit']),
        balance: _d(j['balance']),
        currency: j['currency'] as String? ?? 'MXN',
        estimatedDate: j['estimatedDate'] as String?,
        confirmSignerName: j['confirmSignerName'] as String?,
        confirmSignedAt: _t(j['confirmSignedAt']),
        hasConfirmSignature: j['hasConfirmSignature'] as bool? ?? false,
        hasConfirmPdf: j['hasConfirmPdf'] as bool? ?? false,
        receivedSignerName: j['receivedSignerName'] as String?,
        receivedAt: _t(j['receivedAt']),
        hasReceivedSignature: j['hasReceivedSignature'] as bool? ?? false,
        hasDeliveryPdf: j['hasDeliveryPdf'] as bool? ?? false,
        publicToken: j['publicToken'] as String,
        createdByDevice: j['createdByDevice'] as String?,
        createdAt: _t(j['createdAt'])!,
      );
}

class OrderEvent {
  OrderEvent({required this.event, required this.note, required this.actor, required this.createdAt});
  final String event;
  final String? note;
  final String? actor;
  final DateTime createdAt;

  factory OrderEvent.fromJson(Map<String, dynamic> j) => OrderEvent(
        event: j['event'] as String,
        note: j['note'] as String?,
        actor: j['actor'] as String?,
        createdAt: _t(j['createdAt'])!,
      );
}

class OrderDetail {
  OrderDetail({
    required this.order,
    required this.events,
    this.confirmSignatureUrl,
    this.receivedSignatureUrl,
    this.confirmPdfUrl,
    this.deliveryPdfUrl,
  });

  final StrapOrder order;
  final List<OrderEvent> events;
  final String? confirmSignatureUrl;
  final String? receivedSignatureUrl;
  final String? confirmPdfUrl;
  final String? deliveryPdfUrl;

  factory OrderDetail.fromJson(Map<String, dynamic> j) {
    final files = (j['files'] as Map<String, dynamic>?) ?? const {};
    return OrderDetail(
      order: StrapOrder.fromJson(j['order'] as Map<String, dynamic>),
      events: ((j['events'] as List?) ?? const []).map((e) => OrderEvent.fromJson(e as Map<String, dynamic>)).toList(),
      confirmSignatureUrl: files['confirmSignatureUrl'] as String?,
      receivedSignatureUrl: files['receivedSignatureUrl'] as String?,
      confirmPdfUrl: files['confirmPdfUrl'] as String?,
      deliveryPdfUrl: files['deliveryPdfUrl'] as String?,
    );
  }
}

class OrderList {
  OrderList(this.orders, this.summary);
  final List<StrapOrder> orders;
  final Map<OrderStatus, int> summary;

  int get total => summary.values.fold(0, (a, b) => a + b);

  factory OrderList.fromJson(Map<String, dynamic> j) {
    final s = (j['summary'] as Map<String, dynamic>?) ?? const {};
    return OrderList(
      ((j['orders'] as List?) ?? const []).map((e) => StrapOrder.fromJson(e as Map<String, dynamic>)).toList(),
      {for (final st in OrderStatus.values) st: (s[st.api] as num?)?.toInt() ?? 0},
    );
  }
}

/// Lo que se va capturando en el formulario de nueva correa.
class OrderDraft {
  /// Identificador del intento: si la red falla y se reintenta, el servidor
  /// reconoce el mismo pedido y no lo duplica.
  String clientRequestId = '';
  OrderKind kind = OrderKind.pedido;
  String customerName = '';
  String customerPhone = ''; // formato internacional, p. ej. +525512345678
  String customerEmail = '';
  bool whatsappConsent = false;
  String watchBrand = '';
  String watchModel = '';
  String watchReference = '';
  String strapMaterial = '';
  String strapColor = '';
  String stitchingColor = '';
  double? lugWidthMm;
  double? buckleWidthMm;
  String strapLength = '';
  String claspType = '';
  String hardwareFinish = '';
  bool quickRelease = false;
  int quantity = 1;
  String notes = '';
  double? price;
  double? deposit;
  DateTime? estimatedDate;
  String confirmSignerName = '';

  double? get balance => price == null ? null : (price! - (deposit ?? 0)).clamp(0, double.infinity);

  static String? _n(String s) => s.trim().isEmpty ? null : s.trim();

  Map<String, dynamic> toJson() => {
        'clientRequestId': clientRequestId,
        'kind': kind.name,
        'customerName': customerName.trim(),
        'customerPhone': customerPhone,
        'customerEmail': _n(customerEmail),
        'whatsappConsent': whatsappConsent,
        'watchBrand': watchBrand.trim(),
        'watchModel': _n(watchModel),
        'watchReference': _n(watchReference),
        'strapMaterial': strapMaterial.trim(),
        'strapColor': _n(strapColor),
        'stitchingColor': _n(stitchingColor),
        'lugWidthMm': lugWidthMm,
        'buckleWidthMm': buckleWidthMm,
        'strapLength': _n(strapLength),
        'claspType': _n(claspType),
        'hardwareFinish': _n(hardwareFinish),
        'quickRelease': quickRelease,
        'quantity': quantity,
        'notes': _n(notes),
        'price': price,
        'deposit': deposit,
        'estimatedDate': estimatedDate == null ? null : DateFormat('yyyy-MM-dd').format(estimatedDate!),
        'confirmSignerName': confirmSignerName.trim(),
      };
}

/// Formatos de México.
class Fmt {
  static final _money = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
  static final _date = DateFormat("d 'de' MMMM 'de' y", 'es_MX');
  static final _short = DateFormat('d MMM y', 'es_MX');
  static final _dateTime = DateFormat('d MMM y, HH:mm', 'es_MX');

  static String money(double? v, [String currency = 'MXN']) => v == null ? '—' : '${_money.format(v)} $currency';
  static String date(DateTime? d) => d == null ? '—' : _date.format(d);
  static String short(DateTime? d) => d == null ? '—' : _short.format(d);
  static String dateTime(DateTime? d) => d == null ? '—' : _dateTime.format(d);
  static String day(String? ymd) => ymd == null ? '—' : _date.format(DateTime.parse(ymd));
  static String mm(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  /// +525512345678 → +52 55 1234 5678 (solo para mostrar).
  static String phone(String p) {
    final m = RegExp(r'^\+52(\d{2})(\d{4})(\d{4})$').firstMatch(p);
    if (m != null) return '+52 ${m[1]} ${m[2]} ${m[3]}';
    return p;
  }
}
