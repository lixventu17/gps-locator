import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'path_models.dart';
import 'gps_map_widget.dart';
import 'services/trip_service.dart';
import 'models/trip.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GPS Locator App',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const GPSLocatorPage(),
    );
  }
}

class GPSLocatorPage extends StatefulWidget {
  const GPSLocatorPage({super.key});

  @override
  State<GPSLocatorPage> createState() => _GPSLocatorPageState();
}

class _GPSLocatorPageState extends State<GPSLocatorPage> {
  bool _isLocating = false;
  Position? _currentPosition;
  String _statusMessage =
      'Premi il pulsante per iniziare la localizzazione GPS';
  bool _showLocationSettingsButton = false;
  bool _showMap =
      true; // Toggle tra mappa e dati - RIABILITATO CON OPENSTREETMAP

  // Dati aggiuntivi sulla posizione
  double? _distanceTraveled = 0.0;
  int _updateCount = 0;
  DateTime? _lastUpdateTime;

  // Gestione percorso
  PathHistory? _currentPath;
  final List<PathPoint> _pathPoints = [];

  // TripService per gestione viaggi
  final TripService _tripService = TripService();
  Trip? _currentTrip;
  StreamSubscription<Position>? _positionSubscription;

  @override
  void initState() {
    super.initState();
    _loadActiveTrip();
    _startPositionUpdates();
    _listenToTripChanges();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _tripService.dispose();
    super.dispose();
  }

  Future<void> _loadActiveTrip() async {
    await _tripService.loadActiveTrip();
    _currentTrip = _tripService.currentTrip;
    if (_currentTrip != null) {
      setState(() {
        _isLocating = _currentTrip!.isActive;
        _statusMessage = _currentTrip!.isActive
            ? 'Viaggio attivo: ${_currentTrip!.title}'
            : 'Viaggio in pausa: ${_currentTrip!.title}';
      });
    }
  }

  void _startPositionUpdates() {
    _positionSubscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10, // Aggiorna ogni 10 metri
          ),
        ).listen((Position position) {
          setState(() {
            _currentPosition = position;
            _updateCount++;
            _lastUpdateTime = DateTime.now();

            // Aggiorna il messaggio di stato se c'è un viaggio attivo
            if (_currentTrip != null && _currentTrip!.isActive) {
              _statusMessage =
                  'Viaggio attivo: ${_currentTrip!.title} - Posizione aggiornata (Update #$_updateCount)';
            }
          });
        });
  }

  void _listenToTripChanges() {
    // Ascolta i cambiamenti del viaggio corrente
    _tripService.currentTripStream.listen((trip) {
      setState(() {
        _currentTrip = trip;
        _isLocating = trip?.isActive ?? false;
        if (trip != null) {
          _statusMessage = trip.isActive
              ? 'Viaggio attivo: ${trip.title} - Tracciamento GPS...'
              : 'Viaggio in pausa: ${trip.title}';
        } else {
          _statusMessage =
              'Premi il pulsante per iniziare la localizzazione GPS';
        }
      });
    });
  }

  Future<bool> _checkAndRequestPermissions() async {
    // Controlla se i servizi di localizzazione sono abilitati
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _statusMessage =
            'I servizi di localizzazione sono disabilitati. Verrai indirizzato alle impostazioni.';
        _showLocationSettingsButton = false;
      });
      await Geolocator.openLocationSettings();
      return false;
    }

    // Controlla i permessi
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _statusMessage = 'Permessi di localizzazione negati';
        });
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _statusMessage =
            'Permessi di localizzazione negati definitivamente. Abilitali nelle impostazioni.';
      });
      return false;
    }

    return true;
  }

  void _toggleLocationTracking() async {
    if (_isLocating) {
      // Ferma il viaggio
      await _stopTrip();
    } else {
      // Inizia un nuovo viaggio
      await _startNewTrip();
    }
  }

  Future<void> _startNewTrip() async {
    setState(() {
      _statusMessage = 'Controllo permessi...';
      _showLocationSettingsButton = false;
    });

    bool hasPermission = await _checkAndRequestPermissions();
    if (!hasPermission) return;

    try {
      // Crea un nuovo viaggio di test
      final trip = await _tripService.startTrip(
        title: 'Viaggio Test ${DateTime.now().hour}:${DateTime.now().minute}',
        destination: 'Destinazione Test',
        type: TripType.local,
      );

      setState(() {
        _currentTrip = trip;
        _isLocating = true;
        _statusMessage = 'Viaggio attivo: ${trip.title} - Tracciamento GPS...';
        _updateCount = 0;
        _distanceTraveled = 0.0;
        _showLocationSettingsButton = false;
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Errore nell\'avvio del viaggio: $e';
      });
    }
  }

  Future<void> _stopTrip() async {
    try {
      await _tripService.stopCurrentTrip();
      setState(() {
        _currentTrip = null;
        _isLocating = false;
        _statusMessage = 'Viaggio terminato';
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Errore nella chiusura del viaggio: $e';
      });
    }
  }

  Widget _buildPathStats() {
    if (_currentPath == null || _currentPath!.points.isEmpty) {
      return Container();
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistiche Percorso',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
            ),
            SizedBox(height: 8),
            _buildDataRow(
              'Distanza totale',
              '${_currentPath!.totalDistance.toStringAsFixed(2)} m',
            ),
            _buildDataRow('Durata', _formatDuration(_currentPath!.duration)),
            _buildDataRow('Punti registrati', '${_currentPath!.points.length}'),
            _buildDataRow(
              'Velocità media',
              '${_currentPath!.averageSpeed.toStringAsFixed(2)} km/h',
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String hours = twoDigits(duration.inHours);
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  Widget _buildLocationData() {
    if (_currentPosition == null) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'Nessun dato di localizzazione disponibile',
            style: TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Column(
      children: [
        Card(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dati GPS',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
                SizedBox(height: 12),
                _buildDataRow(
                  'Latitudine',
                  _currentPosition!.latitude.toStringAsFixed(6),
                ),
                _buildDataRow(
                  'Longitudine',
                  _currentPosition!.longitude.toStringAsFixed(6),
                ),
                _buildDataRow(
                  'Altitudine',
                  '${_currentPosition!.altitude.toStringAsFixed(2)} m',
                ),
                _buildDataRow(
                  'Precisione',
                  '±${_currentPosition!.accuracy.toStringAsFixed(2)} m',
                ),
                _buildDataRow(
                  'Velocità',
                  '${(_currentPosition!.speed * 3.6).toStringAsFixed(2)} km/h',
                ),
                _buildDataRow(
                  'Direzione',
                  '${_currentPosition!.heading.toStringAsFixed(2)}°',
                ),
                _buildDataRow(
                  'Precisione velocità',
                  '±${_currentPosition!.speedAccuracy.toStringAsFixed(2)} m/s',
                ),
                _buildDataRow(
                  'Precisione direzione',
                  '±${_currentPosition!.headingAccuracy.toStringAsFixed(2)}°',
                ),
                _buildDataRow(
                  'Timestamp',
                  _formatTimestamp(_currentPosition!.timestamp),
                ),
                SizedBox(height: 8),
                Divider(),
                SizedBox(height: 8),
                Text(
                  'Statistiche Sessione',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green[700],
                  ),
                ),
                SizedBox(height: 8),
                _buildDataRow('Aggiornamenti ricevuti', '$_updateCount'),
                _buildDataRow(
                  'Distanza percorsa',
                  '${(_distanceTraveled ?? 0).toStringAsFixed(2)} m',
                ),
                if (_lastUpdateTime != null)
                  _buildDataRow(
                    'Ultimo aggiornamento',
                    _formatTimestamp(_lastUpdateTime!),
                  ),
              ],
            ),
          ),
        ),
        if (_currentPath != null && _currentPath!.points.isNotEmpty)
          _buildPathStats(),
      ],
    );
  }

  Widget _buildDataRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              '$label:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(fontFamily: 'monospace'),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    return '${timestamp.day}/${timestamp.month}/${timestamp.year} '
        '${timestamp.hour.toString().padLeft(2, '0')}:'
        '${timestamp.minute.toString().padLeft(2, '0')}:'
        '${timestamp.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'GPS Locator',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_showMap ? Icons.list : Icons.map),
            onPressed: () {
              setState(() {
                _showMap = !_showMap;
              });
            },
            tooltip: _showMap ? 'Mostra dati' : 'Mostra mappa',
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Pulsante principale
            SizedBox(
              width: double.infinity,
              height: 80,
              child: ElevatedButton.icon(
                onPressed: _toggleLocationTracking,
                icon: Icon(
                  _isLocating ? Icons.gps_off : Icons.gps_fixed,
                  size: 30,
                ),
                label: Text(
                  _isLocating ? 'FERMA GPS' : 'AVVIA GPS',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isLocating
                      ? Colors.red[400]
                      : Colors.green[400],
                  foregroundColor: Colors.white,
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            SizedBox(height: 16),

            // Messaggio di stato
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isLocating ? Colors.blue[50] : Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isLocating ? Colors.blue[200]! : Colors.grey[300]!,
                ),
              ),
              child: Row(
                children: [
                  if (_isLocating)
                    Container(
                      width: 20,
                      height: 20,
                      margin: EdgeInsets.only(right: 12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      ),
                    ),
                  Expanded(
                    child: Text(
                      _statusMessage,
                      style: TextStyle(
                        fontSize: 16,
                        color: _isLocating
                            ? Colors.blue[700]
                            : Colors.grey[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (_showLocationSettingsButton)
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: ElevatedButton.icon(
                  icon: Icon(Icons.settings),
                  label: Text('Apri impostazioni posizione'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange[700],
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    await Geolocator.openLocationSettings();
                  },
                ),
              ),

            SizedBox(height: 16),

            // Mappa o Dati
            Expanded(
              child: _showMap
                  ? GPSMapWidget(
                      currentPosition: _currentPosition,
                      pathPoints: _pathPoints,
                      isTracking: _isLocating,
                      tripService: _tripService,
                      useGoogleMaps: false, // Usa CartoDB per il test
                    )
                  : SingleChildScrollView(child: _buildLocationData()),
            ),
          ],
        ),
      ),
    );
  }
}
