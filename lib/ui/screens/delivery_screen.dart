import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../services/order_flow.dart';
import '../widgets/common.dart';
import '../widgets/signature_box.dart';
import 'done_screen.dart';

/// Entrega de la correa: firma de recibido y PDF final con ambas firmas.
class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key, required this.detail});
  final OrderDetail detail;

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  final _signature = SignatureBox.newController();
  late final TextEditingController _name = TextEditingController(text: widget.detail.order.customerName);
  bool _paid = false;
  bool _showErrors = false;

  @override
  void dispose() {
    _signature.dispose();
    _name.dispose();
    super.dispose();
  }

  bool get _hasBalance => (widget.detail.order.balance ?? 0) > 0;

  Future<void> _submit() async {
    final nameOk = _name.text.trim().length >= 2;
    if (!nameOk || _signature.isEmpty || (_hasBalance && !_paid)) {
      HapticFeedback.mediumImpact();
      setState(() => _showErrors = true);
      return;
    }
    final scope = AppScope.of(context);
    final png = await SignatureBox.export(_signature);
    if (png == null || !mounted) return;
    try {
      final result = await runWithProgress(
        context,
        (step) => OrderFlow(scope.api, scope.settings.value).deliver(widget.detail, _name.text.trim(), png, onStep: (s) => step.value = s),
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => DoneScreen(result: result), fullscreenDialog: true));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<bool> _confirmExit() async {
    if (_signature.isEmpty) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Salir sin entregar?'),
        content: const Text('Se perderá la firma de recibido.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Seguir aquí')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Salir', style: TextStyle(color: context.colors.error)),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.detail.order;
    // canPop: false también desactiva el gesto de deslizar desde el borde en
    // iPhone, que podía sacar al vendedor de la pantalla a mitad de la firma.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmExit() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(title: Text('Entrega · ${o.folio}', style: AppText.display(context, size: 22))),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: context.colors.surface,
              border: Border(top: BorderSide(color: context.colors.line)),
            ),
            child: FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Confirmar entrega y generar PDF'),
            ),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                const SectionLabel('Lo que se entrega'),
                const SizedBox(height: 10),
                SpecTable(
                  [
                    ('Cliente', o.customerName),
                    ('Reloj', o.watchLabel),
                    ('Correa', o.strapSummary),
                    ('Cantidad', '${o.quantity}'),
                    ('Saldo', Fmt.money(o.balance, o.currency)),
                  ],
                  monoKeys: const {'Cantidad', 'Saldo'},
                ),
                if (_hasBalance)
                  CheckboxListTile(
                    value: _paid,
                    onChanged: (v) => setState(() => _paid = v ?? false),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text('El cliente liquidó el saldo de ${Fmt.money(o.balance, o.currency)}'),
                    subtitle: _showErrors && !_paid ? const FieldError('Confirma el pago antes de entregar') : null,
                  ),
                const SizedBox(height: 24),
                const SectionLabel('Firma de recibido'),
                const SizedBox(height: 14),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Nombre de quien recibe *',
                    helperText: 'Si recoge otra persona, escribe su nombre.',
                    errorText: _showErrors && _name.text.trim().length < 2 ? 'Escribe quién recibe' : null,
                  ),
                ),
                const SizedBox(height: 14),
                SignatureBox(controller: _signature, caption: 'Recibo la correa a mi entera satisfacción'),
                if (_showErrors && _signature.isEmpty) const FieldError('Falta la firma de recibido'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
