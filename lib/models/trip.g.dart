// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trip.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Trip _$TripFromJson(Map<String, dynamic> json) => Trip(
  id: (json['id'] as num?)?.toInt(),
  title: json['title'] as String,
  destination: json['destination'] as String,
  startDate: DateTime.parse(json['startDate'] as String),
  endDate: json['endDate'] == null
      ? null
      : DateTime.parse(json['endDate'] as String),
  type: $enumDecode(_$TripTypeEnumMap, json['type']),
  totalDistance: (json['totalDistance'] as num?)?.toDouble(),
  totalDuration: (json['totalDuration'] as num?)?.toInt(),
  isActive: json['isActive'] as bool? ?? false,
  createdAt: json['createdAt'] == null
      ? null
      : DateTime.parse(json['createdAt'] as String),
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$TripToJson(Trip instance) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'destination': instance.destination,
  'startDate': instance.startDate.toIso8601String(),
  'endDate': instance.endDate?.toIso8601String(),
  'type': _$TripTypeEnumMap[instance.type]!,
  'totalDistance': instance.totalDistance,
  'totalDuration': instance.totalDuration,
  'isActive': instance.isActive,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt?.toIso8601String(),
};

const _$TripTypeEnumMap = {
  TripType.local: 'local',
  TripType.dayTrip: 'day_trip',
  TripType.multiDay: 'multi_day',
};
