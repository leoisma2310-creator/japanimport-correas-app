import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Datos de la tienda que salen en el PDF (Ajustes, solo personal) y la
/// dirección del servidor, que viene integrada en la app al compilarla
/// (--dart-define=API_BASE_URL=…) y se puede cambiar en Ajustes.
@immutable
class AppSettings {
  const AppSettings({
    required this.serverUrl,
    required this.storeName,
    required this.storeAddress,
    required this.storePhone,
    required this.storeEmail,
    required this.countryCode,
    required this.terms,
  });

  final String serverUrl;
  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String storeEmail;

  /// Prefijo internacional por defecto para el WhatsApp del cliente (México: 52).
  final String countryCode;

  /// Condiciones que aparecen en el PDF, encima de las firmas.
  final String terms;

  bool get isConfigured => serverUrl.isNotEmpty;

  /// Número de WhatsApp de la tienda sin «+» ni espacios (vacío si no se configuró).
  String get storeWhatsApp => storePhone.replaceAll(RegExp(r'\D'), '');

  /// Enlace público del comprobante, el que recibe el cliente por WhatsApp.
  String receiptLink(String token, {String? doc}) =>
      '$serverUrl/_api/public/receipt?t=${Uri.encodeQueryComponent(token)}${doc != null ? '&doc=$doc' : ''}';

  AppSettings copyWith({
    String? serverUrl,
    String? storeName,
    String? storeAddress,
    String? storePhone,
    String? storeEmail,
    String? countryCode,
    String? terms,
  }) => AppSettings(
    serverUrl: serverUrl ?? this.serverUrl,
    storeName: storeName ?? this.storeName,
    storeAddress: storeAddress ?? this.storeAddress,
    storePhone: storePhone ?? this.storePhone,
    storeEmail: storeEmail ?? this.storeEmail,
    countryCode: countryCode ?? this.countryCode,
    terms: terms ?? this.terms,
  );

  static const defaultTerms =
      '1. El anticipo confirma el pedido; si la correa se solicita al proveedor, el anticipo no es reembolsable. '
      '2. La fecha de entrega es estimada y puede variar según el proveedor; te avisaremos por WhatsApp cuando esté lista. '
      '3. Conservamos la correa 30 días naturales después del aviso de llegada. '
      '4. Las medidas (ancho de asas y largo) se tomaron en tienda con el reloj del cliente. '
      '5. Tus datos se usan solo para gestionar este pedido, conforme a nuestro aviso de privacidad.';
}

class SettingsStore extends ChangeNotifier {
  SettingsStore._(this._prefs, this._settings);

  // Valores integrados al compilar:
  // flutter run --dart-define-from-file=config/dev.json
  static const _envServer = String.fromEnvironment('API_BASE_URL');
  static const _envStorePhone = String.fromEnvironment('STORE_PHONE');

  final SharedPreferences _prefs;
  AppSettings _settings;

  AppSettings get value => _settings;

  static Future<SettingsStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    // Las versiones anteriores guardaban una llave de dispositivo; ya no se usa.
    try {
      await const FlutterSecureStorage().delete(key: 'api_key');
    } catch (_) {}
    final saved = prefs.getString('server_url') ?? '';
    final settings = AppSettings(
      serverUrl: _clean(saved.isNotEmpty ? saved : _envServer),
      storeName: prefs.getString('store_name') ?? 'JapanImport',
      storeAddress: prefs.getString('store_address') ?? '',
      storePhone: prefs.getString('store_phone') ?? _envStorePhone,
      storeEmail: prefs.getString('store_email') ?? '',
      countryCode: prefs.getString('country_code') ?? '52',
      terms: prefs.getString('terms') ?? AppSettings.defaultTerms,
    );
    return SettingsStore._(prefs, settings);
  }

  Future<void> save(AppSettings s) async {
    final clean = s.copyWith(serverUrl: _clean(s.serverUrl));
    await _prefs.setString('server_url', clean.serverUrl);
    await _prefs.setString('store_name', clean.storeName);
    await _prefs.setString('store_address', clean.storeAddress);
    await _prefs.setString('store_phone', clean.storePhone);
    await _prefs.setString('store_email', clean.storeEmail);
    await _prefs.setString('country_code', clean.countryCode.replaceAll(RegExp(r'\D'), ''));
    await _prefs.setString('terms', clean.terms);
    _settings = clean;
    notifyListeners();
  }

  static String _clean(String url) {
    var u = url.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }
}
