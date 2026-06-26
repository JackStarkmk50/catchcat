import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class BreedResult {
  final String breed;
  final double confidence;
  const BreedResult({required this.breed, required this.confidence});
}

class BreedClassifier {
  Interpreter? _interpreter;
  List<String> _labels = [];
  static const int _inputSize = 224;

  Future<void> load() async {
    try {
      final labelsJson = await rootBundle.loadString('assets/models/breed_labels.json');
      _labels = List<String>.from(jsonDecode(labelsJson));

      _interpreter = await Interpreter.fromAsset(
        'assets/models/breed_classifier.tflite',
      );
    } catch (_) {
      _interpreter = null;
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }

  Future<BreedResult> classify(Uint8List imageBytes) async {
    if (_interpreter == null || _labels.isEmpty) {
      return const BreedResult(breed: 'Mixed / Street Cat', confidence: 0.5);
    }

    try {
      final rawImage = img.decodeImage(imageBytes);
      if (rawImage == null) {
        return const BreedResult(breed: 'Mixed / Street Cat', confidence: 0.5);
      }

      final resized = img.copyResize(rawImage, width: _inputSize, height: _inputSize);

      // Build [1, 224, 224, 3] float32 input normalized to [0, 1]
      final inputData = Float32List(_inputSize * _inputSize * 3);
      int idx = 0;
      for (int y = 0; y < _inputSize; y++) {
        for (int x = 0; x < _inputSize; x++) {
          final pixel = resized.getPixel(x, y);
          inputData[idx++] = pixel.r / 255.0;
          inputData[idx++] = pixel.g / 255.0;
          inputData[idx++] = pixel.b / 255.0;
        }
      }

      final input = inputData.reshape([1, _inputSize, _inputSize, 3]);
      final output = Float32List(_labels.length).reshape([1, _labels.length]);

      _interpreter!.run(input, output);

      final probs = (output as List)[0] as List<double>;
      int topIdx = 0;
      double topConf = probs[0];
      for (int i = 1; i < probs.length; i++) {
        if (probs[i] > topConf) {
          topConf = probs[i];
          topIdx = i;
        }
      }

      final breed = topIdx < _labels.length
          ? _labels[topIdx].replaceAll('_', ' ')
          : 'Mixed / Street Cat';

      return BreedResult(breed: breed, confidence: topConf);
    } catch (_) {
      return const BreedResult(breed: 'Mixed / Street Cat', confidence: 0.5);
    }
  }
}
