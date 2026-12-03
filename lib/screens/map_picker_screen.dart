import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../l10n.dart';
import '../theme.dart';

/// Xaritada uy joyini tanlash. Tanlangan nuqtani qaytaradi.
class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key, this.initial});
  final LatLng? initial;
  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  static const _nukus = LatLng(42.4600, 59.6100);
  LatLng? _point;

  @override
  void initState() {
    super.initState();
    _point = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('pick_location'))),
      body: Stack(children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: widget.initial ?? _nukus,
            initialZoom: widget.initial == null ? 12 : 16,
            onTap: (_, p) => setState(() => _point = p),
          ),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'uz.uyjay.app'),
            if (_point != null)
              MarkerLayer(markers: [
                Marker(point: _point!, width: 44, height: 44, child: const Icon(Icons.location_on, color: Brand.red, size: 44)),
              ]),
          ],
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Material(
            elevation: 2,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(context.tr('pick_location_hint'), textAlign: TextAlign.center),
            ),
          ),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _point == null ? null : () => Navigator.pop(context, _point),
            child: Text(context.tr('confirm')),
          ),
        ),
      ),
    );
  }
}
