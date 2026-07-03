import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/local_storage_service.dart';

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(() {
  return SettingsNotifier();
});

class SettingsState {
  final bool showAddress;
  final bool showCoordinates;
  final bool showAltitude;
  final bool showAccuracy;
  final bool showCompass;
  final bool showWatermark;
  final int imageQuality;
  final int watermarkPosition;
  final bool showGridLines;

  SettingsState({
    required this.showAddress,
    required this.showCoordinates,
    required this.showAltitude,
    required this.showAccuracy,
    required this.showCompass,
    required this.showWatermark,
    required this.imageQuality,
    required this.watermarkPosition,
    required this.showGridLines,
  });

  SettingsState copyWith({
    bool? showAddress,
    bool? showCoordinates,
    bool? showAltitude,
    bool? showAccuracy,
    bool? showCompass,
    bool? showWatermark,
    int? imageQuality,
    int? watermarkPosition,
    bool? showGridLines,
  }) {
    return SettingsState(
      showAddress: showAddress ?? this.showAddress,
      showCoordinates: showCoordinates ?? this.showCoordinates,
      showAltitude: showAltitude ?? this.showAltitude,
      showAccuracy: showAccuracy ?? this.showAccuracy,
      showCompass: showCompass ?? this.showCompass,
      showWatermark: showWatermark ?? this.showWatermark,
      imageQuality: imageQuality ?? this.imageQuality,
      watermarkPosition: watermarkPosition ?? this.watermarkPosition,
      showGridLines: showGridLines ?? this.showGridLines,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  late final LocalStorageService _storage;

  @override
  SettingsState build() {
    _storage = ref.watch(localStorageServiceProvider);
    return SettingsState(
      showAddress: _storage.toggleAddress,
      showCoordinates: _storage.toggleCoordinates,
      showAltitude: _storage.toggleAltitude,
      showAccuracy: _storage.toggleAccuracy,
      showCompass: _storage.toggleCompass,
      showWatermark: _storage.toggleWatermark,
      imageQuality: _storage.imageQuality,
      watermarkPosition: _storage.watermarkPosition,
      showGridLines: _storage.enableGridLines,
    );
  }

  void toggleAddress(bool value) {
    _storage.setToggleAddress(value);
    state = state.copyWith(showAddress: value);
  }

  void toggleCoordinates(bool value) {
    _storage.setToggleCoordinates(value);
    state = state.copyWith(showCoordinates: value);
  }

  void toggleAltitude(bool value) {
    _storage.setToggleAltitude(value);
    state = state.copyWith(showAltitude: value);
  }

  void toggleAccuracy(bool value) {
    _storage.setToggleAccuracy(value);
    state = state.copyWith(showAccuracy: value);
  }

  void toggleCompass(bool value) {
    _storage.setToggleCompass(value);
    state = state.copyWith(showCompass: value);
  }

  void toggleWatermark(bool value) {
    _storage.setToggleWatermark(value);
    state = state.copyWith(showWatermark: value);
  }

  void setImageQuality(int value) {
    _storage.setImageQuality(value);
    state = state.copyWith(imageQuality: value);
  }

  void setWatermarkPosition(int value) {
    _storage.setWatermarkPosition(value);
    state = state.copyWith(watermarkPosition: value);
  }

  void toggleGridLines(bool value) {
    _storage.setEnableGridLines(value);
    state = state.copyWith(showGridLines: value);
  }
}
