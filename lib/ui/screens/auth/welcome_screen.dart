import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../widgets/brand.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Primera pantalla sin sesión: marca, lema y las dos entradas.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.35),
            radius: 0.9,
            colors: [Color.alphaBlend(c.gold.withValues(alpha: 0.10), c.paper), c.paper],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - 48),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(height: 12),
                        Column(
                          children: [
                            const BrandLogo(height: 190),
                            const SizedBox(height: 28),
                            const BrandWordmark(size: 24, subtitle: 'Correas para tu reloj'),
                            const SizedBox(height: 28),
                            Text(
                              'Solicita  ·  Rastrea  ·  Recibe',
                              textAlign: TextAlign.center,
                              style: AppText.serif(context, size: 22, weight: FontWeight.w500),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Pide la correa ideal para tu reloj desde casa y sigue tu pedido hasta que esté lista en tienda.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: c.muted, fontSize: 15, height: 1.45),
                            ),
                          ],
                        ),
                        const SizedBox(height: 36),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GoldButton(
                              label: 'Comenzar',
                              icon: Icons.arrow_forward,
                              trailingIcon: true,
                              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(side: BorderSide(color: c.gold.withValues(alpha: 0.6)), foregroundColor: c.gold),
                              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen())),
                              child: const Text('Iniciar sesión'),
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
        ),
      ),
    );
  }
}
