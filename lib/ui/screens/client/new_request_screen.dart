import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../data/catalog.dart';
import '../../../data/models.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/phone_field.dart';
import '../../widgets/select_field.dart';
import 'request_sent_screen.dart';

/// Solicitud desde casa, en dos pasos: datos y correa → foto y envío.
class NewRequestScreen extends StatefulWidget {
  const NewRequestScreen({super.key});

  @override
  State<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends State<NewRequestScreen> {
  final _draft = RequestDraft()..clientRequestId = const Uuid().v4();
  final _scroll = ScrollController();
  final _name = TextEditingController();
  late final TextEditingController _cc;
  final _phone = TextEditingController();
  final _model = TextEditingController();
  final _notes = TextEditingController();
  bool _ready = false;
  bool _lugUnknown = false;
  int _step = 0;
  bool _showErrors = false;
  bool _sending = false;
  Uint8List? _photo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final scope = AppScope.of(context);
    final user = scope.session.user;
    final phone = PhoneValue.split(user?.phone, scope.settings.value.countryCode);
    _name.text = user?.name ?? '';
    _cc = TextEditingController(text: phone.countryCode);
    _phone.text = phone.national;
  }

  @override
  void dispose() {
    for (final c in [_name, _cc, _phone, _model, _notes]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  PhoneValue get _phoneValue => PhoneValue(_cc.text, _phone.text);

  List<String> get _problems => [
    if (_name.text.trim().length < 2) 'Tu nombre',
    if (_phoneValue.error != null) 'Número de WhatsApp válido',
    if (_draft.watchBrand.isEmpty) 'Marca del reloj',
    if (_draft.strapMaterial.isEmpty) 'Tipo de correa',
    if (_draft.lugWidthMm == null && !_lugUnknown) 'Medida (o «No la sé»)',
  ];

  void _continue() {
    if (_problems.isNotEmpty) {
      HapticFeedback.mediumImpact();
      setState(() => _showErrors = true);
      _scroll.animateTo(0, duration: AppMotion.base(context), curve: Curves.easeOut);
      return;
    }
    _draft
      ..customerName = _name.text
      ..customerPhone = _phoneValue.e164
      ..watchModel = _model.text
      ..notes = _notes.text;
    setState(() => _step = 1);
    _scroll.jumpTo(0);
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 82);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => _photo = bytes);
    } on PlatformException catch (e) {
      if (!mounted) return;
      final denied = e.code == 'camera_access_denied' || e.code == 'photo_access_denied';
      showError(
        context,
        denied ? 'La app no tiene permiso. Actívalo en Ajustes del teléfono.' : 'No se pudo abrir la ${source == ImageSource.camera ? 'cámara' : 'galería'}.',
      );
    }
  }

  Future<void> _send() async {
    final api = AppScope.of(context).api;
    setState(() => _sending = true);
    try {
      final order = await api.sendRequest(_draft);
      var photoFailed = false;
      if (_photo != null) {
        try {
          await api.uploadFile(order.id, OrderFileKind.photo, _photo!);
        } catch (_) {
          photoFailed = true; // la solicitud ya quedó; la foto es opcional
        }
      }
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => RequestSentScreen(order: order, photoFailed: photoFailed)));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step == 1 && !_sending) setState(() => _step = 0);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Nueva solicitud'),
          bottom: PreferredSize(preferredSize: const Size.fromHeight(34), child: _progress(context)),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: AnimatedSwitcher(duration: AppMotion.base(context), child: _step == 0 ? _form(context) : _review(context)),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: _step == 0
                ? GoldButton(label: 'Continuar', icon: Icons.arrow_forward, trailingIcon: true, onPressed: _continue)
                : GoldButton(label: 'Enviar solicitud', icon: Icons.send_outlined, loading: _sending, onPressed: _send),
          ),
        ),
      ),
    );
  }

  Widget _progress(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(
        children: [
          Text('Paso ${_step + 1} de 2', style: AppText.label(context, color: c.gold)),
          const SizedBox(width: 12),
          for (var i = 0; i < 2; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: AppMotion.slow(context),
                height: 5,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  gradient: i <= _step ? AppGradients.gold(context) : null,
                  color: i <= _step ? null : c.mutedBg,
                ),
              ),
            ),
            if (i == 0) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  String? _err(bool bad, String msg) => _showErrors && bad ? msg : null;

  Widget _form(BuildContext context) {
    final problems = _problems;
    void touch() => _showErrors ? setState(() {}) : null;
    return Column(
      key: const ValueKey('form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showErrors && problems.isNotEmpty) FormErrorBanner(problems),
        const SectionLabel('Tus datos'),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: 'Nombre completo', prefixIcon: const Icon(Icons.person_outline), errorText: _err(_name.text.trim().length < 2, 'Escribe tu nombre')),
          onChanged: (_) => touch(),
        ),
        const SizedBox(height: AppSpace.field),
        PhoneField(cc: _cc, number: _phone, errorText: _showErrors ? _phoneValue.error : null, onChanged: touch),
        const SizedBox(height: 28),
        const SectionLabel('Características de la correa'),
        const SizedBox(height: 12),
        SelectField<String>(
          label: 'Marca del reloj',
          icon: Icons.watch_outlined,
          options: Catalog.brands,
          value: _draft.watchBrand.isEmpty ? null : _draft.watchBrand,
          allowCustom: true,
          customParse: (s) => s,
          errorText: _err(_draft.watchBrand.isEmpty, 'Elige la marca'),
          onChanged: (v) => setState(() => _draft.watchBrand = v ?? ''),
        ),
        const SizedBox(height: AppSpace.field),
        TextField(
          controller: _model,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Modelo (opcional)', hintText: 'p. ej. Prospex SPB143', prefixIcon: Icon(Icons.tag)),
        ),
        const SizedBox(height: AppSpace.field),
        SelectField<String>(
          label: 'Tipo de correa',
          icon: Icons.layers_outlined,
          options: Catalog.materials,
          value: _draft.strapMaterial.isEmpty ? null : _draft.strapMaterial,
          allowCustom: true,
          customParse: (s) => s,
          errorText: _err(_draft.strapMaterial.isEmpty, 'Elige el tipo de correa'),
          onChanged: (v) => setState(() => _draft.strapMaterial = v ?? ''),
        ),
        const SizedBox(height: AppSpace.field),
        // -1 = «No la sé»: la medida queda vacía y la miden en tienda.
        SelectField<double>(
          label: 'Medida entre asas',
          icon: Icons.straighten,
          options: const [...Catalog.lugWidths, -1],
          value: _lugUnknown ? -1 : _draft.lugWidthMm,
          display: (v) => v < 0 ? 'No la sé, que la midan en tienda' : '${Fmt.mm(v)} mm',
          helperText: 'Es el ancho donde la correa se une al reloj',
          errorText: _err(_draft.lugWidthMm == null && !_lugUnknown, 'Elige la medida o «No la sé»'),
          onChanged: (v) => setState(() {
            _lugUnknown = v != null && v < 0;
            _draft.lugWidthMm = _lugUnknown ? null : v;
          }),
        ),
        const SizedBox(height: AppSpace.field),
        SelectField<String>(
          label: 'Color (opcional)',
          icon: Icons.palette_outlined,
          options: Catalog.colors,
          value: _draft.strapColor.isEmpty ? null : _draft.strapColor,
          allowCustom: true,
          customParse: (s) => s,
          onChanged: (v) => setState(() => _draft.strapColor = v ?? ''),
        ),
        const SizedBox(height: AppSpace.field),
        SelectField<String>(
          label: 'Largo (opcional)',
          icon: Icons.height,
          options: Catalog.lengths,
          value: _draft.strapLength.isEmpty ? null : _draft.strapLength,
          onChanged: (v) => setState(() => _draft.strapLength = v ?? ''),
        ),
        const SizedBox(height: AppSpace.field),
        TextField(
          controller: _notes,
          minLines: 2,
          maxLines: 4,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Comentarios (opcional)', hintText: 'Hebilla, costura, presupuesto…', alignLabelWithHint: true),
        ),
      ],
    );
  }

  Widget _review(BuildContext context) {
    final c = context.colors;
    final d = _draft;
    return Column(
      key: const ValueKey('review'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Foto de tu reloj (opcional)'),
        const SizedBox(height: 6),
        Text('Nos ayuda a encontrar la correa correcta. Que se vean las asas y la correa actual.', style: TextStyle(color: c.muted, height: 1.4)),
        const SizedBox(height: 12),
        if (_photo != null)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: AspectRatio(aspectRatio: 4 / 3, child: Image.memory(_photo!, fit: BoxFit.cover)),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  tooltip: 'Quitar foto',
                  style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _photo = null),
                ),
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(child: _PhotoButton(icon: Icons.photo_camera_outlined, label: 'Tomar foto', onTap: () => _pick(ImageSource.camera))),
              const SizedBox(width: 12),
              Expanded(child: _PhotoButton(icon: Icons.photo_library_outlined, label: 'Galería', onTap: () => _pick(ImageSource.gallery))),
            ],
          ),
        const SizedBox(height: 28),
        const SectionLabel('Resumen'),
        const SizedBox(height: 10),
        SpecTable([
          ('Cliente', d.customerName.trim()),
          ('WhatsApp', Fmt.phone(d.customerPhone)),
          ('Reloj', [d.watchBrand, d.watchModel.trim()].where((s) => s.isNotEmpty).join(' ')),
          ('Correa', d.strapMaterial),
          ('Medida', d.lugWidthMm == null ? 'La miden en tienda' : '${Fmt.mm(d.lugWidthMm!)} mm'),
          if (d.strapColor.isNotEmpty) ('Color', d.strapColor),
          if (d.strapLength.isNotEmpty) ('Largo', d.strapLength),
          if (d.notes.trim().isNotEmpty) ('Comentarios', d.notes.trim()),
        ]),
        const SizedBox(height: 16),
        Row(
          children: [
            Text('Origen de la solicitud', style: TextStyle(color: c.muted)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: c.goldSoft, borderRadius: BorderRadius.circular(99)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi, size: 15, color: c.gold),
                  const SizedBox(width: 6),
                  Text('Cliente · En línea', style: AppText.label(context, color: c.gold, size: 13)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'La tienda revisa tu solicitud, te confirma precio y fecha por WhatsApp y te avisa cuando la correa esté lista.',
          style: TextStyle(color: c.muted, fontSize: 13.5, height: 1.45),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _sending ? null : () => setState(() => _step = 0),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Corregir datos'),
        ),
      ],
    );
  }
}

class _PhotoButton extends StatelessWidget {
  const _PhotoButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: c.goldSoft, shape: BoxShape.circle),
            child: Icon(icon, color: c.gold),
          ),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
