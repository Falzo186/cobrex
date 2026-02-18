import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';

/// Pantalla 5 — Historial completo de pagos de un deudor.
class HistorialPagosScreen extends ConsumerWidget {
  final String deudorId;

  const HistorialPagosScreen({super.key, required this.deudorId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deudores = ref.watch(deudorListProvider);
    final deudor = deudores.where((d) => d.id == deudorId).firstOrNull;

    if (deudor == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Historial')),
        body: const EmptyState(
          icon: Icons.error_outline,
          title: 'Deudor no encontrado',
          subtitle: 'Este deudor pudo haber sido eliminado',
        ),
      );
    }

    final pagos = deudor.listaPagos.reversed.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de Pagos'),
      ),
      body: Column(
        children: [
          // ── Resumen superior ──
          _ResumenHistorial(deudor: deudor),

          // ── Encabezado ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                const Icon(Icons.receipt_long,
                    size: 20, color: AppTheme.textSecondary),
                const SizedBox(width: 8),
                Text(
                  '${pagos.length} pago(s) registrado(s)',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),

          // ── Lista ──
          Expanded(
            child: pagos.isEmpty
                ? const EmptyState(
                    icon: Icons.payment,
                    title: 'Sin pagos',
                    subtitle: 'Aún no se han registrado pagos',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: pagos.length,
                    itemBuilder: (context, index) {
                      final pago = pagos[index];
                      final numero = deudor.listaPagos.length - index;
                      return _PagoDetailCard(
                        pago: pago,
                        numero: numero,
                        deudor: deudor,
                        onPdf: () => _generarPdf(context, deudor, pago, numero),
                        onCompartir: () =>
                            _compartir(context, deudor, pago, numero),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _generarPdf(
    BuildContext context,
    Deudor deudor,
    Pago pago,
    int numero,
  ) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Generando PDF...')),
      );
      await ComprobantePdfService.generarYAbrir(
        deudor: deudor,
        pago: pago,
        numeroPago: numero,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar PDF: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _compartir(
    BuildContext context,
    Deudor deudor,
    Pago pago,
    int numero,
  ) async {
    try {
      await ComprobantePdfService.compartir(
        deudor: deudor,
        pago: pago,
        numeroPago: numero,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al compartir: $e'),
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

class _ResumenHistorial extends StatelessWidget {
  final Deudor deudor;
  const _ResumenHistorial({required this.deudor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: deudor.estaPagado
              ? [const Color(0xFF34A853), const Color(0xFF2E7D32)]
              : [AppTheme.primaryColor, const Color(0xFF1557B0)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (deudor.estaPagado
                    ? AppTheme.secondaryColor
                    : AppTheme.primaryColor)
                .withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            deudor.nombre,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ResumenItem(
                label: 'Deuda inicial',
                valor: AppFormatters.currency(deudor.deudaInicial),
              ),
              Container(
                width: 1,
                height: 36,
                color: Colors.white24,
              ),
              _ResumenItem(
                label: 'Total pagado',
                valor: AppFormatters.currency(deudor.totalPagado),
              ),
              Container(
                width: 1,
                height: 36,
                color: Colors.white24,
              ),
              _ResumenItem(
                label: 'Restante',
                valor: AppFormatters.currency(deudor.deudaActual),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: deudor.porcentajePagado,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            deudor.estaPagado
                ? '✓ Deuda liquidada'
                : '${(deudor.porcentajePagado * 100).toStringAsFixed(1)}% pagado',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          if (deudor.pagosConFechaProgramada.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.fact_check, size: 14, color: Colors.white70),
                const SizedBox(width: 6),
                Text(
                  'Cumplimiento: ${(deudor.porcentajeCumplimiento * 100).toStringAsFixed(0)}%  '
                  '(${deudor.pagosATiempo} a tiempo, ${deudor.pagosTardios} tardío${deudor.pagosTardios == 1 ? '' : 's'})',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ResumenItem extends StatelessWidget {
  final String label;
  final String valor;

  const _ResumenItem({required this.label, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          valor,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _PagoDetailCard extends StatelessWidget {
  final Pago pago;
  final int numero;
  final Deudor deudor;
  final VoidCallback onPdf;
  final VoidCallback onCompartir;

  const _PagoDetailCard({
    required this.pago,
    required this.numero,
    required this.deudor,
    required this.onPdf,
    required this.onCompartir,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Encabezado: Número + Fecha
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      '#$numero',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.secondaryColor,
                        fontSize: 14,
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
                          fontSize: 18,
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

                // Badge cumplimiento
                if (pago.fechaProgramada != null)
                  _CumplimientoBadge(pago: pago)
                // Badge liquidado
                else if (pago.deudaDespues <= 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'SALDADO',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Detalle antes → después
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _DetalleItem(
                    label: 'Deuda antes',
                    valor: AppFormatters.currency(pago.deudaAntes),
                    color: AppTheme.errorColor,
                  ),
                  const Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: AppTheme.textSecondary,
                  ),
                  _DetalleItem(
                    label: 'Pago',
                    valor: '- ${AppFormatters.currency(pago.monto)}',
                    color: AppTheme.secondaryColor,
                  ),
                  const Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: AppTheme.textSecondary,
                  ),
                  _DetalleItem(
                    label: 'Deuda después',
                    valor: AppFormatters.currency(pago.deudaDespues),
                    color: pago.deudaDespues > 0
                        ? AppTheme.warningColor
                        : AppTheme.secondaryColor,
                  ),
                ],
              ),
            ),

            // Fechas programada vs real
            if (pago.fechaProgramada != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (pago.fueATiempo == true
                          ? AppTheme.secondaryColor
                          : AppTheme.warningColor)
                      .withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (pago.fueATiempo == true
                            ? AppTheme.secondaryColor
                            : AppTheme.warningColor)
                        .withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      pago.fueATiempo == true
                          ? Icons.check_circle_outline
                          : Icons.warning_amber_rounded,
                      size: 16,
                      color: pago.fueATiempo == true
                          ? AppTheme.secondaryColor
                          : AppTheme.warningColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Row(
                        children: [
                          _FechaLabel(
                            label: 'Programado',
                            fecha: AppFormatters.date(pago.fechaProgramada!),
                          ),
                          const SizedBox(width: 16),
                          _FechaLabel(
                            label: 'Pagado',
                            fecha: AppFormatters.date(pago.fechaRealPago),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      pago.cumplimientoTexto ?? '',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: pago.fueATiempo == true
                            ? AppTheme.secondaryColor
                            : AppTheme.warningColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onPdf,
                  icon: const Icon(Icons.picture_as_pdf, size: 18),
                  label: const Text('PDF'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: onCompartir,
                  icon: const Icon(Icons.share, size: 18),
                  label: const Text('Compartir'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.secondaryColor,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetalleItem extends StatelessWidget {
  final String label;
  final String valor;
  final Color color;

  const _DetalleItem({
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
            fontSize: 10,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          valor,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _CumplimientoBadge extends StatelessWidget {
  final Pago pago;
  const _CumplimientoBadge({required this.pago});

  @override
  Widget build(BuildContext context) {
    final aTiempo = pago.fueATiempo == true;
    final dias = pago.diasDeDiferencia ?? 0;

    Color color;
    String texto;
    IconData icono;

    if (dias < 0) {
      color = AppTheme.primaryColor;
      texto = 'ANTICIPADO';
      icono = Icons.fast_forward;
    } else if (dias == 0) {
      color = AppTheme.secondaryColor;
      texto = 'PUNTUAL';
      icono = Icons.check_circle;
    } else {
      color = aTiempo ? AppTheme.warningColor : AppTheme.errorColor;
      texto = 'TARDÍO';
      icono = Icons.schedule;
    }

    // Also show SALDADO if debt is cleared
    if (pago.deudaDespues <= 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildBadge(color, texto, icono),
          const SizedBox(height: 4),
          _buildBadge(AppTheme.secondaryColor, 'SALDADO', Icons.check),
        ],
      );
    }

    return _buildBadge(color, texto, icono);
  }

  Widget _buildBadge(Color color, String texto, IconData icono) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _FechaLabel extends StatelessWidget {
  final String label;
  final String fecha;

  const _FechaLabel({required this.label, required this.fecha});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: AppTheme.textSecondary,
          ),
        ),
        Text(
          fecha,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
