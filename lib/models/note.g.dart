// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'note.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Note _$NoteFromJson(Map<String, dynamic> json) => Note(
  id: (json['id'] as num?)?.toInt(),
  tripId: (json['tripId'] as num).toInt(),
  tripPointId: (json['tripPointId'] as num?)?.toInt(),
  text: json['text'] as String,
  timestamp: DateTime.parse(json['timestamp'] as String),
);

Map<String, dynamic> _$NoteToJson(Note instance) => <String, dynamic>{
  'id': instance.id,
  'tripId': instance.tripId,
  'tripPointId': instance.tripPointId,
  'text': instance.text,
  'timestamp': instance.timestamp.toIso8601String(),
};
