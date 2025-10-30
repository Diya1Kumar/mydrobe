import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

const int EMBEDDING_DIM = 2048;
const int IMG_SIZE = 224;
const int MAX_ITEMS = 6;
const int FIXED_INPUT_LENGTH = EMBEDDING_DIM * MAX_ITEMS; // 12288

class MLService {
  Interpreter? _featureInterpreter;
  Interpreter? _compatibilityInterpreter;
  Map<String, dynamic>? _categoryMap;
  bool _modelsLoaded = false;

  /// ✅ Load TFLite models & category map
  Future<void> loadModels() async {
    if (_modelsLoaded) return;

    try {
      // Load feature extractor
      try {
        _featureInterpreter = await Interpreter.fromAsset(
          'assets/models/feature_extractor_compatible.tflite',
        );
      } catch (_) {
        _featureInterpreter = await Interpreter.fromAsset(
          'assets/models/feature_extractor.tflite',
        );
      }

      // Load compatibility model
      try {
        _compatibilityInterpreter = await Interpreter.fromAsset(
          'assets/models/compatibility_model_compatible.tflite',
        );
      } catch (_) {
        _compatibilityInterpreter = await Interpreter.fromAsset(
          'assets/models/compatibility_model.tflite',
        );
      }

      // ✅ Load category map using Flutter's asset bundle
      final mapString =
          await rootBundle.loadString('assets/models/category_map.json');
      _categoryMap = json.decode(mapString);

      _modelsLoaded = true;
      debugPrint("✅ AI Models Loaded Successfully");
    } catch (e) {
      debugPrint("❌ Error loading models: $e");
      _modelsLoaded = false;
      rethrow;
    }
  }

  bool get isReady => _modelsLoaded;

  Map<String, dynamic>? get categoryMap => _categoryMap;

  /// Extract visual embedding directly from a network image URL.
  Future<Float32List?> embeddingFromImageUrl(String imageUrl) async {
    await loadModels();
    if (_featureInterpreter == null) return null;

    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        debugPrint("⚠️ Failed to fetch image: $imageUrl");
        return null;
      }

      final decoded = img.decodeImage(response.bodyBytes);
      if (decoded == null) {
        debugPrint("⚠️ Unable to decode image: $imageUrl");
        return null;
      }

      final resized = img.copyResize(decoded,
          width: IMG_SIZE, height: IMG_SIZE, interpolation: img.Interpolation.linear);

      final Uint8List pixelBytes =
          resized.getBytes(order: img.ChannelOrder.rgb);
      final Float32List inputBuffer = Float32List(pixelBytes.length);
      for (int i = 0; i < pixelBytes.length; i++) {
        inputBuffer[i] = pixelBytes[i] / 255.0;
      }

      final inputTensor =
          inputBuffer.reshape([1, IMG_SIZE, IMG_SIZE, 3]);
      final outputTensor = List.generate(
        1,
        (_) => List<double>.filled(EMBEDDING_DIM, 0.0),
      );

      _featureInterpreter!.run(inputTensor, outputTensor);
      return Float32List.fromList(outputTensor.first);
    } catch (e) {
      debugPrint("⚠️ Error extracting embedding: $e");
      return null;
    }
  }

  /// Predict outfit compatibility score
  double getCompatibilityScore(List<Float32List> embeddingsList) {
    if (_compatibilityInterpreter == null || embeddingsList.isEmpty) {
      return 0.0;
    }

    if (embeddingsList.isEmpty) return 0.0;

    List<double> finalVector = [];
    for (int i = 0; i < MAX_ITEMS; i++) {
      if (i < embeddingsList.length) {
        finalVector.addAll(embeddingsList[i]);
      } else {
        finalVector.addAll(List.filled(EMBEDDING_DIM, 0.0));
      }
    }

    final inputTensor =
        Float32List.fromList(finalVector).reshape([1, FIXED_INPUT_LENGTH]);
    final output = List.filled(1, 0.0).reshape([1, 1]);

    _compatibilityInterpreter!.run(inputTensor, output);
    return output[0][0];
  }

  /// Convenience helper to score a list of image URLs (e.g., top + bottom).
  Future<double?> scoreOutfitByUrls(List<String> imageUrls) async {
    await loadModels();
    final embeddings = <Float32List>[];

    for (final url in imageUrls) {
      final embedding = await embeddingFromImageUrl(url);
      if (embedding == null) {
        return null;
      }
      embeddings.add(embedding);
    }

    return getCompatibilityScore(embeddings);
  }
}
