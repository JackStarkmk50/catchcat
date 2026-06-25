import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../ml/cat_detector.dart';
import '../ml/breed_classifier.dart';
import '../ml/cat_segmenter.dart';

final catDetectorProvider = Provider<CatDetector>((ref) {
  final detector = CatDetector();
  ref.onDispose(detector.dispose);
  return detector;
});

final breedClassifierProvider = Provider<BreedClassifier>((ref) {
  final classifier = BreedClassifier();
  ref.onDispose(classifier.dispose);
  return classifier;
});

final catSegmenterProvider = Provider<CatSegmenter>((ref) {
  final segmenter = CatSegmenter();
  ref.onDispose(segmenter.dispose);
  return segmenter;
});

// ML models loaded state — gracefully degrades if model files missing
final mlLoadedProvider = FutureProvider<bool>((ref) async {
  final detector = ref.watch(catDetectorProvider);
  final classifier = ref.watch(breedClassifierProvider);
  final segmenter = ref.watch(catSegmenterProvider);

  await Future.wait([
    detector.load().catchError((_) {}),
    classifier.load().catchError((_) {}),
    segmenter.load().catchError((_) {}),
  ]);

  return true;
});
