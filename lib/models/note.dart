import 'package:json_annotation/json_annotation.dart';

part 'note.g.dart';

@JsonSerializable()
class Note {
  final int? id;
  final int tripId;
  final int? tripPointId;
  final String text;
  final DateTime timestamp;

  Note({
    this.id,
    required this.tripId,
    this.tripPointId,
    required this.text,
    required this.timestamp,
  });

  factory Note.fromJson(Map<String, dynamic> json) => _$NoteFromJson(json);
  Map<String, dynamic> toJson() => _$NoteToJson(this);
}
