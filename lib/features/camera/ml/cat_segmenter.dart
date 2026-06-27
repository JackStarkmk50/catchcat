import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:image/image.dart' as imglib;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'cat_detector.dart' show CatRect;

class SegmentationResult {
  final Uint8List mask; // binary mask: 0=background, 255=cat
  final int width;
  final int height;

  const SegmentationResult({
    required this.mask,
    required this.width,
    required this.height,
  });
}

/// FastSAM-s TFLite segmenter.
/// Outputs a composite PNG: cat pixels at full brightness, background very dark.
class CatSegmenter {
  Interpreter? _interpreter;
  bool _isLoaded = false;

  Future<void> load() async {
    if (_isLoaded && _interpreter != null) return; // idempotent
    try {
      _interpreter = await Interpreter.fromAsset('assets/models/mobile_sam.tflite');
      _interpreter!.allocateTensors();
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

  /// Runs FastSAM-s inference, saves composite PNG (cat bright, bg dark) to [savePath].
  /// [hint] — YOLO bounding box (normalized 0..1). When provided, crops the image to
  /// that region before running FastSAM, giving much cleaner masks.
  /// Returns [savePath] on success, null if model unavailable or no cat found.
  Future<String?> segmentAndSave(Uint8List imageBytes, String savePath,
      {CatRect? hint}) async {
    if (!_isLoaded || _interpreter == null) return null;
    try {
      final src = imglib.decodeImage(imageBytes);
      if (src == null) return null;

      // Crop to detection box (+ 20% padding) so FastSAM focuses on the cat
      final workSrc = hint != null ? _cropToBox(src, hint) : src;

      final result = await _runInference(workSrc);
      if (result == null) return null;

      final composite = _makeComposite(workSrc, result);

      final dir = Directory(savePath).parent;
      if (!dir.existsSync()) await dir.create(recursive: true);
      await File(savePath).writeAsBytes(Uint8List.fromList(imglib.encodePng(composite)));
      return savePath;
    } catch (_) {
      return null;
    }
  }

  /// Crops image to the YOLO bounding box with 20% padding on each side.
  imglib.Image _cropToBox(imglib.Image src, CatRect box) {
    const pad = 0.20;
    final padX = (box.width * src.width * pad).round();
    final padY = (box.height * src.height * pad).round();
    final x = max(0, (box.left * src.width - padX).round());
    final y = max(0, (box.top * src.height - padY).round());
    final w = min(src.width - x, (box.width * src.width + padX * 2).round());
    final h = min(src.height - y, (box.height * src.height + padY * 2).round());
    return imglib.copyCrop(src, x: x, y: y, width: w, height: h);
  }

  /// Creates composite: cat pixels from original photo, background darkened to 15%.
  imglib.Image _makeComposite(imglib.Image src, SegmentationResult result) {
    // Resize photo to max 512px on longest side for card display
    const maxSide = 512;
    final scale = maxSide / max(src.width, src.height);
    final w = (src.width * scale).round();
    final h = (src.height * scale).round();
    final photo = imglib.copyResize(src, width: w, height: h,
        interpolation: imglib.Interpolation.linear);

    // Upscale binary mask to same dimensions
    final maskSrc = imglib.Image(width: result.width, height: result.height);
    for (var y = 0; y < result.height; y++) {
      for (var x = 0; x < result.width; x++) {
        final v = result.mask[y * result.width + x];
        maskSrc.setPixelRgb(x, y, v, v, v);
      }
    }
    final mask = imglib.copyResize(maskSrc, width: w, height: h,
        interpolation: imglib.Interpolation.linear);

    // Composite
    final out = imglib.Image(width: w, height: h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = photo.getPixel(x, y);
        final m = mask.getPixel(x, y);
        final isCat = (m.r as num).toDouble() > 128;
        if (isCat) {
          out.setPixelRgb(x, y, p.r.toInt(), p.g.toInt(), p.b.toInt());
        } else {
          out.setPixelRgb(x, y,
              (p.r.toDouble() * 0.15).round(),
              (p.g.toDouble() * 0.15).round(),
              (p.b.toDouble() * 0.15).round());
        }
      }
    }
    return out;
  }

  Future<SegmentationResult?> _runInference(imglib.Image src) async {
    final inShape = _interpreter!.getInputTensor(0).shape; // [1, H, W, 3]
    if (inShape.length != 4) return null;
    final inputH = inShape[1];
    final inputW = inShape[2];

    final resized = imglib.copyResize(src, width: inputW, height: inputH);

    // Build float32 input [1, H, W, 3] normalised [0,1]
    final inputData = Float32List(inputH * inputW * 3);
    var i = 0;
    for (var y = 0; y < inputH; y++) {
      for (var x = 0; x < inputW; x++) {
        final p = resized.getPixel(x, y);
        inputData[i++] = p.r.toDouble() / 255.0;
        inputData[i++] = p.g.toDouble() / 255.0;
        inputData[i++] = p.b.toDouble() / 255.0;
      }
    }
    final inputTensor = inputData.reshape([1, inputH, inputW, 3]);

    if (_interpreter!.getOutputTensors().length < 2) return null;
    final s0 = _interpreter!.getOutputTensor(0).shape; // [1, A, B]
    final s1 = _interpreter!.getOutputTensor(1).shape; // [1, A, B, C]
    if (s0.length != 3 || s1.length != 4) return null;

    // Detect layout: channels-first [1,C,N] vs channels-last [1,N,C]
    final chFirst0   = s0[1] < s0[2];
    final numCh      = chFirst0 ? s0[1] : s0[2];
    final numAnch    = chFirst0 ? s0[2] : s0[1];

    // Prototype tensor: [1,32,H,W] vs [1,H,W,32]
    final chFirst1   = s1[1] < s1[2] && s1[1] < 64;
    final maskProtos = chFirst1 ? s1[1] : s1[3];
    final maskH      = chFirst1 ? s1[2] : s1[1];
    final maskW      = chFirst1 ? s1[3] : s1[2];
    if (maskProtos < 4) return null;

    final out0 = List.generate(1, (_) =>
        List.generate(s0[1], (_) => List.filled(s0[2], 0.0)));
    final out1 = List.generate(1, (_) =>
        List.generate(s1[1], (_) =>
            List.generate(s1[2], (_) => List.filled(s1[3], 0.0))));

    _interpreter!.runForMultipleInputs([inputTensor], {0: out0, 1: out1});

    final d              = out0[0] as List;
    final maskCoeffStart = numCh - maskProtos;
    const threshold      = 0.25;
    var bestAnchor       = -1;
    var bestScore        = threshold;

    if (chFirst0) {
      if (numCh <= 50) {
        final confRow = d[4] as List;
        for (var a = 0; a < numAnch; a++) {
          final v = (confRow[a] as num).toDouble();
          if (v > bestScore) { bestScore = v; bestAnchor = a; }
        }
      } else {
        final perAnchor = List.filled(numAnch, 0.0);
        for (var c = 4; c < maskCoeffStart; c++) {
          final row = d[c] as List;
          for (var a = 0; a < numAnch; a++) {
            final v = (row[a] as num).toDouble();
            if (v > perAnchor[a]) perAnchor[a] = v;
          }
        }
        for (var a = 0; a < numAnch; a++) {
          if (perAnchor[a] > bestScore) { bestScore = perAnchor[a]; bestAnchor = a; }
        }
      }
    } else {
      for (var a = 0; a < numAnch; a++) {
        final row = d[a] as List;
        double score;
        if (numCh <= 50) {
          score = (row[4] as num).toDouble();
        } else {
          score = 0.0;
          for (var c = 4; c < maskCoeffStart; c++) {
            final v = (row[c] as num).toDouble();
            if (v > score) score = v;
          }
        }
        if (score > bestScore) { bestScore = score; bestAnchor = a; }
      }
    }

    if (bestAnchor == -1) return null;

    final coeffs = List<double>.generate(maskProtos, (k) {
      if (chFirst0) {
        return ((d[maskCoeffStart + k] as List)[bestAnchor] as num).toDouble();
      } else {
        return ((d[bestAnchor] as List)[maskCoeffStart + k] as num).toDouble();
      }
    });

    final proto      = out1[0] as List;
    final binaryMask = Uint8List(maskH * maskW);

    if (chFirst1) {
      for (var y = 0; y < maskH; y++) {
        for (var x = 0; x < maskW; x++) {
          var val = 0.0;
          for (var k = 0; k < maskProtos; k++) {
            val += coeffs[k] * (((proto[k] as List)[y] as List)[x] as num).toDouble();
          }
          binaryMask[y * maskW + x] = _sigmoid(val) > 0.5 ? 255 : 0;
        }
      }
    } else {
      for (var y = 0; y < maskH; y++) {
        for (var x = 0; x < maskW; x++) {
          final protoRow = (proto[y] as List)[x] as List;
          var val = 0.0;
          for (var k = 0; k < maskProtos; k++) {
            val += coeffs[k] * (protoRow[k] as num).toDouble();
          }
          binaryMask[y * maskW + x] = _sigmoid(val) > 0.5 ? 255 : 0;
        }
      }
    }

    return SegmentationResult(mask: binaryMask, width: maskW, height: maskH);
  }

  double _sigmoid(double x) => 1.0 / (1.0 + exp(-x));
}
