import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';

/// Logotipo: el reloj dorado con su correa.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 120});
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Image.asset('assets/brand/logo.png', height: height, filterQuality: FilterQuality.medium),
  );
}

/// «JAPANIMPORT» en versalitas espaciadas, con el subtítulo opcional.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.size = 22, this.subtitle});
  final double size;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: subtitle == null ? 'JapanImport' : 'JapanImport, $subtitle',
      excludeSemantics: true,
      child: Column(
        children: [
          Text('JAPANIMPORT', textAlign: TextAlign.center, style: AppText.brand(context, size: size)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppText.brand(context, size: 11, color: context.colors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Botón principal: degradado dorado, texto oscuro. Con [loading] muestra un
/// indicador y no responde.
class GoldButton extends StatelessWidget {
  const GoldButton({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.trailingIcon = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  /// El ícono va después del texto («Continuar →»).
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null && !loading;
    final radius = BorderRadius.circular(AppRadius.md);
    final fg = enabled ? c.onGold : c.muted;
    final iconW = icon == null ? null : Icon(icon, size: 20, color: fg);
    return Semantics(
      button: true,
      enabled: enabled,
      label: loading ? '$label, cargando' : label,
      excludeSemantics: true,
      child: AnimatedOpacity(
        duration: AppMotion.fast(context),
        opacity: enabled || loading ? 1 : 0.55,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: enabled || loading ? AppGradients.gold(context) : null,
            color: enabled || loading ? null : c.mutedBg,
            boxShadow: enabled ? [BoxShadow(color: c.gold.withValues(alpha: 0.22), blurRadius: 18, offset: const Offset(0, 6))] : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: enabled
                  ? () {
                      HapticFeedback.lightImpact();
                      onPressed!();
                    }
                  : null,
              child: SizedBox(
                height: 54,
                child: Center(
                  child: loading
                      ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: c.onGold))
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (iconW != null && !trailingIcon) ...[iconW, const SizedBox(width: 10)],
                            Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 16, letterSpacing: 0.2)),
                            if (iconW != null && trailingIcon) ...[const SizedBox(width: 10), iconW],
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Seguimiento de 4 pasos que ve el cliente: Recibida → En pedido → En camino → Lista.
class StatusTracker extends StatelessWidget {
  const StatusTracker({super.key, required this.status, this.compact = false});
  final OrderStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (status == OrderStatus.cancelado) {
      return Row(
        children: [
          Icon(Icons.block_outlined, size: 18, color: c.muted),
          const SizedBox(width: 8),
          Text('Solicitud cancelada', style: TextStyle(color: c.muted, fontWeight: FontWeight.w600)),
        ],
      );
    }
    final step = status.trackerStep;
    final done = status == OrderStatus.entregado;
    final dot = compact ? 20.0 : 26.0;
    const labels = OrderStatus.trackerLabels;
    return Semantics(
      label: 'Avance: paso ${step + 1} de 4, ${done ? 'Entregada' : labels[step]}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: i == 0
                            ? const SizedBox()
                            : Container(height: 2, decoration: BoxDecoration(color: i <= step ? c.gold : c.lineStrong, borderRadius: BorderRadius.circular(2))),
                      ),
                      AnimatedContainer(
                        duration: AppMotion.base(context),
                        width: dot,
                        height: dot,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: i < step || (i == step && done) ? AppGradients.gold(context) : null,
                          color: i == step && !done ? c.goldSoft : (i > step ? c.card : null),
                          border: Border.all(color: i <= step ? c.gold : c.lineStrong, width: i == step ? 2 : 1.5),
                        ),
                        child: i < step || (i == step && done)
                            ? Icon(Icons.check, size: dot * 0.6, color: c.onGold)
                            : i == step
                            ? Center(
                                child: Container(
                                  width: dot * 0.3,
                                  height: dot * 0.3,
                                  decoration: BoxDecoration(shape: BoxShape.circle, color: c.gold),
                                ),
                              )
                            : null,
                      ),
                      Expanded(
                        child: i == labels.length - 1
                            ? const SizedBox()
                            : Container(height: 2, decoration: BoxDecoration(color: i < step ? c.gold : c.lineStrong, borderRadius: BorderRadius.circular(2))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 12 : 13,
                      fontWeight: i == step ? FontWeight.w700 : FontWeight.w500,
                      color: i <= step ? c.ink : c.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Mosaico del panel: ícono, cifra grande y etiqueta. Tocarlo abre la lista.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.icon, required this.value, required this.label, this.onTap, this.highlight = false});
  final IconData icon;
  final int? value;
  final String label;
  final VoidCallback? onTap;

  /// Resalta el mosaico (por ejemplo, solicitudes pendientes de revisar).
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppRadius.lg);
    return Semantics(
      button: onTap != null,
      label: '$label: ${value ?? 'cargando'}',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: highlight ? AppDepth.feature(context) : AppDepth.card(context),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: c.goldSoft, borderRadius: BorderRadius.circular(AppRadius.sm)),
                        child: Icon(icon, size: 19, color: c.gold),
                      ),
                      const Spacer(),
                      if (onTap != null) Icon(Icons.arrow_outward, size: 16, color: c.hint),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(value?.toString() ?? '–', style: AppText.serif(context, size: 30, color: highlight ? c.gold : c.ink)),
                  const SizedBox(height: 2),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.label(context)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fila de menú dentro de una tarjeta (Otras opciones, Perfil).
class MenuRow extends StatelessWidget {
  const MenuRow({super.key, required this.icon, required this.title, this.subtitle, this.onTap, this.danger = false, this.trailing});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool danger;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = danger ? c.error : c.gold;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: danger ? c.errorSoft : c.goldSoft, borderRadius: BorderRadius.circular(AppRadius.sm)),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: danger ? c.error : c.ink)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: TextStyle(fontSize: 13, color: c.muted)),
                    ],
                  ],
                ),
              ),
              trailing ?? (onTap != null && !danger ? Icon(Icons.chevron_right, color: c.hint) : const SizedBox()),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta con filas de menú separadas por filetes.
class MenuCard extends StatelessWidget {
  const MenuCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: AppDepth.card(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) Divider(height: 1, indent: 68, color: context.colors.line),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
