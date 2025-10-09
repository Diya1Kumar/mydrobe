import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:flutter/services.dart' show rootBundle; // 👈 added this for asset loading
import 'dart:convert';
import 'dart:typed_data';

const int EMBEDDING_DIM = 2048;
const int IMG_SIZE = 224;
const int MAX_ITEMS = 6;
const int FIXED_INPUT_LENGTH = EMBEDDING_DIM * MAX_ITEMS; // 12288

class MLService {
  late Interpreter _featureInterpreter;
  late Interpreter _compatibilityInterpreter;
  late Map<String, dynamic> _categoryMap;

  /// ✅ Load TFLite models & category map
  Future<void> loadModels() async {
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

      print("✅ AI Models Loaded Successfully");
    } catch (e) {
      print("❌ Error loading models: $e");
    }
  }

  /// Extract visual embedding from image tensor
  Float32List getVisualEmbedding(Uint8List preprocessedImage) {
    try {
      final normalized = preprocessedImage.map((byte) => byte / 255.0).toList();

      final inputTensor =
          Float32List.fromList(normalized).reshape([1, IMG_SIZE, IMG_SIZE, 3]);

      final output = List.generate(1, (_) => List.filled(EMBEDDING_DIM, 0.0));

      _featureInterpreter.run(inputTensor, output);

      return Float32List.fromList(output.first);
    } catch (e) {
      print("⚠️ Error in getVisualEmbedding: $e");
      return Float32List.fromList(List.filled(EMBEDDING_DIM, 0.0));
    }
  }

  /// Predict outfit compatibility score
  double getCompatibilityScore(List<Float32List> embeddingsList) {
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

    _compatibilityInterpreter.run(inputTensor, output);
    return output[0][0];
  }
}
