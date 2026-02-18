import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import 'hive_service.dart';
import 'notification_service.dart';

/// Servicio principal de gestión de deudas con Hive.
///
/// Centraliza toda la lógica de negocio:
/// - Crear y eliminar deudores
/// - Registrar pagos
/// - Actualizar deuda actual
/// - Obtener historial de pagos
/// - Calcular deuda restante
class DeudaService {
  static const _uuid = Uuid();

  // ─────────────────────────────────────────
  //  CREAR DEUDOR
  // ─────────────────────────────────────────

  /// Crea un nuevo deudor con deuda inicial.
  ///
  /// La [deudaActual] se establece igual a [deudaInicial].
  /// Retorna el [Deudor] creado y persistido en Hive.
  Future<Deudor> crearDeudor({
    required String nombre,
    String? telefono,
    required double deudaInicial,
    FrecuenciaPago? tipoFrecuenciaPago,
    int? diaPagoSemana,
    int? diaPagoMes,
    bool recordatorioActivo = false,
  }) async {
    if (nombre.trim().isEmpty) {
      throw ArgumentError('El nombre no puede estar vacío');
    }
    if (deudaInicial <= 0) {
      throw ArgumentError('La deuda inicial debe ser mayor a 0');
    }

    final deudor = Deudor.crear(
      id: _uuid.v4(),
      nombre: nombre,
      telefono: telefono,
      deudaInicial: deudaInicial,
      tipoFrecuenciaPago: tipoFrecuenciaPago,
      diaPagoSemana: diaPagoSemana,
      diaPagoMes: diaPagoMes,
      recordatorioActivo: recordatorioActivo,
    );

    final box = HiveService.getDeudoresBox();
    await box.put(deudor.id, deudor);
    await box.flush(); // Persistir inmediatamente en disco

    // Programar recordatorio si está activo
    await NotificationService.programarRecordatorioDeudor(
      deudorId: deudor.id,
      nombreDeudor: deudor.nombre,
      recordatorioActivo: deudor.recordatorioActivo,
      fechaProximoPago: deudor.fechaProximoPago,
    );

    return deudor;
  }

  // ─────────────────────────────────────────
  //  REGISTRAR PAGO
  // ─────────────────────────────────────────

  /// Registra un pago para un deudor.
  ///
  /// Crea un [Pago] con snapshot de deuda antes/después,
  /// actualiza [deudaActual] y persiste en Hive.
  ///
  /// Lanza [Exception] si el deudor no existe.
  /// Lanza [ArgumentError] si el monto es inválido o excede la deuda.
  Future<Pago> registrarPago({
    required String deudorId,
    required double monto,
  }) async {
    final box = HiveService.getDeudoresBox();
    final deudor = box.get(deudorId);
    if (deudor == null) {
      throw Exception('Deudor no encontrado: $deudorId');
    }
    if (deudor.estaPagado) {
      throw Exception('La deuda de "${deudor.nombre}" ya está saldada');
    }

    // Deudor.registrarPago valida monto > 0 y monto <= deudaActual
    final pago = deudor.registrarPago(monto);

    // 1. Recalcular fechaProximoPago
    if (deudor.tipoFrecuenciaPago != null) {
      deudor.actualizarProximoPago();
    }

    // 2. Guardar nueva fecha (y pago) en Hive
    await box.put(deudorId, deudor);
    await box.flush();

    // 3. Reprogramar notificaciones (fire-and-forget, no bloquea el registro)
    _reprogramarNotificaciones(
      deudorId: deudor.id,
      nombreDeudor: deudor.nombre,
      recordatorioActivo: deudor.recordatorioActivo,
      fechaProximoPago: deudor.fechaProximoPago,
    );

    return pago;
  }

  // ─────────────────────────────────────────
  //  ACTUALIZAR DEUDA ACTUAL
  // ─────────────────────────────────────────

  /// Actualiza la deuda actual de un deudor manualmente.
  ///
  /// Útil para ajustes, correcciones o recargos.
  /// [nuevaDeuda] debe ser >= 0.
  Future<Deudor> actualizarDeudaActual({
    required String deudorId,
    required double nuevaDeuda,
  }) async {
    if (nuevaDeuda < 0) {
      throw ArgumentError('La deuda no puede ser negativa');
    }

    final box = HiveService.getDeudoresBox();
    final deudor = box.get(deudorId);
    if (deudor == null) {
      throw Exception('Deudor no encontrado: $deudorId');
    }

    deudor.deudaActual = nuevaDeuda;
    await box.put(deudorId, deudor);
    await box.flush(); // Persistir cambio inmediatamente
    return deudor;
  }

  /// Actualiza datos editables del deudor (nombre, teléfono).
  Future<Deudor> actualizarDeudor({
    required String id,
    String? nombre,
    String? telefono,
    FrecuenciaPago? tipoFrecuenciaPago,
    int? diaPagoSemana,
    int? diaPagoMes,
    bool? recordatorioActivo,
    bool limpiarFrecuencia = false,
  }) async {
    final box = HiveService.getDeudoresBox();
    final deudor = box.get(id);
    if (deudor == null) {
      throw Exception('Deudor no encontrado: $id');
    }

    if (nombre != null && nombre.trim().isNotEmpty) {
      deudor.nombre = nombre.trim();
    }
    if (telefono != null) {
      deudor.telefono = telefono.trim().isEmpty ? null : telefono.trim();
    }

    // Frecuencia de pago
    if (limpiarFrecuencia) {
      deudor.tipoFrecuenciaPago = null;
      deudor.diaPagoSemana = null;
      deudor.diaPagoMes = null;
      deudor.fechaProximoPago = null;
      deudor.recordatorioActivo = false;
    } else if (tipoFrecuenciaPago != null) {
      deudor.tipoFrecuenciaPago = tipoFrecuenciaPago;
      deudor.diaPagoSemana = diaPagoSemana;
      deudor.diaPagoMes = diaPagoMes;
      if (recordatorioActivo != null) {
        deudor.recordatorioActivo = recordatorioActivo;
      }
      deudor.actualizarProximoPago();
    }

    await box.put(id, deudor);
    await box.flush(); // Persistir edición inmediatamente

    // Reprogramar o cancelar recordatorio según configuración
    await NotificationService.programarRecordatorioDeudor(
      deudorId: deudor.id,
      nombreDeudor: deudor.nombre,
      recordatorioActivo: deudor.recordatorioActivo,
      fechaProximoPago: deudor.fechaProximoPago,
    );

    return deudor;
  }

  // ─────────────────────────────────────────
  //  OBTENER HISTORIAL DE PAGOS
  // ─────────────────────────────────────────

  /// Obtiene la lista de pagos de un deudor, ordenados del más reciente al más
  /// antiguo.
  ///
  /// Retorna una lista vacía si el deudor no tiene pagos.
  /// Lanza [Exception] si el deudor no existe.
  List<Pago> obtenerHistorialPagos(String deudorId) {
    final box = HiveService.getDeudoresBox();
    final deudor = box.get(deudorId);
    if (deudor == null) {
      throw Exception('Deudor no encontrado: $deudorId');
    }

    // Copia defensiva ordenada de más reciente a más antiguo
    return List<Pago>.from(deudor.listaPagos.reversed);
  }

  /// Número total de pagos registrados para un deudor.
  int cantidadPagos(String deudorId) {
    final box = HiveService.getDeudoresBox();
    final deudor = box.get(deudorId);
    return deudor?.listaPagos.length ?? 0;
  }

  // ─────────────────────────────────────────
  //  ELIMINAR DEUDOR
  // ─────────────────────────────────────────

  /// Elimina un deudor y todo su historial de pagos de Hive.
  ///
  /// Esta operación es irreversible.
  Future<void> eliminarDeudor(String id) async {
    final box = HiveService.getDeudoresBox();
    if (!box.containsKey(id)) {
      throw Exception('Deudor no encontrado: $id');
    }
    await box.delete(id);
    await box.flush(); // Persistir eliminación inmediatamente

    // Cancelar recordatorio del deudor eliminado
    await NotificationService.cancelarRecordatorioDeudor(id);
  }

  // ─────────────────────────────────────────
  //  CALCULAR DEUDA RESTANTE
  // ─────────────────────────────────────────

  /// Calcula la deuda restante de un deudor específico.
  double calcularDeudaRestante(String deudorId) {
    final box = HiveService.getDeudoresBox();
    final deudor = box.get(deudorId);
    if (deudor == null) {
      throw Exception('Deudor no encontrado: $deudorId');
    }
    return deudor.deudaActual;
  }

  /// Resumen global: deuda restante total de todos los deudores.
  double deudaRestanteGlobal() {
    final box = HiveService.getDeudoresBox();
    return box.values.fold<double>(0.0, (sum, d) => sum + d.deudaActual);
  }

  /// Resumen global: total cobrado de todos los deudores.
  double totalCobrado() {
    final box = HiveService.getDeudoresBox();
    return box.values.fold<double>(0.0, (sum, d) => sum + d.totalPagado);
  }

  // ─────────────────────────────────────────
  //  NOTIFICACIONES (FIRE-AND-FORGET)
  // ─────────────────────────────────────────

  /// Reprograma notificaciones de un deudor sin bloquear.
  ///
  /// Se ejecuta en segundo plano (fire-and-forget) para no retrasar
  /// operaciones del usuario como el registro de pagos.
  static void _reprogramarNotificaciones({
    required String deudorId,
    required String nombreDeudor,
    required bool recordatorioActivo,
    DateTime? fechaProximoPago,
  }) {
    Future(() async {
      try {
        await NotificationService.cancelarRecordatorioDeudor(deudorId);
        await NotificationService.programarRecordatorioDeudor(
          deudorId: deudorId,
          nombreDeudor: nombreDeudor,
          recordatorioActivo: recordatorioActivo,
          fechaProximoPago: fechaProximoPago,
        );
      } catch (e) {
        debugPrint('Error reprogramando notificaciones: $e');
      }
    });
  }

  // ─────────────────────────────────────────
  //  CONSULTAS
  // ─────────────────────────────────────────

  /// Obtiene un deudor por su ID. Retorna null si no existe.
  Deudor? obtenerPorId(String id) {
    final box = HiveService.getDeudoresBox();
    return box.get(id);
  }

  /// Obtiene todos los deudores ordenados por nombre.
  List<Deudor> obtenerTodos() {
    final box = HiveService.getDeudoresBox();
    final deudores = box.values.toList();
    deudores.sort(
      (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
    );
    return deudores;
  }

  /// Obtiene solo los deudores que aún tienen deuda pendiente.
  List<Deudor> obtenerConDeudaPendiente() {
    return obtenerTodos().where((d) => !d.estaPagado).toList();
  }

  /// Obtiene solo los deudores que ya saldaron su deuda.
  List<Deudor> obtenerSaldados() {
    return obtenerTodos().where((d) => d.estaPagado).toList();
  }

  /// Busca deudores por nombre (case-insensitive).
  List<Deudor> buscar(String query) {
    final lowerQuery = query.toLowerCase().trim();
    if (lowerQuery.isEmpty) return obtenerTodos();
    return obtenerTodos()
        .where((d) => d.nombre.toLowerCase().contains(lowerQuery))
        .toList();
  }
}
