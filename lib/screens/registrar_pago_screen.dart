import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/providers.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Pantalla 4 — Registrar un pago (pantalla completa).
class RegistrarPagoScreen extends ConsumerStatefulWidget {
  final String deudorId;
  final String nombreDeudor;
  final double deudaActual;
  final double deudaInicial;

  const RegistrarPagoScreen({
    super.key,
    required this.deudorId,
    required this.nombreDeudor,
    required this.deudaActual,
    required this.deudaInicial,
  });

  @override
  ConsumerState<RegistrarPagoScreen> createState() =>
      _RegistrarPagoScreenState();
}

class _RegistrarPagoScreenState extends ConsumerState<RegistrarPagoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _montoCtrl = TextEditingController();
  bool _registrando = false;

  double get _montoIngresado =>
      double.tryParse(_montoCtrl.text.trim()) ?? 0.0;

  double get _deudaDespues =>
      (widget.deudaActual - _montoIngresado).clamp(0.0, double.infinity);

  @override
  void dispose() {
    _montoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Pago'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Resumen del deudor ──
              _DeudorBanner(
                nombre: widget.nombreDeudor,
                deudaActual: widget.deudaActual,
                deudaInicial: widget.deudaInicial,
              ),
              const SizedBox(height: 28),

              // ── Sección: Monto ──
              const _SectionLabel(label: 'MONTO DEL PAGO'),
              const SizedBox(height: 12),

              TextFormField(
                controller: _montoCtrl,
                decoration: const InputDecoration(
                  labelText: 'Monto a pagar *',
                  prefixIcon: Icon(Icons.payment),
                  hintText: '0.00',
                  suffixText: 'MXN',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d\.]')),
                ],
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Ingresa el monto';
                  }
                  final monto = double.tryParse(v.trim());
                  if (monto == null || monto <= 0) {
                    return 'Monto inválido';
                  }
                  if (monto > widget.deudaActual) {
                    return 'Excede la deuda de ${AppFormatters.currency(widget.deudaActual)}';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _registrar(),
              ),
              const SizedBox(height: 12),

              // ── Montos rápidos ──
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _QuickChip(
                    label: 'Total',
                    monto: widget.deudaActual,
                    onTap: () => _setMonto(widget.deudaActual),
                  ),
                  _QuickChip(
                    label: '75%',
                    monto: widget.deudaActual * 0.75,
                    onTap: () => _setMonto(widget.deudaActual * 0.75),
                  ),
                  _QuickChip(
                    label: '50%',
                    monto: widget.deudaActual * 0.5,
                    onTap: () => _setMonto(widget.deudaActual * 0.5),
                  ),
                  _QuickChip(
                    label: '25%',
                    monto: widget.deudaActual * 0.25,
                    onTap: () => _setMonto(widget.deudaActual * 0.25),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── Preview del resultado ──
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _montoIngresado > 0
                      ? AppTheme.secondaryColor.withValues(alpha: 0.06)
                      : AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _montoIngresado > 0
                        ? AppTheme.secondaryColor.withValues(alpha: 0.3)
                        : const Color(0xFFDADCE0),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'RESULTADO DEL PAGO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _PreviewColumn(
                          label: 'Antes',
                          valor: AppFormatters.currency(widget.deudaActual),
                          color: AppTheme.errorColor,
                        ),
                        const Icon(Icons.arrow_forward,
                            color: AppTheme.textSecondary, size: 20),
                        _PreviewColumn(
                          label: 'Después',
                          valor: AppFormatters.currency(_deudaDespues),
                          color: _deudaDespues <= 0
                              ? AppTheme.secondaryColor
                              : AppTheme.warningColor,
                        ),
                      ],
                    ),
                    if (_deudaDespues <= 0 && _montoIngresado > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Text(
                          '✓ Deuda saldada completamente',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── Botón registrar ──
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _registrando ? null : _registrar,
                  icon: _registrando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle),
                  label: Text(
                      _registrando ? 'Registrando...' : 'Confirmar Pago'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.secondaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _setMonto(double monto) {
    _montoCtrl.text = monto.toStringAsFixed(2);
    setState(() {});
  }

  Future<void> _registrar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _registrando = true);
    final monto = double.parse(_montoCtrl.text.trim());

    // Guardar referencias antes de cualquier await (por si mounted cambia)
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      // ── 1. Registrar pago (actualiza deuda automáticamente) ──
      final pago = await ref.read(deudorListProvider.notifier).registrarPago(
            deudorId: widget.deudorId,
            monto: monto,
          );

      // ── 2. Obtener deudor con deuda ya actualizada ──
      final deudor =
          ref.read(deudaServiceProvider).obtenerPorId(widget.deudorId);

      // ── 3. Confirmar al usuario y volver INMEDIATAMENTE ──
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pago de ${AppFormatters.currency(monto)} registrado',
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.secondaryColor,
          duration: const Duration(seconds: 3),
        ),
      );
      navigator.pop(true);

      // ── 4. Generar PDF y compartir en segundo plano ──
      //       (ya no bloquea la UI porque el pop ya ocurrió)
      if (deudor != null) {
        try {
          final archivoPdf = await ComprobantePdfService.generar(
            deudor: deudor,
            pago: pago,
          );
          final numero = deudor.listaPagos.indexOf(pago) + 1;
          await SharePlus.instance.share(
            ShareParams(
              files: [XFile(archivoPdf.path, mimeType: 'application/pdf')],
              subject: 'Comprobante de pago #$numero - ${deudor.nombre}',
              text: 'Comprobante de pago #$numero\n'
                  'Deudor: ${deudor.nombre}\n'
                  'Monto pagado: ${AppFormatters.currency(monto)}\n'
                  'Deuda restante: ${AppFormatters.currency(pago.deudaDespues)}',
            ),
          );
        } catch (e) {
          debugPrint('Error generando/compartiendo PDF: $e');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _registrando = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
}

// ═══════════════════════════════════════════════
//  WIDGETS PRIVADOS
// ═══════════════════════════════════════════════

class _DeudorBanner extends StatelessWidget {
  final String nombre;
  final double deudaActual;
  final double deudaInicial;

  const _DeudorBanner({
    required this.nombre,
    required this.deudaActual,
    required this.deudaInicial,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEA4335), Color(0xFFFF6F61)],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppTheme.errorColor.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.white24,
            radius: 24,
            child: Text(
              nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Deuda pendiente',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          Text(
            AppFormatters.currency(deudaActual),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppTheme.primaryColor,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final double monto;
  final VoidCallback onTap;

  const _QuickChip({
    required this.label,
    required this.monto,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(
        '$label (${AppFormatters.currency(monto)})',
        style: const TextStyle(fontSize: 12),
      ),
      avatar: const Icon(Icons.bolt, size: 16),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _PreviewColumn extends StatelessWidget {
  final String label;
  final String valor;
  final Color color;

  const _PreviewColumn({
    required this.label,
    required this.valor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          valor,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
