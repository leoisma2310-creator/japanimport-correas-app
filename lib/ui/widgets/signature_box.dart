import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signature/signature.dart';

import '../../app/theme.dart';

/// Recuadro de firma con línea guía, botón para borrar y aviso de «firmado».
class SignatureBox extends StatefulWidget {
  const SignatureBox({super.key, required this.controller, required this.caption, this.height = 220});

  final SignatureController controller;
  final String caption;
  final double height;

  /// Controlador con el trazo y fondo blanco que usa la app.
  static SignatureController newController() => SignatureController(
    penStrokeWidth: 2.6,
    penColor: PaperColors.ink,
    exportBackgroundColor: Colors.white,
    exportPenColor: PaperColors.ink,
    // Vibración leve al levantar el dedo: confirma que el trazo quedó.
    onDrawEnd: HapticFeedback.selectionClick,
  );

  /// PNG de la firma recortado a su trazo y redibujado en alta resolución
  /// (vectorial, no reescalado), o null si está vacía. Así llena el recuadro
  /// de firma del PDF sin importar dónde o qué tan pequeña se firmó.
  static Future<Uint8List?> export(SignatureController c, {double targetWidth = 1000}) async {
    if (c.isEmpty) return null;
    final offsets = c.points.map((p) => p.offset).toList();
    var minX = offsets.first.dx, maxX = minX, minY = offsets.first.dy, maxY = minY;
    for (final o in offsets) {
      if (o.dx < minX) minX = o.dx;
      if (o.dx > maxX) maxX = o.dx;
      if (o.dy < minY) minY = o.dy;
      if (o.dy > maxY) maxY = o.dy;
    }
    final pad = c.penStrokeWidth * 3;
    final w = (maxX - minX) + pad * 2;
    final h = (maxY - minY) + pad * 2;
    final scale = (targetWidth / w).clamp(1.0, 5.0);
    final outW = (w * scale).ceil(), outH = (h * scale).ceil();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()), Paint()..color = Colors.white);
    canvas.scale(scale);
    canvas.translate(pad - minX, pad - minY);
    final pen = Paint()
      ..color = PaperColors.ink
      ..strokeWidth = c.penStrokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    for (final stroke in c.pointsToStrokes(1)) {
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first.offset, c.penStrokeWidth / 2, Paint()..color = PaperColors.ink);
        continue;
      }
      final path = Path()..moveTo(stroke.first.offset.dx, stroke.first.offset.dy);
      for (final p in stroke.skip(1)) {
        path.lineTo(p.offset.dx, p.offset.dy);
      }
      canvas.drawPath(path, pen);
    }
    final image = await recorder.endRecording().toImage(outW, outH);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes?.buffer.asUint8List();
  }

  @override
  State<SignatureBox> createState() => _SignatureBoxState();
}

class _SignatureBoxState extends State<SignatureBox> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final empty = widget.controller.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: empty ? context.colors.control : context.colors.green, width: empty ? 1 : 2),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Stack(
              children: [
                // Línea guía y marca «X» donde se firma.
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: widget.height * 0.26,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const ExcludeSemantics(child: Icon(Icons.close, size: 20, color: PaperColors.hint)),
                      const SizedBox(width: 8),
                      Expanded(child: Container(height: 1, color: PaperColors.line)),
                    ],
                  ),
                ),
                if (empty)
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: Center(
                          child: Text('Firme aquí con el dedo', style: TextStyle(color: PaperColors.hint, fontSize: 16)),
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: Semantics(
                    label: 'Recuadro de firma. ${widget.caption}',
                    value: empty ? 'Sin firmar' : 'Firmado',
                    child: Signature(controller: widget.controller, backgroundColor: Colors.transparent),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                empty ? Icons.draw_outlined : Icons.check_circle,
                size: 18,
                color: empty ? context.colors.muted : context.colors.green,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                empty ? widget.caption : 'Firmado · ${widget.caption}',
                style: TextStyle(
                  fontSize: 14,
                  color: empty ? context.colors.muted : context.colors.green,
                  fontWeight: empty ? null : FontWeight.w600,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: empty ? null : widget.controller.clear,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Borrar firma'),
            ),
          ],
        ),
      ],
    );
  }
}
