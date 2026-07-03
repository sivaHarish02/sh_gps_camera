import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/settings_provider.dart';
import '../../../../core/theme/app_colors.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: AppColors.surfaceVariant,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        children: [
          _buildSectionHeader('WATERMARK ELEMENTS'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                _buildSwitchTile(
                  'Show Watermark',
                  settings.showWatermark,
                  notifier.toggleWatermark,
                  isTop: true,
                ),
                _buildDivider(),
                _buildSwitchTile(
                  'Show Address',
                  settings.showAddress,
                  settings.showWatermark ? notifier.toggleAddress : null,
                ),
                _buildDivider(),
                _buildSwitchTile(
                  'Show Coordinates',
                  settings.showCoordinates,
                  settings.showWatermark ? notifier.toggleCoordinates : null,
                ),
                _buildDivider(),
                _buildSwitchTile(
                  'Show Altitude',
                  settings.showAltitude,
                  settings.showWatermark ? notifier.toggleAltitude : null,
                ),
                _buildDivider(),
                _buildSwitchTile(
                  'Show GPS Accuracy',
                  settings.showAccuracy,
                  settings.showWatermark ? notifier.toggleAccuracy : null,
                ),
                _buildDivider(),
                _buildSwitchTile(
                  'Show Compass Direction',
                  settings.showCompass,
                  settings.showWatermark ? notifier.toggleCompass : null,
                  isBottom: true,
                ),
              ],
            ),
          ),
          
          _buildSectionHeader('CAMERA PREFERENCES'),
          Card(
            margin: const EdgeInsets.only(bottom: 40),
            child: Column(
              children: [
                _buildSwitchTile(
                  'Enable Grid Lines',
                  settings.showGridLines,
                  notifier.toggleGridLines,
                  isTop: true,
                ),
                _buildDivider(),
                _buildDropdownTile<int>(
                  title: 'Image Quality',
                  value: settings.imageQuality,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Low (50%)')),
                    DropdownMenuItem(value: 1, child: Text('Medium (75%)')),
                    DropdownMenuItem(value: 2, child: Text('High (100%)')),
                  ],
                  onChanged: (value) {
                    if (value != null) notifier.setImageQuality(value);
                  },
                ),
                _buildDivider(),
                _buildDropdownTile<int>(
                  title: 'Watermark Position',
                  value: settings.watermarkPosition,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Bottom Left')),
                    DropdownMenuItem(value: 1, child: Text('Bottom Right')),
                  ],
                  onChanged: (value) {
                    if (value != null) notifier.setWatermarkPosition(value);
                  },
                  isBottom: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, bottom: 8.0, top: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, indent: 16, endIndent: 16);
  }

  Widget _buildSwitchTile(
    String title,
    bool value,
    ValueChanged<bool>? onChanged, {
    bool isTop = false,
    bool isBottom = false,
  }) {
    return ListTile(
      title: Text(
        title,
        style: TextStyle(
          color: onChanged != null ? AppColors.textPrimary : AppColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(isTop ? 20 : 0),
          bottom: Radius.circular(isBottom ? 20 : 0),
        ),
      ),
    );
  }

  Widget _buildDropdownTile<T>({
    required String title,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    bool isTop = false,
    bool isBottom = false,
  }) {
    return ListTile(
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          dropdownColor: AppColors.surface,
          icon: const Icon(Icons.unfold_more_rounded, color: AppColors.textSecondary),
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(isTop ? 20 : 0),
          bottom: Radius.circular(isBottom ? 20 : 0),
        ),
      ),
    );
  }
}
