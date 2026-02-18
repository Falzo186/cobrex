import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/services.dart';

/// Provider para el servicio de deudas.
final deudaServiceProvider = Provider<DeudaService>((ref) {
  return DeudaService();
});

// ──────────────────────────────────────────────
// DEUDORES
// ──────────────────────────────────────────────

/// Notifier que maneja el estado de la lista de deudores.
class DeudorListNotifier extends StateNotifier<List<Deudor>> {
  final DeudaService _service;

  DeudorListNotifier(this._service) : super([]) {
    cargar();
  }

  /// Carga todos los deudores desde Hive.
  void cargar() {
    state = _service.obtenerTodos();
  }

  /// Agrega un nuevo deudor con deuda inicial.
  Future<Deudor> agregar({
    required String nombre,
    String? telefono,
    required double deudaInicial,
    FrecuenciaPago? tipoFrecuenciaPago,
    int? diaPagoSemana,
    int? diaPagoMes,
    bool recordatorioActivo = false,
  }) async {
    final deudor = await _service.crearDeudor(
      nombre: nombre,
      telefono: telefono,
      deudaInicial: deudaInicial,
      tipoFrecuenciaPago: tipoFrecuenciaPago,
      diaPagoSemana: diaPagoSemana,
      diaPagoMes: diaPagoMes,
      recordatorioActivo: recordatorioActivo,
    );
    cargar();
    return deudor;
  }

  /// Actualiza datos editables del deudor.
  Future<void> actualizar({
    required String id,
    String? nombre,
    String? telefono,
    FrecuenciaPago? tipoFrecuenciaPago,
    int? diaPagoSemana,
    int? diaPagoMes,
    bool? recordatorioActivo,
    bool limpiarFrecuencia = false,
  }) async {
    await _service.actualizarDeudor(
      id: id,
      nombre: nombre,
      telefono: telefono,
      tipoFrecuenciaPago: tipoFrecuenciaPago,
      diaPagoSemana: diaPagoSemana,
      diaPagoMes: diaPagoMes,
      recordatorioActivo: recordatorioActivo,
      limpiarFrecuencia: limpiarFrecuencia,
    );
    cargar();
  }

  /// Registra un pago y recarga el estado.
  Future<Pago> registrarPago({
    required String deudorId,
    required double monto,
  }) async {
    final pago = await _service.registrarPago(
      deudorId: deudorId,
      monto: monto,
    );
    cargar();
    return pago;
  }

  /// Elimina un deudor y todo su historial.
  Future<void> eliminar(String id) async {
    await _service.eliminarDeudor(id);
    cargar();
  }

  /// Busca deudores por nombre.
  List<Deudor> buscar(String query) {
    if (query.trim().isEmpty) return state;
    return _service.buscar(query);
  }

  /// Total por cobrar global.
  double get totalPorCobrar => _service.deudaRestanteGlobal();

  /// Total cobrado global.
  double get totalCobrado => _service.totalCobrado();
}

/// Provider principal de la lista de deudores.
final deudorListProvider =
    StateNotifierProvider<DeudorListNotifier, List<Deudor>>((ref) {
  final service = ref.watch(deudaServiceProvider);
  return DeudorListNotifier(service);
});
