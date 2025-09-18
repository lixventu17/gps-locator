// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trip_point.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TripPoint _$TripPointFromJson(Map<String, dynamic> json) => TripPoint(
  id: (json['id'] as num?)?.toInt(),
  tripId: (json['tripId'] as num).toInt(),
  latitude: (json['latitude'] as num).toDouble(),
  longitude: (json['longitude'] as num).toDouble(),
  timestamp: DateTime.parse(json['timestamp'] as String),
);

Map<String, dynamic> _$TripPointToJson(TripPoint instance) => <String, dynamic>{
  'id': instance.id,
  'tripId': instance.tripId,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'timestamp': instance.timestamp.toIso8601String(),
};
