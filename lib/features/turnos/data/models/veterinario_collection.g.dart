// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'veterinario_collection.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class VeterinarioCollectionAdapter extends TypeAdapter<VeterinarioCollection> {
  @override
  final int typeId = 4;

  @override
  VeterinarioCollection read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return VeterinarioCollection(
      id: fields[0] as String,
      nombre: fields[1] as String,
      especialidad: fields[2] as String?,
      activo: fields[3] as bool,
      fechaAlta: fields[4] as DateTime,
      fechaBaja: fields[5] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, VeterinarioCollection obj) {
    writer
      ..writeByte(6)
      ..writeByte(3)
      ..write(obj.activo)
      ..writeByte(2)
      ..write(obj.especialidad)
      ..writeByte(4)
      ..write(obj.fechaAlta)
      ..writeByte(5)
      ..write(obj.fechaBaja)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.nombre);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VeterinarioCollectionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
