import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Compact interactive map preview with a centered drop pin and expand button.
class ShopMapPreview extends StatelessWidget {
  const ShopMapPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.onLocationChanged,
    required this.onExpand,
  });

  final double latitude;
  final double longitude;
  final void Function(double lat, double lng) onLocationChanged;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(latitude, longitude);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 170,
        width: double.infinity,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: 16,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                ),
                onPositionChanged: (pos, hasGesture) {
                  if (!hasGesture) return;
                  final c = pos.center;
                  onLocationChanged(c.latitude, c.longitude);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.vegham_business_app',
                ),
              ],
            ),
            const IgnorePointer(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 30),
                  child: Icon(
                    Icons.location_pin,
                    color: AppColors.forest,
                    size: 38,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: onExpand,
                icon: const Icon(Icons.open_in_full, size: 16),
                label: const Text('Pick on Map'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen map picker with a centered draggable drop pin and GPS focus.
class FullScreenMapPickerPage extends StatefulWidget {
  const FullScreenMapPickerPage({
    super.key,
    this.initialLatitude = 11.1450,
    this.initialLongitude = 75.9640,
  });

  final double initialLatitude;
  final double initialLongitude;

  @override
  State<FullScreenMapPickerPage> createState() =>
      _FullScreenMapPickerPageState();
}

class _FullScreenMapPickerPageState extends State<FullScreenMapPickerPage> {
  final _mapController = MapController();
  late final ValueNotifier<LatLng> _center;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _center = ValueNotifier(
      LatLng(widget.initialLatitude, widget.initialLongitude),
    );
  }

  @override
  void dispose() {
    _center.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _focusCurrentLocation() async {
    _locating = true;
    (context as Element).markNeedsBuild();
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final target = LatLng(pos.latitude, pos.longitude);
      _center.value = target;
      _mapController.move(target, 17);
    } finally {
      if (mounted) {
        _locating = false;
        (context as Element).markNeedsBuild();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pick Shop Location')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center.value,
              initialZoom: 16,
              onPositionChanged: (pos, _) {
                final c = pos.center;
                if (c != null) _center.value = c;
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.vegham_business_app',
              ),
            ],
          ),
          const IgnorePointer(
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 36),
                child: Icon(
                  Icons.location_pin,
                  size: 46,
                  color: AppColors.forest,
                ),
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 110,
            child: FloatingActionButton(
              heroTag: 'focus_gps',
              backgroundColor: AppColors.forest,
              foregroundColor: AppColors.primary,
              onPressed: _locating ? null : _focusCurrentLocation,
              child: _locating
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : const Icon(Icons.my_location),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: SafeArea(
              child: ValueListenableBuilder<LatLng>(
                valueListenable: _center,
                builder: (context, latLng, _) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Text(
                            'Pin: ${latLng.latitude.toStringAsFixed(5)}, '
                            '${latLng.longitude.toStringAsFixed(5)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(latLng),
                        child: const Text('Confirm Location'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
