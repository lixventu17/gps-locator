import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:path/path.dart';
import 'dart:async';

class DatabaseHelper {
  static const _databaseName = 'travel_companion.db';
  static const _databaseVersion = 1;
  static const _dbPassword =
      'CompagnoViaggio2024!'; // Cambia questa password per maggiore sicurezza

  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);
    return await openDatabase(
      path,
      version: _databaseVersion,
      password: _dbPassword,
      onCreate: _onCreate,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE trips (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        destination TEXT NOT NULL,
        startDate TEXT NOT NULL,
        endDate TEXT,
        type TEXT NOT NULL,
        totalDistance REAL,
        totalDuration INTEGER,
        isActive INTEGER NOT NULL,
        createdAt TEXT NOT NULL,
        updatedAt TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE trip_points (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tripId INTEGER NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        timestamp TEXT NOT NULL,
        FOREIGN KEY(tripId) REFERENCES trips(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE photos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tripId INTEGER NOT NULL,
        tripPointId INTEGER,
        filePath TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        FOREIGN KEY(tripId) REFERENCES trips(id) ON DELETE CASCADE,
        FOREIGN KEY(tripPointId) REFERENCES trip_points(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tripId INTEGER NOT NULL,
        tripPointId INTEGER,
        text TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        FOREIGN KEY(tripId) REFERENCES trips(id) ON DELETE CASCADE,
        FOREIGN KEY(tripPointId) REFERENCES trip_points(id) ON DELETE CASCADE
      )
    ''');
  }

  // Esempio di inserimento di un viaggio
  Future<int> insertTrip(Map<String, dynamic> row) async {
    Database db = await instance.database;
    return await db.insert('trips', row);
  }

  // Esempio di query di tutti i viaggi
  Future<List<Map<String, dynamic>>> queryAllTrips() async {
    Database db = await instance.database;
    return await db.query('trips');
  }

  // Altri metodi CRUD possono essere aggiunti qui...
}
