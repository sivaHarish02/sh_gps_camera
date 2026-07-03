import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../camera/providers/camera_provider.dart';
import '../../location/providers/location_provider.dart';
import '../../settings/providers/settings_provider.dart';

enum SplashState { loading, success, error }

class SplashStateData {
  final SplashState status;
  final String? errorMessage;
  
  const SplashStateData({required this.status, this.errorMessage});
  
  factory SplashStateData.loading() => const SplashStateData(status: SplashState.loading);
  factory SplashStateData.success() => const SplashStateData(status: SplashState.success);
  factory SplashStateData.error(String msg) => SplashStateData(status: SplashState.error, errorMessage: msg);
}

class SplashNotifier extends Notifier<SplashStateData> {
  @override
  SplashStateData build() {
    return SplashStateData.loading();
  }

  Future<void> initializeApp() async {
    state = SplashStateData.loading();
    
    try {
      final initTasks = Future.wait([
        ref.read(locationNotifierProvider.notifier).init(),
        _initCameraSafely(),
        _loadSettings(),
      ]);

      final minDuration = Future.delayed(const Duration(seconds: 2));

      await Future.wait([initTasks, minDuration]).timeout(const Duration(seconds: 8));

      state = SplashStateData.success();
    } on TimeoutException {
      state = SplashStateData.error('Initialization timed out.');
    } catch (e) {
      state = SplashStateData.error(e.toString());
    }
  }

  Future<void> _initCameraSafely() async {
    try {
      await ref.read(cameraProvider.notifier).init();
    } catch (e) {
      // Ignore camera errors here to not block app launch
    }
  }

  Future<void> _loadSettings() async {
    ref.read(settingsProvider);
    return Future.value();
  }
}

final splashProvider = NotifierProvider<SplashNotifier, SplashStateData>(() {
  return SplashNotifier();
});
