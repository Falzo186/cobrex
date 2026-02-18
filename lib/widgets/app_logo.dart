import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Widget reutilizable que muestra el logo de Cobrex.
///
/// Carga `assets/images/logo.png` y maneja errores automáticamente:
/// si la imagen no existe o no carga, muestra un ícono de respaldo.
///
/// Parámetros:
/// - [size]: Tamaño del logo (ancho y alto). Por defecto 40.
/// - [conTexto]: Si `true`, muestra "Cobrex" al lado del logo.
/// - [colorTexto]: Color del texto "Cobrex". Por defecto blanco.
/// - [soloIcono]: Si `true`, solo muestra el ícono sin contenedor decorativo.
class AppLogo extends StatelessWidget {
  final double size;
  final bool conTexto;
  final Color colorTexto;
  final bool soloIcono;

  const AppLogo({
    super.key,
    this.size = 40,
    this.conTexto = false,
    this.colorTexto = Colors.white,
    this.soloIcono = false,
  });

  /// Ruta del asset del logo.
  static const String assetPath = 'assets/images/logo.png';

  @override
  Widget build(BuildContext context) {
    final imagen = _buildImagen();

    if (soloIcono) {
      return conTexto ? _conTexto(imagen) : imagen;
    }

    final contenedor = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      clipBehavior: Clip.antiAlias,
      child: imagen,
    );

    return conTexto ? _conTexto(contenedor) : contenedor;
  }

  Widget _buildImagen() {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        // Respaldo: ícono si la imagen no existe o no carga
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(size * 0.25),
          ),
          child: Icon(
            Icons.account_balance_wallet,
            size: size * 0.55,
            color: AppTheme.primaryColor,
          ),
        );
      },
    );
  }

  Widget _conTexto(Widget logo) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        logo,
        const SizedBox(width: 10),
        Text(
          'Cobrex',
          style: TextStyle(
            fontSize: size * 0.5,
            fontWeight: FontWeight.bold,
            color: colorTexto,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}
