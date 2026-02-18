import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';

/// Pantalla 2 — Crear nuevo deudor (pantalla completa).
class CrearDeudorScreen extends ConsumerStatefulWidget {
  const CrearDeudorScreen({super.key});

  @override
  ConsumerState<CrearDeudorScreen> createState() => _CrearDeudorScreenState();
}

class _CrearDeudorScreenState extends ConsumerState<CrearDeudorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _deudaCtrl = TextEditingController();
  final _nombreFocus = FocusNode();
  bool _guardando = false;

  // Frecuencia de pago
  FrecuenciaPago? _tipoFrecuencia;
  int? _diaPagoSemana;
  int? _diaPagoMes;

  @override
  void initState() {
    super.initState();
    // Autofocus después del frame para evitar problemas con teclado
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _nombreFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _telefonoCtrl.dispose();
    _deudaCtrl.dispose();
    _nombreFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo Deudor'),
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
              // ── Logo decorativo ──
              const Center(
                child: AppLogo(size: 72),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Ingresa los datos del deudor',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // ── Nombre ──
              const _SectionLabel(label: 'INFORMACIÓN PERSONAL'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nombreCtrl,
                focusNode: _nombreFocus,
                decoration: const InputDecoration(
                  labelText: 'Nombre completo *',
                  prefixIcon: Icon(Icons.person_outline),
                  hintText: 'Ej: Juan Pérez',
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'El nombre es requerido';
                  }
                  if (v.trim().length < 2) {
                    return 'Mínimo 2 caracteres';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // ── Teléfono ──
              TextFormField(
                controller: _telefonoCtrl,
                decoration: const InputDecoration(
                  labelText: 'Teléfono (opcional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                  hintText: 'Ej: 55 1234 5678',
                ),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d\s\-\+\(\)]')),
                ],
              ),
              const SizedBox(height: 28),

              // ── Deuda ──
              const _SectionLabel(label: 'DEUDA'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deudaCtrl,
                decoration: const InputDecoration(
                  labelText: 'Monto de la deuda *',
                  prefixIcon: Icon(Icons.attach_money),
                  hintText: '0.00',
                  suffixText: 'MXN',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d\.]')),
                ],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'La deuda inicial es requerida';
                  }
                  final monto = double.tryParse(v.trim());
                  if (monto == null || monto <= 0) {
                    return 'Ingresa un monto válido mayor a \$0';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _guardar(),
              ),
              const SizedBox(height: 12),

              // ── Montos rápidos ──
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [500, 1000, 2000, 5000, 10000].map((monto) {
                  return ActionChip(
                    label: Text(
                      '\$$monto',
                      style: const TextStyle(fontSize: 13),
                    ),
                    avatar: const Icon(Icons.add, size: 16),
                    onPressed: () {
                      _deudaCtrl.text = monto.toStringAsFixed(2);
                    },
                    visualDensity: VisualDensity.compact,
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),

              // ── Frecuencia de pago ──
              const _SectionLabel(label: 'FRECUENCIA DE PAGO'),
              const SizedBox(height: 12),
              _FrecuenciaSelector(
                tipoFrecuencia: _tipoFrecuencia,
                diaPagoSemana: _diaPagoSemana,
                diaPagoMes: _diaPagoMes,
                onChanged: (tipo, diaSemana, diaMes) {
                  setState(() {
                    _tipoFrecuencia = tipo;
                    _diaPagoSemana = diaSemana;
                    _diaPagoMes = diaMes;
                  });
                },
              ),
              const SizedBox(height: 40),

              // ── Botón guardar ──
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _guardando ? null : _guardar,
                  icon: _guardando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(_guardando ? 'Guardando...' : 'Crear Deudor'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);

    try {
      await ref.read(deudorListProvider.notifier).agregar(
            nombre: _nombreCtrl.text.trim(),
            telefono: _telefonoCtrl.text.trim().isEmpty
                ? null
                : _telefonoCtrl.text.trim(),
            deudaInicial: double.parse(_deudaCtrl.text.trim()),
            tipoFrecuenciaPago: _tipoFrecuencia,
            diaPagoSemana: _diaPagoSemana,
            diaPagoMes: _diaPagoMes,
            recordatorioActivo: _tipoFrecuencia != null,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_nombreCtrl.text.trim()} agregado'),
            backgroundColor: AppTheme.secondaryColor,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _guardando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
}

// ──────────────────────────────────────────────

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

// ──────────────────────────────────────────────
//  SELECTOR DE FRECUENCIA (reutilizable)
// ──────────────────────────────────────────────

/// Widget reutilizable para seleccionar frecuencia de pago.
///
/// Muestra radio buttons (Semanal/Mensual), dropdown del día,
/// y un texto con la fecha del próximo pago calculada.
class _FrecuenciaSelector extends StatelessWidget {
  final FrecuenciaPago? tipoFrecuencia;
  final int? diaPagoSemana;
  final int? diaPagoMes;
  final void Function(FrecuenciaPago? tipo, int? diaSemana, int? diaMes) onChanged;

  const _FrecuenciaSelector({
    required this.tipoFrecuencia,
    required this.diaPagoSemana,
    required this.diaPagoMes,
    required this.onChanged,
  });

  static const _diasSemana = {
    1: 'Lunes',
    2: 'Martes',
    3: 'Miércoles',
    4: 'Jueves',
    5: 'Viernes',
    6: 'Sábado',
    7: 'Domingo',
  };

  static final _fechaFormato = DateFormat("d 'de' MMMM 'de' yyyy", 'es');

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Radio: Semanal / Mensual / Sin frecuencia ──
        Row(
          children: [
            _RadioOption(
              label: 'Semanal',
              icon: Icons.view_week_outlined,
              selected: tipoFrecuencia == FrecuenciaPago.semanal,
              onTap: () => onChanged(FrecuenciaPago.semanal, diaPagoSemana ?? 1, null),
            ),
            const SizedBox(width: 10),
            _RadioOption(
              label: 'Mensual',
              icon: Icons.calendar_month_outlined,
              selected: tipoFrecuencia == FrecuenciaPago.mensual,
              onTap: () => onChanged(FrecuenciaPago.mensual, null, diaPagoMes ?? 1),
            ),
            const SizedBox(width: 10),
            if (tipoFrecuencia != null)
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                tooltip: 'Quitar frecuencia',
                onPressed: () => onChanged(null, null, null),
                style: IconButton.styleFrom(
                  foregroundColor: AppTheme.textSecondary,
                ),
              ),
          ],
        ),

        // ── Selector de día ──
        if (tipoFrecuencia == FrecuenciaPago.semanal) ...[
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: diaPagoSemana ?? 1,
            decoration: const InputDecoration(
              labelText: 'Día de la semana',
              prefixIcon: Icon(Icons.today),
            ),
            items: _diasSemana.entries.map((e) {
              return DropdownMenuItem(value: e.key, child: Text(e.value));
            }).toList(),
            onChanged: (v) => onChanged(FrecuenciaPago.semanal, v, null),
          ),
        ],

        if (tipoFrecuencia == FrecuenciaPago.mensual) ...[
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: diaPagoMes ?? 1,
            decoration: const InputDecoration(
              labelText: 'Día del mes',
              prefixIcon: Icon(Icons.calendar_today),
            ),
            items: List.generate(31, (i) => i + 1).map((dia) {
              return DropdownMenuItem(value: dia, child: Text('Día $dia'));
            }).toList(),
            onChanged: (v) => onChanged(FrecuenciaPago.mensual, null, v),
          ),
        ],

        // ── Preview: Próximo pago ──
        if (tipoFrecuencia != null) ...[
          const SizedBox(height: 16),
          _ProximoPagoPreview(
            tipoFrecuencia: tipoFrecuencia!,
            diaPagoSemana: diaPagoSemana,
            diaPagoMes: diaPagoMes,
            fechaFormato: _fechaFormato,
          ),
        ],
      ],
    );
  }
}

class _RadioOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RadioOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.primaryColor.withValues(alpha: 0.1)
                : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppTheme.primaryColor : Colors.grey.shade300,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: selected ? AppTheme.primaryColor : AppTheme.textSecondary,
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  color: selected ? AppTheme.primaryColor : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProximoPagoPreview extends StatelessWidget {
  final FrecuenciaPago tipoFrecuencia;
  final int? diaPagoSemana;
  final int? diaPagoMes;
  final DateFormat fechaFormato;

  const _ProximoPagoPreview({
    required this.tipoFrecuencia,
    required this.diaPagoSemana,
    required this.diaPagoMes,
    required this.fechaFormato,
  });

  @override
  Widget build(BuildContext context) {
    // Calcular próximo pago usando un Deudor temporal
    final tempDeudor = Deudor(
      id: '',
      nombre: '',
      deudaInicial: 1,
      deudaActual: 1,
      creadoEn: DateTime.now(),
      tipoFrecuenciaPago: tipoFrecuencia,
      diaPagoSemana: diaPagoSemana,
      diaPagoMes: diaPagoMes,
    );
    final proximoPago = tempDeudor.calcularProximoPago();

    if (proximoPago == null) return const SizedBox.shrink();

    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final esHoy = proximoPago.isAtSameMomentAs(hoy);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: esHoy
            ? AppTheme.secondaryColor.withValues(alpha: 0.1)
            : AppTheme.primaryColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: esHoy
              ? AppTheme.secondaryColor.withValues(alpha: 0.3)
              : AppTheme.primaryColor.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          Icon(
            esHoy ? Icons.notifications_active : Icons.event,
            color: esHoy ? AppTheme.secondaryColor : AppTheme.primaryColor,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  esHoy ? '¡Hoy es día de pago!' : 'Próximo pago:',
                  style: TextStyle(
                    fontSize: 12,
                    color: esHoy
                        ? AppTheme.secondaryColor
                        : AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  fechaFormato.format(proximoPago),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: esHoy
                        ? AppTheme.secondaryColor
                        : AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
