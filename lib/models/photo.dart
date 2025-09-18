import 'package:json_annotation/json_annotation.dart';

part 'photo.g.dart';

@JsonSerializable()
class Photo {
  final int? id;
  final int tripId;
  final int? tripPointId;
  final String filePath;
  final DateTime timestamp;

  Photo({
    this.id,
    required this.tripId,
    this.tripPointId,
    required this.filePath,
    required this.timestamp,
  });

  factory Photo.fromJson(Map<String, dynamic> json) => _$PhotoFromJson(json);
  Map<String, dynamic> toJson() => _$PhotoToJson(this);
}
