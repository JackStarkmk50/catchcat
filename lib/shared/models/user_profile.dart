import 'package:hive_flutter/hive_flutter.dart';

part 'user_profile.g.dart';

@HiveType(typeId: 1)
class UserProfile extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String username;

  @HiveField(2)
  final String? avatarUrl;

  @HiveField(3)
  final int level;

  @HiveField(4)
  final int xp;

  @HiveField(5)
  final int cans; // in-game currency

  @HiveField(6)
  final int totalCaught;

  @HiveField(7)
  final DateTime? lastCanRefill;

  @HiveField(8)
  final bool isPro;

  @HiveField(9)
  final List<String> friendIds;

  @HiveField(10)
  final List<String> showcaseFigurineIds;

  @HiveField(11)
  final String? bio;

  UserProfile({
    required this.id,
    required this.username,
    this.avatarUrl,
    this.level = 1,
    this.xp = 0,
    this.cans = 10,
    this.totalCaught = 0,
    this.lastCanRefill,
    this.isPro = false,
    this.friendIds = const [],
    this.showcaseFigurineIds = const [],
    this.bio,
  });

  int get xpToNextLevel => level * 100;
  double get xpProgress => (xp % xpToNextLevel) / xpToNextLevel;

  int get canRefillHours => isPro ? 8 : 12;

  Duration? get timeUntilRefill {
    if (lastCanRefill == null) return null;
    final refillAt = lastCanRefill!.add(Duration(hours: canRefillHours));
    final remaining = refillAt.difference(DateTime.now());
    return remaining.isNegative ? null : remaining;
  }

  UserProfile copyWith({
    String? username,
    String? avatarUrl,
    int? level,
    int? xp,
    int? cans,
    int? totalCaught,
    DateTime? lastCanRefill,
    bool? isPro,
    List<String>? friendIds,
    List<String>? showcaseFigurineIds,
    String? bio,
  }) {
    return UserProfile(
      id: id,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      cans: cans ?? this.cans,
      totalCaught: totalCaught ?? this.totalCaught,
      lastCanRefill: lastCanRefill ?? this.lastCanRefill,
      isPro: isPro ?? this.isPro,
      friendIds: friendIds ?? this.friendIds,
      showcaseFigurineIds: showcaseFigurineIds ?? this.showcaseFigurineIds,
      bio: bio ?? this.bio,
    );
  }
}
