import 'package:json_annotation/json_annotation.dart';

part 'trip_point.g.dart';

@JsonSerializable()
class TripPoint {
  final int? id;
  final int tripId;
  final double latitude;
  final double longitude;
  final DateTime timestamp;

  TripPoint({
    this.id,
    required this.tripId,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
  });

  factory TripPoint.fromJson(Map<String, dynamic> json) =>
      _$TripPointFromJson(json);
  Map<String, dynamic> toJson() => _$TripPointToJson(this);
}
