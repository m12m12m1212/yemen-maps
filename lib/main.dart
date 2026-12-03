import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

void main() {
  runApp(const YemenMapsApp());
}

enum MapLayerType { topo, satellite, streets }

class YemenMapsApp extends StatelessWidget {
  const YemenMapsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'خرائط اليمن',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF101418),
      ),
      home: const MapHomeScreen(),
    );
  }
}

class MapHomeScreen extends StatefulWidget {
  const MapHomeScreen({super.key});

  @override
  State<MapHomeScreen> createState() => _MapHomeScreenState();
}

class _MapHomeScreenState extends State<MapHomeScreen> {
  final MapController _mapController = MapController();
  MapLayerType _currentLayer = MapLayerType.topo;

  LatLng _currentCenter = const LatLng(15.4542, 45.3279);
  double _altitude = 0.0;
  double _speedKmh = 0.0;
  String _statusText = 'جاري تحديد الموقع...';
  StreamSubscription<Position>? _positionSub;

  @override
  void initState() {
    super.initState();
    _initLocationTracking();
  }

  Future<void> _initLocationTracking() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _statusText = 'GPS متوقف - فعّل الموقع');
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _statusText = 'تم رفض إذن الموقع');
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => _statusText = 'إذن الموقع مرفوض نهائياً من الإعدادات');
      return;
    }

    const settings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 2,
    );

    _positionSub = Geolocator.getPositionStream(locationSettings: settings)
        .listen((Position pos) {
      setState(() {
        _currentCenter = LatLng(pos.latitude, pos.longitude);
        _altitude = pos.altitude;
        _speedKmh = (pos.speed * 3.6).clamp(0, 999);
        _statusText =
            '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
      });
    });
  }

  String _getTileUrl() {
    switch (_currentLayer) {
      case MapLayerType.topo:
        return 'https://tile.opentopomap.org/{z}/{x}/{y}.png';
      case MapLayerType.satellite:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
      case MapLayerType.streets:
        return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    }
  }

  String _layerLabel(MapLayerType type) {
    switch (type) {
      case MapLayerType.topo:
        return 'تضاريس';
      case MapLayerType.satellite:
        return 'قمر صناعي';
      case MapLayerType.streets:
        return 'شوارع';
    }
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentCenter,
              initialZoom: 7.0,
            ),
            children: [
              TileLayer(
                urlTemplate: _getTileUrl(),
                userAgentPackageName: 'com.yemen.maps',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _currentCenter,
                    width: 36,
                    height: 36,
                    child: const Icon(
                      Icons.my_location,
                      color: Colors.amber,
                      size: 30,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _statusText,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'الارتفاع: ${_altitude.toStringAsFixed(0)}m | ${_speedKmh.toStringAsFixed(0)}km/h',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'layer_btn',
            onPressed: () {
              setState(() {
                final nextIndex =
                    (_currentLayer.index + 1) % MapLayerType.values.length;
                _currentLayer = MapLayerType.values[nextIndex];
              });
            },
            tooltip: 'تغيير الطبقة',
            child: const Icon(Icons.layers),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              _layerLabel(_currentLayer),
              style: const TextStyle(fontSize: 11),
            ),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'gps_btn',
            onPressed: () {
              _mapController.move(_currentCenter, 13.0);
            },
            child: const Icon(Icons.gps_fixed),
          ),
        ],
      ),
    );
  }
}
