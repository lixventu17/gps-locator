import '../models/trip.dart';
import '../models/trip_point.dart';
import '../models/photo.dart';
import '../models/note.dart';
import 'database_helper.dart';

class TripRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // CRUD per Trip
  Future<int> insertTrip(Trip trip) async {
    final db = await _dbHelper.database;
    return await db.insert('trips', trip.toJson());
  }

  Future<List<Trip>> getAllTrips() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'trips',
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Trip.fromJson(maps[i]));
  }

  Future<Trip?> getTripById(int id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'trips',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Trip.fromJson(maps.first);
    }
    return null;
  }

  Future<int> updateTrip(Trip trip) async {
    final db = await _dbHelper.database;
    return await db.update(
      'trips',
      trip.toJson(),
      where: 'id = ?',
      whereArgs: [trip.id],
    );
  }

  Future<int> deleteTrip(int id) async {
    final db = await _dbHelper.database;
    return await db.delete('trips', where: 'id = ?', whereArgs: [id]);
  }

  // CRUD per TripPoint
  Future<int> insertTripPoint(TripPoint point) async {
    final db = await _dbHelper.database;
    return await db.insert('trip_points', point.toJson());
  }

  Future<List<TripPoint>> getTripPoints(int tripId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'trip_points',
      where: 'tripId = ?',
      whereArgs: [tripId],
      orderBy: 'timestamp ASC',
    );
    return List.generate(maps.length, (i) => TripPoint.fromJson(maps[i]));
  }

  // CRUD per Photo
  Future<int> insertPhoto(Photo photo) async {
    final db = await _dbHelper.database;
    return await db.insert('photos', photo.toJson());
  }

  Future<List<Photo>> getTripPhotos(int tripId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'photos',
      where: 'tripId = ?',
      whereArgs: [tripId],
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) => Photo.fromJson(maps[i]));
  }

  // CRUD per Note
  Future<int> insertNote(Note note) async {
    final db = await _dbHelper.database;
    return await db.insert('notes', note.toJson());
  }

  Future<List<Note>> getTripNotes(int tripId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'notes',
      where: 'tripId = ?',
      whereArgs: [tripId],
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) => Note.fromJson(maps[i]));
  }

  // Metodi di utilità
  Future<List<Trip>> getActiveTrips() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'trips',
      where: 'isActive = ?',
      whereArgs: [1],
    );
    return List.generate(maps.length, (i) => Trip.fromJson(maps[i]));
  }

  Future<List<Trip>> getTripsByType(TripType type) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'trips',
      where: 'type = ?',
      whereArgs: [type.toString().split('.').last],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Trip.fromJson(maps[i]));
  }
}
