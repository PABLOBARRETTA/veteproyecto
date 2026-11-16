// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usuario_collection.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class UsuarioCollectionAdapter extends TypeAdapter<UsuarioCollection> {
  @override
  final int typeId = 7;

  @override
  UsuarioCollection read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UsuarioCollection(
      id: fields[0] as String,
      nombre: fields[1] as String,
      email: fields[2] as String,
      rol: fields[3] as String,
      salt: fields[4] as String,
      passwordHash: fields[5] as String,
      activo: fields[6] as bool,
      fechaAlta: fields[7] as DateTime,
      fechaBaja: fields[8] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, UsuarioCollection obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.nombre)
      ..writeByte(2)
      ..write(obj.email)
      ..writeByte(3)
      ..write(obj.rol)
      ..writeByte(4)
      ..write(obj.salt)
      ..writeByte(5)
      ..write(obj.passwordHash)
      ..writeByte(6)
      ..write(obj.activo)
      ..writeByte(7)
      ..write(obj.fechaAlta)
      ..writeByte(8)
      ..write(obj.fechaBaja);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UsuarioCollectionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
