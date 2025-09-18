import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../models/trip.dart';
import '../models/trip_point.dart';
import '../data/trip_repository.dart';

class TripService {
  final TripRepository _repository = TripRepository();
  StreamSubscription<Position>? _positionSubscription;
  Trip? _currentTrip;
  final List<TripPoint> _currentTripPoints = [];

  // Stream per notificare cambiamenti
  final StreamController<Trip?> _tripController =
      StreamController<Trip?>.broadcast();
  final StreamController<List<TripPoint>> _pointsController =
      StreamController<List<TripPoint>>.broadcast();

  Stream<Trip?> get currentTripStream => _tripController.stream;
  Stream<List<TripPoint>> get tripPointsStream => _pointsController.stream;

  Trip? get currentTrip => _currentTrip;
  List<TripPoint> get currentTripPoints =>
      List.unmodifiable(_currentTripPoints);

  // Avvia un nuovo viaggio
  Future<Trip> startTrip({
    required String title,
    required String destination,
    required TripType type,
  }) async {
    // Ferma eventuali viaggi attivi
    await stopCurrentTrip();

    // Crea nuovo viaggio
    final trip = Trip(
      title: title,
      destination: destination,
      startDate: DateTime.now(),
      type: type,
      isActive: true,
    );

    // Salva nel database
    final tripId = await _repository.insertTrip(trip);
    _currentTrip = trip.copyWith(id: tripId);

    // Avvia tracking GPS
    await _startLocationTracking();

    _tripController.add(_currentTrip);
    return _currentTrip!;
  }

  // Ferma il viaggio corrente
  Future<void> stopCurrentTrip() async {
    if (_currentTrip != null) {
      // Ferma tracking GPS
      await _stopLocationTracking();

      // Aggiorna viaggio nel database
      final updatedTrip = _currentTrip!.copyWith(
        endDate: DateTime.now(),
        isActive: false,
        totalDistance: _calculateTotalDistance(),
        totalDuration: _calculateTotalDuration(),
      );

      await _repository.updateTrip(updatedTrip);
      _currentTrip = null;
      _currentTripPoints.clear();

      _tripController.add(null);
      _pointsController.add([]);
    }
  }

  // Avvia tracking GPS
  Future<void> _startLocationTracking() async {
    _positionSubscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10, // Aggiorna ogni 10 metri
          ),
        ).listen((Position position) {
          _addTripPoint(position);
        });
  }

  // Ferma tracking GPS
  Future<void> _stopLocationTracking() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  // Aggiunge un punto al viaggio corrente
  void _addTripPoint(Position position) {
    if (_currentTrip != null) {
      final tripPoint = TripPoint(
        tripId: _currentTrip!.id!,
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
      );

      _currentTripPoints.add(tripPoint);
      _repository.insertTripPoint(tripPoint);
      _pointsController.add(List.unmodifiable(_currentTripPoints));
    }
  }

  // Calcola distanza totale
  double _calculateTotalDistance() {
    if (_currentTripPoints.length < 2) return 0.0;

    double totalDistance = 0.0;
    for (int i = 1; i < _currentTripPoints.length; i++) {
      totalDistance += Geolocator.distanceBetween(
        _currentTripPoints[i - 1].latitude,
        _currentTripPoints[i - 1].longitude,
        _currentTripPoints[i].latitude,
        _currentTripPoints[i].longitude,
      );
    }
    return totalDistance;
  }

  // Calcola durata totale in secondi
  int _calculateTotalDuration() {
    if (_currentTrip == null) return 0;

    final endTime = _currentTrip!.endDate ?? DateTime.now();
    return endTime.difference(_currentTrip!.startDate).inSeconds;
  }

  // Carica viaggio attivo dal database
  Future<void> loadActiveTrip() async {
    final activeTrips = await _repository.getActiveTrips();
    if (activeTrips.isNotEmpty) {
      _currentTrip = activeTrips.first;
      final points = await _repository.getTripPoints(_currentTrip!.id!);
      _currentTripPoints.addAll(points);

      _tripController.add(_currentTrip);
      _pointsController.add(List.unmodifiable(_currentTripPoints));

      // Riavvia tracking se il viaggio è ancora attivo
      if (_currentTrip!.isActive) {
        await _startLocationTracking();
      }
    }
  }

  // Pausa/Riprendi viaggio
  Future<void> pauseTrip() async {
    if (_currentTrip != null && _currentTrip!.isActive) {
      await _stopLocationTracking();
      final pausedTrip = _currentTrip!.copyWith(isActive: false);
      await _repository.updateTrip(pausedTrip);
      _currentTrip = pausedTrip;
      _tripController.add(_currentTrip);
    }
  }

  Future<void> resumeTrip() async {
    if (_currentTrip != null && !_currentTrip!.isActive) {
      final resumedTrip = _currentTrip!.copyWith(isActive: true);
      await _repository.updateTrip(resumedTrip);
      _currentTrip = resumedTrip;
      await _startLocationTracking();
      _tripController.add(_currentTrip);
    }
  }

  // Cleanup
  void dispose() {
    _stopLocationTracking();
    _tripController.close();
    _pointsController.close();
  }
}
