import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:intl/date_symbol_data_local.dart';

import 'app/app_scope.dart';
import 'app/settings.dart';
import 'app/theme.dart';
import 'ui/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Vista previa del comportamiento de iPhone en un Android o emulador
  // (solo depuración): flutter run --dart-define=SIMULATE_IOS=true
  if (kDebugMode && const bool.fromEnvironment('SIMULATE_IOS')) {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  }
  await initializeDateFormatting('es_MX');
  // Barra de estado transparente; el AppBar elige íconos claros u oscuros según el modo.
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent));
  final settings = await SettingsStore.load();
  runApp(CorreasApp(settings: settings));
}

class CorreasApp extends StatelessWidget {
  const CorreasApp({super.key, required this.settings});
  final SettingsStore settings;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: settings,
      child: MaterialApp(
        title: 'JapanImport · Correas',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeMode.system,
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
        home: const HomeScreen(),
      ),
    );
  }
}
