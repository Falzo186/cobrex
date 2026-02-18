import 'package:hive/hive.dart';
import 'frecuencia_pago.dart';
import 'payment.dart';

part 'debtor.g.dart';

/// Modelo que representa un deudor con su historial de pagos embebido.
///
/// Contiene la deuda inicial, la deuda actual (calculada automáticamente)
/// y la lista completa de pagos para trazabilidad offline.
@HiveType(typeId: 0)
class Deudor extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String nombre;

  @HiveField(2)
  String? telefono;

  @HiveField(3)
  final double deudaInicial;

  @HiveField(4)
  double deudaActual;

  @HiveField(5)
  List<Pago> listaPagos;

  @HiveField(6)
  final DateTime creadoEn;

  /// Tipo de frecuencia de pago (semanal o mensual).
  @HiveField(7)
  FrecuenciaPago? tipoFrecuenciaPago;

  /// Día de pago en la semana (1=lunes a 7=domingo).
  /// Solo aplica si [tipoFrecuenciaPago] es [FrecuenciaPago.semanal].
  @HiveField(8)
  int? diaPagoSemana;

  /// Día de pago en el mes (1 a 31).
  /// Solo aplica si [tipoFrecuenciaPago] es [FrecuenciaPago.mensual].
  @HiveField(9)
  int? diaPagoMes;

  /// Fecha calculada del próximo pago.
  @HiveField(10)
  DateTime? fechaProximoPago;

  /// Si el recordatorio de pago está activo.
  @HiveField(11)
  bool recordatorioActivo;

  Deudor({
    required this.id,
    required this.nombre,
    this.telefono,
    required this.deudaInicial,
    required this.deudaActual,
    List<Pago>? listaPagos,
    required this.creadoEn,
    this.tipoFrecuenciaPago,
    this.diaPagoSemana,
    this.diaPagoMes,
    this.fechaProximoPago,
    this.recordatorioActivo = false,
  }) : listaPagos = listaPagos ?? [];

  /// Crea un nuevo deudor con deuda actual = deuda inicial.
  factory Deudor.crear({
    required String id,
    required String nombre,
    String? telefono,
    required double deudaInicial,
    FrecuenciaPago? tipoFrecuenciaPago,
    int? diaPagoSemana,
    int? diaPagoMes,
    bool recordatorioActivo = false,
  }) {
    final deudor = Deudor(
      id: id,
      nombre: nombre.trim(),
      telefono: telefono?.trim(),
      deudaInicial: deudaInicial,
      deudaActual: deudaInicial,
      listaPagos: [],
      creadoEn: DateTime.now(),
      tipoFrecuenciaPago: tipoFrecuenciaPago,
      diaPagoSemana: diaPagoSemana,
      diaPagoMes: diaPagoMes,
      recordatorioActivo: recordatorioActivo,
    );
    deudor.fechaProximoPago = deudor.calcularProximoPago();
    return deudor;
  }

  /// Registra un pago y actualiza la deuda actual automáticamente.
  /// Guarda la [fechaProximoPago] actual como fecha programada del pago.
  /// Retorna el [Pago] creado.
  Pago registrarPago(double monto) {
    if (monto <= 0) {
      throw ArgumentError('El monto debe ser mayor a 0');
    }
    if (monto > deudaActual) {
      throw ArgumentError(
        'El monto (\$${monto.toStringAsFixed(2)}) excede la deuda actual '
        '(\$${deudaActual.toStringAsFixed(2)})',
      );
    }

    final pago = Pago.registrar(
      monto: monto,
      deudaActual: deudaActual,
      fechaProgramada: fechaProximoPago,
    );
    listaPagos.add(pago);
    deudaActual = pago.deudaDespues;
    return pago;
  }

  /// Total pagado (suma de todos los pagos).
  double get totalPagado => deudaInicial - deudaActual;

  /// Porcentaje pagado (0.0 a 1.0).
  double get porcentajePagado =>
      deudaInicial > 0 ? (totalPagado / deudaInicial).clamp(0.0, 1.0) : 0.0;

  /// ¿Está completamente pagada la deuda?
  bool get estaPagado => deudaActual <= 0;

  // ─────────────────────────────────────────
  //  CUMPLIMIENTO DE PAGOS
  // ─────────────────────────────────────────

  /// Pagos que tienen fecha programada registrada.
  List<Pago> get pagosConFechaProgramada =>
      listaPagos.where((p) => p.fechaProgramada != null).toList();

  /// Cantidad de pagos realizados a tiempo.
  int get pagosATiempo =>
      pagosConFechaProgramada.where((p) => p.fueATiempo == true).length;

  /// Cantidad de pagos realizados con retraso.
  int get pagosTardios =>
      pagosConFechaProgramada.where((p) => p.fueATiempo == false).length;

  /// Porcentaje de cumplimiento (0.0 a 1.0).
  /// Solo considera pagos con fecha programada.
  double get porcentajeCumplimiento {
    final total = pagosConFechaProgramada.length;
    if (total == 0) return 1.0;
    return pagosATiempo / total;
  }

  /// Copia del deudor con campos editables actualizados.
  Deudor copyWith({
    String? nombre,
    String? telefono,
    FrecuenciaPago? tipoFrecuenciaPago,
    int? diaPagoSemana,
    int? diaPagoMes,
    DateTime? fechaProximoPago,
    bool? recordatorioActivo,
  }) {
    return Deudor(
      id: id,
      nombre: nombre ?? this.nombre,
      telefono: telefono ?? this.telefono,
      deudaInicial: deudaInicial,
      deudaActual: deudaActual,
      listaPagos: List<Pago>.from(listaPagos),
      creadoEn: creadoEn,
      tipoFrecuenciaPago: tipoFrecuenciaPago ?? this.tipoFrecuenciaPago,
      diaPagoSemana: diaPagoSemana ?? this.diaPagoSemana,
      diaPagoMes: diaPagoMes ?? this.diaPagoMes,
      fechaProximoPago: fechaProximoPago ?? this.fechaProximoPago,
      recordatorioActivo: recordatorioActivo ?? this.recordatorioActivo,
    );
  }

  // ─────────────────────────────────────────
  //  FRECUENCIA DE PAGO
  // ─────────────────────────────────────────

  /// Calcula la fecha del próximo pago basándose en la frecuencia configurada.
  ///
  /// Reglas:
  /// - Si hoy es el día de pago y aún no termina el día → retorna hoy.
  /// - Si hoy es el día de pago pero ya pasó (23:59) → siguiente periodo.
  /// - Si el día ya pasó en este periodo → siguiente periodo.
  ///
  /// Retorna `null` si no hay frecuencia configurada.
  DateTime? calcularProximoPago() {
    if (tipoFrecuenciaPago == null) return null;

    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    // Consideramos que "ya pasó el día" si son las 23:59 o más
    final yaPasoHoy = ahora.hour >= 23 && ahora.minute >= 59;

    switch (tipoFrecuenciaPago!) {
      case FrecuenciaPago.semanal:
        if (diaPagoSemana == null) return null;
        // weekday: 1=lunes, 7=domingo (coincide con nuestro formato)
        var diasHasta = diaPagoSemana! - ahora.weekday;

        if (diasHasta == 0) {
          // Hoy es el día de pago
          if (yaPasoHoy) {
            diasHasta = 7; // Ya pasó → próxima semana
          } else {
            return hoy; // Aún es hoy
          }
        } else if (diasHasta < 0) {
          diasHasta += 7; // El día ya pasó esta semana
        }

        return DateTime(ahora.year, ahora.month, ahora.day + diasHasta);

      case FrecuenciaPago.mensual:
        if (diaPagoMes == null) return null;

        var mes = ahora.month;
        var anio = ahora.year;

        if (ahora.day == diaPagoMes!) {
          // Hoy es el día de pago
          if (yaPasoHoy) {
            // Ya pasó → siguiente mes
            mes++;
            if (mes > 12) {
              mes = 1;
              anio++;
            }
          } else {
            return hoy; // Aún es hoy
          }
        } else if (ahora.day > diaPagoMes!) {
          // El día ya pasó este mes → siguiente mes
          mes++;
          if (mes > 12) {
            mes = 1;
            anio++;
          }
        }

        // Ajustar si el día no existe en el mes (ej: 31 en febrero)
        final ultimoDia = DateTime(anio, mes + 1, 0).day;
        final dia = diaPagoMes! > ultimoDia ? ultimoDia : diaPagoMes!;
        return DateTime(anio, mes, dia);
    }
  }

  /// Actualiza [fechaProximoPago] recalculándola.
  void actualizarProximoPago() {
    fechaProximoPago = calcularProximoPago();
  }

  /// Indica si hoy es día de pago.
  bool get esDiaDePago {
    if (fechaProximoPago == null) return false;
    final hoy = DateTime.now();
    return fechaProximoPago!.year == hoy.year &&
        fechaProximoPago!.month == hoy.month &&
        fechaProximoPago!.day == hoy.day;
  }

  /// Indica si el pago está atrasado.
  bool get pagoAtrasado {
    if (fechaProximoPago == null || estaPagado) return false;
    return DateTime.now().isAfter(fechaProximoPago!);
  }

  /// Nombre legible del día de pago configurado.
  String? get diaPagoTexto {
    if (tipoFrecuenciaPago == null) return null;

    switch (tipoFrecuenciaPago!) {
      case FrecuenciaPago.semanal:
        if (diaPagoSemana == null) return null;
        const dias = [
          '', 'Lunes', 'Martes', 'Miércoles',
          'Jueves', 'Viernes', 'Sábado', 'Domingo',
        ];
        return 'Cada ${dias[diaPagoSemana!]}';

      case FrecuenciaPago.mensual:
        if (diaPagoMes == null) return null;
        return 'Día $diaPagoMes de cada mes';
    }
  }

  /// Serialización a Map (JSON).
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'telefono': telefono,
      'deudaInicial': deudaInicial,
      'deudaActual': deudaActual,
      'listaPagos': listaPagos.map((p) => p.toMap()).toList(),
      'creadoEn': creadoEn.toIso8601String(),
      'tipoFrecuenciaPago': tipoFrecuenciaPago?.name,
      'diaPagoSemana': diaPagoSemana,
      'diaPagoMes': diaPagoMes,
      'fechaProximoPago': fechaProximoPago?.toIso8601String(),
      'recordatorioActivo': recordatorioActivo,
    };
  }

  /// Deserialización desde Map (JSON).
  factory Deudor.fromMap(Map<String, dynamic> map) {
    return Deudor(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      telefono: map['telefono'] as String?,
      deudaInicial: (map['deudaInicial'] as num).toDouble(),
      deudaActual: (map['deudaActual'] as num).toDouble(),
      listaPagos: (map['listaPagos'] as List<dynamic>)
          .map((p) => Pago.fromMap(p as Map<String, dynamic>))
          .toList(),
      creadoEn: DateTime.parse(map['creadoEn'] as String),
      tipoFrecuenciaPago: map['tipoFrecuenciaPago'] != null
          ? FrecuenciaPago.values.byName(map['tipoFrecuenciaPago'] as String)
          : null,
      diaPagoSemana: map['diaPagoSemana'] as int?,
      diaPagoMes: map['diaPagoMes'] as int?,
      fechaProximoPago: map['fechaProximoPago'] != null
          ? DateTime.parse(map['fechaProximoPago'] as String)
          : null,
      recordatorioActivo: map['recordatorioActivo'] as bool? ?? false,
    );
  }

  @override
  String toString() =>
      'Deudor(id: $id, nombre: $nombre, '
      'deudaInicial: $deudaInicial, deudaActual: $deudaActual, '
      'pagos: ${listaPagos.length}, '
      'frecuencia: ${tipoFrecuenciaPago?.name}, '
      'proximoPago: $fechaProximoPago)';
}
