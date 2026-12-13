import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../services/order_flow.dart';
import '../widgets/common.dart';
import '../widgets/signature_box.dart';
import 'done_screen.dart';

class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  static const _steps = ['Cliente', 'Reloj', 'Correa', 'Firma'];

  final _draft = OrderDraft()..clientRequestId = const Uuid().v4();
  final _scroll = ScrollController();
  final _signature = SignatureBox.newController();
  int _step = 0;
  bool _showErrors = false;

  // Campos de texto
  final _name = TextEditingController();
  final _phone = TextEditingController();
  late final TextEditingController _cc;
  final _email = TextEditingController();
  final _model = TextEditingController();
  final _reference = TextEditingController();
  final _notes = TextEditingController();
  final _price = TextEditingController();
  final _deposit = TextEditingController();
  final _signer = TextEditingController();
  final _customLug = TextEditingController();
  bool _signerEdited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ccReady) {
      _cc = TextEditingController(text: AppScope.of(context).settings.value.countryCode);
      _ccReady = true;
    }
  }

  bool _ccReady = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _cc, _email, _model, _reference, _notes, _price, _deposit, _signer, _customLug]) {
      c.dispose();
    }
    _signature.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ---------- Validación por paso ----------

  String get _phoneDigits => _phone.text.replaceAll(RegExp(r'\D'), '');
  String get _ccDigits => _cc.text.replaceAll(RegExp(r'\D'), '');

  String? get _nameError => _name.text.trim().length < 2 ? 'Escribe el nombre completo' : null;
  String? get _phoneError {
    if (_ccDigits.isEmpty) return 'Falta la lada del país';
    if (_ccDigits == '52' && _phoneDigits.length != 10) return 'El número de México lleva 10 dígitos';
    if (_phoneDigits.length < 7 || _phoneDigits.length > 12) return 'Número no válido';
    return null;
  }

  String? get _emailError {
    final e = _email.text.trim();
    if (e.isEmpty) return null;
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e) ? null : 'Correo no válido';
  }

  String? get _consentError => _draft.whatsappConsent ? null : 'Necesitamos su autorización para enviarle el PDF';
  String? get _brandError => _draft.watchBrand.trim().isEmpty ? 'Elige o escribe la marca' : null;
  String? get _materialError => _draft.strapMaterial.trim().isEmpty ? 'Elige el material' : null;
  String? get _lugError => _draft.lugWidthMm == null ? 'Indica el ancho entre asas' : null;
  String? get _depositError {
    if (_draft.price != null && _draft.deposit != null && _draft.deposit! > _draft.price!) {
      return 'El anticipo no puede ser mayor que el precio';
    }
    return null;
  }

  String? get _signerError => _signer.text.trim().length < 2 ? 'Escribe quién firma' : null;

  /// Lo que falta en cada paso, en palabras del usuario (para el aviso de arriba).
  List<String> _problems(int s) => [
        ...switch (s) {
          0 => [
              if (_nameError != null) 'Nombre del cliente',
              if (_phoneError != null) 'Número de WhatsApp válido',
              if (_emailError != null) 'Correo válido (o déjalo vacío)',
              if (_consentError != null) 'Autorización para enviarle el PDF por WhatsApp',
            ],
          1 => [if (_brandError != null) 'Marca del reloj'],
          2 => [
              if (_materialError != null) 'Material de la correa',
              if (_lugError != null) 'Ancho entre asas',
            ],
          _ => [
              if (_depositError != null) 'Anticipo menor o igual al precio',
              if (_signerError != null) 'Nombre de quien firma',
              if (_signature.isEmpty) 'Firma del cliente',
            ],
        },
      ];

  bool _stepValid(int s) => _problems(s).isEmpty;

  void _syncDraft() {
    _draft
      ..customerName = _name.text
      ..customerPhone = '+$_ccDigits$_phoneDigits'
      ..customerEmail = _email.text
      ..watchModel = _model.text
      ..watchReference = _reference.text
      ..notes = _notes.text
      ..price = double.tryParse(_price.text.replaceAll(',', ''))
      ..deposit = double.tryParse(_deposit.text.replaceAll(',', ''))
      ..confirmSignerName = _signer.text;
  }

  void _next() {
    _syncDraft();
    if (!_stepValid(_step)) {
      // El aviso con la lista de lo que falta queda arriba: subimos para que se vea.
      HapticFeedback.mediumImpact();
      setState(() => _showErrors = true);
      _scrollToTop();
      return;
    }
    if (_step == 0 && !_signerEdited) _signer.text = _name.text.trim();
    if (_step < _steps.length - 1) {
      HapticFeedback.selectionClick();
      setState(() {
        _step++;
        _showErrors = false;
      });
      _scrollToTop();
    } else {
      _submit();
    }
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).maybePop();
    } else {
      _syncDraft();
      setState(() {
        _step--;
        _showErrors = false;
      });
      _scrollToTop();
    }
  }

  /// Al cambiar de paso, quita el foco del teclado y vuelve arriba
  /// cuando ya se construyó el paso nuevo.
  void _scrollToTop() {
    FocusScope.of(context).unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  Future<void> _submit() async {
    final scope = AppScope.of(context);
    final png = await SignatureBox.export(_signature);
    if (png == null || !mounted) return;
    _syncDraft();
    try {
      final result = await runWithProgress(
        context,
        (step) => OrderFlow(scope.api, scope.settings.value).confirm(_draft, png, onStep: (s) => step.value = s),
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => DoneScreen(result: result)));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<bool> _confirmExit() async {
    final dirty = _name.text.isNotEmpty || _draft.watchBrand.isNotEmpty || _signature.isNotEmpty;
    if (!dirty) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Salir sin guardar?'),
        content: const Text('Se perderán los datos capturados de esta correa.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Seguir capturando')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Salir', style: TextStyle(color: context.colors.error))),
        ],
      ),
    );
    return leave ?? false;
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_step > 0) {
          _back();
        } else if (await _confirmExit() && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Nueva correa', style: AppText.display(context, size: 22)),
          leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).maybePop()),
          bottom: PreferredSize(preferredSize: const Size.fromHeight(46), child: _progress()),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: AnimatedSwitcher(
                        duration: AppMotion.base(context),
                        child: KeyedSubtree(
                          key: ValueKey(_step),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_showErrors && _problems(_step).isNotEmpty) FormErrorBanner(_problems(_step)),
                              _stepBody(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _bottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _progress() => Semantics(
        label: 'Paso ${_step + 1} de ${_steps.length}: ${_steps[_step]}',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Row(
            children: [
              for (var i = 0; i < _steps.length; i++) ...[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedContainer(
                        duration: AppMotion.slow(context),
                        curve: Curves.easeOutCubic,
                        height: i == _step ? 4 : 3,
                        color: i <= _step ? context.colors.green : context.colors.line,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (i < _step) ...[
                            Icon(Icons.check, size: 14, color: context.colors.green),
                            const SizedBox(width: 2),
                          ] else
                            Text('${i + 1} ', style: AppText.label(context, color: i == _step ? context.colors.green : context.colors.muted)),
                          Flexible(
                            child: Text(
                              _steps[i].toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                              style: AppText.label(context, color: i <= _step ? context.colors.green : context.colors.muted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (i < _steps.length - 1) const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      );

  Widget _bottomBar() => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(color: context.colors.paper, border: Border(top: BorderSide(color: context.colors.line))),
        child: Row(
          children: [
            if (_step > 0) ...[
              Expanded(flex: 2, child: OutlinedButton(onPressed: _back, child: const Text('Atrás'))),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 3,
              child: FilledButton.icon(
                onPressed: _next,
                icon: Icon(_step == _steps.length - 1 ? Icons.picture_as_pdf_outlined : Icons.arrow_forward),
                label: Text(
                  _step == _steps.length - 1 ? 'Confirmar y generar PDF' : 'Siguiente: ${_steps[_step + 1]}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _stepBody() => switch (_step) {
        0 => _customerStep(),
        1 => _watchStep(),
        2 => _strapStep(),
        _ => _signStep(),
      };

  String? _err(String? e) => _showErrors ? e : null;

  Widget _gap([double h = 18]) => SizedBox(height: h);

  Widget _customerStep() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Tipo de solicitud'),
          _gap(12),
          SegmentedButton<OrderKind>(
            segments: [
              for (final k in OrderKind.values)
                ButtonSegment(value: k, label: Text(k.label), icon: Icon(k == OrderKind.reserva ? Icons.inventory_2_outlined : Icons.local_shipping_outlined)),
            ],
            selected: {_draft.kind},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _draft.kind = s.first),
          ),
          _gap(6),
          Text(_draft.kind.description, style: TextStyle(color: context.colors.muted, fontSize: 13)),
          _gap(26),
          const SectionLabel('Datos del cliente'),
          _gap(14),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(labelText: 'Nombre completo *', errorText: _err(_nameError)),
            onChanged: (_) => _showErrors ? setState(() {}) : null,
          ),
          _gap(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
                child: TextField(
                  controller: _cc,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                  decoration: const InputDecoration(labelText: 'Lada', prefixText: '+'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumberNational],
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')), LengthLimitingTextInputFormatter(14)],
                  decoration: InputDecoration(
                    labelText: 'WhatsApp *',
                    hintText: '55 1234 5678',
                    prefixIcon: const Icon(Icons.chat_outlined),
                    errorText: _err(_phoneError),
                  ),
                  onChanged: (_) => _showErrors ? setState(() {}) : null,
                ),
              ),
            ],
          ),
          _gap(),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(labelText: 'Correo (opcional)', errorText: _err(_emailError)),
          ),
          _gap(14),
          CheckboxListTile(
            value: _draft.whatsappConsent,
            onChanged: (v) => setState(() => _draft.whatsappConsent = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('El cliente acepta recibir su comprobante y avisos de este pedido por WhatsApp'),
            subtitle: _err(_consentError) != null
                ? FieldError(_consentError!)
                : const Text('Sus datos se usan solo para gestionar el pedido.'),
          ),
        ],
      );

  Widget _watchStep() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Reloj del cliente'),
          _gap(14),
          ChoiceField(
            label: 'Marca',
            required: true,
            options: Catalog.brands,
            value: _draft.watchBrand,
            customHint: 'Escribe la marca',
            errorText: _err(_brandError),
            onChanged: (v) => setState(() => _draft.watchBrand = v),
          ),
          _gap(22),
          TextField(
            controller: _model,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Modelo (opcional)', hintText: 'p. ej. Presage, Eco-Drive, G-Shock GA-2100'),
          ),
          _gap(),
          TextField(
            controller: _reference,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Referencia o número de serie (opcional)', hintText: 'Viene grabado en la tapa'),
          ),
        ],
      );

  Widget _strapStep() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Especificaciones de la correa'),
          _gap(14),
          ChoiceField(
            label: 'Material',
            required: true,
            options: Catalog.materials,
            value: _draft.strapMaterial,
            errorText: _err(_materialError),
            onChanged: (v) => setState(() => _draft.strapMaterial = v),
          ),
          _gap(22),
          _widthPicker(
            label: 'Ancho entre asas *',
            value: _draft.lugWidthMm,
            error: _err(_lugError),
            onChanged: (v) => setState(() {
              _draft.lugWidthMm = v;
              _draft.buckleWidthMm ??= v == null ? null : (v - 2 >= 10 ? v - 2 : v);
            }),
            withCustom: true,
          ),
          _gap(22),
          _widthPicker(
            label: 'Ancho en hebilla',
            value: _draft.buckleWidthMm,
            onChanged: (v) => setState(() => _draft.buckleWidthMm = v),
          ),
          _gap(22),
          ChoiceField(
            label: 'Largo',
            options: Catalog.lengths,
            value: _draft.strapLength,
            customHint: 'p. ej. 125/80 mm',
            onChanged: (v) => setState(() => _draft.strapLength = v),
          ),
          _gap(22),
          ChoiceField(label: 'Color', options: Catalog.colors, value: _draft.strapColor, onChanged: (v) => setState(() => _draft.strapColor = v)),
          _gap(22),
          ChoiceField(label: 'Costura', options: Catalog.stitching, value: _draft.stitchingColor, onChanged: (v) => setState(() => _draft.stitchingColor = v)),
          _gap(22),
          ChoiceField(label: 'Tipo de cierre', options: Catalog.clasps, value: _draft.claspType, onChanged: (v) => setState(() => _draft.claspType = v)),
          _gap(22),
          ChoiceField(label: 'Acabado de herrajes', options: Catalog.finishes, value: _draft.hardwareFinish, onChanged: (v) => setState(() => _draft.hardwareFinish = v)),
          _gap(16),
          SwitchListTile(
            value: _draft.quickRelease,
            onChanged: (v) => setState(() => _draft.quickRelease = v),
            contentPadding: EdgeInsets.zero,
            title: const Text('Pasadores de liberación rápida'),
            subtitle: const Text('Para cambiar la correa sin herramienta'),
          ),
          const Divider(),
          _gap(8),
          Row(
            children: [
              Expanded(child: Text('CANTIDAD', style: AppText.label(context))),
              IconButton.outlined(
                onPressed: _draft.quantity > 1 ? () => setState(() => _draft.quantity--) : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(width: 48, child: Text('${_draft.quantity}', textAlign: TextAlign.center, style: AppText.mono(context, size: 20))),
              IconButton.outlined(
                onPressed: _draft.quantity < 20 ? () => setState(() => _draft.quantity++) : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          _gap(),
          TextField(
            controller: _notes,
            maxLines: 3,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Notas (opcional)', hintText: 'Detalles especiales, grabado, preferencia de proveedor…'),
          ),
        ],
      );

  Widget _widthPicker({
    required String label,
    required double? value,
    required ValueChanged<double?> onChanged,
    String? error,
    bool withCustom = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(label.toUpperCase(), style: AppText.label(context))),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final w in Catalog.lugWidths)
              ChoiceChip(
                label: Text('${Fmt.mm(w)} mm', style: AppText.mono(context, size: 14, color: value == w ? context.colors.onGreen : context.colors.ink)),
                selected: value == w,
                showCheckmark: false,
                onSelected: (sel) {
                  if (withCustom) _customLug.clear();
                  onChanged(sel ? w : null);
                },
              ),
          ],
        ),
        if (withCustom) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: 220,
            child: TextField(
              controller: _customLug,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(4)],
              decoration: const InputDecoration(labelText: 'Otra medida', suffixText: 'mm', isDense: true),
              onChanged: (t) {
                final v = double.tryParse(t);
                if (v != null && v >= 6 && v <= 40) onChanged(v);
              },
            ),
          ),
        ],
        if (error != null) FieldError(error),
      ],
    );
  }

  Widget _signStep() {
    final settings = AppScope.of(context).settings.value;
    _syncDraft();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Importe y entrega'),
        _gap(14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: const InputDecoration(labelText: 'Precio', prefixText: r'$ ', suffixText: 'MXN'),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _deposit,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: InputDecoration(labelText: 'Anticipo', prefixText: r'$ ', suffixText: 'MXN', errorText: _depositError),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        _gap(10),
        Row(
          children: [
            Text('SALDO', style: AppText.label(context)),
            const Spacer(),
            Text(Fmt.money(_draft.balance), style: AppText.mono(context, size: 18, weight: FontWeight.w600, color: context.colors.green)),
          ],
        ),
        _gap(14),
        OutlinedButton.icon(
          onPressed: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: _draft.estimatedDate ?? now.add(const Duration(days: 7)),
              firstDate: DateTime(now.year, now.month, now.day),
              lastDate: now.add(const Duration(days: 365)),
              helpText: 'Fecha estimada de entrega',
            );
            if (picked != null) setState(() => _draft.estimatedDate = picked);
          },
          icon: const Icon(Icons.event_outlined),
          label: Text(_draft.estimatedDate == null ? 'Fecha estimada de entrega (opcional)' : 'Entrega estimada: ${Fmt.date(_draft.estimatedDate)}'),
        ),
        _gap(28),
        const SectionLabel('Resumen'),
        SpecTable(
          [
            ('Cliente', '${_draft.customerName.trim()} · ${Fmt.phone(_draft.customerPhone)}'),
            ('Reloj', [_draft.watchBrand, _draft.watchModel.trim()].where((s) => s.isNotEmpty).join(' ')),
            ('Correa', [_draft.strapMaterial, if (_draft.strapColor.isNotEmpty) _draft.strapColor].join(' · ')),
            ('Medidas', '${_draft.lugWidthMm == null ? '—' : Fmt.mm(_draft.lugWidthMm!)} mm asas'
                '${_draft.buckleWidthMm == null ? '' : ' / ${Fmt.mm(_draft.buckleWidthMm!)} mm hebilla'}'
                '${_draft.strapLength.isEmpty ? '' : ' · ${_draft.strapLength}'}'),
            if (_draft.claspType.isNotEmpty) ('Cierre', _draft.claspType),
            ('Cantidad', '${_draft.quantity}'),
          ],
          monoKeys: const {'Medidas', 'Cantidad'},
        ),
        _gap(10),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text('CONDICIONES DEL PEDIDO', style: AppText.label(context)),
            children: [Text(settings.terms, style: TextStyle(color: context.colors.muted, height: 1.45, fontSize: 13.5))],
          ),
        ),
        _gap(18),
        const SectionLabel('Firma para confirmar'),
        _gap(14),
        TextField(
          controller: _signer,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: 'Nombre de quien firma *', errorText: _err(_signerError)),
          onChanged: (_) => _signerEdited = true,
        ),
        _gap(14),
        SignatureBox(controller: _signature, caption: 'Acepto el pedido y las condiciones'),
        if (_showErrors && _signature.isEmpty) const FieldError('Falta la firma del cliente'),
      ],
    );
  }
}
