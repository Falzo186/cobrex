import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/models.dart';

/// Servicio para generar comprobantes de pago en PDF.
///
/// Genera un PDF tipo recibo con diseño limpio y lo guarda
/// en almacenamiento local del dispositivo.
class ComprobantePdfService {
  static final _currencyFmt = NumberFormat.currency(
    locale: 'es_MX',
    symbol: '\$',
    decimalDigits: 2,
  );

  static final _dateFmt = DateFormat("dd 'de' MMMM 'de' yyyy", 'es');
  static final _timeFmt = DateFormat('HH:mm', 'es');

  /// Genera un PDF de comprobante de pago y lo guarda en almacenamiento local.
  ///
  /// Retorna el [File] del PDF generado.
  static Future<File> generar({
    required Deudor deudor,
    required Pago pago,
    int? numeroPago,
  }) async {
    final pdf = pw.Document(
      title: 'Comprobante de Pago - ${deudor.nombre}',
      author: 'Cobrex',
    );

    // Cargar fuente Roboto desde assets (si falla, usa la built-in)
    late pw.Font roboto;
    try {
      final regularData = await rootBundle.load('fonts/Roboto-Regular.ttf');
      roboto = pw.Font.ttf(regularData);
    } catch (_) {
      roboto = pw.Font.helvetica();
    }
    final robotoBold = pw.Font.helveticaBold();

    // Cargar logo PNG desde assets (puede ser null si no existe)
    pw.MemoryImage? logoPng;
    try {
      final logoData = await rootBundle.load('assets/images/logo.png');
      logoPng = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (_) {
      // Si no existe el logo, se usa texto como respaldo
      logoPng = null;
    }

    // Colores del diseño
    const azul = PdfColor.fromInt(0xFF1A73E8);
    const verde = PdfColor.fromInt(0xFF34A853);
    const grisClaro = PdfColor.fromInt(0xFFF8F9FA);
    const grisBorde = PdfColor.fromInt(0xFFDADCE0);
    const textoOscuro = PdfColor.fromInt(0xFF202124);
    const textoSecundario = PdfColor.fromInt(0xFF5F6368);

    final baseStyle = pw.TextStyle(font: roboto, fontSize: 11, color: textoOscuro);
    final boldStyle = pw.TextStyle(font: robotoBold, fontSize: 11, color: textoOscuro);
    final smallStyle = pw.TextStyle(font: roboto, fontSize: 9, color: textoSecundario);

    final numero = numeroPago ?? deudor.listaPagos.indexOf(pago) + 1;
    final fechaStr = _dateFmt.format(pago.fecha);
    final horaStr = _timeFmt.format(pago.fecha);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // ── ENCABEZADO ──
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                decoration: const pw.BoxDecoration(
                  color: azul,
                  borderRadius: pw.BorderRadius.only(
                    topLeft: pw.Radius.circular(8),
                    topRight: pw.Radius.circular(8),
                  ),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    // Logo centrado
                    if (logoPng != null) ...[
                      pw.Container(
                        width: 192,
                        height: 192,
                        child: pw.Image(logoPng, fit: pw.BoxFit.contain),
                      ),
                      pw.SizedBox(height: 12),
                    ],
                    // Título
                    pw.Text(
                      'COMPROBANTE DE PAGO',
                      style: pw.TextStyle(
                        font: robotoBold,
                        fontSize: 20,
                        color: PdfColors.white,
                        letterSpacing: 2,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'Pago #$numero',
                      style: pw.TextStyle(
                        font: roboto,
                        fontSize: 13,
                        color: const PdfColor.fromInt(0xCCFFFFFF),
                      ),
                    ),
                  ],
                ),
              ),

              // ── CUERPO DEL RECIBO ──
              pw.Container(
                padding: const pw.EdgeInsets.all(24),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  border: pw.Border.all(color: grisBorde),
                  borderRadius: const pw.BorderRadius.only(
                    bottomLeft: pw.Radius.circular(8),
                    bottomRight: pw.Radius.circular(8),
                  ),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // ─ Datos del deudor ─
                    pw.Text('DATOS DEL DEUDOR', style: pw.TextStyle(
                      font: robotoBold,
                      fontSize: 10,
                      color: azul,
                      letterSpacing: 1.5,
                    )),
                    pw.SizedBox(height: 8),
                    _buildRow('Nombre', deudor.nombre, baseStyle, boldStyle),
                    if (deudor.telefono != null && deudor.telefono!.isNotEmpty)
                      _buildRow('Teléfono', deudor.telefono!, baseStyle, boldStyle),
                    _buildRow('Fecha del pago', '$fechaStr  •  $horaStr', baseStyle, boldStyle),

                    pw.SizedBox(height: 16),
                    pw.Divider(color: grisBorde, thickness: 0.5),
                    pw.SizedBox(height: 16),

                    // ─ Detalle financiero ─
                    pw.Text('DETALLE DEL PAGO', style: pw.TextStyle(
                      font: robotoBold,
                      fontSize: 10,
                      color: azul,
                      letterSpacing: 1.5,
                    )),
                    pw.SizedBox(height: 8),

                    _buildRow(
                      'Deuda total inicial',
                      _currencyFmt.format(deudor.deudaInicial),
                      baseStyle,
                      boldStyle,
                    ),
                    _buildRow(
                      'Deuda antes del pago',
                      _currencyFmt.format(pago.deudaAntes),
                      baseStyle,
                      boldStyle,
                    ),

                    pw.SizedBox(height: 12),

                    // ─ Monto pagado (destacado) ─
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: pw.BoxDecoration(
                        color: grisClaro,
                        borderRadius: pw.BorderRadius.circular(6),
                        border: pw.Border.all(color: verde, width: 1.5),
                      ),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('MONTO PAGADO', style: pw.TextStyle(
                            font: robotoBold,
                            fontSize: 13,
                            color: verde,
                            letterSpacing: 1,
                          )),
                          pw.Text(
                            _currencyFmt.format(pago.monto),
                            style: pw.TextStyle(
                              font: robotoBold,
                              fontSize: 18,
                              color: verde,
                            ),
                          ),
                        ],
                      ),
                    ),

                    pw.SizedBox(height: 12),

                    _buildRow(
                      'Deuda restante',
                      _currencyFmt.format(pago.deudaDespues),
                      baseStyle,
                      pw.TextStyle(
                        font: robotoBold,
                        fontSize: 12,
                        color: pago.deudaDespues <= 0 ? verde : textoOscuro,
                      ),
                    ),

                    if (pago.deudaDespues <= 0) ...[
                      pw.SizedBox(height: 12),
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.symmetric(vertical: 8),
                        decoration: pw.BoxDecoration(
                          color: verde,
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Center(
                          child: pw.Text(
                            '✓  DEUDA SALDADA',
                            style: pw.TextStyle(
                              font: robotoBold,
                              fontSize: 12,
                              color: PdfColors.white,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],

                    pw.SizedBox(height: 20),
                    pw.Divider(color: grisBorde, thickness: 0.5),
                    pw.SizedBox(height: 12),

                    // ─ Barra de progreso ─
                    pw.Text('PROGRESO DE PAGO', style: pw.TextStyle(
                      font: robotoBold,
                      fontSize: 10,
                      color: azul,
                      letterSpacing: 1.5,
                    )),
                    pw.SizedBox(height: 8),

                    _buildProgressBar(
                      deudor.deudaInicial > 0
                          ? ((deudor.deudaInicial - pago.deudaDespues) /
                                  deudor.deudaInicial)
                              .clamp(0.0, 1.0)
                          : 0.0,
                      verde,
                      grisBorde,
                      roboto,
                      robotoBold,
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 24),

              // ── PIE DE PÁGINA ──
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Generado por Cobrex',
                      style: smallStyle,
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      DateFormat("dd/MM/yyyy HH:mm:ss", 'es')
                          .format(DateTime.now()),
                      style: smallStyle,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    // ── GUARDAR ARCHIVO ──
    final dir = await getApplicationDocumentsDirectory();
    final comprobantesDir = Directory('${dir.path}/cobrex/comprobantes');
    if (!await comprobantesDir.exists()) {
      await comprobantesDir.create(recursive: true);
    }

    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(pago.fecha);
    final nombreLimpio = deudor.nombre.replaceAll(RegExp(r'[^\w\s]'), '').replaceAll(' ', '_');
    final fileName = 'comprobante_${nombreLimpio}_$timestamp.pdf';
    final file = File('${comprobantesDir.path}/$fileName');

    await file.writeAsBytes(await pdf.save());
    return file;
  }

  /// Genera el PDF y lo abre con el visor predeterminado del dispositivo.
  static Future<File> generarYAbrir({
    required Deudor deudor,
    required Pago pago,
    int? numeroPago,
  }) async {
    final file = await generar(
      deudor: deudor,
      pago: pago,
      numeroPago: numeroPago,
    );
    await OpenFile.open(file.path);
    return file;
  }

  // ─────────────────────────────────────────
  //  COMPARTIR PDF
  // ─────────────────────────────────────────

  /// Genera el PDF y abre el diálogo nativo del sistema para compartir.
  ///
  /// El usuario puede elegir WhatsApp, correo, Bluetooth o cualquier
  /// otra app instalada en el dispositivo.
  ///
  /// Retorna el [ShareResult] con la acción elegida por el usuario.
  static Future<ShareResult> compartir({
    required Deudor deudor,
    required Pago pago,
    int? numeroPago,
  }) async {
    final file = await generar(
      deudor: deudor,
      pago: pago,
      numeroPago: numeroPago,
    );

    final numero = numeroPago ??
        deudor.listaPagos.indexOf(pago) + 1;

    final resultado = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'Comprobante de pago #$numero - ${deudor.nombre}',
        text: 'Comprobante de pago #$numero\n'
            'Deudor: ${deudor.nombre}\n'
            'Monto pagado: ${_currencyFmt.format(pago.monto)}\n'
            'Deuda restante: ${_currencyFmt.format(pago.deudaDespues)}',
      ),
    );

    return resultado;
  }

  /// Comparte un PDF ya generado (archivo existente).
  ///
  /// Útil cuando ya tienes el [File] y no necesitas regenerarlo.
  static Future<ShareResult> compartirArchivo({
    required File archivo,
    String? asunto,
    String? texto,
  }) async {
    final resultado = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(archivo.path, mimeType: 'application/pdf')],
        subject: asunto,
        text: texto,
      ),
    );

    return resultado;
  }

  /// Genera el PDF, lo comparte, y retorna tanto el archivo como el resultado.
  ///
  /// Método de conveniencia que combina generación + compartir.
  static Future<({File archivo, ShareResult resultado})> generarYCompartir({
    required Deudor deudor,
    required Pago pago,
    int? numeroPago,
  }) async {
    final file = await generar(
      deudor: deudor,
      pago: pago,
      numeroPago: numeroPago,
    );

    final numero = numeroPago ??
        deudor.listaPagos.indexOf(pago) + 1;

    final resultado = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'Comprobante de pago #$numero - ${deudor.nombre}',
        text: 'Comprobante de pago #$numero\n'
            'Deudor: ${deudor.nombre}\n'
            'Monto pagado: ${_currencyFmt.format(pago.monto)}\n'
            'Deuda restante: ${_currencyFmt.format(pago.deudaDespues)}',
      ),
    );

    return (archivo: file, resultado: resultado);
  }

  // ─────────────────────────────────────────
  //  WIDGETS INTERNOS DEL PDF
  // ─────────────────────────────────────────

  /// Fila label ↔ valor alineada.
  static pw.Widget _buildRow(
    String label,
    String value,
    pw.TextStyle baseStyle,
    pw.TextStyle valueStyle,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: baseStyle),
          pw.Text(value, style: valueStyle),
        ],
      ),
    );
  }

  /// Barra de progreso visual.
  static pw.Widget _buildProgressBar(
    double porcentaje,
    PdfColor color,
    PdfColor bgColor,
    pw.Font font,
    pw.Font fontBold,
  ) {
    final pct = (porcentaje * 100).toStringAsFixed(0);
    return pw.Column(
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Pagado',
              style: pw.TextStyle(font: font, fontSize: 9, color: const PdfColor.fromInt(0xFF5F6368)),
            ),
            pw.Text(
              '$pct%',
              style: pw.TextStyle(font: fontBold, fontSize: 11, color: color),
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.LayoutBuilder(
          builder: (context, constraints) {
            final totalWidth = constraints!.maxWidth;
            final filledWidth = totalWidth * porcentaje;
            return pw.ClipRRect(
              horizontalRadius: 4,
              verticalRadius: 4,
              child: pw.Stack(
                children: [
                  pw.Container(
                    height: 10,
                    width: totalWidth,
                    color: bgColor,
                  ),
                  pw.Container(
                    height: 10,
                    width: filledWidth,
                    decoration: pw.BoxDecoration(
                      color: color,
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
