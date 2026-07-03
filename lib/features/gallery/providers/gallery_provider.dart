import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../camera/services/media_service.dart';

/// Riverpod provider for gallery images.
/// Automatically refreshes when [refresh] is called after a new photo is saved.
final galleryProvider = AsyncNotifierProvider<GalleryNotifier, List<File>>(
  GalleryNotifier.new,
);

class GalleryNotifier extends AsyncNotifier<List<File>> {
  late final MediaService _mediaService;

  @override
  Future<List<File>> build() async {
    _mediaService = MediaService();
    return _loadFiles();
  }

  Future<List<File>> _loadFiles() => _mediaService.getSavedMedia();

  /// Call this after saving a new photo to trigger an instant gallery refresh.
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_loadFiles);
  }
}
