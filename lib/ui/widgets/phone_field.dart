import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Teléfono internacional: lada del país + número, como lo guarda el servidor
/// (+5215512345678 → «52» y «15512345678»).
class PhoneValue {
  PhoneValue(this.countryCode, this.national);

  final String countryCode;
  final String national;

  String get cc => countryCode.replaceAll(RegExp(r'\D'), '');
  String get digits => national.replaceAll(RegExp(r'\D'), '');

  /// Formato del servidor: `+<lada><número>`.
  String get e164 => '+$cc$digits';

  /// Mensaje de error, o nulo si el número es válido.
  String? get error {
    if (cc.isEmpty) return 'Falta la lada del país';
    if (cc == '52' && digits.length != 10) return 'El número de México lleva 10 dígitos';
    if (digits.length < 7 || digits.length > 12) return 'Número no válido';
    return null;
  }

  /// Separa un número guardado en lada y número usando la lada por defecto.
  static PhoneValue split(String? stored, String defaultCc) {
    final s = (stored ?? '').replaceAll(RegExp(r'[^\d+]'), '');
    if (s.startsWith('+$defaultCc')) return PhoneValue(defaultCc, s.substring(defaultCc.length + 1));
    if (s.startsWith('+')) return PhoneValue('', s.substring(1));
    return PhoneValue(defaultCc, s);
  }
}

/// Dos campos en fila: «+ lada» y «número de WhatsApp».
class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.cc,
    required this.number,
    this.label = 'WhatsApp',
    this.errorText,
    this.onChanged,
    this.textInputAction = TextInputAction.next,
  });

  final TextEditingController cc;
  final TextEditingController number;
  final String label;
  final String? errorText;
  final VoidCallback? onChanged;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
          child: TextField(
            controller: cc,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
            decoration: const InputDecoration(labelText: 'Lada', prefixText: '+ '),
            onChanged: (_) => onChanged?.call(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: number,
            keyboardType: TextInputType.phone,
            textInputAction: textInputAction,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d ]')), LengthLimitingTextInputFormatter(16)],
            decoration: InputDecoration(
              labelText: label,
              hintText: '55 1234 5678',
              prefixIcon: const Icon(Icons.chat_outlined),
              errorText: errorText,
            ),
            onChanged: (_) => onChanged?.call(),
          ),
        ),
      ],
    );
  }
}
