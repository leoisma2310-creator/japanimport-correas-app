import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_email.text.contains('@') || _password.text.isEmpty) {
      setState(() => _error = 'Escribe tu correo y tu contraseña.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(context).session.login(_email.text, _password.text);
      // La raíz de la app cambia sola a la pantalla de inicio de la cuenta.
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _forgot() {
    final settings = AppScope.of(context).settings.value;
    final wa = settings.storeWhatsApp;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('¿Olvidaste tu contraseña?', style: AppText.serif(context, size: 24)),
              const SizedBox(height: 10),
              Text(
                'Escríbenos por WhatsApp desde el número de tu cuenta. En la tienda te damos una contraseña temporal y, '
                'al entrar, eliges una nueva.',
                style: TextStyle(color: context.colors.muted, height: 1.45, fontSize: 15),
              ),
              const SizedBox(height: 20),
              if (wa.isNotEmpty)
                GoldButton(
                  label: 'Escribir a la tienda',
                  icon: Icons.chat_outlined,
                  onPressed: () {
                    Navigator.pop(sheet);
                    final text = Uri.encodeComponent('Hola, olvidé la contraseña de mi cuenta en la app de correas. Mi correo es ${_email.text.trim()}');
                    launchUrl(Uri.parse('https://wa.me/$wa?text=$text'), mode: LaunchMode.externalApplication);
                  },
                )
              else
                Text('Visítanos en tienda o llámanos para ayudarte.', style: TextStyle(color: context.colors.ink)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: BrandLogo(height: 96)),
                    const SizedBox(height: 20),
                    Text('Bienvenido', textAlign: TextAlign.center, style: AppText.serif(context, size: 32)),
                    const SizedBox(height: 6),
                    Text(
                      'Inicia sesión para ver tus solicitudes',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.muted, fontSize: 15),
                    ),
                    const SizedBox(height: 28),
                    if (_error != null) FormErrorBanner.message(_error!),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email, AutofillHints.username],
                      decoration: const InputDecoration(labelText: 'Correo electrónico', prefixIcon: Icon(Icons.mail_outline)),
                    ),
                    const SizedBox(height: AppSpace.field),
                    TextField(
                      controller: _password,
                      obscureText: _hide,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _hide ? 'Mostrar contraseña' : 'Ocultar contraseña',
                          icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: _forgot, child: const Text('¿Olvidaste tu contraseña?')),
                    ),
                    const SizedBox(height: 8),
                    GoldButton(label: 'Entrar', loading: _busy, onPressed: _submit),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('¿No tienes cuenta?', style: TextStyle(color: c.muted)),
                        TextButton(
                          onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                          child: const Text('Regístrate'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '¿Trabajas en la tienda? Entra con la cuenta que te dio el administrador.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.hint, fontSize: 13),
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
