import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../data/models.dart';
import '../../widgets/brand.dart';

/// «¡Solicitud registrada!» con el folio.
class RequestSentScreen extends StatelessWidget {
  const RequestSentScreen({super.key, required this.order, this.photoFailed = false, this.title = '¡Solicitud registrada!', this.message});
  final StrapOrder order;
  final bool photoFailed;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppGradients.gold(context),
                        boxShadow: [BoxShadow(color: c.gold.withValues(alpha: 0.3), blurRadius: 30, spreadRadius: 2)],
                      ),
                      child: Icon(Icons.check_rounded, size: 54, color: c.onGold),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Semantics(liveRegion: true, child: Text(title, textAlign: TextAlign.center, style: AppText.serif(context, size: 30))),
                  const SizedBox(height: 10),
                  Text(
                    message ?? 'Recibimos tu solicitud. Te notificaremos por WhatsApp cuando la tienda la revise y cuando tu correa esté lista.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.muted, height: 1.45, fontSize: 15),
                  ),
                  const SizedBox(height: 28),
                  DecoratedBox(
                    decoration: AppDepth.feature(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                      child: Column(
                        children: [
                          Text('FOLIO', style: AppText.brand(context, size: 11, color: c.muted)),
                          const SizedBox(height: 6),
                          SelectableText(order.folio, style: AppText.mono(context, size: 30, weight: FontWeight.w800, color: c.gold)),
                          const SizedBox(height: 6),
                          Text(order.watchLabel, style: TextStyle(color: c.ink)),
                        ],
                      ),
                    ),
                  ),
                  if (photoFailed) ...[
                    const SizedBox(height: 14),
                    Text(
                      'La foto no se pudo subir. No pasa nada: puedes mostrarla en tienda.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.warning, fontSize: 13.5),
                    ),
                  ],
                  const SizedBox(height: 32),
                  GoldButton(label: 'Aceptar', onPressed: () => Navigator.of(context).pop()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
