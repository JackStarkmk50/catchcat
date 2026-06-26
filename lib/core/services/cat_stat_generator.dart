import 'dart:math';

class _BreedProfile {
  final String element;
  final String catClass;
  final int hp;
  final int atk;
  final int def;
  final int spd;
  const _BreedProfile(this.element, this.catClass, this.hp, this.atk, this.def, this.spd);
}

class CatStats {
  final String breed;
  final String element;
  final String catClass;
  final int hp;
  final int atk;
  final int def;
  final int spd;
  const CatStats({
    required this.breed,
    required this.element,
    required this.catClass,
    required this.hp,
    required this.atk,
    required this.def,
    required this.spd,
  });
}

class CatStatGenerator {
  static final _rng = Random();

  static const _profiles = <String, _BreedProfile>{
    'Abyssinian':        _BreedProfile('Fire',      'Hunter',   70, 88, 58, 94),
    'American Bobtail':  _BreedProfile('Earth',     'Guardian', 86, 64, 82, 63),
    'American Curl':     _BreedProfile('Wind',      'Trickster',70, 72, 63, 88),
    'American Shorthair':_BreedProfile('Earth',     'Guardian', 80, 70, 76, 70),
    'American Wirehair': _BreedProfile('Lightning', 'Hunter',   74, 82, 64, 82),
    'Applehead Siamese': _BreedProfile('Wind',      'Trickster',67, 78, 60, 90),
    'Balinese':          _BreedProfile('Wind',      'Sage',     72, 74, 65, 86),
    'Bengal':            _BreedProfile('Fire',      'Hunter',   74, 92, 54, 96),
    'Birman':            _BreedProfile('Light',     'Sage',     82, 66, 76, 70),
    'Bombay':            _BreedProfile('Dark',      'Phantom',  76, 82, 70, 86),
    'British Shorthair': _BreedProfile('Earth',     'Guardian', 96, 64, 92, 54),
    'Burmese':           _BreedProfile('Dark',      'Trickster',74, 80, 68, 82),
    'Devon Rex':         _BreedProfile('Lightning', 'Trickster',66, 78, 60, 94),
    'Egyptian Mau':      _BreedProfile('Fire',      'Hunter',   70, 86, 58, 96),
    'Exotic Shorthair':  _BreedProfile('Ice',       'Sage',     86, 62, 80, 56),
    'Himalayan':         _BreedProfile('Ice',       'Sage',     84, 62, 80, 54),
    'Maine Coon':        _BreedProfile('Earth',     'Guardian', 100,76, 86, 58),
    'Manx':              _BreedProfile('Earth',     'Guardian', 88, 68, 84, 64),
    'Norwegian Forest':  _BreedProfile('Ice',       'Guardian', 92, 70, 86, 60),
    'Persian':           _BreedProfile('Ice',       'Sage',     86, 60, 82, 54),
    'Ragdoll':           _BreedProfile('Light',     'Sage',     92, 64, 80, 58),
    'Russian Blue':      _BreedProfile('Water',     'Trickster',76, 76, 80, 74),
    'Scottish Fold':     _BreedProfile('Earth',     'Sage',     80, 66, 78, 68),
    'Siamese':           _BreedProfile('Wind',      'Trickster',64, 82, 58, 96),
    'Siberian':          _BreedProfile('Ice',       'Guardian', 90, 72, 84, 62),
    'Sphynx':            _BreedProfile('Dark',      'Phantom',  70, 86, 64, 92),
    'Tonkinese':         _BreedProfile('Water',     'Trickster',72, 78, 66, 88),
    'Turkish Angora':    _BreedProfile('Wind',      'Hunter',   68, 84, 60, 94),
    'Turkish Van':       _BreedProfile('Water',     'Hunter',   74, 80, 66, 86),
    'Mixed / Street Cat':_BreedProfile('Dark',      'Phantom',  76, 76, 70, 78),
  };

  static const _rarityMultiplier = {
    'common':    1.0,
    'uncommon':  1.2,
    'rare':      1.5,
    'epic':      2.0,
    'legendary': 3.0,
  };

  static CatStats generate(String breedRaw, String rarity) {
    final breed = breedRaw.replaceAll('_', ' ');
    final profile = _profiles[breed] ?? _profiles['Mixed / Street Cat']!;
    final mult = _rarityMultiplier[rarity] ?? 1.0;

    int _scale(int base) {
      final variation = 0.85 + _rng.nextDouble() * 0.30; // ±15%
      return (base * mult * variation).round().clamp(10, 999);
    }

    return CatStats(
      breed: breed,
      element: profile.element,
      catClass: profile.catClass,
      hp:  _scale(profile.hp),
      atk: _scale(profile.atk),
      def: _scale(profile.def),
      spd: _scale(profile.spd),
    );
  }
}
