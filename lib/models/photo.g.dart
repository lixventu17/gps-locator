// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'photo.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Photo _$PhotoFromJson(Map<String, dynamic> json) => Photo(
  id: (json['id'] as num?)?.toInt(),
  tripId: (json['tripId'] as num).toInt(),
  tripPointId: (json['tripPointId'] as num?)?.toInt(),
  filePath: json['filePath'] as String,
  timestamp: DateTime.parse(json['timestamp'] as String),
);

Map<String, dynamic> _$PhotoToJson(Photo instance) => <String, dynamic>{
  'id': instance.id,
  'tripId': instance.tripId,
  'tripPointId': instance.tripPointId,
  'filePath': instance.filePath,
  'timestamp': instance.timestamp.toIso8601String(),
};
