import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  return LocalStorageService(ref.watch(sharedPreferencesProvider));
});

class LocalStorageService {
  final SharedPreferences _prefs;

  LocalStorageService(this._prefs);

  static const _keyToggleAddress = 'toggle_address';
  static const _keyToggleCoordinates = 'toggle_coordinates';
  static const _keyToggleAltitude = 'toggle_altitude';
  static const _keyToggleAccuracy = 'toggle_accuracy';
  static const _keyToggleCompass = 'toggle_compass';
  static const _keyToggleWatermark = 'toggle_watermark';
  static const _keyImageQuality = 'image_quality'; // 0: low, 1: medium, 2: high
  static const _keyWatermarkPosition = 'watermark_position'; // 0: bottom-left, 1: bottom-right
  static const _keyEnableGridLines = 'enable_grid_lines';

  bool get toggleAddress => _prefs.getBool(_keyToggleAddress) ?? true;
  Future<void> setToggleAddress(bool value) => _prefs.setBool(_keyToggleAddress, value);

  bool get toggleCoordinates => _prefs.getBool(_keyToggleCoordinates) ?? true;
  Future<void> setToggleCoordinates(bool value) => _prefs.setBool(_keyToggleCoordinates, value);

  bool get toggleAltitude => _prefs.getBool(_keyToggleAltitude) ?? true;
  Future<void> setToggleAltitude(bool value) => _prefs.setBool(_keyToggleAltitude, value);

  bool get toggleAccuracy => _prefs.getBool(_keyToggleAccuracy) ?? true;
  Future<void> setToggleAccuracy(bool value) => _prefs.setBool(_keyToggleAccuracy, value);

  bool get toggleCompass => _prefs.getBool(_keyToggleCompass) ?? true;
  Future<void> setToggleCompass(bool value) => _prefs.setBool(_keyToggleCompass, value);

  bool get toggleWatermark => _prefs.getBool(_keyToggleWatermark) ?? true;
  Future<void> setToggleWatermark(bool value) => _prefs.setBool(_keyToggleWatermark, value);

  int get imageQuality => _prefs.getInt(_keyImageQuality) ?? 2;
  Future<void> setImageQuality(int value) => _prefs.setInt(_keyImageQuality, value);

  int get watermarkPosition => _prefs.getInt(_keyWatermarkPosition) ?? 0;
  Future<void> setWatermarkPosition(int value) => _prefs.setInt(_keyWatermarkPosition, value);

  bool get enableGridLines => _prefs.getBool(_keyEnableGridLines) ?? false;
  Future<void> setEnableGridLines(bool value) => _prefs.setBool(_keyEnableGridLines, value);
}
