// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_profile.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class UserProfileAdapter extends TypeAdapter<UserProfile> {
  @override
  final int typeId = 1;

  @override
  UserProfile read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UserProfile(
      id: fields[0] as String,
      username: fields[1] as String,
      avatarUrl: fields[2] as String?,
      level: fields[3] as int,
      xp: fields[4] as int,
      cans: fields[5] as int,
      totalCaught: fields[6] as int,
      lastCanRefill: fields[7] as DateTime?,
      isPro: fields[8] as bool,
      friendIds: (fields[9] as List).cast<String>(),
      showcaseFigurineIds: (fields[10] as List).cast<String>(),
      bio: fields[11] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, UserProfile obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.username)
      ..writeByte(2)
      ..write(obj.avatarUrl)
      ..writeByte(3)
      ..write(obj.level)
      ..writeByte(4)
      ..write(obj.xp)
      ..writeByte(5)
      ..write(obj.cans)
      ..writeByte(6)
      ..write(obj.totalCaught)
      ..writeByte(7)
      ..write(obj.lastCanRefill)
      ..writeByte(8)
      ..write(obj.isPro)
      ..writeByte(9)
      ..write(obj.friendIds)
      ..writeByte(10)
      ..write(obj.showcaseFigurineIds)
      ..writeByte(11)
      ..write(obj.bio);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfileAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
