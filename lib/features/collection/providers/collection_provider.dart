import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../shared/models/cat_figurine.dart';

final collectionProvider = Provider<List<CatFigurine>>((ref) {
  final box = Hive.box<CatFigurine>('figurines');
  return box.values.toList()
    ..sort((a, b) => b.caughtAt.compareTo(a.caughtAt));
});
