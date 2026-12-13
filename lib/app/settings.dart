import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Datos que la tienda configura una vez por equipo (pantalla Ajustes).
/// La llave del dispositivo va en el almacén seguro del sistema (Keychain /
/// Keystore); el resto en preferencias normales.
@immutable
class AppSettings {
  const AppSettings({
    required this.serverUrl,
    required this.apiKey,
    required this.storeName,
    required this.storeAddress,
    required this.storePhone,
    required this.storeEmail,
    required this.countryCode,
    required this.terms,
  });

  final String serverUrl;
  final String apiKey;
  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String storeEmail;

  /// Prefijo internacional por defecto para el WhatsApp del cliente (México: 52).
  final String countryCode;

  /// Condiciones que aparecen en el PDF, encima de las firmas.
  final String terms;

  bool get isConfigured => serverUrl.isNotEmpty && apiKey.isNotEmpty;

  /// Enlace público del comprobante, el que recibe el cliente por WhatsApp.
  String receiptLink(String token, {String? doc}) =>
      '$serverUrl/_api/public/receipt?t=${Uri.encodeQueryComponent(token)}${doc != null ? '&doc=$doc' : ''}';

  AppSettings copyWith({
    String? serverUrl,
    String? apiKey,
    String? storeName,
    String? storeAddress,
    String? storePhone,
    String? storeEmail,
    String? countryCode,
    String? terms,
  }) =>
      AppSettings(
        serverUrl: serverUrl ?? this.serverUrl,
        apiKey: apiKey ?? this.apiKey,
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

  static const _secure = FlutterSecureStorage();
  static const _kApiKey = 'api_key';

  // Valores de arranque opcionales para desarrollo:
  // flutter run --dart-define-from-file=config/dev.json
  static const _envServer = String.fromEnvironment('API_BASE_URL');
  static const _envKey = String.fromEnvironment('API_KEY');

  final SharedPreferences _prefs;
  AppSettings _settings;

  AppSettings get value => _settings;

  static Future<SettingsStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    String apiKey = '';
    try {
      apiKey = await _secure.read(key: _kApiKey) ?? '';
    } catch (_) {
      apiKey = '';
    }
    final settings = AppSettings(
      serverUrl: _clean(prefs.getString('server_url') ?? _envServer),
      apiKey: apiKey.isNotEmpty ? apiKey : _envKey,
      storeName: prefs.getString('store_name') ?? 'JapanImport',
      storeAddress: prefs.getString('store_address') ?? '',
      storePhone: prefs.getString('store_phone') ?? '',
      storeEmail: prefs.getString('store_email') ?? '',
      countryCode: prefs.getString('country_code') ?? '52',
      terms: prefs.getString('terms') ?? AppSettings.defaultTerms,
    );
    return SettingsStore._(prefs, settings);
  }

  Future<void> save(AppSettings s) async {
    final clean = s.copyWith(serverUrl: _clean(s.serverUrl), apiKey: s.apiKey.trim());
    await _prefs.setString('server_url', clean.serverUrl);
    await _prefs.setString('store_name', clean.storeName);
    await _prefs.setString('store_address', clean.storeAddress);
    await _prefs.setString('store_phone', clean.storePhone);
    await _prefs.setString('store_email', clean.storeEmail);
    await _prefs.setString('country_code', clean.countryCode.replaceAll(RegExp(r'\D'), ''));
    await _prefs.setString('terms', clean.terms);
    await _secure.write(key: _kApiKey, value: clean.apiKey);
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
