import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api_client.dart';
import '../data/models.dart';

/// Sesión de la app: quién entró (cliente, empleado o administrador).
/// El token va en el almacén seguro del sistema (Keychain / Keystore); la
/// ficha de la cuenta en preferencias, para abrir la app sin esperar a la red.
class SessionStore extends ChangeNotifier {
  SessionStore._(this._prefs, this._token, this._user);

  static const _secure = FlutterSecureStorage();
  static const _kToken = 'session_token';
  static const _kUser = 'session_user';

  final SharedPreferences _prefs;
  String? _token;
  AppUser? _user;
  late ApiClient _api;

  String? get token => _token;
  AppUser? get user => _user;
  bool get signedIn => _token != null && _user != null;

  static Future<SessionStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    String? token;
    try {
      token = await _secure.read(key: _kToken);
    } catch (_) {
      token = null;
    }
    AppUser? user;
    final raw = prefs.getString(_kUser);
    if (token != null && raw != null) {
      try {
        user = AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        user = null;
      }
    }
    return SessionStore._(prefs, user == null ? null : token, user);
  }

  /// El cliente de la API se crea después, porque necesita leer el token.
  void attach(ApiClient api) => _api = api;

  /// Al abrir la app: confirma con el servidor que la sesión sigue viva y
  /// actualiza la ficha (rol, nombre). Sin red, se queda con la guardada.
  Future<void> refresh() async {
    if (_token == null) return;
    try {
      final u = await _api.me();
      await _setUser(u);
    } on ApiException catch (e) {
      if (e.isAuth) await clear();
    } catch (_) {}
  }

  Future<void> login(String email, String password) async {
    final (token, user) = await _api.login(email, password);
    await _start(token, user);
  }

  Future<void> register({required String name, required String email, required String phone, required String password}) async {
    final (token, user) = await _api.register(name: name, email: email, phone: phone, password: password);
    await _start(token, user);
  }

  Future<void> changePassword(String current, String next) async {
    await _api.changePassword(current, next);
    if (_user != null) await _setUser(_user!.copyWith(mustChangePassword: false));
  }

  Future<void> logout() async {
    try {
      await _api.logout();
    } catch (_) {
      // Sin red: la sesión se borra de todos modos en este teléfono.
    }
    await clear();
  }

  /// Borra la sesión local (también cuando el servidor dice que venció).
  Future<void> clear() async {
    if (_token == null && _user == null) return;
    _token = null;
    _user = null;
    try {
      await _secure.delete(key: _kToken);
    } catch (_) {}
    await _prefs.remove(_kUser);
    notifyListeners();
  }

  Future<void> _start(String token, AppUser user) async {
    _token = token;
    await _secure.write(key: _kToken, value: token);
    await _setUser(user);
  }

  Future<void> _setUser(AppUser user) async {
    _user = user;
    await _prefs.setString(_kUser, jsonEncode(user.toJson()));
    notifyListeners();
  }
}
