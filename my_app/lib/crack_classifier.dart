import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class CrackClassifier {
  // Labels will be loaded from assets/labels.txt if available. Otherwise
  // fall back to these defaults (19 classes as per the TFLite model output).
  List<String> _labels = [
    'alligator_crack', 'bearing', 'cavity', 'crack', 'drainage', 'efflorescence',
    'expansion_joint', 'exposed_rebars', 'graffiti', 'hollowareas', 'joint_tape',
    'protective_equipment', 'restformwork', 'rockpocket', 'rust', 'spalling',
    'washouts', 'weathering', 'wetspot'
  ];


  Interpreter? _interpreter;
  /// Detected model input shape (e.g. [1,224,224,3]) after loading interpreter.
  List<int>? _inputShape;
  /// Whether the model expects quantized integer input (uint8). Null = unknown.
  bool? _isQuantizedInput;
  /// If model fails to load, this will contain the last error message.
  String? lastLoadError;

  /// Whether the interpreter is loaded and ready.
  bool get isModelLoaded => _interpreter != null;

  /// Last model load error (if any). Useful for showing to the user or
  /// including in diagnostic logs.
  String? get modelLoadError => lastLoadError;

  Future<void> loadModel() async {
    final errors = <String>[];
    final options = InterpreterOptions();
    // Try several possible asset keys. Depending on how the asset is
    // declared in pubspec.yaml the asset key that Flutter exposes can
    // be either 'assets/model/crack_classifier.tflite' or
    // 'model/crack_classifier.tflite' or just 'crack_classifier.tflite'.
    // Prefer the new unquantized model if present, but fall back to older
    // names for compatibility with different asset keys.
    final candidates = [
      // Primary model names present in this project
      'assets/model/crack_classifier.tflite',
      'model/crack_classifier.tflite',
      'crack_classifier.tflite',

      // Backwards-compatible names (older versions / alternate assets)
      'assets/model/model_unquant.tflite',
      'model/model_unquant.tflite',
      'model_unquant.tflite',
    ];

    for (final assetPath in candidates) {
      // First, try the convenient fromAsset API
      try {
        final obj = Interpreter.fromAsset(assetPath, options: options);
        // May be Future<Interpreter> on some plugin versions. Analyzer can
        // incorrectly report an unnecessary_type_check here depending on
        // SDK & plugin versions. Suppress that lint for this compatibility
        // guard.
        // ignore: unnecessary_type_check
        if (obj is Future) {
          // Some plugin versions return a Future, others return Interpreter
          // ignore: await_only_futures
          _interpreter = await obj as Interpreter?;
        } else {
          _interpreter = obj as Interpreter?;
        }
        debugPrint('Model loaded successfully from asset (fromAsset): $assetPath');
        // Attempt to detect input tensor shape & type for adaptive preprocessing
        try {
          // Some plugin versions expose getInputTensors(), others expose getInputTensor(idx)
          try {
            final inputs = _interpreter?.getInputTensors();
            if (inputs != null && inputs.isNotEmpty) {
              final t0 = inputs[0];
              try {
                _inputShape = t0.shape;
              } catch (_) {}
              try {
                final ttype = t0.type; // may be available
                _isQuantizedInput = ttype.toString().toLowerCase().contains('uint8') || ttype.toString().toLowerCase().contains('int8');
              } catch (_) {}
            }
          } catch (_) {
            // fallback to single-tensor API
            try {
              final t0 = _interpreter?.getInputTensor(0);
              if (t0 != null) {
                try {
                  _inputShape = t0.shape;
                } catch (_) {}
                try {
                  final ttype = t0.type;
                  _isQuantizedInput = ttype.toString().toLowerCase().contains('uint8') || ttype.toString().toLowerCase().contains('int8');
                } catch (_) {}
              }
            } catch (_) {}
          }
          debugPrint('Detected model input shape: $_inputShape, quantizedInput=$_isQuantizedInput');
        } catch (_) {}
        // Attempt to load labels after successful model load
        await _tryLoadLabels();
        lastLoadError = null;
        return;
      } catch (e, st) {
        final msg = 'Interpreter.fromAsset failed for $assetPath -> $e\n$st';
        debugPrint(msg);
        errors.add(msg);
      }

      // Fallback: try loading raw bytes from the asset bundle, write to temp file
      try {
        final byteData = await rootBundle.load(assetPath);
        final bytes = byteData.buffer.asUint8List();

        final tempDir = Directory.systemTemp;
        final tmpFile = File('${tempDir.path}/crack_classifier_${DateTime.now().millisecondsSinceEpoch}_${assetPath.hashCode}.tflite');
        await tmpFile.writeAsBytes(bytes, flush: true);

        final objFile = Interpreter.fromFile(tmpFile, options: options);
        // ignore: unnecessary_type_check
        if (objFile is Future) {
          // ignore: await_only_futures
          _interpreter = await objFile as Interpreter?;
        } else {
          _interpreter = objFile as Interpreter?;
        }
        debugPrint('Model loaded successfully from temporary file: ${tmpFile.path}');
        try {
          final inputs = _interpreter?.getInputTensors();
          if (inputs != null && inputs.isNotEmpty) {
            final t0 = inputs[0];
            try {
              _inputShape = t0.shape;
            } catch (_) {}
            try {
              final ttype = t0.type;
              _isQuantizedInput = ttype.toString().toLowerCase().contains('uint8') || ttype.toString().toLowerCase().contains('int8');
            } catch (_) {}
          }
        } catch (_) {
          try {
            final t0 = _interpreter?.getInputTensor(0);
            if (t0 != null) {
              try {
                _inputShape = t0.shape;
              } catch (_) {}
              try {
                final ttype = t0.type;
                _isQuantizedInput = ttype.toString().toLowerCase().contains('uint8') || ttype.toString().toLowerCase().contains('int8');
              } catch (_) {}
            }
          } catch (_) {}
        }
        debugPrint('Detected model input shape: $_inputShape, quantizedInput=$_isQuantizedInput');
        await _tryLoadLabels();
        lastLoadError = null;
        return;
      } catch (e, st) {
        final msg = 'Fallback load via rootBundle failed for $assetPath -> $e\n$st';
        debugPrint(msg);
        errors.add(msg);
      }
      // try next candidate
    }

    // If we reach here none of the candidates worked.
  lastLoadError = errors.join('\n---\n');
  debugPrint('Model not found in application assets. Errors:\n$lastLoadError');
  }

  /// Try to load labels.txt from common locations. Called after a successful
  /// model load so the labels will match the output tensor size (when possible).
  Future<void> _tryLoadLabels() async {
    try {
      final labelCandidates = [
        'assets/model/labels.txt',
        'model/labels.txt',
        'labels.txt',
      ];
      for (final labPath in labelCandidates) {
        try {
          final s = await rootBundle.loadString(labPath);
          final lines = s
              .split(RegExp(r'\r?\n'))
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (lines.isNotEmpty) {
            _labels = lines;
            debugPrint('Loaded labels from asset: $labPath -> $_labels');
            return;
          }
        } catch (e) {
          // try next label candidate
        }
      }
    } catch (e) {
      debugPrint('Unexpected error while loading labels: $e');
    }
  }

  Future<String> classifyImage(File imageFile) async {
    if (_interpreter == null) {
      await loadModel();
    }

    if (_interpreter == null) {
      throw Exception('Model not loaded');
    }

    // Read and preprocess the image
    debugPrint('Loading image from: ${imageFile.path}');
    final bytes = await imageFile.readAsBytes();
    debugPrint('Image bytes length: ${bytes.length}');
    final image = img.decodeImage(bytes);
    if (image == null) throw Exception('Failed to load/decode image from bytes');

    // Determine target size from model input if available
    int targetW = 224, targetH = 224;
    try {
      if (_inputShape != null && _inputShape!.length >= 4) {
        // common shape [1, height, width, channels]
        targetH = _inputShape![1];
        targetW = _inputShape![2];
      } else if (_inputShape != null && _inputShape!.length >= 3) {
        // some shapes may be [height, width, channels]
        targetH = _inputShape![0];
        targetW = _inputShape![1];
      }
      if (targetH == 0 || targetW == 0) {
        targetH = targetW = 224;
      }
    } catch (_) {
      targetH = targetW = 224;
    }

    final resizedImage = img.copyResize(image, width: targetW, height: targetH);
    debugPrint('Resized image to: $targetW x $targetH');

    // Build float input normalized to 0..1
    List buildFloatInput() {
      return List.generate(
        1,
        (index) => List.generate(
          targetH,
          (y) => List.generate(
            targetW,
            (x) => List.generate(3, (c) {
              final pixel = resizedImage.getPixel(x, y);
              try {
                final dyn = pixel as dynamic;
                final r = dyn.r;
                final g = dyn.g;
                final b = dyn.b;
                return [r, g, b][c] / 255.0;
              } catch (_) {
                final int intVal = pixel as int;
                final r = (intVal >> 16) & 0xFF;
                final g = (intVal >> 8) & 0xFF;
                final b = intVal & 0xFF;
                return [r, g, b][c] / 255.0;
              }
            }),
          ),
        ),
      );
    }

    // Build uint8 input (0..255) for quantized models
    List buildUint8Input() {
      return List.generate(
        1,
        (index) => List.generate(
          targetH,
          (y) => List.generate(
            targetW,
            (x) => List.generate(3, (c) {
              final pixel = resizedImage.getPixel(x, y);
              try {
                final dyn = pixel as dynamic;
                final r = dyn.r;
                final g = dyn.g;
                final b = dyn.b;
                return [r, g, b][c];
              } catch (_) {
                final int intVal = pixel as int;
                final r = (intVal >> 16) & 0xFF;
                final g = (intVal >> 8) & 0xFF;
                final b = intVal & 0xFF;
                return [r, g, b][c];
              }
            }),
          ),
        ),
      );
    }

    // Prepare output according to number of labels
    final int numClasses = _labels.length;
    var output = List.generate(1, (_) => List.filled(numClasses, 0.0));

    // Try inference: prefer float input first (typical for unquantized model).
    // If it fails (type mismatch), try uint8 fallback.
    try {
      debugPrint('Attempting float inference...');
      final floatInput = buildFloatInput();
      debugPrint('Float input tensor shape sample check: 1x${(floatInput[0] as List).length}x${((floatInput[0] as List)[0] as List).length}x${(((floatInput[0] as List)[0] as List)[0] as List).length}');
      _interpreter!.run(floatInput, output);
      debugPrint('Float inference succeeded');
    } catch (e, st) {
      debugPrint('Float inference failed: $e\n$st');
      // If we already detected quantized input, or float failed, try uint8
      try {
        debugPrint('Attempting uint8 inference as fallback...');
        final uint8Input = buildUint8Input();
        debugPrint('Uint8 input tensor shape sample check: 1x${(uint8Input[0] as List).length}x${((uint8Input[0] as List)[0] as List).length}x${(((uint8Input[0] as List)[0] as List)[0] as List).length}');
        _interpreter!.run(uint8Input, output);
        debugPrint('Uint8 inference succeeded');
      } catch (e2, st2) {
        final err = 'Both float and uint8 inference failed. float error: $e\n$st\n--- uint8 error: $e2\n$st2';
        debugPrint(err);
        throw Exception(err);
      }
    }

    // Get predicted class index from output probabilities
    final result = output[0].cast<double>();
    debugPrint('Inference output length: ${result.length}, expected: ${_labels.length}');
    
    double maxVal = result[0];
    int maxIndex = 0;
    for (int i = 1; i < result.length; i++) {
      if (result[i] > maxVal) {
        maxVal = result[i];
        maxIndex = i;
      }
    }
    
    final predictedLabel = _labels[maxIndex];
    debugPrint('Classification result: $predictedLabel (confidence: $maxVal)');
    return predictedLabel;
  }

  void dispose() {
    _interpreter?.close();
  }
}