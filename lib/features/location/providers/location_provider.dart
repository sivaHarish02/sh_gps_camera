import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../services/location_service.dart';
import '../services/compass_service.dart';
import '../services/location_permission_service.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'dart:developer' as developer;

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final compassServiceProvider = Provider<CompassService>((ref) {
  return CompassService();
});

class LocationState {
  final Position? position;
  final String? address; // Keep for backward compatibility
  final Placemark? placemark;
  final bool hasPermission;

  LocationState({this.position, this.address, this.placemark, this.hasPermission = false});

  LocationState copyWith({Position? position, String? address, Placemark? placemark, bool? hasPermission}) {
    return LocationState(
      position: position ?? this.position,
      address: address ?? this.address,
      placemark: placemark ?? this.placemark,
      hasPermission: hasPermission ?? this.hasPermission,
    );
  }
}

final locationNotifierProvider = NotifierProvider<LocationNotifier, LocationState>(() {
  return LocationNotifier();
});

class LocationNotifier extends Notifier<LocationState> {
  late final LocationService _service;
  bool _mounted = true;
  StreamSubscription<Position>? _locationSub; // held for cancellation on dispose

  @override
  LocationState build() {
    _service = ref.watch(locationServiceProvider);
    
    ref.onDispose(() {
      _mounted = false;
      _locationSub?.cancel();
      _locationSub = null;
    });
    
    return LocationState();
  }

  Future<void> init() async {
    developer.log('Initializing Location Provider...', name: 'LocationProvider');
    final permissionService = LocationPermissionService();
    final hasPermission = await permissionService.handleLocationPermission();
    
    if (hasPermission && _mounted) {
      state = state.copyWith(hasPermission: true);
      
      // Store subscription so we can cancel it on dispose (prevents memory leaks)
      _locationSub = _service.getLocationStream().listen((Position position) async {
        if (_mounted) {
          // Update position immediately so UI updates in real-time
          state = state.copyWith(position: position);
        }
        
        try {
          final placemark = await _service.getPlacemarkFromPosition(position);
          if (_mounted) {
            final addr = _service.formatAddress(placemark);
            state = state.copyWith(address: addr, placemark: placemark);
          }
        } catch (e) {
          developer.log('Failed to reverse geocode location stream: $e', name: 'LocationProvider');
        }
      });
      
      // Fetch initial position once immediately for faster UI update
      try {
        final pos = await _service.getCurrentPosition();
        if (pos != null && _mounted) {
          developer.log('Initial location acquired: Lat: ${pos.latitude}, Lng: ${pos.longitude}', name: 'LocationProvider');
          state = state.copyWith(position: pos);
          
          final placemark = await _service.getPlacemarkFromPosition(pos);
          if (_mounted) {
            final addr = _service.formatAddress(placemark);
            state = state.copyWith(address: addr, placemark: placemark);
          }
        }
      } catch (e) {
        developer.log('Error acquiring initial position: $e', name: 'LocationProvider');
      }
    } else {
      developer.log('Location Provider initialization stopped: Permission not granted or component disposed.', name: 'LocationProvider');
    }
  }
}

final compassStreamProvider = StreamProvider<CompassEvent>((ref) {
  final service = ref.watch(compassServiceProvider);
  final stream = service.getCompassStream();
  if (stream != null) {
    return stream;
  }
  return const Stream.empty();
});
