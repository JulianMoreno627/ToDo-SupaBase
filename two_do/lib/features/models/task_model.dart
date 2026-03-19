// lib/features/models/task_model.dart

class TaskModel {
  final String id;
  final String title;
  final String? description;
  final String? timeLabel;
  final String? category;
  final bool isCompleted;
  final DateTime? scheduledDate;
  final DateTime createdAt;
  final String? fileUrl; // ✅ URL del archivo subido a Supabase Storage

  const TaskModel({
    required this.id,
    required this.title,
    this.description,
    this.timeLabel,
    this.category,
    required this.isCompleted,
    this.scheduledDate,
    required this.createdAt,
    this.fileUrl,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id:            json['id'] as String,
      title:         json['title'] as String,
      description:   json['description'] as String?,
      timeLabel:     json['time_label'] as String?,
      category:      json['category'] as String?,
      isCompleted:   json['is_completed'] as bool? ?? false,
      scheduledDate: json['scheduled_date'] != null
          ? DateTime.parse(json['scheduled_date'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      fileUrl:   json['file_url'] as String?,
    );
  }

  TaskModel copyWith({
    String?   id,
    String?   title,
    String?   description,
    String?   timeLabel,
    String?   category,
    bool?     isCompleted,
    DateTime? scheduledDate,
    DateTime? createdAt,
    String?   fileUrl,
  }) {
    return TaskModel(
      id:            id            ?? this.id,
      title:         title         ?? this.title,
      description:   description   ?? this.description,
      timeLabel:     timeLabel     ?? this.timeLabel,
      category:      category      ?? this.category,
      isCompleted:   isCompleted   ?? this.isCompleted,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      createdAt:     createdAt     ?? this.createdAt,
      fileUrl:       fileUrl       ?? this.fileUrl,
    );
  }
}