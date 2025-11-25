import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import '../services/tflite_service.dart';

class CameraDistractionPage extends StatefulWidget {
  final bool autoStart;
  const CameraDistractionPage({super.key, this.autoStart = false});

  @override
  State<CameraDistractionPage> createState() => _CameraDistractionPageState();
}

class _CameraDistractionPageState extends State<CameraDistractionPage> {
  CameraController? _controller;
  List<CameraDescription>? cameras;
  final _tfliteService = TFLiteService();
  bool _modelsLoaded = false;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    // Initialize camera and models. If `autoStart` is true (navigated from Home Start),
    // start streaming immediately so inference begins without extra taps.
    _initCameraAndModels(loadModelsOnly: !widget.autoStart);
  }

  Future<void> _initCameraAndModels({bool loadModelsOnly = false}) async {
    // Try to initialize platform camera. On platforms without a camera plugin
    // (e.g. some Windows setups) this may throw MissingPluginException — in
    // that case we fall back to a simulated frame source so you can still test
    // model inference and see logs.
    try {
      cameras = await availableCameras();
      if (cameras != null && cameras!.isNotEmpty) {
        _controller = CameraController(cameras![0], ResolutionPreset.medium, enableAudio: false);
        await _controller!.initialize();
      } else {
        print('[TFLITE] No cameras found on this device');
        _controller = null;
      }
    } on MissingPluginException catch (e) {
      print('[TFLITE] Camera plugin missing on this platform: $e');
      cameras = null;
      _controller = null;
    } catch (e) {
      print('[TFLITE] Camera init error: $e');
      cameras = null;
      _controller = null;
    }

    // load models
    await _tfliteService.load();
    setState(() { _modelsLoaded = true; });
    print('[TFLITE] Models loaded');

    if (!loadModelsOnly) {
      if (_controller != null && _controller!.value.isInitialized) {
        // start streaming from real camera
        await _controller!.startImageStream(_handleCameraImage);
        print('[TFLITE] Camera image stream started');
      } else {
        // platform doesn't support camera — start a simulated frame timer
        print('[TFLITE] Starting simulated frame feed (no camera)');
        _startSimulatedFeed();
      }
    }
  }

  int frameCount = 0;

  void _handleCameraImage(CameraImage image) async {
    // throttle processing to 5 FPS to reduce CPU load
    frameCount = (frameCount + 1) % 6;
    if (frameCount != 0) return;
    if (!_modelsLoaded) return;
    if (_processing) return;
    _processing = true;

    try {
      // convert CameraImage to JPEG-like bytes via helper
      final bytes = await convertCameraImageToJpg(image);
      final outputs = await _tfliteService.runBoth(bytes);

      // simple heuristic: if either model returns any high-score detection -> distraction
      final bool distractionDetected = _analyzeOutputs(outputs);
      if (distractionDetected) {
        // print logs or take action
        debugPrint('Distraction detected at ${DateTime.now().toIso8601String()}');
        print('[TFLITE] Distraction detected at ${DateTime.now().toIso8601String()}');
      }
    } catch (e) {
      debugPrint('Error processing frame: $e');
    } finally {
      _processing = false;
    }
  }

  Future<void> _startProcessing() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      // try initializing camera and models then start
      await _initCameraAndModels(loadModelsOnly: false);
    } else {
      await _controller!.startImageStream(_handleCameraImage);
    }
    setState(() { _isRunning = true; });
  }

  Future<void> _stopProcessing() async {
    try {
      await _controller?.stopImageStream();
      _stopSimulatedFeed();
    } catch (e) {
      // ignore
    }
    setState(() { _isRunning = false; });
  }

  bool _isRunning = false;

  bool _analyzeOutputs(Map<String, dynamic> outputs) {
    // This is a placeholder detection heuristic. You must replace parsing with
    // logic adapted to your TFLite exports. Here we inspect any float outputs
    // and treat any value > 0.6 as a detection.
    try {
      for (final k in outputs.keys) {
        final map = outputs[k] as Map<int, Object>;
        for (final v in map.values) {
          if (v is Float32List) {
            for (final x in v) {
              if (x > 0.6) return true;
            }
          } else if (v is Uint8List) {
            for (final b in v) {
              if (b > 150) return true; // heuristic for uint8
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error analyzing outputs: $e');
    }
    return false;
  }

  // convert CameraImage to JPEG bytes (RGB) using package:image
  Future<Uint8List> convertCameraImageToJpg(CameraImage image) async {
    // This implementation supports YUV_420 format (Android/iOS)
    // convert YUV -> RGB
    final imageObj = ImageUtils.convertYUV420ToImage(image);
    // encode to JPEG
    final jpg = img.encodeJpg(imageObj);
    return Uint8List.fromList(jpg);
  }

  @override
  void dispose() {
    _controller?.dispose();
    _tfliteService.close();
    _stopSimulatedFeed();
    super.dispose();
  }

  Timer? _simTimer;

  void _startSimulatedFeed() {
    _simTimer?.cancel();
    _simTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      try {
        final bytes = (await rootBundle.load('assets/logo.png')).buffer.asUint8List();
        final outputs = await _tfliteService.runBoth(bytes);
        final bool distractionDetected = _analyzeOutputs(outputs);
        if (distractionDetected) print('[TFLITE] (sim) Distraction detected at ${DateTime.now().toIso8601String()}');
      } catch (e) {
        print('[TFLITE] simulated frame error: $e');
      }
    });
    setState(() { _isRunning = true; });
  }

  void _stopSimulatedFeed() {
    _simTimer?.cancel();
    _simTimer = null;
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Camera Distraction Detection'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              if (_isRunning) {
                await _stopProcessing();
                print('[TFLITE] Stop requested from UI');
              } else {
                await _startProcessing();
                print('[TFLITE] Start requested from UI');
              }
            },
            icon: Icon(_isRunning ? Icons.stop : Icons.play_arrow, color: Colors.white),
            label: Text(_isRunning ? 'Stop' : 'Start', style: const TextStyle(color: Colors.white)),
          )
        ],
      ),
      body: Stack(
        children: [
          CameraPreview(_controller!),
          if (!_modelsLoaded)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}

/// Helper utilities for image conversion
class ImageUtils {
  // Convert YUV420 camera image to package:image Image
  static img.Image convertYUV420ToImage(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final imgData = img.Image(width, height);

    for (int h = 0; h < height; h++) {
      for (int w = 0; w < width; w++) {
        final yp = yPlane.bytes[h * yPlane.bytesPerRow + w];
        final up = uPlane.bytes[(h ~/ 2) * uPlane.bytesPerRow + (w ~/ 2) * (uPlane.bytesPerPixel ?? 1)];
        final vp = vPlane.bytes[(h ~/ 2) * vPlane.bytesPerRow + (w ~/ 2) * (vPlane.bytesPerPixel ?? 1)];

        final y = yp & 0xff;
        final u = up & 0xff;
        final v = vp & 0xff;

        int r = (y + (1.370705 * (v - 128))).round();
        int g = (y - (0.337633 * (u - 128)) - (0.698001 * (v - 128))).round();
        int b = (y + (1.732446 * (u - 128))).round();

        r = r.clamp(0, 255);
        g = g.clamp(0, 255);
        b = b.clamp(0, 255);

        imgData.setPixelRgba(w, h, r, g, b, 255);
      }
    }
    return imgData;
  }
}
