import 'dart:typed_data';

class DetectionResult {
  final CatRect boundingBox;
  final double confidence;
  final String label;

  const DetectionResult({
    required this.boundingBox,
    required this.confidence,
    required this.label,
  });
}

class CatRect {
  final double left;
  final double top;
  final double width;
  final double height;
  const CatRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });
}

/// YOLOv8n TFLite cat detector stub.
/// Real implementation added when tflite model is available.
class CatDetector {
  bool _isLoaded = false;

  Future<void> load() async {
    // TODO: load cat_detector.tflite via tflite_flutter
    _isLoaded = true;
  }

  void dispose() {
    _isLoaded = false;
  }

  Future<List<DetectionResult>> detect(Uint8List imageBytes) async {
    if (!_isLoaded) return [];
    // TODO: run YOLOv8n inference
    // Camera screen uses timer-based mock detection for now
    return [];
  }
}
