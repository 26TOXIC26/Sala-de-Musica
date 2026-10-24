import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/format/distance_text.dart';
import '../../core/location/distance.dart';
import '../../core/location/location_service.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/secondary_button.dart';

/// The Eiffel Tower, a place to measure the distance to (for us, the developers).
const eiffelTower = GeoPoint(48.8584, 2.2945);

/// A button of the style guide that reads the position of the user, and shows it with
/// the distance to the Eiffel Tower (mini phase 4.3). The browser or the phone asks
/// the user for the permission when the button is tapped.
class LocationDemo extends StatefulWidget {
  /// [service] is the way to read the position; `null` is the real one.
  const LocationDemo({super.key, this.service});

  final LocationService? service;

  @override
  State<LocationDemo> createState() => _LocationDemoState();
}

class _LocationDemoState extends State<LocationDemo> {
  late final LocationService _service =
      widget.service ?? GeolocatorLocationService();

  bool _reading = false;
  GeoPoint? _position;
  String? _problem;

  Future<void> _read() async {
    setState(() {
      _reading = true;
      _problem = null;
    });
    try {
      final position = await _service.currentPosition();
      if (!mounted) return;
      setState(() {
        _position = position;
        _reading = false;
      });
    } on LocationException catch (error) {
      if (!mounted) return;
      setState(() {
        _position = null;
        _problem = error.message;
        _reading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final position = _position;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SecondaryButton(
          label: 'My position',
          // While it reads, the button shows a spinner and ignores taps.
          isLoading: _reading,
          onPressed: _read,
        ),
        if (position != null) ...[
          const SizedBox(height: 12),
          Text(
            'Latitude ${position.latitude.toStringAsFixed(5)}, longitude '
            '${position.longitude.toStringAsFixed(5)}',
            style: AppText.body14,
          ),
          const SizedBox(height: 4),
          Text(
            'Eiffel Tower: ${distanceText(position.distanceTo(eiffelTower))}',
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
        ],
        if (_problem != null) ...[
          const SizedBox(height: 12),
          AppBanner(kind: AppBannerKind.error, message: _problem!),
        ],
      ],
    );
  }
}
