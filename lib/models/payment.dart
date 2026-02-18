import 'package:hive/hive.dart';

part 'payment.g.dart';

/// Modelo que representa un pago realizado por un deudor.
///
/// Registra el monto pagado, la fecha, una instantánea
/// de la deuda antes y después del pago, y las fechas
/// programada vs real para trazabilidad de cumplimiento.
@HiveType(typeId: 1)
class Pago extends HiveObject {
  @HiveField(0)
  final DateTime fecha;

  @HiveField(1)
  final double monto;

  @HiveField(2)
  final double deudaAntes;

  @HiveField(3)
  final double deudaDespues;

  /// Fecha en la que estaba programado el pago (según frecuencia del deudor).
  /// `null` si el deudor no tenía frecuencia configurada al momento del pago.
  @HiveField(4)
  final DateTime? fechaProgramada;

  /// Fecha real en la que se realizó el pago.
  @HiveField(5)
  final DateTime fechaRealPago;

  Pago({
    required this.fecha,
    required this.monto,
    required this.deudaAntes,
    required this.deudaDespues,
    this.fechaProgramada,
    DateTime? fechaRealPago,
  }) : fechaRealPago = fechaRealPago ?? fecha;

  /// Crea un pago calculando automáticamente [deudaDespues].
  ///
  /// [fechaProgramada] es la fecha en la que estaba programado el pago
  /// según la frecuencia del deudor.
  factory Pago.registrar({
    required double monto,
    required double deudaActual,
    DateTime? fechaProgramada,
  }) {
    final ahora = DateTime.now();
    final despues = (deudaActual - monto).clamp(0.0, double.infinity);
    return Pago(
      fecha: ahora,
      monto: monto,
      deudaAntes: deudaActual,
      deudaDespues: despues,
      fechaProgramada: fechaProgramada,
      fechaRealPago: ahora,
    );
  }

  /// Indica si el pago se realizó a tiempo (en la fecha programada o antes).
  /// Retorna `null` si no había fecha programada.
  bool? get fueATiempo {
    if (fechaProgramada == null) return null;
    final programada = DateTime(
      fechaProgramada!.year,
      fechaProgramada!.month,
      fechaProgramada!.day,
    );
    final real = DateTime(
      fechaRealPago.year,
      fechaRealPago.month,
      fechaRealPago.day,
    );
    return !real.isAfter(programada);
  }

  /// Días de diferencia entre fecha programada y real.
  /// Negativo = anticipado, 0 = puntual, positivo = tardío.
  /// Retorna `null` si no había fecha programada.
  int? get diasDeDiferencia {
    if (fechaProgramada == null) return null;
    final programada = DateTime(
      fechaProgramada!.year,
      fechaProgramada!.month,
      fechaProgramada!.day,
    );
    final real = DateTime(
      fechaRealPago.year,
      fechaRealPago.month,
      fechaRealPago.day,
    );
    return real.difference(programada).inDays;
  }

  /// Texto descriptivo del cumplimiento.
  String? get cumplimientoTexto {
    final dias = diasDeDiferencia;
    if (dias == null) return null;
    if (dias < 0) return 'Anticipado (${dias.abs()} día${dias.abs() == 1 ? '' : 's'})';
    if (dias == 0) return 'Puntual';
    return 'Tardío ($dias día${dias == 1 ? '' : 's'})';
  }

  /// Serialización a Map (JSON).
  Map<String, dynamic> toMap() {
    return {
      'fecha': fecha.toIso8601String(),
      'monto': monto,
      'deudaAntes': deudaAntes,
      'deudaDespues': deudaDespues,
      'fechaProgramada': fechaProgramada?.toIso8601String(),
      'fechaRealPago': fechaRealPago.toIso8601String(),
    };
  }

  /// Deserialización desde Map (JSON).
  factory Pago.fromMap(Map<String, dynamic> map) {
    return Pago(
      fecha: DateTime.parse(map['fecha'] as String),
      monto: (map['monto'] as num).toDouble(),
      deudaAntes: (map['deudaAntes'] as num).toDouble(),
      deudaDespues: (map['deudaDespues'] as num).toDouble(),
      fechaProgramada: map['fechaProgramada'] != null
          ? DateTime.parse(map['fechaProgramada'] as String)
          : null,
      fechaRealPago: map['fechaRealPago'] != null
          ? DateTime.parse(map['fechaRealPago'] as String)
          : DateTime.parse(map['fecha'] as String),
    );
  }

  @override
  String toString() =>
      'Pago(fecha: $fecha, monto: $monto, '
      'deudaAntes: $deudaAntes, deudaDespues: $deudaDespues, '
      'fechaProgramada: $fechaProgramada, fechaRealPago: $fechaRealPago)';
}
