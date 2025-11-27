import 'dart:io';
import 'package:intl/intl.dart';

class Document {
  final int? id;
  final String title;
  final String path;
  final String? thumbnailPath;
  final DateTime createdAt;
  final String? tags;

  Document({
    this.id,
    required this.title,
    required this.path,
    this.thumbnailPath,
    required this.createdAt,
    this.tags,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Document && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Document{id: $id, title: $title, path: $path}';

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'path': path,
    'thumbnailPath': thumbnailPath,
    'createdAt': createdAt.toIso8601String(),
    'tags': tags,
  };

  Document copyWith({
    int? id,
    String? title,
    String? path,
    String? thumbnailPath,
    DateTime? createdAt,
    String? tags,
  }) => Document(
    id: id ?? this.id,
    title: title ?? this.title,
    path: path ?? this.path,
    thumbnailPath: thumbnailPath ?? this.thumbnailPath,
    createdAt: createdAt ?? this.createdAt,
    tags: tags ?? this.tags,
  );

  Map<String, dynamic> toJson() => toMap();

  factory Document.fromJson(Map<String, dynamic> json) => Document(
    title: json['title'],
    path: json['path'],
    thumbnailPath: json['thumbnailPath'],
    createdAt: DateTime.parse(json['createdAt']),
    tags: json['tags'],
  );

  // File operations
  bool get exists => File(path).existsSync();
  File get file => File(path);
  File? get thumbnailFile => thumbnailPath != null ? File(thumbnailPath!) : null;
  
  // Helpers
  String get formattedDate => DateFormat('MMM dd, yyyy').format(createdAt);
  bool get hasValidPath => path.isNotEmpty && exists;
}