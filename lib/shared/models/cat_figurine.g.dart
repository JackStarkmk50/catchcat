// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cat_figurine.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CatFigurineAdapter extends TypeAdapter<CatFigurine> {
  @override
  final int typeId = 0;

  @override
  CatFigurine read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CatFigurine(
      id: fields[0] as String,
      breed: fields[1] as String,
      rarity: fields[2] as String,
      element: fields[3] as String,
      catClass: fields[4] as String,
      hp: fields[5] as int,
      atk: fields[6] as int,
      def: fields[7] as int,
      spd: fields[8] as int,
      photoPath: fields[9] as String,
      maskPath: fields[10] as String?,
      lat: fields[11] as double,
      lng: fields[12] as double,
      caughtAt: fields[13] as DateTime,
      level: fields[14] as int,
      xp: fields[15] as int,
      nickname: fields[16] as String?,
      isShowcase: fields[17] as bool,
      skinId: fields[18] as String?,
      convexId: fields[19] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, CatFigurine obj) {
    writer
      ..writeByte(20)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.breed)
      ..writeByte(2)
      ..write(obj.rarity)
      ..writeByte(3)
      ..write(obj.element)
      ..writeByte(4)
      ..write(obj.catClass)
      ..writeByte(5)
      ..write(obj.hp)
      ..writeByte(6)
      ..write(obj.atk)
      ..writeByte(7)
      ..write(obj.def)
      ..writeByte(8)
      ..write(obj.spd)
      ..writeByte(9)
      ..write(obj.photoPath)
      ..writeByte(10)
      ..write(obj.maskPath)
      ..writeByte(11)
      ..write(obj.lat)
      ..writeByte(12)
      ..write(obj.lng)
      ..writeByte(13)
      ..write(obj.caughtAt)
      ..writeByte(14)
      ..write(obj.level)
      ..writeByte(15)
      ..write(obj.xp)
      ..writeByte(16)
      ..write(obj.nickname)
      ..writeByte(17)
      ..write(obj.isShowcase)
      ..writeByte(18)
      ..write(obj.skinId)
      ..writeByte(19)
      ..write(obj.convexId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CatFigurineAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
