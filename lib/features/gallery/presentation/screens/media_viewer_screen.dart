import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/theme/app_colors.dart';
import '../../providers/gallery_provider.dart';

class MediaViewerScreen extends ConsumerStatefulWidget {
  final int initialIndex;
  
  const MediaViewerScreen({super.key, required this.initialIndex});

  @override
  ConsumerState<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends ConsumerState<MediaViewerScreen> {
  late PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _shareCurrentFile(List<File> files) {
    if (files.isEmpty) return;
    final file = files[_currentIndex];
    Share.shareXFiles([XFile(file.path)]);
  }

  @override
  Widget build(BuildContext context) {
    final galleryAsync = ref.watch(galleryProvider);

    return Scaffold(
      backgroundColor: Colors.black, // Viewer screens usually look best in pure black
      appBar: AppBar(
        title: galleryAsync.when(
          data: (files) {
            if (files.isEmpty) return const Text('Preview');
            final fileName = p.basename(files[_currentIndex].path);
            return Text(
              fileName,
              style: const TextStyle(fontSize: 16),
            );
          },
          loading: () => const Text('Loading...'),
          error: (_, __) => const Text('Preview'),
        ),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          galleryAsync.when(
            data: (files) => IconButton(
              icon: const Icon(Icons.share_rounded, color: Colors.white),
              onPressed: () => _shareCurrentFile(files),
              tooltip: 'Share',
            ),
            loading: () => const SizedBox.shrink(),
            error: (error, stack) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: galleryAsync.when(
        data: (files) {
          if (files.isEmpty) {
            return const Center(
              child: Text('No media found', style: TextStyle(color: Colors.white)),
            );
          }
          return PageView.builder(
            controller: _pageController,
            allowImplicitScrolling: true,
            itemCount: files.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemBuilder: (context, index) {
              return _MediaPage(file: files[index]);
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, stack) => Center(
          child: Text('Error: $error', style: const TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}

class _MediaPage extends StatefulWidget {
  final File file;
  
  const _MediaPage({required this.file});

  @override
  State<_MediaPage> createState() => _MediaPageState();
}

class _MediaPageState extends State<_MediaPage> {
  VideoPlayerController? _videoPlayerController;
  bool _isVideo = false;

  @override
  void initState() {
    super.initState();
    if (widget.file.path.endsWith('.mp4')) {
      _isVideo = true;
      _videoPlayerController = VideoPlayerController.file(widget.file)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {});
          }
        });
    }
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodeWidth = (screenW * dpr).round().clamp(800, 2000);

    return Center(
      child: _isVideo
          ? Stack(
              alignment: Alignment.center,
              children: [
                _videoPlayerController != null && _videoPlayerController!.value.isInitialized
                    ? AspectRatio(
                        aspectRatio: _videoPlayerController!.value.aspectRatio,
                        child: VideoPlayer(_videoPlayerController!),
                      )
                    : const CircularProgressIndicator(color: AppColors.primary),
                if (_videoPlayerController != null && _videoPlayerController!.value.isInitialized)
                  FloatingActionButton(
                    onPressed: () {
                      setState(() {
                        _videoPlayerController!.value.isPlaying
                            ? _videoPlayerController!.pause()
                            : _videoPlayerController!.play();
                      });
                    },
                    backgroundColor: Colors.white.withValues(alpha: 0.8),
                    foregroundColor: Colors.black,
                    elevation: 0,
                    child: Icon(
                      _videoPlayerController!.value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 32,
                    ),
                  ),
              ],
            )
          : InteractiveViewer(
              maxScale: 4.0,
              child: Hero(
                tag: widget.file.path,
                child: Image.file(
                  widget.file,
                  fit: BoxFit.contain,
                  cacheWidth: decodeWidth,
                  gaplessPlayback: true,
                ),
              ),
            ),
    );
  }
}
