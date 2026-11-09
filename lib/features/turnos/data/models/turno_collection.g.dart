// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'turno_collection.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class TurnoCollectionAdapter extends TypeAdapter<TurnoCollection> {
  @override
  final int typeId = 5;

  @override
  TurnoCollection read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return TurnoCollection(
      id: fields[0] as String,
      mascotaId: fields[1] as String,
      veterinarioId: fields[2] as String,
      fechaHoraInicio: fields[3] as DateTime,
      fechaHoraFin: fields[4] as DateTime,
      estado: fields[5] as String,
      motivo: fields[6] as String,
      observaciones: fields[7] as String?,
      fechaAlta: fields[8] as DateTime,
      fechaUltimaModificacion: fields[9] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, TurnoCollection obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.mascotaId)
      ..writeByte(2)
      ..write(obj.veterinarioId)
      ..writeByte(3)
      ..write(obj.fechaHoraInicio)
      ..writeByte(4)
      ..write(obj.fechaHoraFin)
      ..writeByte(5)
      ..write(obj.estado)
      ..writeByte(6)
      ..write(obj.motivo)
      ..writeByte(7)
      ..write(obj.observaciones)
      ..writeByte(8)
      ..write(obj.fechaAlta)
      ..writeByte(9)
      ..write(obj.fechaUltimaModificacion);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TurnoCollectionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
