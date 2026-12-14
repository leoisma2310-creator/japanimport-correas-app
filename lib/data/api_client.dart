import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../app/settings.dart';
import 'models.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.status});
  final String message;
  final int? status;

  bool get isAuth => status == 401;

  @override
  String toString() => message;
}

/// Cliente de la API en la nube (Floot): /_api/app/*.
/// Cada petición lleva el token de la sesión: «Authorization: Bearer …».
class ApiClient {
  ApiClient(this._settings, {required this.token, this.onUnauthorized, http.Client? client}) : _http = client ?? http.Client();

  final SettingsStore _settings;
  final http.Client _http;

  /// Token de la sesión actual (nulo si no hay sesión).
  final String? Function() token;

  /// Se llama cuando el servidor dice que la sesión ya no vale (401).
  final void Function()? onUnauthorized;

  static const _timeout = Duration(seconds: 30);

  AppSettings get _s => _settings.value;

  Uri _uri(String path, [Map<String, String>? query]) {
    if (_s.serverUrl.isEmpty) throw ApiException('La app no tiene configurado el servidor.');
    final base = Uri.parse('${_s.serverUrl}/_api/app/$path');
    return query == null || query.isEmpty ? base : base.replace(queryParameters: query);
  }

  Map<String, String> get _headers {
    final t = token();
    return {'Content-Type': 'application/json', 'Accept': 'application/json', if (t != null && t.isNotEmpty) 'Authorization': 'Bearer $t'};
  }

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() request, {bool authCall = false}) async {
    http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on TimeoutException {
      throw ApiException('El servidor tardó demasiado en responder. Revisa la conexión e inténtalo de nuevo.');
    } on http.ClientException {
      throw ApiException('Sin conexión. Revisa el internet del teléfono.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Sin conexión. Revisa el internet del teléfono.');
    }
    Map<String, dynamic> body;
    try {
      body = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Respuesta inesperada del servidor (${res.statusCode}).', status: res.statusCode);
    }
    if (res.statusCode >= 400) {
      // En inicio de sesión un 401 es «contraseña incorrecta», no sesión vencida.
      if (res.statusCode == 401 && !authCall) onUnauthorized?.call();
      throw ApiException((body['error'] as String?) ?? 'Error del servidor (${res.statusCode}).', status: res.statusCode);
    }
    return body;
  }

  Future<Map<String, dynamic>> _get(String path, [Map<String, String>? q]) => _send(() => _http.get(_uri(path, q), headers: _headers));

  Future<Map<String, dynamic>> _post(String path, Object body, {bool authCall = false}) =>
      _send(() => _http.post(_uri(path), headers: _headers, body: jsonEncode(body)), authCall: authCall);

  // ── Cuenta ────────────────────────────────────────────────────────────────

  Future<(String, AppUser)> login(String email, String password) async {
    final j = await _post('auth/login', {'email': email.trim(), 'password': password}, authCall: true);
    return (j['token'] as String, AppUser.fromJson(j['user'] as Map<String, dynamic>));
  }

  Future<(String, AppUser)> register({required String name, required String email, required String phone, required String password}) async {
    final j = await _post('auth/register', {'name': name.trim(), 'email': email.trim(), 'phone': phone, 'password': password}, authCall: true);
    return (j['token'] as String, AppUser.fromJson(j['user'] as Map<String, dynamic>));
  }

  Future<AppUser> me() async => AppUser.fromJson((await _get('auth/me'))['user'] as Map<String, dynamic>);

  Future<void> logout() async => _post('auth/logout', const {}, authCall: true);

  Future<void> changePassword(String current, String next) async =>
      _post('auth/password', {'currentPassword': current, 'newPassword': next}, authCall: true);

  /// Comprueba la conexión; devuelve el nombre de la cuenta.
  Future<String> ping() async => (await _get('ping'))['device'] as String;

  // ── Cliente ───────────────────────────────────────────────────────────────

  Future<List<StrapOrder>> myOrders() async {
    final j = await _get('me/orders');
    return ((j['orders'] as List?) ?? const []).map((e) => StrapOrder.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<OrderDetail> myOrder(String id) async => OrderDetail.fromJson(await _get('me/order', {'id': id}));

  Future<StrapOrder> sendRequest(RequestDraft draft) async {
    final j = await _post('me/request', draft.toJson());
    return StrapOrder.fromJson(j['order'] as Map<String, dynamic>);
  }

  // ── Tienda ────────────────────────────────────────────────────────────────

  Future<Dashboard> dashboard() async => Dashboard.fromJson(await _get('dashboard'));

  Future<OrderList> listOrders({String? q, OrderStatus? status, List<OrderStatus>? statuses, OrderOrigin? origin}) async {
    final j = await _get('orders/list', {
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (status != null) 'status': status.api,
      if (statuses != null && statuses.isNotEmpty) 'statuses': statuses.map((s) => s.api).join(','),
      if (origin != null) 'origin': origin.api,
    });
    return OrderList.fromJson(j);
  }

  Future<OrderDetail> getOrder(String id) async => OrderDetail.fromJson(await _get('orders/get', {'id': id}));

  Future<StrapOrder> createOrder(OrderDraft draft) async {
    final j = await _post('orders/create', draft.toJson());
    return StrapOrder.fromJson(j['order'] as Map<String, dynamic>);
  }

  Future<OrderDetail> setStatus(String id, OrderStatus status, {String? note}) async =>
      OrderDetail.fromJson(await _post('orders/status', {'id': id, 'status': status.api, 'note': note}));

  /// Completa un pedido: precio, anticipo, fecha estimada, medida. Solo se
  /// mandan las claves presentes en [patch].
  Future<OrderDetail> updateOrder(String id, Map<String, dynamic> patch) async =>
      OrderDetail.fromJson(await _post('orders/update', {'id': id, ...patch}));

  Future<List<Customer>> searchCustomers(String q) async {
    final j = await _get('customers/search', {if (q.trim().isNotEmpty) 'q': q.trim()});
    return ((j['customers'] as List?) ?? const []).map((e) => Customer.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Customer> createCustomer({required String name, required String phone, String? email}) async {
    final j = await _post('customers/create', {'name': name.trim(), 'phone': phone, 'email': email?.trim() ?? ''});
    return Customer.fromJson(j['customer'] as Map<String, dynamic>);
  }

  // ── Personal (solo administradores) ──────────────────────────────────────

  Future<List<StaffAccount>> staff() async {
    final j = await _get('users/list');
    return ((j['users'] as List?) ?? const []).map((e) => StaffAccount.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Devuelve la contraseña temporal (se muestra una sola vez).
  Future<String> createStaff({required String name, required String email, required UserRole role}) async {
    final j = await _post('users/create', {'name': name.trim(), 'email': email.trim(), 'role': role.name});
    return j['temporaryPassword'] as String;
  }

  /// Desactiva/activa una cuenta o restablece su contraseña (devuelve la temporal).
  Future<String?> updateAccount(String id, {bool? disabled, bool resetPassword = false}) async {
    final j = await _post('users/update', {'id': id, 'disabled': ?disabled, if (resetPassword) 'resetPassword': true});
    return j['temporaryPassword'] as String?;
  }

  // ── Archivos ──────────────────────────────────────────────────────────────

  /// Sube un archivo directo al almacenamiento privado (URL prefirmada) y
  /// luego lo registra en el pedido. Devuelve el pedido actualizado.
  Future<OrderDetail> uploadFile(String orderId, OrderFileKind kind, Uint8List bytes, {String? signerName}) async {
    final slot = await _post('files/upload-url', {'orderId': orderId, 'kind': kind.api, 'sizeBytes': bytes.length});
    final headers = (slot['headers'] as Map<String, dynamic>).map((k, v) => MapEntry(k, v.toString()));
    http.Response put;
    try {
      put = await _http.put(Uri.parse(slot['presignedUrl'] as String), headers: headers, body: bytes).timeout(const Duration(seconds: 90));
    } on TimeoutException {
      throw ApiException('La subida del archivo tardó demasiado. Inténtalo de nuevo.');
    } on http.ClientException {
      throw ApiException('No se pudo subir el archivo. Revisa la conexión.');
    }
    if (put.statusCode >= 300) throw ApiException('El almacenamiento rechazó el archivo (${put.statusCode}).');
    final j = await _post('files/attach', {'orderId': orderId, 'kind': kind.api, 'storageFilename': slot['storageFilename'], 'signerName': ?signerName});
    return OrderDetail.fromJson(j);
  }

  /// Descarga un archivo con su URL firmada (firmas, fotos y PDFs).
  Future<Uint8List> download(String url) async {
    try {
      final res = await _http.get(Uri.parse(url)).timeout(const Duration(seconds: 60));
      if (res.statusCode >= 300) throw ApiException('No se pudo descargar el archivo (${res.statusCode}).');
      return res.bodyBytes;
    } on TimeoutException {
      throw ApiException('La descarga tardó demasiado.');
    } on http.ClientException {
      throw ApiException('No se pudo descargar el archivo. Revisa la conexión.');
    }
  }
}
