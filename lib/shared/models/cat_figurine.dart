import 'package:hive_flutter/hive_flutter.dart';

part 'cat_figurine.g.dart';

@HiveType(typeId: 0)
class CatFigurine extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String breed;

  @HiveField(2)
  final String rarity; // common, uncommon, rare, epic, legendary

  @HiveField(3)
  final String element; // Fire, Water, Wind, Earth, Lightning, Ice, Dark, Light

  @HiveField(4)
  final String catClass; // Hunter, Guardian, Trickster, Sage, Phantom

  @HiveField(5)
  final int hp;

  @HiveField(6)
  final int atk;

  @HiveField(7)
  final int def;

  @HiveField(8)
  final int spd;

  @HiveField(9)
  final String photoPath; // local path to original photo

  @HiveField(10)
  final String? maskPath; // path to segmented cat mask

  @HiveField(11)
  final double lat;

  @HiveField(12)
  final double lng;

  @HiveField(13)
  final DateTime caughtAt;

  @HiveField(14)
  final int level;

  @HiveField(15)
  final int xp;

  @HiveField(16)
  final String? nickname;

  @HiveField(17)
  final bool isShowcase;

  @HiveField(18)
  final String? skinId;

  @HiveField(19)
  final String? convexId; // synced backend ID

  CatFigurine({
    required this.id,
    required this.breed,
    required this.rarity,
    required this.element,
    required this.catClass,
    required this.hp,
    required this.atk,
    required this.def,
    required this.spd,
    required this.photoPath,
    this.maskPath,
    required this.lat,
    required this.lng,
    required this.caughtAt,
    this.level = 1,
    this.xp = 0,
    this.nickname,
    this.isShowcase = false,
    this.skinId,
    this.convexId,
  });

  int get power => (hp + atk * 2 + def + spd) ~/ 5;

  String get displayName => nickname ?? breed;

  CatFigurine copyWith({
    String? nickname,
    int? level,
    int? xp,
    bool? isShowcase,
    String? skinId,
    String? convexId,
    String? maskPath,
  }) {
    return CatFigurine(
      id: id,
      breed: breed,
      rarity: rarity,
      element: element,
      catClass: catClass,
      hp: hp,
      atk: atk,
      def: def,
      spd: spd,
      photoPath: photoPath,
      maskPath: maskPath ?? this.maskPath,
      lat: lat,
      lng: lng,
      caughtAt: caughtAt,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      nickname: nickname ?? this.nickname,
      isShowcase: isShowcase ?? this.isShowcase,
      skinId: skinId ?? this.skinId,
      convexId: convexId ?? this.convexId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'breed': breed,
        'rarity': rarity,
        'element': element,
        'catClass': catClass,
        'hp': hp,
        'atk': atk,
        'def': def,
        'spd': spd,
        'lat': lat,
        'lng': lng,
        'caughtAt': caughtAt.toIso8601String(),
        'level': level,
        'xp': xp,
        'nickname': nickname,
        'isShowcase': isShowcase,
        'skinId': skinId,
      };
}

class CatRarity {
  static const common = 'common';
  static const uncommon = 'uncommon';
  static const rare = 'rare';
  static const epic = 'epic';
  static const legendary = 'legendary';

  static const List<String> all = [common, uncommon, rare, epic, legendary];

  static int xpReward(String rarity) {
    switch (rarity) {
      case common:
        return 10;
      case uncommon:
        return 25;
      case rare:
        return 60;
      case epic:
        return 150;
      case legendary:
        return 400;
      default:
        return 10;
    }
  }
}

class CatElement {
  static const fire = 'Fire';
  static const water = 'Water';
  static const wind = 'Wind';
  static const earth = 'Earth';
  static const lightning = 'Lightning';
  static const ice = 'Ice';
  static const dark = 'Dark';
  static const light = 'Light';

  static const List<String> all = [
    fire, water, wind, earth, lightning, ice, dark, light
  ];
}

class CatClass {
  static const hunter = 'Hunter';
  static const guardian = 'Guardian';
  static const trickster = 'Trickster';
  static const sage = 'Sage';
  static const phantom = 'Phantom';

  static const List<String> all = [
    hunter, guardian, trickster, sage, phantom
  ];
}
