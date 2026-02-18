import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../models/models.dart';

/// Servicio de inicialización y persistencia de Hive.
///
/// Registra adaptadores y abre la caja de deudores.
/// Toda la data (deudor + pagos) vive en una sola box.
///
/// Usa [path_provider] para garantizar una ruta permanente
/// en el almacenamiento interno del dispositivo.
class HiveService {
  static const String deudoresBox = 'deudores';
  static const String _hiveCarpeta = 'cobrex_db';

  /// Inicializa Hive en una ruta permanente, registra adaptadores
  /// y abre la caja con compactación automática.
  static Future<void> init() async {
    // ── Ruta permanente en almacenamiento interno ──
    final directorio = await getApplicationDocumentsDirectory();
    final rutaHive = Directory('${directorio.path}/$_hiveCarpeta');
    if (!rutaHive.existsSync()) {
      rutaHive.createSync(recursive: true);
    }
    Hive.init(rutaHive.path);

    // ── Registrar adaptadores (orden: Pago, FrecuenciaPago, luego Deudor) ──
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(PagoAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(FrecuenciaPagoAdapter());
    }
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(DeudorAdapter());
    }

    // ── Abrir caja con compactación automática ──
    // Compacta cuando hay más de 50 entradas eliminadas acumuladas
    await Hive.openBox<Deudor>(
      deudoresBox,
      compactionStrategy: (entries, deletedEntries) {
        return deletedEntries > 50;
      },
    );
  }

  /// Obtiene la caja de deudores.
  static Box<Deudor> getDeudoresBox() => Hive.box<Deudor>(deudoresBox);

  /// Fuerza la escritura de datos pendientes a disco.
  ///
  /// Llamar después de operaciones críticas para garantizar
  /// que los datos se persistan inmediatamente.
  static Future<void> flush() async {
    final box = getDeudoresBox();
    await box.flush();
  }

  /// Cierra todas las cajas y Hive de forma segura.
  ///
  /// Fuerza flush antes de cerrar para no perder datos.
  static Future<void> close() async {
    final box = getDeudoresBox();
    if (box.isOpen) {
      await box.flush();
      await box.compact();
      await box.close();
    }
    await Hive.close();
  }
}
