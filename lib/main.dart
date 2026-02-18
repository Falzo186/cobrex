import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'services/hive_service.dart';
import 'services/notification_service.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  // Preservar la splash nativa mientras se inicializa la app
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Inicializar locale español para fechas y monedas
  await initializeDateFormatting('es');

  // Inicializar Hive (base de datos local permanente)
  await HiveService.init();

  // Inicializar servicio de notificaciones locales
  await NotificationService.init();

  // Reprogramar recordatorios de pago para todos los deudores activos
  final deudores = HiveService.getDeudoresBox().values.toList();
  await NotificationService.reprogramarTodosLosRecordatorios(
    deudores
        .where((d) => !d.estaPagado)
        .map((d) => (
              id: d.id,
              nombre: d.nombre,
              recordatorioActivo: d.recordatorioActivo,
              fechaProximoPago: d.fechaProximoPago,
            ))
        .toList(),
  );

  // Verificar pagos atrasados al abrir la app
  await NotificationService.verificarPagosAtrasados();

  // Programar verificación diaria a medianoche
  await NotificationService.programarVerificacionDiaria();

  // Ejecutar app envuelta en ProviderScope (Riverpod)
  runApp(
    const ProviderScope(
      child: CobrexApp(),
    ),
  );
}

/// Aplicación principal Cobrex.
///
/// Usa [WidgetsBindingObserver] para guardar datos y cerrar Hive
/// cuando la app se cierra o pasa a segundo plano.
class CobrexApp extends StatefulWidget {
  const CobrexApp({super.key});

  @override
  State<CobrexApp> createState() => _CobrexAppState();
}

class _CobrexAppState extends State<CobrexApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HiveService.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Guardar datos cuando la app pasa a segundo plano o se cierra
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      HiveService.flush();
    }

    // Verificar pagos atrasados al volver a primer plano
    if (state == AppLifecycleState.resumed) {
      NotificationService.verificarPagosAtrasados();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cobrex',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
