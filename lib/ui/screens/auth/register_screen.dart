import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/phone_field.dart';
import 'login_screen.dart';

/// Registro de clientes. Las cuentas del personal las crea un administrador.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  late final TextEditingController _cc;
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  bool _showErrors = false;
  String? _serverError;
  bool _ccReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ccReady) {
      _cc = TextEditingController(text: AppScope.of(context).settings.value.countryCode);
      _ccReady = true;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _cc, _phone, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  PhoneValue get _phoneValue => PhoneValue(_cc.text, _phone.text);

  String? get _nameError => _name.text.trim().length < 2 ? 'Escribe tu nombre completo' : null;
  String? get _emailError => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim()) ? null : 'Correo no válido';
  String? get _passwordError => _password.text.length < 8 ? 'Al menos 8 caracteres' : null;

  String? _err(String? e) => _showErrors ? e : null;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_nameError != null || _emailError != null || _phoneValue.error != null || _passwordError != null) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() {
      _busy = true;
      _serverError = null;
    });
    try {
      await AppScope.of(context).session.register(name: _name.text, email: _email.text, phone: _phoneValue.e164, password: _password.text);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => _serverError = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Tus datos', style: AppText.serif(context, size: 28)),
                    const SizedBox(height: 6),
                    Text(
                      'Con tu cuenta solicitas correas desde casa y ves en qué va cada pedido. '
                      'Te avisamos por WhatsApp.',
                      style: TextStyle(color: c.muted, height: 1.45),
                    ),
                    const SizedBox(height: 24),
                    if (_serverError != null) FormErrorBanner.message(_serverError!),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: InputDecoration(labelText: 'Nombre completo', prefixIcon: const Icon(Icons.person_outline), errorText: _err(_nameError)),
                      onChanged: (_) => _showErrors ? setState(() {}) : null,
                    ),
                    const SizedBox(height: AppSpace.field),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(labelText: 'Correo electrónico', prefixIcon: const Icon(Icons.mail_outline), errorText: _err(_emailError)),
                      onChanged: (_) => _showErrors ? setState(() {}) : null,
                    ),
                    const SizedBox(height: AppSpace.field),
                    PhoneField(
                      cc: _cc,
                      number: _phone,
                      errorText: _err(_phoneValue.error),
                      onChanged: () => _showErrors ? setState(() {}) : null,
                    ),
                    const SizedBox(height: AppSpace.field),
                    TextField(
                      controller: _password,
                      obscureText: _hide,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        helperText: 'Mínimo 8 caracteres',
                        prefixIcon: const Icon(Icons.lock_outline),
                        errorText: _err(_passwordError),
                        suffixIcon: IconButton(
                          tooltip: _hide ? 'Mostrar contraseña' : 'Ocultar contraseña',
                          icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      onChanged: (_) => _showErrors ? setState(() {}) : null,
                    ),
                    const SizedBox(height: 24),
                    GoldButton(label: 'Crear cuenta', loading: _busy, onPressed: _submit),
                    const SizedBox(height: 12),
                    Text(
                      'Usamos tus datos solo para gestionar tus pedidos y avisarte por WhatsApp, conforme a nuestro aviso de privacidad.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.hint, fontSize: 12.5, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('¿Ya tienes cuenta?', style: TextStyle(color: c.muted)),
                        TextButton(
                          onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen())),
                          child: const Text('Inicia sesión'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
