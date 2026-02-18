import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Utilidades de formato para la aplicación.
class AppFormatters {
  static final _currencyFormat = NumberFormat.currency(
    locale: 'es_MX',
    symbol: '\$',
    decimalDigits: 2,
  );

  static final _dateFormat = DateFormat('dd/MM/yyyy', 'es');
  static final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm', 'es');

  /// Formatea un monto a moneda.
  static String currency(double amount) {
    return _currencyFormat.format(amount);
  }

  /// Formatea una fecha.
  static String date(DateTime date) {
    return _dateFormat.format(date);
  }

  /// Formatea fecha y hora.
  static String dateTime(DateTime dateTime) {
    return _dateTimeFormat.format(dateTime);
  }

  /// Retorna el color apropiado según el porcentaje de pago.
  static Color debtStatusColor(double remaining, double original) {
    if (original <= 0) return Colors.grey;
    final ratio = remaining / original;
    if (ratio <= 0) return const Color(0xFF34A853); // verde - pagado
    if (ratio <= 0.3) return const Color(0xFF34A853); // verde - casi pagado
    if (ratio <= 0.7) return const Color(0xFFFBBC04); // amarillo - en progreso
    return const Color(0xFFEA4335); // rojo - mucho pendiente
  }
}
