import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class InformationBlockWidget extends StatelessWidget {
  final Position? position;
  final Placemark? placemark;
  final String? formattedAddress;
  final DateTime timestamp;
  final double? heading;

  const InformationBlockWidget({
    super.key,
    required this.position,
    required this.placemark,
    required this.formattedAddress,
    required this.timestamp,
    this.heading,
  });

  String _getFlagEmoji(String countryCode) {
    if (countryCode.isEmpty) return '';
    int flagOffset = 0x1F1E6;
    int asciiOffset = 0x41;
    String firstChar = String.fromCharCode(
      countryCode.codeUnitAt(0) - asciiOffset + flagOffset,
    );
    String secondChar = String.fromCharCode(
      countryCode.codeUnitAt(1) - asciiOffset + flagOffset,
    );
    return '$firstChar$secondChar';
  }

  String _getDirectionString(double heading) {
    double h = heading % 360;
    if (h < 0) h += 360;
    if (h >= 337.5 || h < 22.5) return 'N';
    if (h >= 22.5 && h < 67.5) return 'NE';
    if (h >= 67.5 && h < 112.5) return 'E';
    if (h >= 112.5 && h < 157.5) return 'SE';
    if (h >= 157.5 && h < 202.5) return 'S';
    if (h >= 202.5 && h < 247.5) return 'SW';
    if (h >= 247.5 && h < 292.5) return 'W';
    if (h >= 292.5 && h < 337.5) return 'NW';
    return '';
  }

  String _getMapUrl() {
    if (position == null) return '';
    final lat = position!.latitude;
    final lng = position!.longitude;
    // Using OpenStreetMap static maps alternative (OSM static API or CartoDB)
    // Since Google Maps requires API Key, this is a placeholder that works offline or via open source
    // In actual implementation, we might want to use a real static map URL.
    return 'https://static-maps.yandex.ru/1.x/?ll=$lng,$lat&z=15&l=sat&pt=$lng,$lat,pm2rdm';
  }

  @override
  Widget build(BuildContext context) {
    if (position == null) return const SizedBox.shrink();

    final city = placemark?.locality ?? '';
    final state = placemark?.administrativeArea ?? '';
    final country = placemark?.country ?? '';
    final countryCode = placemark?.isoCountryCode ?? '';
    final flag = _getFlagEmoji(countryCode);

    final titleLine = [
      city,
      state,
      country,
    ].where((e) => e.isNotEmpty).join(', ');

    final latStr = 'Lat ${position!.latitude.toStringAsFixed(6)}°';
    final lngStr = 'Long ${position!.longitude.toStringAsFixed(6)}°';

    final dateFormat = DateFormat('EEEE, MM/dd/yyyy hh:mm a');

    return StreamBuilder<DateTime>(
      stream: Stream.periodic(
        const Duration(seconds: 1),
        (_) => DateTime.now(),
      ),
      initialData: DateTime.now(),
      builder: (context, snapshot) {
        final currentTimestamp = snapshot.data!;
        final timeStr =
            '${dateFormat.format(currentTimestamp)} GMT ${currentTimestamp.timeZoneOffset.isNegative ? '-' : '+'}${currentTimestamp.timeZoneOffset.inHours.toString().padLeft(2, '0')}:${(currentTimestamp.timeZoneOffset.inMinutes % 60).toString().padLeft(2, '0')}';

        return Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Side: Map Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 85,
                  height: 100,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        _getMapUrl(),
                        fit: BoxFit.cover,
                        // Non-blocking: shows placeholder while loading; never delays capture
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: const Color(0xFF424242),
                            child: const Center(
                              child: Icon(
                                Icons.map_outlined,
                                color: Colors.white38,
                                size: 28,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey[800],
                            child: const Icon(Icons.map, color: Colors.white54),
                          );
                        },
                      ),
                      // Fake Google Logo to match the exact requirement
                      Positioned(
                        bottom: 4,
                        left: 4,
                        child: Text(
                          'Google',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                color: Colors.black.withValues(alpha: 0.8),
                                blurRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Right Side: Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: titleLine.isNotEmpty
                                ? titleLine
                                : 'Unknown Location',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Roboto',
                            ),
                          ),
                          if (flag.isNotEmpty)
                            TextSpan(
                              text: ' $flag',
                              style: const TextStyle(fontSize: 14),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (formattedAddress != null &&
                        formattedAddress!.isNotEmpty)
                      Text(
                        formattedAddress!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontFamily: 'Roboto',
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 4),
                    Text(
                      '$latStr $lngStr',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontFamily: 'Roboto',
                      ),
                    ),

                    const SizedBox(height: 2),
                    Text(
                      timeStr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontFamily: 'Roboto',
                      ),
                    ),

                    if (heading != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Direction ${_getDirectionString(heading!)} (${heading!.toStringAsFixed(0)}°)',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
