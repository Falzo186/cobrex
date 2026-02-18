// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'debtor.dart';

// NOTE: Requires FrecuenciaPago from frecuencia_pago.dart (imported via debtor.dart)

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DeudorAdapter extends TypeAdapter<Deudor> {
  @override
  final int typeId = 0;

  @override
  Deudor read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Deudor(
      id: fields[0] as String,
      nombre: fields[1] as String,
      telefono: fields[2] as String?,
      deudaInicial: fields[3] as double,
      deudaActual: fields[4] as double,
      listaPagos: (fields[5] as List).cast<Pago>(),
      creadoEn: fields[6] as DateTime,
      tipoFrecuenciaPago: fields[7] as FrecuenciaPago?,
      diaPagoSemana: fields[8] as int?,
      diaPagoMes: fields[9] as int?,
      fechaProximoPago: fields[10] as DateTime?,
      recordatorioActivo: fields[11] as bool? ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, Deudor obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.nombre)
      ..writeByte(2)
      ..write(obj.telefono)
      ..writeByte(3)
      ..write(obj.deudaInicial)
      ..writeByte(4)
      ..write(obj.deudaActual)
      ..writeByte(5)
      ..write(obj.listaPagos)
      ..writeByte(6)
      ..write(obj.creadoEn)
      ..writeByte(7)
      ..write(obj.tipoFrecuenciaPago)
      ..writeByte(8)
      ..write(obj.diaPagoSemana)
      ..writeByte(9)
      ..write(obj.diaPagoMes)
      ..writeByte(10)
      ..write(obj.fechaProximoPago)
      ..writeByte(11)
      ..write(obj.recordatorioActivo);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeudorAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
