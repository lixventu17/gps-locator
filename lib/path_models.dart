import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class PathPoint {
  final Position position;
  final DateTime timestamp;
  final double? distanceFromPrevious;

  PathPoint({
    required this.position,
    required this.timestamp,
    this.distanceFromPrevious,
  });

  Map<String, dynamic> toJson() {
    return {
      'latitude': position.latitude,
      'longitude': position.longitude,
      'altitude': position.altitude,
      'accuracy': position.accuracy,
      'speed': position.speed,
      'heading': position.heading,
      'timestamp': timestamp.toIso8601String(),
      'distanceFromPrevious': distanceFromPrevious,
    };
  }

  factory PathPoint.fromJson(Map<String, dynamic> json) {
    return PathPoint(
      position: Position(
        latitude: json['latitude'],
        longitude: json['longitude'],
        altitude: json['altitude'],
        accuracy: json['accuracy'],
        speed: json['speed'],
        heading: json['heading'],
        timestamp: DateTime.parse(json['timestamp']),
        speedAccuracy: json['speedAccuracy'] ?? 0.0,
        headingAccuracy: json['headingAccuracy'] ?? 0.0,
        altitudeAccuracy: json['altitudeAccuracy'] ?? 0.0,
      ),
      timestamp: DateTime.parse(json['timestamp']),
      distanceFromPrevious: json['distanceFromPrevious'],
    );
  }
}

class PathHistory {
  final List<PathPoint> points = [];
  final DateTime startTime;
  final String pathId;

  PathHistory({required this.startTime})
    : pathId = startTime.millisecondsSinceEpoch.toString();

  void addPoint(Position position, double? distance) {
    points.add(
      PathPoint(
        position: position,
        timestamp: DateTime.now(),
        distanceFromPrevious: distance,
      ),
    );
  }

  double get totalDistance {
    return points.fold(
      0.0,
      (sum, point) => sum + (point.distanceFromPrevious ?? 0.0),
    );
  }

  Duration get duration {
    if (points.isEmpty) return Duration.zero;
    return points.last.timestamp.difference(startTime);
  }

  double get averageSpeed {
    if (duration.inSeconds == 0) return 0.0;
    return (totalDistance / duration.inSeconds) * 3.6; // km/h
  }

  Map<String, dynamic> toJson() {
    return {
      'pathId': pathId,
      'startTime': startTime.toIso8601String(),
      'points': points.map((point) => point.toJson()).toList(),
    };
  }

  factory PathHistory.fromJson(Map<String, dynamic> json) {
    final path = PathHistory(startTime: DateTime.parse(json['startTime']));
    for (final pointJson in json['points']) {
      path.points.add(PathPoint.fromJson(pointJson));
    }
    return path;
  }
}

class PathStorage {
  static const String _key = 'saved_paths';

  static Future<void> savePath(PathHistory path) async {
    final prefs = await SharedPreferences.getInstance();
    final paths = prefs.getStringList(_key) ?? [];
    paths.add(jsonEncode(path.toJson()));
    await prefs.setStringList(_key, paths);
  }

  static Future<List<PathHistory>> loadPaths() async {
    final prefs = await SharedPreferences.getInstance();
    final pathsJson = prefs.getStringList(_key) ?? [];
    return pathsJson
        .map((json) => PathHistory.fromJson(jsonDecode(json)))
        .toList();
  }

  static Future<void> deletePath(String pathId) async {
    final prefs = await SharedPreferences.getInstance();
    final paths = prefs.getStringList(_key) ?? [];
    paths.removeWhere((json) {
      final path = jsonDecode(json);
      return path['pathId'] == pathId;
    });
    await prefs.setStringList(_key, paths);
  }
}
