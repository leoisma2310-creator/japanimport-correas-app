import 'package:flutter/widgets.dart';

import '../data/api_client.dart';
import 'settings.dart';

/// Da acceso a los ajustes y a la API desde cualquier pantalla:
/// `AppScope.of(context).api`.
class AppScope extends InheritedNotifier<SettingsStore> {
  AppScope({super.key, required SettingsStore settings, required super.child})
      : api = ApiClient(settings),
        super(notifier: settings);

  final ApiClient api;

  SettingsStore get settings => notifier!;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope no está en el árbol de widgets');
    return scope!;
  }
}
