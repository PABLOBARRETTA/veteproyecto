// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'consulta_collection.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ConsultaCollectionAdapter extends TypeAdapter<ConsultaCollection> {
  @override
  final int typeId = 3;

  @override
  ConsultaCollection read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ConsultaCollection(
      id: fields[0] as String,
      mascotaId: fields[1] as String,
      fechaConsulta: fields[2] as DateTime,
      motivo: fields[3] as String,
      sintomas: fields[4] as String?,
      diagnostico: fields[5] as String?,
      tratamiento: fields[6] as String?,
      observaciones: fields[7] as String?,
      veterinario: fields[8] as String,
      proximaCita: fields[9] as DateTime?,
      adjuntos: (fields[10] as List).cast<String>(),
      estado: fields[11] as String,
      activa: fields[12] as bool,
      fechaAlta: fields[13] as DateTime,
      fechaBaja: fields[14] as DateTime?,
      tipoEvento: fields[15] as String,
      loteVacuna: fields[16] as String?,
      fechaVencimientoVacuna: fields[17] as DateTime?,
      protocoloAnestesia: fields[18] as String?,
      productoDesparasitante: fields[19] as String?,
      fechaVencimientoDesparasitacion: fields[20] as DateTime?,
      nombreVacuna: fields[21] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, ConsultaCollection obj) {
    writer
      ..writeByte(22)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.mascotaId)
      ..writeByte(2)
      ..write(obj.fechaConsulta)
      ..writeByte(3)
      ..write(obj.motivo)
      ..writeByte(4)
      ..write(obj.sintomas)
      ..writeByte(5)
      ..write(obj.diagnostico)
      ..writeByte(6)
      ..write(obj.tratamiento)
      ..writeByte(7)
      ..write(obj.observaciones)
      ..writeByte(8)
      ..write(obj.veterinario)
      ..writeByte(9)
      ..write(obj.proximaCita)
      ..writeByte(10)
      ..write(obj.adjuntos)
      ..writeByte(11)
      ..write(obj.estado)
      ..writeByte(12)
      ..write(obj.activa)
      ..writeByte(13)
      ..write(obj.fechaAlta)
      ..writeByte(14)
      ..write(obj.fechaBaja)
      ..writeByte(15)
      ..write(obj.tipoEvento)
      ..writeByte(16)
      ..write(obj.loteVacuna)
      ..writeByte(17)
      ..write(obj.fechaVencimientoVacuna)
      ..writeByte(18)
      ..write(obj.protocoloAnestesia)
      ..writeByte(19)
      ..write(obj.productoDesparasitante)
      ..writeByte(20)
      ..write(obj.fechaVencimientoDesparasitacion)
      ..writeByte(21)
      ..write(obj.nombreVacuna);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConsultaCollectionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
