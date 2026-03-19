// lib/features/repositories/task_repository.dart

import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:two_do/features/models/task_model.dart';

class TaskRepository {
  final SupabaseClient _client = Supabase.instance.client;
  static const String _table   = 'tasks';
  static const String _bucket  = 'task-files'; // nombre del bucket en Supabase

  // ─── STORAGE: subir archivo ───────────────────────────────────────────────

  /// Sube bytes al bucket de Supabase Storage y devuelve la URL pública.
  /// [bytes]     : contenido del archivo
  /// [fileName]  : nombre original del archivo (ej. "foto.png")
  Future<String> uploadFile(Uint8List bytes, String fileName) async {
    // Ruta única para evitar colisiones
    final path = '${DateTime.now().millisecondsSinceEpoch}_$fileName';

    await _client.storage
        .from(_bucket)
        .uploadBinary(path, bytes, fileOptions: const FileOptions(upsert: true));

    // Devuelve la URL pública del archivo
    final url = _client.storage.from(_bucket).getPublicUrl(path);
    return url;
  }

  // ─── READ ─────────────────────────────────────────────────────────────────

  Future<List<TaskModel>> getTodayTasks() async {
    final today = DateTime.now().toIso8601String().split('T').first;
    final response = await _client
        .from(_table)
        .select()
        .eq('scheduled_date', today)
        .order('created_at', ascending: true);
    return _mapList(response);
  }

  Future<List<TaskModel>> getWeeklyTasks() async {
    final now       = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekEnd   = weekStart.add(const Duration(days: 6));
    final response = await _client
        .from(_table)
        .select()
        .gte('scheduled_date', weekStart.toIso8601String().split('T').first)
        .lte('scheduled_date', weekEnd.toIso8601String().split('T').first)
        .order('created_at', ascending: true);
    return _mapList(response);
  }

  // ─── CREATE ───────────────────────────────────────────────────────────────

  Future<TaskModel> addTask({
    required String title,
    String?   description,
    String?   timeLabel,
    String?   category,
    DateTime? scheduledDate,
    String?   fileUrl, // ✅ URL del archivo ya subido
  }) async {
    final data = {
      'title':          title,
      'description':    description,
      'time_label':     timeLabel,
      'category':       category ?? 'Healthy',
      'is_completed':   false,
      'scheduled_date': (scheduledDate ?? DateTime.now())
          .toIso8601String()
          .split('T')
          .first,
      'file_url':       fileUrl,
    };
    final response =
        await _client.from(_table).insert(data).select().single();
    return TaskModel.fromJson(response);
  }

  // ─── UPDATE ───────────────────────────────────────────────────────────────

  Future<void> toggleTask(String id, bool isCompleted) async {
    await _client
        .from(_table)
        .update({'is_completed': isCompleted})
        .eq('id', id);
  }

  // ─── DELETE ───────────────────────────────────────────────────────────────

  Future<void> deleteTask(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }

  // ─── HELPERS ──────────────────────────────────────────────────────────────

  List<TaskModel> _mapList(List<dynamic> response) {
    return response
        .map((json) => TaskModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}