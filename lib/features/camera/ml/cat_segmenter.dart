import 'dart:typed_data';

class SegmentationResult {
  final Uint8List mask;
  final int width;
  final int height;

  const SegmentationResult({
    required this.mask,
    required this.width,
    required this.height,
  });
}

/// MobileSAM TFLite segmenter stub.
/// Real implementation added when tflite model is available.
class CatSegmenter {
  bool _isLoaded = false;

  Future<void> load() async {
    // TODO: load mobile_sam.tflite via tflite_flutter
    _isLoaded = true;
  }

  void dispose() {
    _isLoaded = false;
  }

  Future<SegmentationResult> segment(
    Uint8List imageBytes, {
    double promptX = 0.5,
    double promptY = 0.5,
  }) async {
    // Returns empty mask — photo used as-is until real model added
    final size = 256;
    return SegmentationResult(
      mask: Uint8List(size * size),
      width: size,
      height: size,
    );
  }
}
