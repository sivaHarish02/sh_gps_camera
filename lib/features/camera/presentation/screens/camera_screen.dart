import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/camera_provider.dart';
import '../../../gallery/providers/gallery_provider.dart';
import '../../../location/providers/location_provider.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../services/media_service.dart';
import '../../utils/watermark_utils.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/information_block_widget.dart';

class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key});

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final MediaService _mediaService = MediaService();
  final GlobalKey _overlayKey = GlobalKey();

  // Shutter flash animation
  late final AnimationController _shutterController;
  late final Animation<double> _shutterOpacity;

  bool _backgroundProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Force full-screen immersive mode
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _shutterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _shutterOpacity = CurvedAnimation(
      parent: _shutterController,
      curve: Curves.easeOut,
    );

    // Re-init camera if it somehow got disposed
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = ref.read(cameraProvider);
      if (!s.isInitialized) {
        ref.read(cameraProvider.notifier).init();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shutterController.dispose();
    // Restore system UI when leaving camera
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(cameraProvider.notifier);
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        notifier.pauseCamera();
        break;
      case AppLifecycleState.resumed:
        notifier.resumeCamera();
        break;
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        break;
    }
  }

  // ── Shutter animation ──────────────────────────────────────────────────────
  void _playShutter() {
    _shutterController
        .forward(from: 0)
        .then((_) => _shutterController.reverse());
  }

  // ── Capture ────────────────────────────────────────────────────────────────
  Future<void> _capturePhoto(CameraState cs, LocationState ls) async {
    if (_backgroundProcessing) return;
    _playShutter();

    final xFile = await ref.read(cameraProvider.notifier).takePicture();
    if (xFile == null) return;

    // Capture overlay at 2× (high quality, fast)
    Uint8List? overlayBytes;
    try {
      final boundary =
          _overlayKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      final ui.Image img = await boundary.toImage(pixelRatio: 2.0);
      final ByteData? bd = await img.toByteData(format: ui.ImageByteFormat.png);
      overlayBytes = bd?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Overlay capture error: $e');
    }

    if (mounted) setState(() => _backgroundProcessing = true);
    _processAndSave(xFile.path, overlayBytes);
  }

  Future<void> _processAndSave(String path, Uint8List? overlay) async {
    try {
      final watermarked = await WatermarkUtils.applyWatermark(
        WatermarkData(imagePath: path, overlayBytes: overlay),
      );
      final saved = await _mediaService.savePhoto(watermarked ?? File(path));

      if (saved != null) {
        await ref.read(galleryProvider.notifier).refresh();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text('Photo saved'),
                ],
              ),
              backgroundColor: AppColors.success,
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Save failed — please retry'),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Process/save error: $e');
    } finally {
      if (mounted) setState(() => _backgroundProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = ref.watch(cameraProvider);
    final ls = ref.watch(locationNotifierProvider);
    final settings = ref.watch(settingsProvider);
    final size = MediaQuery.sizeOf(context);

    if (!cs.isInitialized || cs.controller == null) {
      return _buildNotReady(cs);
    }

    final btnSize = (size.width * 0.13).clamp(44.0, 60.0);
    final shutterSize = (size.width * 0.22).clamp(72.0, 96.0);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── 1. 3:4 Camera preview + Overlays ───────────────────────────────
          Center(
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Camera preview
                  GestureDetector(
                    onScaleUpdate: (d) {
                      if (d.scale == 1.0) return;
                      final zoom = (cs.zoomLevel * d.scale).clamp(
                        cs.minZoomLevel,
                        cs.maxZoomLevel,
                      );
                      ref.read(cameraProvider.notifier).setZoomLevel(zoom);
                    },
                    onTapDown: (d) {
                      final box = context.findRenderObject() as RenderBox;
                      ref
                          .read(cameraProvider.notifier)
                          .setFocusPoint(
                            d,
                            BoxConstraints(
                              maxWidth: box.size.width,
                              maxHeight: box.size.height,
                            ),
                          );
                    },
                    child: CameraPreview(cs.controller!),
                  ),

                  // Shutter flash
                  FadeTransition(
                    opacity: _shutterOpacity,
                    child: const ColoredBox(color: Colors.white),
                  ),

                  // Grid lines
                  if (settings.showGridLines)
                    const IgnorePointer(
                      child: CustomPaint(
                        painter: _GridPainter(),
                        child: SizedBox.expand(),
                      ),
                    ),

                  // GPS watermark overlay
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: RepaintBoundary(
                      key: _overlayKey,
                      child: Consumer(
                        builder: (context, ref, child) {
                          final compassEvent = ref
                              .watch(compassStreamProvider)
                              .value;
                          return InformationBlockWidget(
                            position: ls.position,
                            placemark: ls.placemark,
                            formattedAddress: ls.address,
                            timestamp: DateTime.now(),
                            heading: compassEvent?.heading,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── 5. Top controls ────────────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: size.width * 0.04,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Back button
                    _CamBtn(
                      size: btnSize,
                      icon: Icons.arrow_back_rounded,
                      onTap: () => context.pop(),
                    ),
                    Row(
                      children: [
                        _CamBtn(
                          size: btnSize,
                          icon:
                              cs.controller!.value.flashMode == FlashMode.always
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          onTap: () =>
                              ref.read(cameraProvider.notifier).toggleFlash(),
                        ),
                        const SizedBox(width: 10),
                        _CamBtn(
                          size: btnSize,
                          icon: settings.showGridLines
                              ? Icons.grid_on_rounded
                              : Icons.grid_off_rounded,
                          onTap: () => ref
                              .read(settingsProvider.notifier)
                              .toggleGridLines(!settings.showGridLines),
                        ),
                        const SizedBox(width: 10),
                        _CamBtn(
                          size: btnSize,
                          icon: ls.position != null
                              ? Icons.gps_fixed_rounded
                              : Icons.gps_not_fixed_rounded,
                          iconColor: ls.position != null
                              ? AppColors.gpsActive
                              : Colors.white,
                          onTap: () {},
                        ),
                        const SizedBox(width: 10),
                        _CamBtn(
                          size: btnSize,
                          icon: Icons.flip_camera_ios_rounded,
                          onTap: () =>
                              ref.read(cameraProvider.notifier).switchCamera(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── 6. Bottom shutter area ─────────────────────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: size.height * 0.04,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: size.width * 0.08),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Gallery shortcut
                  _CamBtn(
                    size: btnSize,
                    icon: Icons.photo_library_rounded,
                    onTap: () => context.push('/'),
                  ),

                  // Shutter
                  GestureDetector(
                    onTap: () => _capturePhoto(cs, ls),
                    child: _ShutterButton(
                      size: shutterSize,
                      isProcessing: _backgroundProcessing,
                    ),
                  ),

                  // Settings
                  _CamBtn(
                    size: btnSize,
                    icon: Icons.settings_rounded,
                    onTap: () => context.push('/', extra: {'index': 1}),
                  ),
                ],
              ),
            ),
          ),

          // ── 7. Zoom badge ──────────────────────────────────────────────────
          if (cs.zoomLevel > 1.01)
            Positioned(
              bottom: shutterSize + 16,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${cs.zoomLevel.toStringAsFixed(1)}×',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNotReady(CameraState cs) {
    if (cs.error != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 52,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Camera Error\n${cs.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: () => context.pop(),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white30),
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Go Back'),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: () =>
                            ref.read(cameraProvider.notifier).init(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
  }
}

// ── Shutter button ─────────────────────────────────────────────────────────────
class _ShutterButton extends StatelessWidget {
  final double size;
  final bool isProcessing;

  const _ShutterButton({required this.size, required this.isProcessing});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFF0F0F3),
            border: Border.all(color: Colors.white, width: 4),
          ),
        ),
        Container(
          width: size * 0.78,
          height: size * 0.78,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFF0F0F3),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 8,
                offset: const Offset(3, 3),
              ),
            ],
          ),
          child: isProcessing
              ? Padding(
                  padding: EdgeInsets.all(size * 0.18),
                  child: const CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2.5,
                  ),
                )
              : Icon(
                  Icons.camera_alt_rounded,
                  color: AppColors.primary,
                  size: size * 0.38,
                ),
        ),
      ],
    );
  }
}

// ── Floating camera control button ─────────────────────────────────────────────
class _CamBtn extends StatelessWidget {
  final double size;
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;

  const _CamBtn({
    required this.size,
    required this.icon,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black38,
          border: Border.all(color: Colors.white24, width: 1),
        ),
        child: Icon(icon, color: iconColor ?? Colors.white, size: size * 0.46),
      ),
    );
  }
}

// ── Grid painter ──────────────────────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..strokeWidth = 0.8;

    canvas.drawLine(
      Offset(size.width / 3, 0),
      Offset(size.width / 3, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 2 / 3, 0),
      Offset(size.width * 2 / 3, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height / 3),
      Offset(size.width, size.height / 3),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height * 2 / 3),
      Offset(size.width, size.height * 2 / 3),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
