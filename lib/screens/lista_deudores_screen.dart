import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/app_logo.dart';
import '../widgets/empty_state.dart';
import 'crear_deudor_screen.dart';
import 'detalle_deudor_screen.dart';

/// Pantalla 1 — Lista de deudores con resumen global.
class ListaDeudoresScreen extends ConsumerStatefulWidget {
  const ListaDeudoresScreen({super.key});

  @override
  ConsumerState<ListaDeudoresScreen> createState() =>
      _ListaDeudoresScreenState();
}

class _ListaDeudoresScreenState extends ConsumerState<ListaDeudoresScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  int _filtroActual = 0; // 0=todos, 1=pendientes, 2=saldados

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deudores = ref.watch(deudorListProvider);
    final notifier = ref.read(deudorListProvider.notifier);

    // Filtrar por búsqueda
    var filtrados = _searchQuery.isEmpty
        ? deudores
        : notifier.buscar(_searchQuery);

    // Filtrar por tab
    if (_filtroActual == 1) {
      filtrados = filtrados.where((d) => !d.estaPagado).toList();
    } else if (_filtroActual == 2) {
      filtrados = filtrados.where((d) => d.estaPagado).toList();
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── APP BAR ──
          SliverAppBar(
            expandedHeight: 320,
            floating: false,
            pinned: true,
            title: const Text('Cobrex'),
            actions: [
              IconButton(
                icon: const Icon(Icons.info_outline),
                onPressed: () => _showAbout(context),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryColor, Color(0xFF1557B0)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 56),
                    child: Column(
                      children: [
                        const AppLogo(size: 130, soloIcono: true),
                        const SizedBox(height: 12),
                        _ResumenGlobal(
                          totalDeudores: deudores.length,
                          porCobrar: notifier.totalPorCobrar,
                          cobrado: notifier.totalCobrado,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── BARRA DE BÚSQUEDA ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Buscar deudor...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
            ),
          ),

          // ── FILTROS ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _FiltroChip(
                    label: 'Todos',
                    count: deudores.length,
                    selected: _filtroActual == 0,
                    onTap: () => setState(() => _filtroActual = 0),
                  ),
                  const SizedBox(width: 8),
                  _FiltroChip(
                    label: 'Pendientes',
                    count: deudores.where((d) => !d.estaPagado).length,
                    selected: _filtroActual == 1,
                    color: AppTheme.errorColor,
                    onTap: () => setState(() => _filtroActual = 1),
                  ),
                  const SizedBox(width: 8),
                  _FiltroChip(
                    label: 'Saldados',
                    count: deudores.where((d) => d.estaPagado).length,
                    selected: _filtroActual == 2,
                    color: AppTheme.secondaryColor,
                    onTap: () => setState(() => _filtroActual = 2),
                  ),
                ],
              ),
            ),
          ),

          // ── LISTA ──
          if (filtrados.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: _searchQuery.isNotEmpty
                    ? Icons.search_off
                    : Icons.people_outline,
                title: _searchQuery.isNotEmpty
                    ? 'Sin resultados'
                    : 'Sin deudores',
                subtitle: _searchQuery.isNotEmpty
                    ? 'No se encontraron deudores con "$_searchQuery"'
                    : 'Toca + para agregar tu primer deudor',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 88),
              sliver: SliverList.builder(
                itemCount: filtrados.length,
                itemBuilder: (context, index) {
                  final deudor = filtrados[index];
                  return _DeudorCard(
                    deudor: deudor,
                    onTap: () => _irADetalle(deudor),
                    onDismissed: () => _eliminar(deudor),
                  );
                },
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_nuevo_deudor',
        onPressed: _irACrearDeudor,
        icon: const Icon(Icons.person_add),
        label: const Text('Nuevo'),
      ),
    );
  }

  // ── Navegación ──

  void _irACrearDeudor() async {
    final creado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CrearDeudorScreen()),
    );
    if (creado == true) {
      ref.read(deudorListProvider.notifier).cargar();
    }
  }

  void _irADetalle(Deudor deudor) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetalleDeudorScreen(deudorId: deudor.id),
      ),
    ).then((_) => ref.read(deudorListProvider.notifier).cargar());
  }

  void _eliminar(Deudor deudor) {
    ref.read(deudorListProvider.notifier).eliminar(deudor.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${deudor.nombre} eliminado'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () {
            // No hay undo real con Hive, pero se puede re-crear
          },
        ),
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Cobrex',
      applicationVersion: '1.0.0',
      applicationLegalese: '© 2026 Cobrex',
      children: [
        const SizedBox(height: 16),
        const Text(
          'Gestión de deudas offline.\n'
          'Todos los datos se almacenan localmente.',
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════
//  WIDGETS PRIVADOS
// ═══════════════════════════════════════════════

class _ResumenGlobal extends StatelessWidget {
  final int totalDeudores;
  final double porCobrar;
  final double cobrado;

  const _ResumenGlobal({
    required this.totalDeudores,
    required this.porCobrar,
    required this.cobrado,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _ResumenItem(
          icon: Icons.people,
          valor: '$totalDeudores',
          etiqueta: 'Deudores',
        ),
        _ResumenItem(
          icon: Icons.account_balance_wallet,
          valor: AppFormatters.currency(porCobrar),
          etiqueta: 'Por cobrar',
        ),
        _ResumenItem(
          icon: Icons.check_circle,
          valor: AppFormatters.currency(cobrado),
          etiqueta: 'Cobrado',
        ),
      ],
    );
  }
}

class _ResumenItem extends StatelessWidget {
  final IconData icon;
  final String valor;
  final String etiqueta;

  const _ResumenItem({
    required this.icon,
    required this.valor,
    required this.etiqueta,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white70, size: 22),
        const SizedBox(height: 4),
        Text(
          valor,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          etiqueta,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}

class _FiltroChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;

  const _FiltroChip({
    required this.label,
    required this.count,
    required this.selected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? AppTheme.primaryColor;
    return FilterChip(
      label: Text('$label ($count)'),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: chipColor.withValues(alpha: 0.15),
      checkmarkColor: chipColor,
      labelStyle: TextStyle(
        color: selected ? chipColor : AppTheme.textSecondary,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 13,
      ),
      side: BorderSide(
        color: selected ? chipColor : const Color(0xFFDADCE0),
      ),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _DeudorCard extends StatelessWidget {
  final Deudor deudor;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  const _DeudorCard({
    required this.deudor,
    required this.onTap,
    required this.onDismissed,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(deudor.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmarEliminar(context),
      onDismissed: (_) => onDismissed(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.errorColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white, size: 28),
      ),
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Avatar con inicial
                _Avatar(
                  letra: deudor.nombre.isNotEmpty
                      ? deudor.nombre[0].toUpperCase()
                      : '?',
                  pagado: deudor.estaPagado,
                ),
                const SizedBox(width: 14),

                // Nombre + info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        deudor.nombre,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${deudor.listaPagos.length} pago(s)  •  '
                        '${AppFormatters.date(deudor.creadoEn)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      if (!deudor.estaPagado &&
                          deudor.fechaProximoPago != null) ...[
                        const SizedBox(height: 4),
                        _EstadoPagoIndicator(deudor: deudor),
                      ],
                      const SizedBox(height: 8),
                      // Barra de progreso
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: deudor.porcentajePagado,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppFormatters.debtStatusColor(
                              deudor.deudaActual,
                              deudor.deudaInicial,
                            ),
                          ),
                          minHeight: 5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Monto pendiente
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AppFormatters.currency(deudor.deudaActual),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: deudor.estaPagado
                            ? AppTheme.secondaryColor
                            : AppTheme.errorColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: deudor.estaPagado
                            ? AppTheme.secondaryColor.withValues(alpha: 0.1)
                            : AppTheme.errorColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        deudor.estaPagado ? 'Saldado' : 'Pendiente',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: deudor.estaPagado
                              ? AppTheme.secondaryColor
                              : AppTheme.errorColor,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right,
                  color: AppTheme.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmarEliminar(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Eliminar deudor'),
            content: Text(
              '¿Eliminar a "${deudor.nombre}" y todo su historial?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                style:
                    TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        ) ??
        false;
  }
}

class _Avatar extends StatelessWidget {
  final String letra;
  final bool pagado;

  const _Avatar({required this.letra, required this.pagado});

  @override
  Widget build(BuildContext context) {
    final color = pagado ? AppTheme.secondaryColor : AppTheme.errorColor;
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.12),
      radius: 26,
      child: Text(
        letra,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

/// Indicador de estado de pago con color y texto.
///
/// - 🟢 VERDE → al día ("Próximo pago en X días")
/// - 🟡 AMARILLO → pago mañana ("Pago mañana")
/// - 🔴 ROJO → pago vencido ("Pago vencido")
/// - También muestra "Pago hoy" en amarillo oscuro.
class _EstadoPagoIndicator extends StatelessWidget {
  final Deudor deudor;

  const _EstadoPagoIndicator({required this.deudor});

  @override
  Widget build(BuildContext context) {
    final estado = _calcularEstado();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: estado.color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            estado.texto,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: estado.color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  ({Color color, String texto}) _calcularEstado() {
    final fechaPago = deudor.fechaProximoPago;
    if (fechaPago == null) {
      return (color: AppTheme.secondaryColor, texto: 'Al día');
    }

    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final fechaPagoSinHora = DateTime(
      fechaPago.year,
      fechaPago.month,
      fechaPago.day,
    );

    final diferenciaDias = fechaPagoSinHora.difference(hoy).inDays;

    if (diferenciaDias < 0) {
      // Pago vencido → ROJO
      return (color: AppTheme.errorColor, texto: 'Pago vencido');
    } else if (diferenciaDias == 0) {
      // Pago hoy → AMARILLO/naranja
      return (color: const Color(0xFFE65100), texto: 'Pago hoy');
    } else if (diferenciaDias == 1) {
      // Pago mañana → AMARILLO
      return (color: AppTheme.warningColor, texto: 'Pago mañana');
    } else {
      // Al día → VERDE
      return (
        color: AppTheme.secondaryColor,
        texto: 'Próximo pago en $diferenciaDias días',
      );
    }
  }
}
