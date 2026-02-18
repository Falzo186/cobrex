import 'package:hive/hive.dart';

part 'frecuencia_pago.g.dart';

/// Frecuencia con la que un deudor debe realizar pagos.
@HiveType(typeId: 2)
enum FrecuenciaPago {
  /// Pago cada semana en un día específico (lunes a domingo).
  @HiveField(0)
  semanal,

  /// Pago cada mes en un día específico (1 a 31).
  @HiveField(1)
  mensual,
}
