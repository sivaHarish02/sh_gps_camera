import 'package:geolocator/geolocator.dart';
import 'dart:developer' as developer;

class LocationPermissionService {
  Future<bool> handleLocationPermission() async {
    developer.log('Starting native location permission check...', name: 'LocationPermissionService');
    
    // Check initial permission status
    LocationPermission permission = await Geolocator.checkPermission();
    developer.log('Initial permission status: $permission', name: 'LocationPermissionService');

    if (permission == LocationPermission.denied) {
      developer.log('Requesting native Android permission dialog...', name: 'LocationPermissionService');
      permission = await Geolocator.requestPermission();
      developer.log('Permission after native request: $permission', name: 'LocationPermissionService');
    }

    if (permission == LocationPermission.deniedForever) {
      developer.log('Permission permanently denied. Returning false.', name: 'LocationPermissionService');
      return false;
    }

    if (permission == LocationPermission.denied) {
      developer.log('Permission denied. Returning false.', name: 'LocationPermissionService');
      return false;
    }

    developer.log('Location permission granted ($permission). Returning true.', name: 'LocationPermissionService');
    return true;
  }
}
