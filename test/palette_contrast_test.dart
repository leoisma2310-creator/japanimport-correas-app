import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';

import 'package:japanimport_correas/app/theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, p) in [('claro', AppPalette.light), ('oscuro', AppPalette.dark)]) {
    group('modo $name', () {
      test('el texto cumple 4.5:1 sobre el fondo y las tarjetas', () {
        for (final (token, fg) in [
          ('ink', p.ink),
          ('muted', p.muted),
          ('hint', p.hint),
          ('green', p.green),
          ('error', p.error),
          ('warning', p.warning),
          ('info', p.info),
        ]) {
          for (final (bgName, bg) in [('paper', p.paper), ('card', p.card)]) {
            expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '$token sobre $bgName');
          }
        }
      });

      test('botones, avisos y bordes de controles', () {
        expect(_contrast(p.onGreen, p.green), greaterThanOrEqualTo(4.5), reason: 'texto de botón principal');
        expect(_contrast(p.error, p.errorSoft), greaterThanOrEqualTo(4.5), reason: 'error en su aviso');
        expect(_contrast(p.ink, p.errorSoft), greaterThanOrEqualTo(4.5), reason: 'texto del aviso');
        expect(_contrast(p.onInverse, p.inverse), greaterThanOrEqualTo(4.5), reason: 'snackbar');
        expect(_contrast(p.inverseAccent, p.inverse), greaterThanOrEqualTo(4.5), reason: 'acción del snackbar');
        expect(_contrast(p.control, p.paper), greaterThanOrEqualTo(3), reason: 'borde de control sobre fondo');
        expect(_contrast(p.control, p.card), greaterThanOrEqualTo(3), reason: 'borde de control sobre tarjeta');
      });
    });
  }
}
