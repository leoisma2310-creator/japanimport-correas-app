import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';

/// Cambio de contraseña. Con [forced] es la primera entrada con una
/// contraseña temporal: no se puede saltar (solo cerrar sesión).
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.forced = false});
  final bool forced;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  bool _showErrors = false;
  String? _serverError;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  String? get _nextError => _next.text.length < 8 ? 'Al menos 8 caracteres' : null;
  String? get _repeatError => _repeat.text != _next.text ? 'No coincide con la nueva contraseña' : null;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_current.text.isEmpty || _nextError != null || _repeatError != null) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() {
      _busy = true;
      _serverError = null;
    });
    try {
      await AppScope.of(context).session.changePassword(_current.text, _next.text);
      if (!mounted) return;
      if (!widget.forced) {
        showInfo(context, 'Contraseña actualizada');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) setState(() => _serverError = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).session;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.forced,
        title: const Text('Cambiar contraseña'),
        actions: [if (widget.forced) TextButton(onPressed: session.logout, child: const Text('Salir'))],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.forced) ...[
                Text('Hola, ${session.user?.firstName ?? ''}', style: AppText.serif(context, size: 28)),
                const SizedBox(height: 6),
                Text(
                  'Entraste con una contraseña temporal. Elige una propia para seguir.',
                  style: TextStyle(color: context.colors.muted, height: 1.45),
                ),
                const SizedBox(height: 24),
              ],
              if (_serverError != null) FormErrorBanner.message(_serverError!),
              TextField(
                controller: _current,
                obscureText: true,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: widget.forced ? 'Contraseña temporal' : 'Contraseña actual',
                  errorText: _showErrors && _current.text.isEmpty ? 'Escríbela' : null,
                ),
              ),
              const SizedBox(height: AppSpace.field),
              TextField(
                controller: _next,
                obscureText: true,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(labelText: 'Nueva contraseña', helperText: 'Mínimo 8 caracteres', errorText: _showErrors ? _nextError : null),
              ),
              const SizedBox(height: AppSpace.field),
              TextField(
                controller: _repeat,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(labelText: 'Repite la nueva contraseña', errorText: _showErrors ? _repeatError : null),
              ),
              const SizedBox(height: 24),
              GoldButton(label: 'Guardar contraseña', loading: _busy, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
