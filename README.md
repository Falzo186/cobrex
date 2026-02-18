# Cobrex 💰

Aplicación móvil Flutter para gestión de deudas de personas. **Funciona completamente offline** usando Hive como base de datos local.

## Características

- ✅ Crear y editar deudores (nombre, teléfono, notas)
- ✅ Registrar deudas con monto y descripción
- ✅ Registrar pagos parciales o totales
- ✅ Cálculo automático de deuda restante
- ✅ Barra de progreso visual por deuda
- ✅ Resumen global de montos
- ✅ Búsqueda de deudores
- ✅ 100% offline — sin necesidad de internet

## Arquitectura

```
lib/
├── main.dart                    # Entry point + Hive init
├── models/                      # Modelos de datos (Hive)
│   ├── debtor.dart              # Modelo Deudor
│   ├── debt.dart                # Modelo Deuda
│   ├── payment.dart             # Modelo Pago
│   └── models.dart              # Barrel export
├── services/                    # Capa de servicios (CRUD)
│   ├── hive_service.dart        # Inicialización de Hive
│   ├── debtor_service.dart      # CRUD deudores
│   ├── debt_service.dart        # CRUD deudas + cálculos
│   ├── payment_service.dart     # CRUD pagos
│   └── services.dart            # Barrel export
├── providers/                   # Manejo de estado (Riverpod)
│   └── providers.dart           # StateNotifiers + Providers
├── screens/                     # Pantallas
│   ├── home_screen.dart         # Lista de deudores
│   └── debtor_detail_screen.dart # Detalle + deudas + pagos
├── widgets/                     # Widgets reutilizables
│   ├── add_debtor_dialog.dart   # Diálogo nuevo deudor
│   ├── add_debt_dialog.dart     # Diálogo nueva deuda
│   ├── add_payment_dialog.dart  # Diálogo nuevo pago
│   └── empty_state.dart         # Estado vacío
├── theme/                       # Tema visual
│   └── app_theme.dart           # Material 3 theme
└── utils/                       # Utilidades
    └── formatters.dart          # Formatos moneda/fecha
```

## Tecnologías

| Componente | Tecnología |
|---|---|
| Framework | Flutter 3.x |
| Lenguaje | Dart 3.x |
| Base de datos | Hive (offline) |
| Estado | Riverpod (StateNotifier) |
| UI | Material Design 3 |

## Cómo ejecutar

```bash
# 1. Crear estructura nativa Flutter
flutter create . --org com.cobrex

# 2. Obtener dependencias
flutter pub get

# 3. Ejecutar en emulador/dispositivo
flutter run
```

## Modelos de datos

### Debtor (Deudor)
| Campo | Tipo | Descripción |
|---|---|---|
| id | String | UUID único |
| name | String | Nombre completo |
| phone | String? | Teléfono (opcional) |
| notes | String? | Notas (opcional) |
| createdAt | DateTime | Fecha de creación |
| updatedAt | DateTime | Última actualización |

### Debt (Deuda)
| Campo | Tipo | Descripción |
|---|---|---|
| id | String | UUID único |
| debtorId | String | Referencia al deudor |
| originalAmount | double | Monto original |
| description | String | Descripción |
| isFullyPaid | bool | ¿Pagada completamente? |
| createdAt | DateTime | Fecha de creación |

### Payment (Pago)
| Campo | Tipo | Descripción |
|---|---|---|
| id | String | UUID único |
| debtId | String | Referencia a la deuda |
| debtorId | String | Referencia al deudor |
| amount | double | Monto del pago |
| note | String? | Nota (opcional) |
| createdAt | DateTime | Fecha del pago |
