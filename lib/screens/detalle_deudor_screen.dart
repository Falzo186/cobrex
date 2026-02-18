import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import 'historial_pagos_screen.dart';
import 'registrar_pago_screen.dart';

/// Pantalla 3 — Detalle completo de un deudor.
class DetalleDeudorScreen extends ConsumerWidget {
  final String deudorId;

  const DetalleDeudorScreen({super.key, required this.deudorId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deudores = ref.watch(deudorListProvider);
    final deudor = deudores.where((d) => d.id == deudorId).firstOrNull;

    if (deudor == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('No encontrado')),
        body: const EmptyState(
          icon: Icons.error_outline,
          title: 'Deudor no encontrado',
          subtitle: 'Este deudor pudo haber sido eliminado',
        ),
      );
    }

    final ultimosPagos = deudor.listaPagos.reversed.take(3).toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── APP BAR CON RESUMEN ──
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            title: Text(deudor.nombre),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Editar',
                onPressed: () => _editarDeudor(context, ref, deudor),
              ),
              PopupMenuButton<String>(
                onSelected: (v) => _onMenuAction(context, ref, deudor, v),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'historial',
                    child: ListTile(
                      leading: Icon(Icons.receipt_long),
                      title: Text('Historial completo'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'eliminar',
                    child: ListTile(
                      leading: Icon(Icons.delete, color: AppTheme.errorColor),
                      title: Text('Eliminar',
                          style: TextStyle(color: AppTheme.errorColor)),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _HeaderGradient(deudor: deudor),
            ),
          ),

          // ── INFORMACIÓN DEL DEUDOR ──
          SliverToBoxAdapter(
            child: _InfoCard(deudor: deudor),
          ),

          // ── RECORDATORIOS ──
          if (!deudor.estaPagado && deudor.tipoFrecuenciaPago != null)
            SliverToBoxAdapter(
              child: _RecordatorioSwitch(deudor: deudor),
            ),

          // ── RESUMEN FINANCIERO ──
          SliverToBoxAdapter(
            child: _ResumenFinanciero(deudor: deudor),
          ),

          // ── ÚLTIMOS PAGOS (preview) ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long,
                      size: 20, color: AppTheme.textSecondary),
                  const SizedBox(width: 8),
                  const Text(
                    'Últimos pagos',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  if (deudor.listaPagos.length > 3)
                    TextButton(
                      onPressed: () => _irAHistorial(context, deudor),
                      child: const Text('Ver todos'),
                    ),
                ],
              ),
            ),
          ),

          if (ultimosPagos.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: EmptyState(
                  icon: Icons.payment,
                  title: 'Sin pagos',
                  subtitle: 'Registra el primer pago',
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 88),
              sliver: SliverList.builder(
                itemCount: ultimosPagos.length,
                itemBuilder: (context, index) {
                  final pago = ultimosPagos[index];
                  final numeroPago =
                      deudor.listaPagos.length - index;
                  return _PagoMiniCard(
                    pago: pago,
                    numero: numeroPago,
                  );
                },
              ),
            ),
        ],
      ),

      // ── FAB ──
      floatingActionButton: deudor.deudaActual > 0
          ? FloatingActionButton.extended(
              heroTag: 'fab_registrar_pago',
              onPressed: () => _irARegistrarPago(context, ref, deudor),
              icon: const Icon(Icons.payment),
              label: const Text('Registrar Pago'),
            )
          : null,
    );
  }

  // ── Navegación ──

  void _irARegistrarPago(
    BuildContext context,
    WidgetRef ref,
    Deudor deudor,
  ) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RegistrarPagoScreen(
          deudorId: deudor.id,
          nombreDeudor: deudor.nombre,
          deudaActual: deudor.deudaActual,
          deudaInicial: deudor.deudaInicial,
        ),
      ),
    );
    if (result == true) {
      ref.read(deudorListProvider.notifier).cargar();
    }
  }

  void _irAHistorial(BuildContext context, Deudor deudor) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HistorialPagosScreen(deudorId: deudor.id),
      ),
    );
  }

  void _onMenuAction(
    BuildContext context,
    WidgetRef ref,
    Deudor deudor,
    String action,
  ) {
    switch (action) {
      case 'historial':
        _irAHistorial(context, deudor);
        break;
      case 'eliminar':
        _confirmarEliminar(context, ref, deudor);
        break;
    }
  }

  void _confirmarEliminar(
    BuildContext context,
    WidgetRef ref,
    Deudor deudor,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber, color: AppTheme.errorColor, size: 48),
        title: const Text('¿Eliminar deudor?'),
        content: Text(
          'Se eliminará a "${deudor.nombre}" y todos sus '
          '${deudor.listaPagos.length} pago(s). Esta acción es irreversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(deudorListProvider.notifier).eliminar(deudor.id);
              Navigator.pop(ctx); // Cierra diálogo
              Navigator.pop(context); // Vuelve a lista
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${deudor.nombre} eliminado')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _editarDeudor(
    BuildContext context,
    WidgetRef ref,
    Deudor deudor,
  ) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _EditarDeudorSheet(deudor: deudor),
    );

    if (result != null) {
      final tipoFrec = result['tipoFrecuencia'] as FrecuenciaPago?;
      final limpiar = result['limpiarFrecuencia'] as bool? ?? false;

      await ref.read(deudorListProvider.notifier).actualizar(
            id: deudor.id,
            nombre: result['nombre'] as String?,
            telefono: result['telefono'] as String?,
            tipoFrecuenciaPago: tipoFrec,
            diaPagoSemana: result['diaPagoSemana'] as int?,
            diaPagoMes: result['diaPagoMes'] as int?,
            recordatorioActivo: tipoFrec != null ? true : null,
            limpiarFrecuencia: limpiar,
          );
    }
  }
}

// ═══════════════════════════════════════════════
// BOTTOM SHEET: Editar deudor (StatefulWidget para manejar frecuencia)
// ═══════════════════════════════════════════════

class _EditarDeudorSheet extends StatefulWidget {
  final Deudor deudor;
  const _EditarDeudorSheet({required this.deudor});

  @override
  State<_EditarDeudorSheet> createState() => _EditarDeudorSheetState();
}

class _EditarDeudorSheetState extends State<_EditarDeudorSheet> {
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _telefonoCtrl;
  final _formKey = GlobalKey<FormState>();

  FrecuenciaPago? _tipoFrecuencia;
  int? _diaPagoSemana;
  int? _diaPagoMes;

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
  void initState() {
    super.initState();
    _nombreCtrl = TextEditingController(text: widget.deudor.nombre);
    _telefonoCtrl = TextEditingController(text: widget.deudor.telefono ?? '');
    _tipoFrecuencia = widget.deudor.tipoFrecuenciaPago;
    _diaPagoSemana = widget.deudor.diaPagoSemana;
    _diaPagoMes = widget.deudor.diaPagoMes;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  DateTime? _calcularProximoPago() {
    if (_tipoFrecuencia == null) return null;
    final temp = Deudor(
      id: '',
      nombre: '',
      deudaInicial: 1,
      deudaActual: 1,
      creadoEn: DateTime.now(),
      tipoFrecuenciaPago: _tipoFrecuencia,
      diaPagoSemana: _diaPagoSemana,
      diaPagoMes: _diaPagoMes,
    );
    return temp.calcularProximoPago();
  }

  @override
  Widget build(BuildContext context) {
    final proximoPago = _calcularProximoPago();
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final esHoy = proximoPago != null && proximoPago.isAtSameMomentAs(hoy);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24, 24, 24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Editar deudor',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 20),

              // ── Nombre ──
              TextFormField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre *',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 16),

              // ── Teléfono ──
              TextFormField(
                controller: _telefonoCtrl,
                decoration: const InputDecoration(
                  labelText: 'Teléfono (opcional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 24),

              // ── Frecuencia de pago ──
              const Text(
                'FRECUENCIA DE PAGO',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),

              // Radio buttons
              Row(
                children: [
                  _buildRadio('Semanal', Icons.view_week_outlined,
                      _tipoFrecuencia == FrecuenciaPago.semanal, () {
                    setState(() {
                      _tipoFrecuencia = FrecuenciaPago.semanal;
                      _diaPagoSemana ??= 1;
                      _diaPagoMes = null;
                    });
                  }),
                  const SizedBox(width: 10),
                  _buildRadio('Mensual', Icons.calendar_month_outlined,
                      _tipoFrecuencia == FrecuenciaPago.mensual, () {
                    setState(() {
                      _tipoFrecuencia = FrecuenciaPago.mensual;
                      _diaPagoMes ??= 1;
                      _diaPagoSemana = null;
                    });
                  }),
                  const SizedBox(width: 10),
                  if (_tipoFrecuencia != null)
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      tooltip: 'Quitar frecuencia',
                      onPressed: () {
                        setState(() {
                          _tipoFrecuencia = null;
                          _diaPagoSemana = null;
                          _diaPagoMes = null;
                        });
                      },
                    ),
                ],
              ),

              // Selector de día
              if (_tipoFrecuencia == FrecuenciaPago.semanal) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _diaPagoSemana ?? 1,
                  decoration: const InputDecoration(
                    labelText: 'Día de la semana',
                    prefixIcon: Icon(Icons.today),
                  ),
                  items: _diasSemana.entries.map((e) {
                    return DropdownMenuItem(value: e.key, child: Text(e.value));
                  }).toList(),
                  onChanged: (v) => setState(() => _diaPagoSemana = v),
                ),
              ],
              if (_tipoFrecuencia == FrecuenciaPago.mensual) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _diaPagoMes ?? 1,
                  decoration: const InputDecoration(
                    labelText: 'Día del mes',
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                  items: List.generate(31, (i) => i + 1).map((dia) {
                    return DropdownMenuItem(value: dia, child: Text('Día $dia'));
                  }).toList(),
                  onChanged: (v) => setState(() => _diaPagoMes = v),
                ),
              ],

              // Preview próximo pago
              if (proximoPago != null) ...[
                const SizedBox(height: 16),
                Container(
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
                              _fechaFormato.format(proximoPago),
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
                ),
              ],

              const SizedBox(height: 24),

              // ── Botones ──
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          final hadFrequency = widget.deudor.tipoFrecuenciaPago != null;
                          final noFrequencyNow = _tipoFrecuencia == null;

                          Navigator.pop(context, {
                            'nombre': _nombreCtrl.text.trim(),
                            'telefono': _telefonoCtrl.text.trim().isEmpty
                                ? null
                                : _telefonoCtrl.text.trim(),
                            'tipoFrecuencia': _tipoFrecuencia,
                            'diaPagoSemana': _diaPagoSemana,
                            'diaPagoMes': _diaPagoMes,
                            'limpiarFrecuencia': hadFrequency && noFrequencyNow,
                          });
                        }
                      },
                      child: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRadio(
      String label, IconData icon, bool selected, VoidCallback onTap) {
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
              Icon(icon,
                  color: selected ? AppTheme.primaryColor : AppTheme.textSecondary,
                  size: 24),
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

// ═══════════════════════════════════════════════
//  WIDGETS PRIVADOS
// ═══════════════════════════════════════════════

class _HeaderGradient extends StatelessWidget {
  final Deudor deudor;
  const _HeaderGradient({required this.deudor});

  @override
  Widget build(BuildContext context) {
    final isPagado = deudor.estaPagado;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPagado
              ? [const Color(0xFF34A853), const Color(0xFF2E7D32)]
              : [const Color(0xFFEA4335), const Color(0xFFC62828)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Monto pendiente grande
              Text(
                AppFormatters.currency(deudor.deudaActual),
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isPagado ? '✓ Deuda saldada' : 'Deuda pendiente',
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 12),
              // Barra
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: deudor.porcentajePagado,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${(deudor.porcentajePagado * 100).toStringAsFixed(1)}% pagado',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordatorioSwitch extends ConsumerWidget {
  final Deudor deudor;
  const _RecordatorioSwitch({required this.deudor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proximoPago = deudor.fechaProximoPago;
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);

    String? subtitulo;
    if (proximoPago != null && deudor.recordatorioActivo) {
      final fechaSinHora = DateTime(
        proximoPago.year,
        proximoPago.month,
        proximoPago.day,
      );
      final dias = fechaSinHora.difference(hoy).inDays;
      if (dias < 0) {
        subtitulo = 'Pago vencido';
      } else if (dias == 0) {
        subtitulo = 'Pago hoy';
      } else if (dias == 1) {
        subtitulo = 'Pago mañana';
      } else {
        subtitulo = 'Próximo pago en $dias días';
      }
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  deudor.recordatorioActivo
                      ? Icons.notifications_active
                      : Icons.notifications_off_outlined,
                  size: 20,
                  color: deudor.recordatorioActivo
                      ? AppTheme.primaryColor
                      : AppTheme.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Activar recordatorios de pago',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      if (subtitulo != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            subtitulo,
                            style: TextStyle(
                              fontSize: 12,
                              color: _colorSubtitulo(subtitulo),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Switch(
                  value: deudor.recordatorioActivo,
                  onChanged: (activo) => _toggleRecordatorio(
                    ref,
                    context,
                    activo,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _colorSubtitulo(String texto) {
    if (texto == 'Pago vencido') return AppTheme.errorColor;
    if (texto == 'Pago hoy') return const Color(0xFFE65100);
    if (texto == 'Pago mañana') return AppTheme.warningColor;
    return AppTheme.secondaryColor;
  }

  Future<void> _toggleRecordatorio(
    WidgetRef ref,
    BuildContext context,
    bool activo,
  ) async {
    // Actualizar en base de datos
    await ref.read(deudorListProvider.notifier).actualizar(
          id: deudor.id,
          recordatorioActivo: activo,
          tipoFrecuenciaPago: deudor.tipoFrecuenciaPago,
          diaPagoSemana: deudor.diaPagoSemana,
          diaPagoMes: deudor.diaPagoMes,
        );

    if (!activo) {
      // Cancelar todas las notificaciones de este deudor
      await NotificationService.cancelarRecordatorioDeudor(deudor.id);
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            activo
                ? 'Recordatorios activados para ${deudor.nombre}'
                : 'Recordatorios desactivados para ${deudor.nombre}',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}

class _InfoCard extends StatelessWidget {
  final Deudor deudor;
  const _InfoCard({required this.deudor});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _InfoRow(
              icon: Icons.person_outline,
              label: 'Nombre',
              value: deudor.nombre,
            ),
            if (deudor.telefono != null && deudor.telefono!.isNotEmpty) ...[
              const Divider(height: 20),
              _InfoRow(
                icon: Icons.phone_outlined,
                label: 'Teléfono',
                value: deudor.telefono!,
              ),
            ],
            const Divider(height: 20),
            _InfoRow(
              icon: Icons.calendar_today,
              label: 'Registrado',
              value: AppFormatters.date(deudor.creadoEn),
            ),
            const Divider(height: 20),
            _InfoRow(
              icon: Icons.receipt_long,
              label: 'Total de pagos',
              value: '${deudor.listaPagos.length}',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.textSecondary),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ResumenFinanciero extends StatelessWidget {
  final Deudor deudor;
  const _ResumenFinanciero({required this.deudor});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _MontoBox(
                label: 'Deuda inicial',
                monto: AppFormatters.currency(deudor.deudaInicial),
                color: AppTheme.textPrimary,
                bgColor: AppTheme.surfaceColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MontoBox(
                label: 'Total pagado',
                monto: AppFormatters.currency(deudor.totalPagado),
                color: AppTheme.secondaryColor,
                bgColor: AppTheme.secondaryColor.withValues(alpha: 0.08),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MontoBox(
                label: 'Restante',
                monto: AppFormatters.currency(deudor.deudaActual),
                color: deudor.estaPagado
                    ? AppTheme.secondaryColor
                    : AppTheme.errorColor,
                bgColor: deudor.estaPagado
                    ? AppTheme.secondaryColor.withValues(alpha: 0.08)
                    : AppTheme.errorColor.withValues(alpha: 0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MontoBox extends StatelessWidget {
  final String label;
  final String monto;
  final Color color;
  final Color bgColor;

  const _MontoBox({
    required this.label,
    required this.monto,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              monto,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PagoMiniCard extends StatelessWidget {
  final Pago pago;
  final int numero;

  const _PagoMiniCard({required this.pago, required this.numero});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // Número
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  '#$numero',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.secondaryColor,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Monto + fecha
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppFormatters.currency(pago.monto),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppFormatters.dateTime(pago.fecha),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Antes → Después
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppFormatters.currency(pago.deudaAntes),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.errorColor,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.arrow_downward,
                        size: 12, color: AppTheme.secondaryColor),
                    const SizedBox(width: 2),
                    Text(
                      AppFormatters.currency(pago.deudaDespues),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: pago.deudaDespues > 0
                            ? AppTheme.warningColor
                            : AppTheme.secondaryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
