import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';

/// Etiqueta de sección: versalitas con filete de tinta debajo.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing, this.rule = true});
  final String text;
  final Widget? trailing;
  final bool rule;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 6),
      decoration: rule ? BoxDecoration(border: Border(bottom: BorderSide(color: context.colors.ink, width: 1))) : null,
      child: Row(
        children: [
          Expanded(child: Text(text.toUpperCase(), style: AppText.label(context))),
          ?trailing,
        ],
      ),
    );
  }
}

/// Tabla de dos columnas con filetes, como la ficha técnica de la web.
class SpecTable extends StatelessWidget {
  const SpecTable(this.rows, {super.key, this.monoKeys = const {}});
  final List<(String, String)> rows;
  final Set<String> monoKeys;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final r in rows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.colors.line))),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 140, child: Text(r.$1, style: TextStyle(color: context.colors.muted, fontSize: 14))),
                Expanded(
                  child: Text(
                    r.$2,
                    style: monoKeys.contains(r.$1) ? AppText.mono(context, size: 14) : TextStyle(fontSize: 15, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final OrderStatus status;

  Color _color(BuildContext context) => switch (status) {
        OrderStatus.confirmado => context.colors.info,
        OrderStatus.enProceso => context.colors.warning,
        OrderStatus.listo => context.colors.green,
        OrderStatus.entregado => context.colors.green,
        OrderStatus.cancelado => context.colors.muted,
      };

  @override
  Widget build(BuildContext context) {
    final c = _color(context);
    final filled = status == OrderStatus.entregado;
    return MergeSemantics(
      child: Semantics(
        label: 'Estado:',
        child: _pill(context, c, filled),
      ),
    );
  }

  Widget _pill(BuildContext context, Color c, bool filled) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? c : Colors.transparent,
            border: Border.all(color: c, width: 1.5),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          status.label.toUpperCase(),
          style: AppText.label(context, color: c, size: 11).copyWith(
            decoration: status == OrderStatus.cancelado ? TextDecoration.lineThrough : null,
          ),
        ),
      ],
    );
  }
}

/// Grupo de chips de una sola elección con opción «Otro…» para escribir.
class ChoiceField extends StatefulWidget {
  const ChoiceField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.allowCustom = true,
    this.required = false,
    this.errorText,
    this.customHint = 'Escribe otro valor',
  });

  final String label;
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  final bool allowCustom;
  final bool required;
  final String? errorText;
  final String customHint;

  @override
  State<ChoiceField> createState() => _ChoiceFieldState();
}

class _ChoiceFieldState extends State<ChoiceField> {
  late final TextEditingController _custom;
  bool _customMode = false;

  @override
  void initState() {
    super.initState();
    _customMode = widget.value.isNotEmpty && !widget.options.contains(widget.value);
    _custom = TextEditingController(text: _customMode ? widget.value : '');
  }

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text('${widget.label}${widget.required ? ' *' : ''}'.toUpperCase(), style: AppText.label(context)),
        ),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in widget.options)
              ChoiceChip(
                label: Text(o),
                selected: !_customMode && widget.value == o,
                showCheckmark: false,
                onSelected: (sel) {
                  setState(() => _customMode = false);
                  widget.onChanged(sel ? o : '');
                },
              ),
            if (widget.allowCustom)
              ChoiceChip(
                label: const Text('Otro…'),
                selected: _customMode,
                showCheckmark: false,
                onSelected: (sel) {
                  setState(() => _customMode = sel);
                  widget.onChanged(sel ? _custom.text.trim() : '');
                },
              ),
          ],
        ),
        if (_customMode) ...[
          const SizedBox(height: 10),
          TextField(
            controller: _custom,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: widget.customHint),
            onChanged: (v) => widget.onChanged(v.trim()),
          ),
        ],
        if (widget.errorText != null) FieldError(widget.errorText!),
      ],
    );
  }
}

/// Error junto al campo: ícono + texto, para no depender solo del color.
class FieldError extends StatelessWidget {
  const FieldError(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.sm),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(child: Icon(Icons.error_outline, size: 18, color: context.colors.error)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(message, style: TextStyle(color: context.colors.error, fontSize: 13, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Resumen arriba del paso cuando faltan datos: dice cuántos y cuáles.
class FormErrorBanner extends StatelessWidget {
  const FormErrorBanner(this.problems, {super.key});
  final List<String> problems;

  @override
  Widget build(BuildContext context) {
    final n = problems.length;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpace.lg),
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: context.colors.errorSoft,
          borderRadius: BorderRadius.circular(6),
          border: Border(left: BorderSide(color: context.colors.error, width: 4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(child: Icon(Icons.error_outline, color: context.colors.error)),
            const SizedBox(width: AppSpace.md - 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n == 1 ? 'Falta 1 dato para continuar' : 'Faltan $n datos para continuar',
                    style: TextStyle(fontWeight: FontWeight.w700, color: context.colors.ink, fontSize: 15),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  for (final p in problems)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text('· $p', style: TextStyle(color: context.colors.ink, fontSize: 14, height: 1.35)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Filas grises mientras carga la lista: reservan el espacio y evitan saltos.
class OrderListSkeleton extends StatelessWidget {
  const OrderListSkeleton({super.key, this.rows = 5});
  final int rows;

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: context.colors.mutedBg, borderRadius: BorderRadius.circular(3)),
        );
    return Semantics(
      label: 'Cargando pedidos',
      child: ExcludeSemantics(
        child: Column(
          children: [
            for (var i = 0; i < rows; i++)
              Container(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.colors.line))),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          bar(150, 14),
                          const SizedBox(height: 10),
                          bar(200, 18),
                          const SizedBox(height: 8),
                          bar(240, 14),
                        ],
                      ),
                    ),
                    bar(64, 14),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Estado vacío o de error con acción opcional.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: context.colors.green),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: AppText.display(context, size: 22)),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: context.colors.muted, height: 1.4)),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

void showError(BuildContext context, Object e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(e.toString()), backgroundColor: context.colors.error, duration: Duration(seconds: 6)),
  );
}

void showInfo(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// Diálogo de progreso con el paso actual (lo controla un ValueNotifier).
Future<T> runWithProgress<T>(BuildContext context, Future<T> Function(ValueNotifier<String> step) task) async {
  final step = ValueNotifier<String>('Preparando…');
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: Dialog(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Row(
            children: [
              SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.6, color: context.colors.green)),
              const SizedBox(width: 18),
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: step,
                  builder: (_, s, _) => Semantics(liveRegion: true, child: Text(s, style: const TextStyle(fontSize: 16))),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  try {
    return await task(step);
  } finally {
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    step.dispose();
  }
}
