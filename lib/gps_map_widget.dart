import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:latlong2/latlong.dart' as latlng2;
import 'package:geolocator/geolocator.dart';
import 'path_models.dart';
import '../models/trip_point.dart';
import '../services/trip_service.dart';

class GPSMapWidget extends StatefulWidget {
  final Position? currentPosition;
  final List<PathPoint> pathPoints;
  final bool isTracking;
  final bool useGoogleMaps; // true = Google Maps, false = CartoDB
  final TripService? tripService; // Servizio per i dati reali

  const GPSMapWidget({
    super.key,
    this.currentPosition,
    required this.pathPoints,
    required this.isTracking,
    this.useGoogleMaps = true, // di default Google Maps
    this.tripService,
  });

  @override
  State<GPSMapWidget> createState() => _GPSMapWidgetState();
}

class _GPSMapWidgetState extends State<GPSMapWidget> {
  gmaps.GoogleMapController? _googleMapController;
  final fmap.MapController _mapController = fmap.MapController();
  final List<fmap.Marker> _markers = [];
  final List<fmap.Polyline> _polylines = [];

  // Dati reali dal database
  List<TripPoint> _realTripPoints = [];
  StreamSubscription<List<TripPoint>>? _tripPointsSubscription;

  // Stili di mappa disponibili
  // NOTA: Per il progetto "Compagno di viaggio" si consiglia di passare a Google Maps
  // per sfruttare Places API, Geofencing e punti di interesse
  // Questo codice CartoDB può essere mantenuto come fallback
  int _currentMapStyle = 0;
  final List<Map<String, String>> _mapStyles = [
    {
      'name': 'CartoDB Voyager',
      'url':
          'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
    },
    {
      'name': 'CartoDB Dark',
      'url': 'https://a.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
    },
  ];

  @override
  void initState() {
    super.initState();
    _initializeRealData();
  }

  void _initializeRealData() {
    if (widget.tripService != null) {
      // Sottoscrivi ai cambiamenti dei punti del viaggio
      _tripPointsSubscription = widget.tripService!.tripPointsStream.listen((
        points,
      ) {
        setState(() {
          _realTripPoints = points;
        });
        _updateMap();
      });

      // Carica dati iniziali
      _realTripPoints = widget.tripService!.currentTripPoints;
    }
  }

  @override
  void dispose() {
    _tripPointsSubscription?.cancel();
    super.dispose();
  }

  // Usa i dati reali se disponibili, altrimenti i dati mock
  List<TripPoint> get _effectiveTripPoints {
    return _realTripPoints.isNotEmpty
        ? _realTripPoints
        : widget.pathPoints
              .map(
                (p) => TripPoint(
                  tripId: 0,
                  latitude: p.position.latitude,
                  longitude: p.position.longitude,
                  timestamp: DateTime.now(),
                ),
              )
              .toList();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.useGoogleMaps) {
      // GOOGLE MAPS
      return Stack(
        children: [
          gmaps.GoogleMap(
            initialCameraPosition: gmaps.CameraPosition(
              target: widget.currentPosition != null
                  ? gmaps.LatLng(
                      widget.currentPosition!.latitude,
                      widget.currentPosition!.longitude,
                    )
                  : const gmaps.LatLng(41.9028, 12.4964),
              zoom: 15.0,
            ),
            markers: _buildGoogleMarkers(),
            polylines: _buildGooglePolylines(),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            onMapCreated: (controller) {
              _googleMapController = controller;
            },
          ),
          // Pulsanti UI come prima...
          Positioned(
            right: 16,
            top: 16,
            child: FloatingActionButton.small(
              heroTag: "change_style",
              onPressed: _changeMapStyle,
              child: Icon(
                _currentMapStyle == 0 ? Icons.wb_sunny : Icons.nightlight_round,
              ),
            ),
          ),
          if (widget.currentPosition != null)
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.small(
                heroTag: "center_location",
                onPressed: _animateToCurrentPositionGoogle,
                child: const Icon(Icons.my_location),
              ),
            ),
        ],
      );
    } else {
      // CARTODB (fallback)
      return Stack(
        children: [
          fmap.FlutterMap(
            mapController: _mapController,
            options: fmap.MapOptions(
              initialCenter: widget.currentPosition != null
                  ? latlng2.LatLng(
                      widget.currentPosition!.latitude,
                      widget.currentPosition!.longitude,
                    )
                  : latlng2.LatLng(41.9028, 12.4964), // Roma di default
              initialZoom: 15.0,
              onMapReady: () {
                _updateMap();
              },
            ),
            children: [
              fmap.TileLayer(
                urlTemplate: _mapStyles[_currentMapStyle]['url'],
                userAgentPackageName: 'it.gps_locator_app',
                retinaMode: true,
              ),
              fmap.MarkerLayer(markers: _markers),
              fmap.PolylineLayer(polylines: _polylines),
            ],
          ),
          if (widget.currentPosition != null)
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.small(
                heroTag: "center_location",
                onPressed: _animateToCurrentPosition,
                child: const Icon(Icons.my_location),
              ),
            ),
          Positioned(
            right: 16,
            top: 16,
            child: FloatingActionButton.small(
              heroTag: "change_style",
              onPressed: _changeMapStyle,
              child: Icon(
                _currentMapStyle == 0 ? Icons.wb_sunny : Icons.nightlight_round,
              ),
            ),
          ),
        ],
      );
    }
  }

  @override
  void didUpdateWidget(GPSMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentPosition != widget.currentPosition ||
        oldWidget.pathPoints.length != widget.pathPoints.length) {
      _updateMap();
    }
  }

  void _updateMap() {
    _updateMarkers();
    _updatePolylines();
    _animateToCurrentPosition();
  }

  void _updateMarkers() {
    _markers.clear();

    // Marker posizione corrente
    if (widget.currentPosition != null) {
      _markers.add(
        fmap.Marker(
          point: latlng2.LatLng(
            widget.currentPosition!.latitude,
            widget.currentPosition!.longitude,
          ),
          width: 40,
          height: 40,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(Icons.my_location, color: Colors.white, size: 20),
          ),
        ),
      );
    }

    // Marker punto di partenza
    if (_effectiveTripPoints.isNotEmpty) {
      final startPoint = _effectiveTripPoints.first;
      _markers.add(
        fmap.Marker(
          point: latlng2.LatLng(startPoint.latitude, startPoint.longitude),
          width: 40,
          height: 40,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(Icons.trip_origin, color: Colors.white, size: 20),
          ),
        ),
      );
    }
  }

  void _updatePolylines() {
    _polylines.clear();

    if (_effectiveTripPoints.length > 1) {
      final points = _effectiveTripPoints
          .map((point) => latlng2.LatLng(point.latitude, point.longitude))
          .toList();

      _polylines.add(
        fmap.Polyline(points: points, color: Colors.blue, strokeWidth: 4),
      );
    }
  }

  void _animateToCurrentPosition() {
    if (widget.currentPosition != null && widget.isTracking) {
      _mapController.move(
        latlng2.LatLng(
          widget.currentPosition!.latitude,
          widget.currentPosition!.longitude,
        ),
        15.0,
      );
    }
  }

  void _changeMapStyle() {
    setState(() {
      _currentMapStyle = (_currentMapStyle + 1) % _mapStyles.length;
    });
  }

  Set<gmaps.Marker> _buildGoogleMarkers() {
    final Set<gmaps.Marker> markers = {};
    if (widget.currentPosition != null) {
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('current'),
          position: gmaps.LatLng(
            widget.currentPosition!.latitude,
            widget.currentPosition!.longitude,
          ),
          icon: gmaps.BitmapDescriptor.defaultMarkerWithHue(
            gmaps.BitmapDescriptor.hueAzure,
          ),
        ),
      );
    }
    if (_effectiveTripPoints.isNotEmpty) {
      final start = _effectiveTripPoints.first;
      markers.add(
        gmaps.Marker(
          markerId: const gmaps.MarkerId('start'),
          position: gmaps.LatLng(start.latitude, start.longitude),
          icon: gmaps.BitmapDescriptor.defaultMarkerWithHue(
            gmaps.BitmapDescriptor.hueGreen,
          ),
        ),
      );
    }
    return markers;
  }

  Set<gmaps.Polyline> _buildGooglePolylines() {
    if (_effectiveTripPoints.length > 1) {
      return {
        gmaps.Polyline(
          polylineId: const gmaps.PolylineId('path'),
          color: Colors.blue,
          width: 4,
          points: _effectiveTripPoints
              .map((p) => gmaps.LatLng(p.latitude, p.longitude))
              .toList(),
        ),
      };
    }
    return {};
  }

  void _animateToCurrentPositionGoogle() {
    if (widget.currentPosition != null && _googleMapController != null) {
      _googleMapController!.animateCamera(
        gmaps.CameraUpdate.newLatLng(
          gmaps.LatLng(
            widget.currentPosition!.latitude,
            widget.currentPosition!.longitude,
          ),
        ),
      );
    }
  }
}
