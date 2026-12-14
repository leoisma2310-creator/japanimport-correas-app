import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:intl/date_symbol_data_local.dart';

import 'app/app_scope.dart';
import 'app/session.dart';
import 'app/settings.dart';
import 'app/theme.dart';
import 'data/api_client.dart';
import 'data/models.dart';
import 'ui/screens/auth/change_password_screen.dart';
import 'ui/screens/auth/welcome_screen.dart';
import 'ui/screens/client/client_shell.dart';
import 'ui/screens/staff/staff_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Vista previa del comportamiento de iPhone en un Android o emulador
  // (solo depuración): flutter run --dart-define=SIMULATE_IOS=true
  if (kDebugMode && const bool.fromEnvironment('SIMULATE_IOS')) {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  }
  await initializeDateFormatting('es_MX');
  // Fondo negro: íconos claros en las barras del sistema.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFF111113),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  final settings = await SettingsStore.load();
  final session = await SessionStore.load();
  final api = ApiClient(settings, token: () => session.token, onUnauthorized: () => unawaited(session.clear()));
  session.attach(api);
  unawaited(session.refresh());
  runApp(CorreasApp(settings: settings, session: session, api: api));
}

class CorreasApp extends StatefulWidget {
  const CorreasApp({super.key, required this.settings, required this.session, required this.api});
  final SettingsStore settings;
  final SessionStore session;
  final ApiClient api;

  @override
  State<CorreasApp> createState() => _CorreasAppState();
}

class _CorreasAppState extends State<CorreasApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late String _who = _identity();

  /// Quién está dentro: cambia al entrar, salir o cambiar de cuenta.
  String _identity() => '${widget.session.user?.id}/${widget.session.user?.role.name}/${widget.session.user?.mustChangePassword}';

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSession);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSession);
    super.dispose();
  }

  void _onSession() {
    final who = _identity();
    if (who == _who) return;
    _who = who;
    // Al entrar o salir se cierran las pantallas abiertas de la cuenta anterior.
    _navigator.currentState?.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: widget.settings,
      session: widget.session,
      api: widget.api,
      child: MaterialApp(
        navigatorKey: _navigator,
        title: 'JapanImport · Correas',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        themeMode: ThemeMode.dark,
        locale: const Locale('es', 'MX'),
        supportedLocales: const [Locale('es', 'MX'), Locale('es'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // En iPhone los teclados numérico y de teléfono no traen tecla para
        // cerrarse: tocar fuera de un campo lo cierra en ambas plataformas.
        builder: (context, child) => GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: child,
        ),
        home: const _RootGate(),
      ),
    );
  }
}

/// Pantalla raíz: depende de AppScope, así que se reconstruye sola al entrar,
/// salir o cambiar de cuenta (cambiar `home` de MaterialApp no basta: la ruta
/// raíz ya creada no se vuelve a construir).
class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).session;
    final user = session.user;
    if (!session.signedIn || user == null) return const WelcomeScreen();
    if (user.mustChangePassword) return const ChangePasswordScreen(forced: true);
    return user.role == UserRole.cliente ? ClientShell(key: ValueKey(user.id)) : StaffShell(key: ValueKey(user.id));
  }
}
