import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Campo tipo «desplegable»: al tocarlo abre una hoja con las opciones.
/// Con [allowCustom] la última opción es «Otra…» para escribir un valor propio.
class SelectField<T> extends StatelessWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.display,
    this.icon,
    this.errorText,
    this.helperText,
    this.allowCustom = false,
    this.customParse,
  });

  final String label;
  final List<T> options;
  final T? value;
  final ValueChanged<T?> onChanged;

  /// Cómo se muestra cada opción (por defecto, toString()).
  final String Function(T)? display;
  final IconData? icon;
  final String? errorText;
  final String? helperText;
  final bool allowCustom;

  /// Convierte el texto escrito en «Otra…» en un valor (obligatorio si [allowCustom]).
  final T? Function(String)? customParse;

  String _show(T v) => display?.call(v) ?? v.toString();

  Future<void> _open(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final c = context.colors;
    const custom = Object();
    final picked = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(label, style: AppText.serif(context, size: 22)),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 12),
                  children: [
                    for (final o in options)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                        title: Text(_show(o), style: TextStyle(fontWeight: o == value ? FontWeight.w700 : FontWeight.w500)),
                        trailing: o == value ? Icon(Icons.check, color: c.gold) : null,
                        onTap: () => Navigator.pop(sheet, (o,)),
                      ),
                    if (allowCustom)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                        leading: Icon(Icons.edit_outlined, color: c.gold),
                        title: const Text('Otra…'),
                        onTap: () => Navigator.pop(sheet, custom),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !context.mounted) return;
    if (identical(picked, custom)) {
      final text = await _askCustom(context);
      if (text != null && text.trim().isNotEmpty) onChanged(customParse?.call(text.trim()));
      return;
    }
    // Cada opción va envuelta en un registro: así una opción puede valer null.
    onChanged((picked as (T,)).$1);
  }

  Future<String?> _askCustom(BuildContext context) {
    final ctrl = TextEditingController(text: value != null && !options.contains(value) ? _show(value as T) : '');
    return showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(label),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Escribe el valor'),
          onSubmitted: (v) => Navigator.pop(d, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(d, ctrl.text), child: const Text('Listo')),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = value == null ? null : _show(value as T);
    return Semantics(
      button: true,
      label: '$label: ${text ?? 'sin elegir'}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => _open(context),
        child: InputDecorator(
          isEmpty: text == null,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: icon == null ? null : Icon(icon),
            suffixIcon: Icon(Icons.expand_more, color: c.muted),
            errorText: errorText,
            helperText: helperText,
          ),
          child: Text(text ?? '', style: TextStyle(fontSize: 16, color: c.ink)),
        ),
      ),
    );
  }
}
