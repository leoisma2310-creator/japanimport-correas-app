import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';

import 'package:japanimport_correas/app/theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, p) in [('oscuro', AppPalette.dark)]) {
    group('modo $name', () {
      test('el texto cumple 4.5:1 sobre el fondo y las tarjetas', () {
        for (final (token, fg) in [
          ('ink', p.ink),
          ('muted', p.muted),
          ('hint', p.hint),
          ('gold', p.gold),
          ('error', p.error),
          ('warning', p.warning),
          ('info', p.info),
          ('success', p.success),
          ('violet', p.violet),
        ]) {
          for (final (bgName, bg) in [('paper', p.paper), ('card', p.card)]) {
            expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '$token sobre $bgName');
          }
        }
      });

      test('botones, avisos y bordes de controles', () {
        expect(_contrast(p.onGold, p.gold), greaterThanOrEqualTo(4.5), reason: 'texto de botón principal');
        expect(_contrast(p.error, p.errorSoft), greaterThanOrEqualTo(4.5), reason: 'error en su aviso');
        expect(_contrast(p.ink, p.errorSoft), greaterThanOrEqualTo(4.5), reason: 'texto del aviso');
        expect(_contrast(p.onInverse, p.inverse), greaterThanOrEqualTo(4.5), reason: 'snackbar');
        expect(_contrast(p.inverseAccent, p.inverse), greaterThanOrEqualTo(4.5), reason: 'acción del snackbar');
        expect(_contrast(p.control, p.paper), greaterThanOrEqualTo(3), reason: 'borde de control sobre fondo');
        expect(_contrast(p.control, p.card), greaterThanOrEqualTo(3), reason: 'borde de control sobre tarjeta');
      });

      test('pastillas de estado, mosaicos y datos sobre fondo tenue', () {
        // Mismo tinte que StatusPill.tint: el color del estado diluido sobre la tarjeta.
        const alpha = 0.18;
        for (final (token, c) in [('info', p.info), ('warning', p.warning), ('gold', p.gold), ('success', p.success), ('violet', p.violet), ('muted', p.muted)]) {
          final bg = Color.alphaBlend(c.withValues(alpha: alpha), p.card);
          expect(_contrast(c, bg), greaterThanOrEqualTo(4.5), reason: 'estado $token en su pastilla');
        }
        expect(_contrast(p.gold, p.goldSoft), greaterThanOrEqualTo(3), reason: 'ícono dorado en su círculo');
        expect(_contrast(p.ink, p.mutedBg), greaterThanOrEqualTo(4.5), reason: 'dato en etiqueta gris');
        expect(_contrast(p.muted, p.mutedBg), greaterThanOrEqualTo(4.5), reason: 'texto secundario en etiqueta gris');
      });
    });
  }
}
