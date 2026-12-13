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
/// Cada petición lleva la llave del dispositivo en la cabecera x-api-key.
class ApiClient {
  ApiClient(this._settings, {http.Client? client}) : _http = client ?? http.Client();

  final SettingsStore _settings;
  final http.Client _http;
  static const _timeout = Duration(seconds: 30);

  AppSettings get _s => _settings.value;

  Uri _uri(String path, [Map<String, String>? query]) {
    if (_s.serverUrl.isEmpty) throw ApiException('Configura la dirección del servidor en Ajustes.');
    final base = Uri.parse('${_s.serverUrl}/_api/$path');
    return query == null || query.isEmpty ? base : base.replace(queryParameters: query);
  }

  Map<String, String> get _headers => {
        'x-api-key': _s.apiKey,
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() request) async {
    http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on TimeoutException {
      throw ApiException('El servidor tardó demasiado en responder. Revisa la conexión e inténtalo de nuevo.');
    } on http.ClientException {
      throw ApiException('Sin conexión con el servidor. Revisa el internet del equipo.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Sin conexión con el servidor. Revisa el internet del equipo.');
    }
    Map<String, dynamic> body;
    try {
      body = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Respuesta inesperada del servidor (${res.statusCode}).', status: res.statusCode);
    }
    if (res.statusCode >= 400) {
      throw ApiException((body['error'] as String?) ?? 'Error del servidor (${res.statusCode}).', status: res.statusCode);
    }
    return body;
  }

  Future<String> ping() async {
    final j = await _send(() => _http.get(_uri('app/ping'), headers: _headers));
    return j['device'] as String;
  }

  Future<OrderList> listOrders({String? q, OrderStatus? status}) async {
    final j = await _send(() => _http.get(
          _uri('app/orders/list', {
            if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
            if (status != null) 'status': status.api,
          }),
          headers: _headers,
        ));
    return OrderList.fromJson(j);
  }

  Future<OrderDetail> getOrder(String id) async {
    final j = await _send(() => _http.get(_uri('app/orders/get', {'id': id}), headers: _headers));
    return OrderDetail.fromJson(j);
  }

  Future<StrapOrder> createOrder(OrderDraft draft) async {
    final j = await _send(() => _http.post(_uri('app/orders/create'), headers: _headers, body: jsonEncode(draft.toJson())));
    return StrapOrder.fromJson(j['order'] as Map<String, dynamic>);
  }

  Future<OrderDetail> setStatus(String id, OrderStatus status, {String? note}) async {
    final j = await _send(() => _http.post(
          _uri('app/orders/status'),
          headers: _headers,
          body: jsonEncode({'id': id, 'status': status.api, 'note': note}),
        ));
    return OrderDetail.fromJson(j);
  }

  /// Sube un archivo directo al almacenamiento privado (URL prefirmada) y
  /// luego lo registra en el pedido. Devuelve el pedido actualizado.
  Future<OrderDetail> uploadFile(String orderId, OrderFileKind kind, Uint8List bytes, {String? signerName}) async {
    final slot = await _send(() => _http.post(
          _uri('app/files/upload-url'),
          headers: _headers,
          body: jsonEncode({'orderId': orderId, 'kind': kind.api, 'sizeBytes': bytes.length}),
        ));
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
    final j = await _send(() => _http.post(
          _uri('app/files/attach'),
          headers: _headers,
          body: jsonEncode({
            'orderId': orderId,
            'kind': kind.api,
            'storageFilename': slot['storageFilename'],
            'signerName': ?signerName,
          }),
        ));
    return OrderDetail.fromJson(j);
  }

  /// Descarga un archivo con su URL firmada (firmas y PDFs).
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
