import 'dart:typed_data';
import '../../../core/constants/app_constants.dart';

class BreedResult {
  final String breed;
  final double confidence;
  const BreedResult({required this.breed, required this.confidence});
}

/// EfficientNet-Lite0 breed classifier stub.
/// Real implementation added when tflite model is available.
class BreedClassifier {
  bool _isLoaded = false;

  Future<void> load() async {
    // TODO: load breed_classifier.tflite via tflite_flutter
    _isLoaded = true;
  }

  void dispose() {
    _isLoaded = false;
  }

  Future<BreedResult> classify(Uint8List croppedImageBytes) async {
    if (!_isLoaded) {
      return const BreedResult(breed: 'Mixed / Street Cat', confidence: 0.5);
    }
    // TODO: run EfficientNet inference, return top breed
    return BreedResult(
      breed: AppConstants.breeds[0],
      confidence: 0.8,
    );
  }
}
