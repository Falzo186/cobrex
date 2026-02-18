// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'frecuencia_pago.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class FrecuenciaPagoAdapter extends TypeAdapter<FrecuenciaPago> {
  @override
  final int typeId = 2;

  @override
  FrecuenciaPago read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return FrecuenciaPago.semanal;
      case 1:
        return FrecuenciaPago.mensual;
      default:
        return FrecuenciaPago.mensual;
    }
  }

  @override
  void write(BinaryWriter writer, FrecuenciaPago obj) {
    switch (obj) {
      case FrecuenciaPago.semanal:
        writer.writeByte(0);
      case FrecuenciaPago.mensual:
        writer.writeByte(1);
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FrecuenciaPagoAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
