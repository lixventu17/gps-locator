import 'package:json_annotation/json_annotation.dart';

part 'trip.g.dart';

@JsonSerializable()
class Trip {
  final int? id;
  final String title;
  final String destination;
  final DateTime startDate;
  final DateTime? endDate;
  final TripType type;
  final double? totalDistance;
  final int? totalDuration; // in secondi
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Trip({
    this.id,
    required this.title,
    required this.destination,
    required this.startDate,
    this.endDate,
    required this.type,
    this.totalDistance,
    this.totalDuration,
    this.isActive = false,
    DateTime? createdAt,
    this.updatedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Trip.fromJson(Map<String, dynamic> json) => _$TripFromJson(json);
  Map<String, dynamic> toJson() => _$TripToJson(this);

  Trip copyWith({
    int? id,
    String? title,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    TripType? type,
    double? totalDistance,
    int? totalDuration,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Trip(
      id: id ?? this.id,
      title: title ?? this.title,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      type: type ?? this.type,
      totalDistance: totalDistance ?? this.totalDistance,
      totalDuration: totalDuration ?? this.totalDuration,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

enum TripType {
  @JsonValue('local')
  local, // Viaggio locale
  @JsonValue('day_trip')
  dayTrip, // Gita di un giorno
  @JsonValue('multi_day')
  multiDay, // Viaggio di più giorni
}

extension TripTypeExtension on TripType {
  String get displayName {
    switch (this) {
      case TripType.local:
        return 'Viaggio Locale';
      case TripType.dayTrip:
        return 'Gita di un Giorno';
      case TripType.multiDay:
        return 'Viaggio Multi-Giorno';
    }
  }
}
