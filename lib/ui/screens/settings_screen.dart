import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../app/settings.dart';
import '../../app/theme.dart';
import '../../data/api_client.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final AppSettings _initial = AppScope.of(context).settings.value;
  late final _server = TextEditingController(text: _initial.serverUrl);
  late final _key = TextEditingController(text: _initial.apiKey);
  late final _store = TextEditingController(text: _initial.storeName);
  late final _address = TextEditingController(text: _initial.storeAddress);
  late final _phone = TextEditingController(text: _initial.storePhone);
  late final _email = TextEditingController(text: _initial.storeEmail);
  late final _cc = TextEditingController(text: _initial.countryCode);
  late final _terms = TextEditingController(text: _initial.terms);
  bool _showKey = false;
  bool _testing = false;
  String? _testResult;
  bool? _testOk;

  @override
  void dispose() {
    for (final c in [_server, _key, _store, _address, _phone, _email, _cc, _terms]) {
      c.dispose();
    }
    super.dispose();
  }

  AppSettings get _current => _initial.copyWith(
    serverUrl: _server.text,
    apiKey: _key.text,
    storeName: _store.text.trim().isEmpty ? 'JapanImport' : _store.text.trim(),
    storeAddress: _address.text.trim(),
    storePhone: _phone.text.trim(),
    storeEmail: _email.text.trim(),
    countryCode: _cc.text.trim().isEmpty ? '52' : _cc.text.trim(),
    terms: _terms.text.trim().isEmpty ? AppSettings.defaultTerms : _terms.text.trim(),
  );

  Future<void> _save({bool silent = false}) async {
    await AppScope.of(context).settings.save(_current);
    if (!silent && mounted) {
      showInfo(context, 'Ajustes guardados');
      Navigator.of(context).pop();
    }
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final scope = AppScope.of(context);
    await _save(silent: true);
    try {
      final device = await scope.api.ping();
      setState(() {
        _testOk = true;
        _testResult = 'Conectado como «$device».';
      });
    } on ApiException catch (e) {
      setState(() {
        _testOk = false;
        _testResult = e.message;
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Ajustes', style: AppText.display(context, size: 22)),
        actions: [
          TextButton(onPressed: _save, child: const Text('Guardar')),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              const SectionLabel('Conexión con la nube'),
              const SizedBox(height: 14),
              TextField(
                controller: _server,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Dirección del servidor',
                  hintText: 'https://tu-app.floot.app',
                  helperText: 'Aparece en el panel web, pestaña «Dispositivos».',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _key,
                obscureText: !_showKey,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: 'Llave de este equipo',
                  hintText: 'jik_…',
                  suffixIcon: IconButton(
                    tooltip: _showKey ? 'Ocultar llave' : 'Mostrar llave',
                    icon: Icon(_showKey ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _showKey = !_showKey),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _testing ? null : _test,
                icon: _testing
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.wifi_tethering),
                label: Text(_testing ? 'Probando…' : 'Probar conexión'),
              ),
              if (_testResult != null) ...[
                const SizedBox(height: AppSpace.md - 4),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpace.md - 4),
                    decoration: BoxDecoration(
                      color: _testOk == true ? context.colors.greenSoft : context.colors.errorSoft,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            _testOk == true ? Icons.check_circle : Icons.error_outline,
                            color: _testOk == true ? context.colors.green : context.colors.error,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _testResult!,
                            style: TextStyle(
                              color: _testOk == true ? context.colors.green : context.colors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              const SectionLabel('Datos de la tienda (salen en el PDF)'),
              const SizedBox(height: 14),
              TextField(
                controller: _store,
                decoration: const InputDecoration(labelText: 'Nombre comercial'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _address,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Dirección'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Teléfono'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Correo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 200,
                child: TextField(
                  controller: _cc,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                  decoration: const InputDecoration(labelText: 'Lada por defecto', prefixText: '+', helperText: 'México: 52'),
                ),
              ),
              const SizedBox(height: 32),
              const SectionLabel('Condiciones del pedido'),
              const SizedBox(height: 14),
              TextField(
                controller: _terms,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(helperText: 'Revísalas con tu asesor: el cliente las firma en el PDF.'),
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: _save, child: const Text('Guardar ajustes')),
            ],
          ),
        ),
      ),
    );
  }
}
