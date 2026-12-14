import 'package:flutter/widgets.dart';

import '../data/api_client.dart';
import 'session.dart';
import 'settings.dart';

/// Da acceso a los ajustes, la sesión y la API desde cualquier pantalla:
/// `AppScope.of(context).api`. Las pantallas se reconstruyen cuando cambian
/// los ajustes o la sesión.
class AppScope extends InheritedNotifier<Listenable> {
  AppScope({super.key, required this.settings, required this.session, required this.api, required super.child})
    : super(notifier: Listenable.merge([settings, session]));

  final SettingsStore settings;
  final SessionStore session;
  final ApiClient api;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope no está en el árbol de widgets');
    return scope!;
  }
}
