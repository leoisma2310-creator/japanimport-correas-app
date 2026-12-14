import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../data/models.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/phone_field.dart';
import '../new_order_screen.dart';

/// «Registrar cliente presencial»: buscar al cliente por teléfono o nombre y
/// seguir con su pedido, o darlo de alta si es nuevo.
class WalkInScreen extends StatefulWidget {
  const WalkInScreen({super.key});

  @override
  State<WalkInScreen> createState() => _WalkInScreenState();
}

class _WalkInScreenState extends State<WalkInScreen> {
  final _q = TextEditingController();
  Timer? _debounce;
  List<Customer>? _results;
  Object? _error;
  bool _loading = false;
  int _req = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _search();
    }
  }

  @override
  void dispose() {
    _q.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _search() async {
    final id = ++_req;
    setState(() => _loading = true);
    try {
      final r = await AppScope.of(context).api.searchCustomers(_q.text);
      if (mounted && id == _req) setState(() { _results = r; _error = null; });
    } catch (e) {
      if (mounted && id == _req) setState(() => _error = e);
    } finally {
      if (mounted && id == _req) setState(() => _loading = false);
    }
  }

  void _onChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _search);
  }

  Future<void> _startOrder(Customer c) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => NewOrderScreen(customer: c)));
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _newCustomer() async {
    final digits = _q.text.replaceAll(RegExp(r'\D'), '');
    final created = await showModalBottomSheet<Customer>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _NewCustomerSheet(initialPhone: digits.length >= 7 ? digits : '', initialName: digits.isEmpty ? _q.text.trim() : ''),
    );
    if (created != null && mounted) await _startOrder(created);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final results = _results;
    return Scaffold(
      appBar: AppBar(title: const Text('Cliente presencial')),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Registrar cliente presencial', style: AppText.serif(context, size: 26)),
                  const SizedBox(height: 6),
                  Text('Busca al cliente por su teléfono o nombre. Si no aparece, regístralo.', style: TextStyle(color: c.muted, height: 1.4)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _q,
                    onChanged: _onChanged,
                    autofocus: true,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Teléfono o nombre',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _q.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Limpiar',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _q.clear();
                                _onChanged('');
                              },
                            ),
                    ),
                  ),
                  SizedBox(
                    height: 14,
                    child: _loading ? const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator(minHeight: 2)) : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: results == null && _error != null
                  ? Center(
                      child: EmptyState(
                        icon: Icons.wifi_off,
                        title: 'No se pudo buscar',
                        message: _error.toString(),
                        action: OutlinedButton(onPressed: _search, child: const Text('Reintentar')),
                      ),
                    )
                  : results == null
                  ? const SizedBox()
                  : results.isEmpty
                  ? Center(
                      child: EmptyState(
                        icon: Icons.person_search_outlined,
                        title: 'Sin coincidencias',
                        message: _q.text.isEmpty ? 'Aún no hay clientes registrados.' : 'Nadie coincide con «${_q.text.trim()}». Regístralo como cliente nuevo.',
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      itemCount: results.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        if (i == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: SectionLabel(_q.text.isEmpty ? 'Clientes recientes' : 'Resultados (${results.length})'),
                          );
                        }
                        return CustomerTile(customer: results[i - 1], onTap: () => _startOrder(results[i - 1]), actionLabel: 'Seleccionar');
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: GoldButton(label: 'Registrar cliente nuevo', icon: Icons.person_add_alt_1_outlined, onPressed: _newCustomer),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta de cliente: nombre, teléfono, pedidos y si tiene cuenta en la app.
class CustomerTile extends StatelessWidget {
  const CustomerTile({super.key, required this.customer, this.onTap, this.actionLabel, this.trailing});
  final Customer customer;
  final VoidCallback? onTap;
  final String? actionLabel;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cu = customer;
    final initials = cu.name.trim().split(RegExp(r'\s+')).take(2).map((w) => w.isEmpty ? '' : w[0].toUpperCase()).join();
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.goldSoft, shape: BoxShape.circle),
            child: Text(initials, style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(cu.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                    if (cu.hasAccount) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.verified_user_outlined, size: 15, color: c.gold, semanticLabel: 'Tiene cuenta en la app'),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(Fmt.phone(cu.phone), style: AppText.mono(context, size: 14, weight: FontWeight.w500, color: c.muted)),
                const SizedBox(height: 2),
                Text(
                  cu.orderCount == 0
                      ? 'Sin pedidos'
                      : '${cu.orderCount} ${cu.orderCount == 1 ? 'pedido' : 'pedidos'}${cu.openCount > 0 ? ' · ${cu.openCount} en curso' : ''}',
                  style: TextStyle(color: c.hint, fontSize: 13),
                ),
              ],
            ),
          ),
          ?trailing,
          if (actionLabel != null) ...[
            const SizedBox(width: 6),
            Text(actionLabel!, style: TextStyle(color: c.gold, fontWeight: FontWeight.w700)),
            Icon(Icons.chevron_right, color: c.gold),
          ],
        ],
      ),
    );
  }
}

class _NewCustomerSheet extends StatefulWidget {
  const _NewCustomerSheet({required this.initialPhone, required this.initialName});
  final String initialPhone;
  final String initialName;

  @override
  State<_NewCustomerSheet> createState() => _NewCustomerSheetState();
}

class _NewCustomerSheetState extends State<_NewCustomerSheet> {
  late final _name = TextEditingController(text: widget.initialName);
  late final TextEditingController _cc;
  late final _phone = TextEditingController();
  final _email = TextEditingController();
  bool _ready = false;
  bool _showErrors = false;
  bool _busy = false;
  String? _serverError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final cc = AppScope.of(context).settings.value.countryCode;
    _cc = TextEditingController(text: cc);
    var p = widget.initialPhone;
    if (p.startsWith(cc) && p.length > 10) p = p.substring(cc.length);
    _phone.text = p;
  }

  @override
  void dispose() {
    for (final c in [_name, _cc, _phone, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  PhoneValue get _pv => PhoneValue(_cc.text, _phone.text);
  String? get _emailError {
    final e = _email.text.trim();
    return e.isEmpty || RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e) ? null : 'Correo no válido';
  }

  Future<void> _save() async {
    if (_name.text.trim().length < 2 || _pv.error != null || _emailError != null) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() {
      _busy = true;
      _serverError = null;
    });
    try {
      final c = await AppScope.of(context).api.createCustomer(name: _name.text, phone: _pv.e164, email: _email.text);
      if (mounted) Navigator.pop(context, c);
    } catch (e) {
      if (mounted) setState(() => _serverError = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Cliente nuevo', style: AppText.serif(context, size: 24)),
            const SizedBox(height: 16),
            if (_serverError != null) FormErrorBanner.message(_serverError!),
            TextField(
              controller: _name,
              autofocus: widget.initialName.isEmpty,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Nombre completo',
                prefixIcon: const Icon(Icons.person_outline),
                errorText: _showErrors && _name.text.trim().length < 2 ? 'Escribe el nombre completo' : null,
              ),
            ),
            const SizedBox(height: AppSpace.field),
            PhoneField(cc: _cc, number: _phone, errorText: _showErrors ? _pv.error : null, onChanged: () => _showErrors ? setState(() {}) : null),
            const SizedBox(height: AppSpace.field),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(labelText: 'Correo (opcional)', prefixIcon: const Icon(Icons.mail_outline), errorText: _showErrors ? _emailError : null),
            ),
            const SizedBox(height: 20),
            GoldButton(label: 'Guardar y continuar', loading: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
