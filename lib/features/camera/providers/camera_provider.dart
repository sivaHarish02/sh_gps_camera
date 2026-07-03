import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
final cameraProvider = NotifierProvider<CameraNotifier, CameraState>(() {
  return CameraNotifier();
});

class CameraState {
  final CameraController? controller;
  final bool isInitialized;

  final List<CameraDescription> cameras;
  final int selectedCameraIndex;
  final double zoomLevel;
  final double minZoomLevel;
  final double maxZoomLevel;
  final String? error;

  CameraState({
    this.controller,
    this.isInitialized = false,

    this.cameras = const [],
    this.selectedCameraIndex = 0,
    this.zoomLevel = 1.0,
    this.minZoomLevel = 1.0,
    this.maxZoomLevel = 1.0,
    this.error,
  });

  CameraState copyWith({
    CameraController? controller,
    bool? isInitialized,

    List<CameraDescription>? cameras,
    int? selectedCameraIndex,
    double? zoomLevel,
    double? minZoomLevel,
    double? maxZoomLevel,
    String? error,
  }) {
    return CameraState(
      controller: controller ?? this.controller,
      isInitialized: isInitialized ?? this.isInitialized,

      cameras: cameras ?? this.cameras,
      selectedCameraIndex: selectedCameraIndex ?? this.selectedCameraIndex,
      zoomLevel: zoomLevel ?? this.zoomLevel,
      minZoomLevel: minZoomLevel ?? this.minZoomLevel,
      maxZoomLevel: maxZoomLevel ?? this.maxZoomLevel,
      error: error, // Can be null to clear error
    );
  }
}

class CameraNotifier extends Notifier<CameraState> {
  @override
  CameraState build() {
    ref.onDispose(() {
      state.controller?.dispose();
    });
    
    return CameraState();
  }

  Future<void> init() async {
    if (state.isInitialized) return;
    await _initCameras();
  }

  /// Pause camera preview when app goes to background.
  Future<void> pauseCamera() async {
    try {
      final controller = state.controller;
      if (controller != null && controller.value.isInitialized) {
        await controller.pausePreview();
      }
    } catch (e) {
      debugPrint('Pause camera error: $e');
    }
  }

  /// Resume camera preview when app returns to foreground.
  Future<void> resumeCamera() async {
    try {
      final controller = state.controller;
      if (controller != null && controller.value.isInitialized) {
        await controller.resumePreview();
      } else {
        // Controller was released — reinitialize
        state = state.copyWith(isInitialized: false);
        await _initCameras();
      }
    } catch (e) {
      debugPrint('Resume camera error: $e');
      state = state.copyWith(isInitialized: false);
      await _initCameras();
    }
  }

  Future<void> _initCameras() async {
    try {
      final status = await Permission.camera.request();
      if (status.isDenied || status.isPermanentlyDenied) {
        state = state.copyWith(error: 'Camera permission is required to take photos');
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isNotEmpty) {
        state = state.copyWith(cameras: cameras);
        await _initCameraController(cameras.first);
      } else {
        state = state.copyWith(error: 'No cameras found on device');
      }
    } catch (e) {
      debugPrint('Error initializing cameras: $e');
      state = state.copyWith(error: 'Failed to access camera: $e');
    }
  }

  Future<void> _initCameraController(CameraDescription cameraDescription) async {
    final controller = CameraController(
      cameraDescription,
      ResolutionPreset.max, // High resolution capture
      enableAudio: false, // Audio not needed for photos
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await controller.initialize();
      final minZoom = await controller.getMinZoomLevel();
      final maxZoom = await controller.getMaxZoomLevel();
      
      state = state.copyWith(
        controller: controller,
        isInitialized: true,
        minZoomLevel: minZoom,
        maxZoomLevel: maxZoom,
        error: null,
      );
    } catch (e) {
      debugPrint('Error initializing camera controller: $e');
      state = state.copyWith(error: 'Failed to initialize camera controller: $e');
    }
  }

  Future<void> switchCamera() async {
    if (state.cameras.length < 2) return;
    
    final newIndex = (state.selectedCameraIndex + 1) % state.cameras.length;
    state = state.copyWith(
      isInitialized: false,
      selectedCameraIndex: newIndex,
    );
    
    await state.controller?.dispose();
    await _initCameraController(state.cameras[newIndex]);
  }

  Future<void> toggleFlash() async {
    final controller = state.controller;
    if (controller == null || !controller.value.isInitialized) return;

    final currentFlashMode = controller.value.flashMode;
    final newFlashMode = currentFlashMode == FlashMode.off ? FlashMode.always : FlashMode.off;
    
    try {
      await controller.setFlashMode(newFlashMode);
      // Force UI rebuild by emitting a new state object
      state = state.copyWith();
    } catch (e) {
      debugPrint('Error toggling flash: $e');
    }
  }

  Future<void> setZoomLevel(double zoom) async {
    final controller = state.controller;
    if (controller == null || !controller.value.isInitialized) return;
    
    try {
      await controller.setZoomLevel(zoom);
      state = state.copyWith(zoomLevel: zoom);
    } catch (e) {
      debugPrint('Error setting zoom: $e');
    }
  }

  Future<void> setFocusPoint(TapDownDetails details, BoxConstraints constraints) async {
    final controller = state.controller;
    if (controller == null || !controller.value.isInitialized) return;

    final offset = Offset(
      details.localPosition.dx / constraints.maxWidth,
      details.localPosition.dy / constraints.maxHeight,
    );

    try {
      await controller.setFocusPoint(offset);
      await controller.setExposurePoint(offset);
    } catch (e) {
      debugPrint('Error setting focus: $e');
    }
  }

  Future<XFile?> takePicture() async {
    final controller = state.controller;
    if (controller == null || !controller.value.isInitialized || controller.value.isTakingPicture) {
      return null;
    }

    try {
      return await controller.takePicture();
    } catch (e) {
      debugPrint('Error taking picture: $e');
      return null;
    }
  }


}
