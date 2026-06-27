import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class CatRect {
  final double left, top, width, height;
  const CatRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });
  double get centerX => left + width / 2;
  double get centerY => top + height / 2;
}

class DetectionResult {
  final CatRect boundingBox; // normalized 0..1
  final double confidence;
  final String label;
  const DetectionResult({
    required this.boundingBox,
    required this.confidence,
    required this.label,
  });
}

/// Args passed via GoRouter extra to the catch screen.
class CatchArgs {
  final String photoPath;
  final DetectionResult? detection;
  const CatchArgs({required this.photoPath, this.detection});
}

/// YOLOv8n TFLite cat detector.
/// Handles both COCO (80-class, cat=index 15) and single-class exports.
class CatDetector {
  Interpreter? _interpreter;
  bool _isLoaded = false;
  int _inputH = 640, _inputW = 640;
  int _numChannels = 84; // 4 bbox + N classes
  int _numAnchors = 8400;

  // Cat class index in COCO (YOLOv8n trained on COCO dataset)
  static const int _cocoCat = 15;
  static const double _threshold = 0.30;

  Future<void> load() async {
    if (_isLoaded && _interpreter != null) return;
    try {
      _interpreter =
          await Interpreter.fromAsset('assets/models/cat_detector.tflite');
      _interpreter!.allocateTensors();

      final inShape = _interpreter!.getInputTensor(0).shape; // [1,H,W,3]
      _inputH = inShape[1];
      _inputW = inShape[2];

      final outShape =
          _interpreter!.getOutputTensor(0).shape; // [1, channels, anchors]
      _numChannels = outShape[1];
      _numAnchors = outShape[2];
      _isLoaded = true;
    } catch (_) {
      _isLoaded = false;
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isLoaded = false;
  }

  /// Run YOLO on a JPEG/PNG image (from takePicture).
  Future<DetectionResult?> detect(Uint8List imageBytes) async {
    if (!_isLoaded || _interpreter == null) return null;
    try {
      final src = img.decodeImage(imageBytes);
      if (src == null) return null;
      return _infer(src);
    } catch (_) {
      return null;
    }
  }

  /// Run YOLO on a live camera frame (YUV420 / BGRA8888).
  Future<DetectionResult?> detectFromFrame(CameraImage frame) async {
    if (!_isLoaded || _interpreter == null) return null;
    try {
      final src = _decodeCameraImage(frame);
      if (src == null) return null;
      return _infer(src);
    } catch (_) {
      return null;
    }
  }

  DetectionResult? _infer(img.Image src) {
    final resized = img.copyResize(src,
        width: _inputW,
        height: _inputH,
        interpolation: img.Interpolation.linear);

    final inputData = Float32List(_inputH * _inputW * 3);
    int i = 0;
    for (int y = 0; y < _inputH; y++) {
      for (int x = 0; x < _inputW; x++) {
        final p = resized.getPixel(x, y);
        inputData[i++] = p.r.toDouble() / 255.0;
        inputData[i++] = p.g.toDouble() / 255.0;
        inputData[i++] = p.b.toDouble() / 255.0;
      }
    }

    final input = inputData.reshape([1, _inputH, _inputW, 3]);
    final output = List.generate(
        1,
        (_) => List.generate(
            _numChannels, (_) => List.filled(_numAnchors, 0.0)));
    _interpreter!.run(input, output);

    final d = output[0]; // [numChannels][numAnchors]
    final isSingleClass = _numChannels <= 5;

    var bestConf = _threshold;
    var bestAnchor = -1;

    for (int a = 0; a < _numAnchors; a++) {
      final conf = isSingleClass
          ? (d[4][a] as num).toDouble()
          : (d[4 + _cocoCat][a] as num).toDouble();
      if (conf > bestConf) {
        bestConf = conf;
        bestAnchor = a;
      }
    }

    if (bestAnchor == -1) return null;

    // YOLOv8 coords: cx, cy, w, h in input-image pixels
    final cx = (d[0][bestAnchor] as num).toDouble();
    final cy = (d[1][bestAnchor] as num).toDouble();
    final bw = (d[2][bestAnchor] as num).toDouble();
    final bh = (d[3][bestAnchor] as num).toDouble();

    final left   = ((cx - bw / 2) / _inputW).clamp(0.0, 1.0);
    final top    = ((cy - bh / 2) / _inputH).clamp(0.0, 1.0);
    final width  = (bw / _inputW).clamp(0.0, 1.0);
    final height = (bh / _inputH).clamp(0.0, 1.0);

    return DetectionResult(
      boundingBox: CatRect(left: left, top: top, width: width, height: height),
      confidence: bestConf,
      label: 'cat',
    );
  }

  img.Image? _decodeCameraImage(CameraImage frame) {
    switch (frame.format.group) {
      case ImageFormatGroup.yuv420:
        return _yuv420ToImage(frame);
      case ImageFormatGroup.bgra8888:
        return _bgra8888ToImage(frame);
      default:
        return null;
    }
  }

  img.Image _yuv420ToImage(CameraImage frame) {
    final w = frame.width;
    final h = frame.height;
    final yPlane = frame.planes[0];
    final uPlane = frame.planes[1];
    final vPlane = frame.planes[2];
    final yBytes = yPlane.bytes;
    final uBytes = uPlane.bytes;
    final vBytes = vPlane.bytes;
    final yStride = yPlane.bytesPerRow;
    final uvStride = uPlane.bytesPerRow;
    final uvPixel = uPlane.bytesPerPixel ?? 1;

    final out = img.Image(width: w, height: h);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final yv = yBytes[y * yStride + x] & 0xFF;
        final uvIdx = (y ~/ 2) * uvStride + (x ~/ 2) * uvPixel;
        final uv = (uBytes[uvIdx] & 0xFF) - 128;
        final vv = (vBytes[uvIdx] & 0xFF) - 128;
        final r = (yv + 1.402 * vv).round().clamp(0, 255);
        final g = (yv - 0.344136 * uv - 0.714136 * vv).round().clamp(0, 255);
        final b = (yv + 1.772 * uv).round().clamp(0, 255);
        out.setPixelRgb(x, y, r, g, b);
      }
    }
    return out;
  }

  img.Image _bgra8888ToImage(CameraImage frame) {
    final w = frame.width;
    final h = frame.height;
    final bytes = frame.planes[0].bytes;
    final stride = frame.planes[0].bytesPerRow;
    final out = img.Image(width: w, height: h);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final i = y * stride + x * 4;
        out.setPixelRgb(x, y, bytes[i + 2] & 0xFF, bytes[i + 1] & 0xFF, bytes[i] & 0xFF);
      }
    }
    return out;
  }
}
