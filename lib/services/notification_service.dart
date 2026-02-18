import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'hive_service.dart';

/// Callback de nivel superior para manejar respuestas a notificaciones en segundo plano.
@pragma('vm:entry-point')
void _onDidReceiveBackgroundNotificationResponse(
  NotificationResponse response,
) {
  debugPrint('Notificación en segundo plano: ${response.payload}');
}

/// Servicio para gestionar notificaciones locales en Cobrex.
///
/// Permite mostrar notificaciones inmediatas, programarlas para una
/// fecha/hora específica, y cancelarlas individual o masivamente.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Indica si la plataforma actual soporta notificaciones.
  static bool _soportado = false;

  /// Nombre del canal de notificaciones en Android.
  static const String _channelId = 'cobrex_pagos';
  static const String _channelName = 'Recordatorios de pago';
  static const String _channelDescription =
      'Notificaciones para recordar cobros y pagos pendientes';

  /// Callback opcional para cuando el usuario toca una notificación.
  static void Function(String? payload)? onNotificationTapped;

  // ---------------------------------------------------------------------------
  // Inicialización
  // ---------------------------------------------------------------------------

  /// Inicializa el plugin de notificaciones y la zona horaria local.
  ///
  /// Debe llamarse en `main()` después de `WidgetsFlutterBinding.ensureInitialized()`.
  static Future<void> init() async {
    // Notificaciones solo disponibles en Android/iOS
    if (!Platform.isAndroid && !Platform.isIOS) {
      debugPrint(
        'NotificationService: plataforma no soportada (${Platform.operatingSystem})',
      );
      return;
    }

    // Inicializar zonas horarias
    tz.initializeTimeZones();

    // Configuración Android
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // Configuración iOS / macOS
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onForegroundResponse,
      onDidReceiveBackgroundNotificationResponse:
          _onDidReceiveBackgroundNotificationResponse,
    );

    // Crear canal de notificación en Android (no-op en iOS)
    await _crearCanalAndroid();

    // Solicitar permisos en Android 13+
    if (Platform.isAndroid) {
      await _solicitarPermisosAndroid();
    }

    _soportado = true;
    debugPrint('NotificationService inicializado correctamente');
  }

  // ---------------------------------------------------------------------------
  // Mostrar notificación inmediata
  // ---------------------------------------------------------------------------

  /// Muestra una notificación inmediata.
  ///
  /// - [id]: Identificador único de la notificación (usar para cancelar después).
  /// - [titulo]: Título de la notificación.
  /// - [cuerpo]: Texto del cuerpo.
  /// - [payload]: Datos opcionales que se reciben al tocar la notificación.
  static Future<void> mostrarNotificacion({
    required int id,
    required String titulo,
    required String cuerpo,
    String? payload,
  }) async {
    if (!_soportado) return;
    final detalles = _detallesNotificacion();

    await _plugin.show(
      id: id,
      title: titulo,
      body: cuerpo,
      notificationDetails: detalles,
      payload: payload,
    );
  }

  // ---------------------------------------------------------------------------
  // Programar notificación
  // ---------------------------------------------------------------------------

  /// Programa una notificación para una fecha y hora específica.
  ///
  /// - [id]: Identificador único.
  /// - [titulo]: Título de la notificación.
  /// - [cuerpo]: Texto del cuerpo.
  /// - [fechaHora]: Fecha y hora en la que se mostrará la notificación.
  /// - [payload]: Datos opcionales.
  ///
  /// Si [fechaHora] ya pasó, la notificación se mostrará inmediatamente.
  static Future<void> programarNotificacion({
    required int id,
    required String titulo,
    required String cuerpo,
    required DateTime fechaHora,
    String? payload,
  }) async {
    if (!_soportado) return;
    final detalles = _detallesNotificacion();

    final tzFechaHora = tz.TZDateTime.from(fechaHora, tz.local);

    // Si la fecha ya pasó, mostrar inmediatamente
    if (tzFechaHora.isBefore(tz.TZDateTime.now(tz.local))) {
      await mostrarNotificacion(
        id: id,
        titulo: titulo,
        cuerpo: cuerpo,
        payload: payload,
      );
      return;
    }

    await _plugin.zonedSchedule(
      id: id,
      title: titulo,
      body: cuerpo,
      scheduledDate: tzFechaHora,
      notificationDetails: detalles,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );

    debugPrint(
      'Notificación #$id programada para ${fechaHora.toIso8601String()}',
    );
  }

  /// Programa una notificación diaria repetitiva a la hora indicada.
  ///
  /// - [id]: Identificador único.
  /// - [titulo]: Título.
  /// - [cuerpo]: Texto del cuerpo.
  /// - [hora]: Hora del día (0-23).
  /// - [minuto]: Minuto (0-59).
  /// - [payload]: Datos opcionales.
  static Future<void> programarNotificacionDiaria({
    required int id,
    required String titulo,
    required String cuerpo,
    required int hora,
    int minuto = 0,
    String? payload,
  }) async {
    if (!_soportado) return;
    final detalles = _detallesNotificacion();

    final ahora = tz.TZDateTime.now(tz.local);
    var programada = tz.TZDateTime(
      tz.local,
      ahora.year,
      ahora.month,
      ahora.day,
      hora,
      minuto,
    );

    // Si la hora de hoy ya pasó, programar para mañana
    if (programada.isBefore(ahora)) {
      programada = programada.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: id,
      title: titulo,
      body: cuerpo,
      scheduledDate: programada,
      notificationDetails: detalles,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payload,
    );

    debugPrint(
      'Notificación diaria #$id programada a las $hora:${minuto.toString().padLeft(2, '0')}',
    );
  }

  // ---------------------------------------------------------------------------
  // Cancelar notificaciones
  // ---------------------------------------------------------------------------

  /// Cancela una notificación específica por su [id].
  static Future<void> cancelarNotificacion(int id) async {
    if (!_soportado) return;
    await _plugin.cancel(id: id);
    debugPrint('Notificación #$id cancelada');
  }

  /// Cancela todas las notificaciones pendientes y mostradas.
  static Future<void> cancelarTodas() async {
    if (!_soportado) return;
    await _plugin.cancelAll();
    debugPrint('Todas las notificaciones canceladas');
  }

  // ---------------------------------------------------------------------------
  // Consultas
  // ---------------------------------------------------------------------------

  /// Obtiene la lista de notificaciones pendientes (programadas).
  static Future<List<PendingNotificationRequest>>
  obtenerPendientes() async {
    if (!_soportado) return [];
    return _plugin.pendingNotificationRequests();
  }

  /// Obtiene la lista de notificaciones activas (mostradas en la bandeja).
  static Future<List<ActiveNotification>> obtenerActivas() async {
    if (!_soportado) return [];
    return _plugin.getActiveNotifications();
  }

  // ---------------------------------------------------------------------------
  // Recordatorios de pago por deudor
  // ---------------------------------------------------------------------------

  /// Genera un ID de notificación estable para el recordatorio del día
  /// anterior a partir del ID del deudor.
  static int _notifIdDiaAntes(String deudorId) =>
      deudorId.hashCode.abs() % 0x7FFFFFFF;

  /// Genera un ID de notificación estable para la notificación del mismo
  /// día de pago (offset +1 para evitar colisión).
  static int _notifIdMismoDia(String deudorId) =>
      (deudorId.hashCode.abs() + 1) % 0x7FFFFFFF;

  /// Programa (o reprograma) las notificaciones de recordatorio para un deudor:
  ///
  /// 1. **1 día antes** a las 9:00 AM:
  ///    "Recordatorio de pago" / "El deudor [nombre] debe pagar mañana."
  ///
  /// 2. **Mismo día de pago** a las 9:00 AM:
  ///    "Hoy es día de pago" / "[Nombre] debe realizar su pago hoy."
  ///
  /// Solo programa si [recordatorioActivo] es `true` y [fechaProximoPago]
  /// no es `null`. Si no cumple las condiciones, cancela ambas notificaciones.
  static Future<void> programarRecordatorioDeudor({
    required String deudorId,
    required String nombreDeudor,
    required bool recordatorioActivo,
    DateTime? fechaProximoPago,
  }) async {
    final idDiaAntes = _notifIdDiaAntes(deudorId);
    final idMismoDia = _notifIdMismoDia(deudorId);

    // Si el recordatorio no está activo o no hay próximo pago, cancelar ambas
    if (!recordatorioActivo || fechaProximoPago == null) {
      await cancelarNotificacion(idDiaAntes);
      await cancelarNotificacion(idMismoDia);
      return;
    }

    final ahora = DateTime.now();

    // ── Notificación 1: un día antes a las 9:00 AM ──
    final fechaDiaAntes = DateTime(
      fechaProximoPago.year,
      fechaProximoPago.month,
      fechaProximoPago.day - 1,
      9,
    );

    if (fechaDiaAntes.isAfter(ahora)) {
      await programarNotificacion(
        id: idDiaAntes,
        titulo: 'Recordatorio de pago',
        cuerpo: 'El deudor $nombreDeudor debe pagar mañana.',
        fechaHora: fechaDiaAntes,
        payload: deudorId,
      );
      debugPrint(
        'Recordatorio (día antes) para "$nombreDeudor": '
        '${fechaDiaAntes.toIso8601String()}',
      );
    } else {
      await cancelarNotificacion(idDiaAntes);
    }

    // ── Notificación 2: mismo día de pago a las 9:00 AM ──
    final fechaMismoDia = DateTime(
      fechaProximoPago.year,
      fechaProximoPago.month,
      fechaProximoPago.day,
      9,
    );

    if (fechaMismoDia.isAfter(ahora)) {
      await programarNotificacion(
        id: idMismoDia,
        titulo: 'Hoy es día de pago',
        cuerpo: '$nombreDeudor debe realizar su pago hoy.',
        fechaHora: fechaMismoDia,
        payload: deudorId,
      );
      debugPrint(
        'Recordatorio (mismo día) para "$nombreDeudor": '
        '${fechaMismoDia.toIso8601String()}',
      );
    } else {
      await cancelarNotificacion(idMismoDia);
    }
  }

  /// Cancela todas las notificaciones de un deudor (día antes, mismo día
  /// y pago pendiente).
  static Future<void> cancelarRecordatorioDeudor(String deudorId) async {
    await cancelarNotificacion(_notifIdDiaAntes(deudorId));
    await cancelarNotificacion(_notifIdMismoDia(deudorId));
    await cancelarNotificacion(_notifIdPagoPendiente(deudorId));
  }

  /// Reprograma los recordatorios de todos los deudores que tengan
  /// [recordatorioActivo] = true y [fechaProximoPago] definida.
  ///
  /// Útil para llamar al iniciar la app y sincronizar notificaciones.
  static Future<void> reprogramarTodosLosRecordatorios(
    List<({String id, String nombre, bool recordatorioActivo, DateTime? fechaProximoPago})> deudores,
  ) async {
    for (final d in deudores) {
      await programarRecordatorioDeudor(
        deudorId: d.id,
        nombreDeudor: d.nombre,
        recordatorioActivo: d.recordatorioActivo,
        fechaProximoPago: d.fechaProximoPago,
      );
    }
    debugPrint(
      'Recordatorios reprogramados para ${deudores.length} deudores',
    );
  }

  // ---------------------------------------------------------------------------
  // Verificación de pagos atrasados
  // ---------------------------------------------------------------------------

  /// ID base para notificaciones de pago pendiente (offset +2).
  static int _notifIdPagoPendiente(String deudorId) =>
      (deudorId.hashCode.abs() + 2) % 0x7FFFFFFF;

  /// ID fijo para la verificación diaria programada a medianoche.
  static const int _verificacionDiariaId = 0x7FFFFFFE;

  /// Verifica todos los deudores activos buscando pagos atrasados.
  ///
  /// Condiciones para mostrar notificación:
  /// - `recordatorioActivo == true`
  /// - `fechaProximoPago != null`
  /// - `fecha actual > fechaProximoPago`
  /// - No existe un pago registrado en el día de `fechaProximoPago`
  /// - La deuda no está saldada
  ///
  /// Muestra notificación inmediata:
  ///   Título: "Pago pendiente"
  ///   Cuerpo: "[Nombre] no ha registrado su pago programado."
  static Future<void> verificarPagosAtrasados() async {
    if (!_soportado) return;
    final box = HiveService.getDeudoresBox();
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    int notificados = 0;

    for (final deudor in box.values) {
      // Solo verificar deudores con recordatorio activo, deuda pendiente
      // y fecha de próximo pago definida
      if (!deudor.recordatorioActivo ||
          deudor.estaPagado ||
          deudor.fechaProximoPago == null) {
        continue;
      }

      final fechaPago = DateTime(
        deudor.fechaProximoPago!.year,
        deudor.fechaProximoPago!.month,
        deudor.fechaProximoPago!.day,
      );

      // Solo si la fecha actual es posterior al día de pago
      if (hoy.compareTo(fechaPago) <= 0) continue;

      // Verificar si existe un pago registrado en el día de fechaProximoPago
      final tienePagoEseDia = deudor.listaPagos.any((pago) {
        final fechaPagoRegistrado = DateTime(
          pago.fecha.year,
          pago.fecha.month,
          pago.fecha.day,
        );
        return fechaPagoRegistrado.isAtSameMomentAs(fechaPago);
      });

      if (tienePagoEseDia) continue;

      // Mostrar notificación de pago pendiente
      await mostrarNotificacion(
        id: _notifIdPagoPendiente(deudor.id),
        titulo: 'Pago pendiente',
        cuerpo:
            '${deudor.nombre} no ha registrado su pago programado.',
        payload: deudor.id,
      );
      notificados++;
    }

    debugPrint(
      'Verificación de pagos atrasados: $notificados notificaciones enviadas',
    );
  }

  /// Programa una verificación diaria a medianoche (00:00).
  ///
  /// Utiliza [programarNotificacionDiaria] con una notificación silenciosa
  /// que dispara la verificación. Se complementa con la verificación
  /// al abrir la app.
  static Future<void> programarVerificacionDiaria() async {
    if (!_soportado) return;
    final ahora = tz.TZDateTime.now(tz.local);

    // Programar para las 00:05 del siguiente día (5 min después de medianoche)
    final medianoche = tz.TZDateTime(
      tz.local,
      ahora.year,
      ahora.month,
      ahora.day + 1,
      0,
      5,
    );

    final detalles = _detallesNotificacion();

    await _plugin.zonedSchedule(
      id: _verificacionDiariaId,
      title: 'Verificación de pagos',
      body: 'Revisando pagos pendientes...',
      scheduledDate: medianoche,
      notificationDetails: detalles,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    debugPrint(
      'Verificación diaria programada a las 00:05',
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers privados
  // ---------------------------------------------------------------------------

  /// Crea el canal de notificaciones en Android.
  static Future<void> _crearCanalAndroid() async {
    const canal = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(canal);
  }

  /// Solicita permisos de notificaciones en Android 13+.
  static Future<void> _solicitarPermisosAndroid() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin
    >();

    if (android != null) {
      await android.requestNotificationsPermission();
      await android.requestExactAlarmsPermission();
    }
  }

  /// Genera los detalles de presentación de la notificación.
  static NotificationDetails _detallesNotificacion() {
    const androidDetalles = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
      channelShowBadge: true,
      autoCancel: true,
    );

    const iosDetalles = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return const NotificationDetails(
      android: androidDetalles,
      iOS: iosDetalles,
    );
  }

  /// Callback cuando el usuario toca la notificación en primer plano.
  static void _onForegroundResponse(NotificationResponse response) {
    debugPrint('Notificación tocada: ${response.payload}');
    onNotificationTapped?.call(response.payload);
  }
}
