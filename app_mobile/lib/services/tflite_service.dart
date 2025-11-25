import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

/// Simple TFLite service that loads two models (eye + yawn) and runs
/// inference on input images. This is a starting point — you will likely
/// need to adapt output parsing to your exported model's exact outputs.
class TFLiteService {
  late Interpreter _eyeInterpreter;
  late Interpreter _yawnInterpreter;
  late int _inputHeight;
  late int _inputWidth;
  late TensorType _inputType;
  bool _eyeQuantized = false;

  /// Initialize and load both models from assets.
  Future<void> load({int inputSize = 640}) async {
    // load interpreters
    _eyeInterpreter = await Interpreter.fromAsset('assets/models/eye_tflite.tflite', options: InterpreterOptions()..threads = 4);
    _yawnInterpreter = await Interpreter.fromAsset('assets/models/yawn_tflite.tflite', options: InterpreterOptions()..threads = 4);

    // Setup input tensor info for one of the models (assume both share same input size)
    final inputTensor = _eyeInterpreter.getInputTensors().first;
    final shape = inputTensor.shape; // e.g. [1, height, width, 3]
    _inputHeight = (shape.length >= 3) ? shape[1] : inputSize;
    _inputWidth = (shape.length >= 4) ? shape[2] : inputSize;
    _inputType = inputTensor.type;
    _eyeQuantized = (_inputType == TensorType.uint8 || _inputType == TensorType.int8);
  }

  /// Convert an [img.Image] (from `image` package) into a typed buffer matching the
  /// model's input (either Float32List with normalized 0..1 values or Uint8List 0..255).
  TypedData _preprocessToBuffer(img.Image frame) {
    final resized = img.copyResize(frame, width: _inputWidth, height: _inputHeight);
    final int pxCount = _inputWidth * _inputHeight;
    if (_eyeQuantized) {
      final out = Uint8List(pxCount * 3);
      int idx = 0;
      for (int y = 0; y < _inputHeight; y++) {
        for (int x = 0; x < _inputWidth; x++) {
          final p = resized.getPixel(x, y);
          out[idx++] = img.getRed(p);
          out[idx++] = img.getGreen(p);
          out[idx++] = img.getBlue(p);
        }
      }
      return out;
    } else {
      final out = Float32List(pxCount * 3);
      int idx = 0;
      for (int y = 0; y < _inputHeight; y++) {
        for (int x = 0; x < _inputWidth; x++) {
          final p = resized.getPixel(x, y);
          out[idx++] = img.getRed(p) / 255.0;
          out[idx++] = img.getGreen(p) / 255.0;
          out[idx++] = img.getBlue(p) / 255.0;
        }
      }
      return out;
    }
  }

  /// Run both models in parallel on the provided image bytes (JPEG/PNG bytes).
  /// Returns a map with raw outputs for both models (Map<int, TypedData> for each).
  Future<Map<String, dynamic>> runBoth(Uint8List imageBytes) async {
    final frame = img.decodeImage(imageBytes)!;
    final inBuffer = _preprocessToBuffer(frame);

    Future<Map<int, TypedData>> runInterpreter(Interpreter interpreter) async {
      final outputs = <int, TypedData>{};
      final outTensors = interpreter.getOutputTensors();
      for (int i = 0; i < outTensors.length; i++) {
        final t = outTensors[i];
        final length = t.shape.reduce((a, b) => a * b);
        if (t.type == TensorType.float32) {
          outputs[i] = Float32List(length);
        } else {
          outputs[i] = Uint8List(length);
        }
      }

      // run model
      interpreter.runForMultipleInputs([inBuffer], outputs);
      return outputs;
    }

    final eyeFuture = runInterpreter(_eyeInterpreter);
    final yawnFuture = runInterpreter(_yawnInterpreter);
    final results = await Future.wait([eyeFuture, yawnFuture]);
    return {'eye': results[0], 'yawn': results[1]};
  }

  /// Close interpreters
  void close() {
    _eyeInterpreter.close();
    _yawnInterpreter.close();
  }
}
