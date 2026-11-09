// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lista_espera_entry_collection.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ListaEsperaEntryCollectionAdapter
    extends TypeAdapter<ListaEsperaEntryCollection> {
  @override
  final int typeId = 6;

  @override
  ListaEsperaEntryCollection read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ListaEsperaEntryCollection(
      id: fields[0] as String,
      mascotaId: fields[1] as String,
      veterinarioId: fields[2] as String?,
      motivo: fields[3] as String,
      fechaSolicitud: fields[4] as DateTime,
      estado: fields[5] as String,
      observaciones: fields[6] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, ListaEsperaEntryCollection obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.mascotaId)
      ..writeByte(2)
      ..write(obj.veterinarioId)
      ..writeByte(3)
      ..write(obj.motivo)
      ..writeByte(4)
      ..write(obj.fechaSolicitud)
      ..writeByte(5)
      ..write(obj.estado)
      ..writeByte(6)
      ..write(obj.observaciones);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ListaEsperaEntryCollectionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
