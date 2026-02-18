// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PagoAdapter extends TypeAdapter<Pago> {
  @override
  final int typeId = 1;

  @override
  Pago read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Pago(
      fecha: fields[0] as DateTime,
      monto: fields[1] as double,
      deudaAntes: fields[2] as double,
      deudaDespues: fields[3] as double,
      fechaProgramada: fields[4] as DateTime?,
      fechaRealPago: fields[5] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, Pago obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.fecha)
      ..writeByte(1)
      ..write(obj.monto)
      ..writeByte(2)
      ..write(obj.deudaAntes)
      ..writeByte(3)
      ..write(obj.deudaDespues)
      ..writeByte(4)
      ..write(obj.fechaProgramada)
      ..writeByte(5)
      ..write(obj.fechaRealPago);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PagoAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
