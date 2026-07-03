import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/theme/app_colors.dart';

class MediaViewerScreen extends StatefulWidget {
  final File file;
  const MediaViewerScreen({super.key, required this.file});

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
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
            _videoPlayerController!.play();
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
    return Scaffold(
      backgroundColor: Colors.black, // Viewer screens usually look best in pure black
      appBar: AppBar(
        title: const Text('Preview'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: _isVideo
            ? _videoPlayerController != null &&
                    _videoPlayerController!.value.isInitialized
                ? AspectRatio(
                    aspectRatio: _videoPlayerController!.value.aspectRatio,
                    child: VideoPlayer(_videoPlayerController!),
                  )
                : const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
            : InteractiveViewer(
                maxScale: 4.0,
                child: Hero(
                  tag: widget.file.path,
                  child: Image.file(
                    widget.file,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
      ),
      floatingActionButton: _isVideo
          ? FloatingActionButton(
              onPressed: () {
                setState(() {
                  _videoPlayerController!.value.isPlaying
                      ? _videoPlayerController!.pause()
                      : _videoPlayerController!.play();
                });
              },
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              child: Icon(
                _videoPlayerController!.value.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                size: 28,
              ),
            )
          : null,
    );
  }
}
