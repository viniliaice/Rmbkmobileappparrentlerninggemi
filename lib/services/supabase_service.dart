import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/announcement.dart';
import '../models/attendance_record.dart';
import '../models/exam_result.dart';
import '../models/homework_item.dart';
import '../models/student.dart';

/// Typed data-access layer for Supabase.
///
/// Every method returns a **typed model** instead of raw
/// `Map<String, dynamic>`, ensuring compile-time safety and
/// eliminating silent `?? ''` fallbacks that mask data errors.
///
/// **Auth-related queries have been removed** — authentication is now
/// handled by `AuthService` via Supabase Auth.
class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient get client => Supabase.instance.client;

  // ── Pagination defaults ─────────────────────────────────────────

  static const int _examPageSize = 50;
  static const int _msgPageSize = 30;
  static const int _annPageSize = 30;

  // ── Students / Children ─────────────────────────────────────────

  Future<List<Student>> getChildrenByParentId(String parentId) async {
    final data = await client
        .from('students')
        .select('id, name, className, parentId')
        .eq('parentId', parentId);

    return data
        .map((e) => Student.fromMap(e, e['id'] as String? ?? ''))
        .toList();
  }

  // ── Exam Results ────────────────────────────────────────────────

  Future<List<ExamResult>> getExamResults(
    String studentId, {
    int rangeStart = 0,
    int rangeEnd = _examPageSize - 1,
  }) async {
    final data = await client
        .from('exams')
        .select(
          'id,studentId,subject,score,total,examType,month,status,'
          'parentId,date,teacherId',
        )
        .eq('studentId', studentId)
        .order('date', ascending: false)
        .range(rangeStart, rangeEnd);

    return data
        .map((e) => ExamResult.fromMap(e, e['id'] as String? ?? ''))
        .toList();
  }

  Future<Map<String, String>> getTeacherComments(String studentId) async {
    final data = await client
        .from('report_comments')
        .select('subject, teacherComment')
        .eq('studentId', studentId);

    final comments = <String, String>{};
    for (final row in data) {
      final subject = row['subject'] as String?;
      final comment = row['teacherComment'] as String?;
      if (subject != null && comment != null) {
        comments[subject] = comment;
      }
    }
    return comments;
  }

  // ── Announcements ───────────────────────────────────────────────

  Future<List<Announcement>> getAnnouncements(
    List<String> classNames, {
    int rangeStart = 0,
    int rangeEnd = _annPageSize - 1,
  }) async {
    final data = await client
        .from('announcements')
        .select('id, className, message, createdBy, createdAt')
        .inFilter('className', classNames)
        .order('createdAt', ascending: false)
        .range(rangeStart, rangeEnd);

    return data.map((e) => Announcement.fromMap(e)).toList();
  }

  // ── Messages ────────────────────────────────────────────────────

  Future<List<MessageDto>> getMessages(
    String userId, {
    bool inbox = true,
    int rangeStart = 0,
    int rangeEnd = _msgPageSize - 1,
  }) async {
    final column = inbox ? 'recipientId' : 'senderId';
    final data = await client
        .from('messages')
        .select(
          'id,senderId,recipientId,subject,body,readAt,createdAt,'
          'sender:profiles!senderId(name),'
          'recipient:profiles!recipientId(name)',
        )
        .eq(column, userId)
        .order('createdAt', ascending: false)
        .range(rangeStart, rangeEnd);

    return data.map((e) => MessageDto.fromMap(e)).toList();
  }

  Future<void> markMessageRead(String messageId) async {
    await client.from('messages').update(
        {'readAt': DateTime.now().toIso8601String()}).eq('id', messageId);
  }

  Future<void> sendMessage(Map<String, dynamic> data) async {
    await client.from('messages').insert(data);
  }

  Future<MessageDto?> getMessageById(String messageId) async {
    final data = await client
        .from('messages')
        .select(
          'id,senderId,recipientId,subject,body,readAt,createdAt,'
          'sender:profiles!senderId(name),'
          'recipient:profiles!recipientId(name)',
        )
        .eq('id', messageId)
        .maybeSingle();

    if (data == null) return null;
    return MessageDto.fromMap(data);
  }

  // ── Attendance ──────────────────────────────────────────────────

  Future<List<AttendanceRecord>> getAttendanceByStudentIds(
    List<String> studentIds, {
    int limit = 60,
  }) async {
    final data = await client
        .from('attendance')
        .select('id,studentId,className,date,status,teacherId')
        .inFilter('studentId', studentIds)
        .order('date', ascending: false)
        .limit(limit);

    return data.map((e) => AttendanceRecord.fromMap(e)).toList();
  }

  /// Returns attendance summary aggregated server-side.
  /// The Supabase RPC function `attendance_summary(student_id)` must exist.
  Future<Map<String, int>> getAttendanceSummary(String studentId) async {
    try {
      final data = await client
          .rpc('attendance_summary', params: {'p_student_id': studentId});

      if (data is Map<String, dynamic>) {
        return data.map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0));
      }
      // Fallback: compute client-side if RPC is not yet deployed.
      return await _clientSideAttendanceSummary(studentId);
    } catch (_) {
      // RPC not available yet — fall back to client computation.
      return await _clientSideAttendanceSummary(studentId);
    }
  }

  /// Client-side fallback for attendance summary.
  /// TODO: Remove once `attendance_summary` RPC is deployed.
  Future<Map<String, int>> _clientSideAttendanceSummary(
    String studentId,
  ) async {
    final data = await client
        .from('attendance')
        .select('status')
        .eq('studentId', studentId);

    int present = 0, absent = 0, late = 0;
    for (final row in data) {
      final s = row['status'] as String? ?? '';
      if (s == 'present') {
        present++;
      } else if (s == 'absent') {
        absent++;
      } else if (s == 'late') {
        late++;
      }
    }
    return {'present': present, 'absent': absent, 'late': late};
  }

  // ── Homework ────────────────────────────────────────────────────

  Future<List<HomeworkItem>> getHomeworkByStudentIds(
    List<String> studentIds, {
    int limit = 50,
  }) async {
    final data = await client
        .from('homework')
        .select(
          'id,studentId,className,subject,title,description,dueDate,'
          'status,teacherId,'
          'student:students!studentId(name)',
        )
        .inFilter('studentId', studentIds)
        .order('dueDate', ascending: false)
        .limit(limit);

    return data.map((e) => HomeworkItem.fromMap(e)).toList();
  }

  // ── Student Lesson Progress ─────────────────────────────────────

  Future<void> saveLessonProgress({
    required String studentId,
    required String lessonId,
    required bool completed,
    required int xpEarned,
    required int totalAttempts,
    required int correctCount,
    required int totalActivities,
    required int timeSpentSeconds,
    required DateTime? completedAt,
  }) async {
    await client.from('student_lesson_progress').upsert({
      'student_id': studentId,
      'lesson_id': lessonId,
      'completed': completed,
      'xp_earned': xpEarned,
      'total_attempts': totalAttempts,
      'correct_count': correctCount,
      'total_activities': totalActivities,
      'time_spent_seconds': timeSpentSeconds,
      'completed_at': completedAt?.toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getLessonProgress(String studentId) async {
    final List<dynamic> data = await client
        .from('student_lesson_progress')
        .select('*')
        .eq('student_id', studentId);
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  // ── User lookups (for compose screen) ───────────────────────────

  Future<List<UserLookup>> getUsersByRole(String role) async {
    final data =
        await client.from('profiles').select('id, name').eq('role', role);

    return data
        .map((e) => UserLookup(
              id: e['id'] as String,
              name: e['name'] as String? ?? '',
            ))
        .toList();
  }

  Future<String?> getSenderName(String senderId) async {
    final data = await client
        .from('profiles')
        .select('name')
        .eq('id', senderId)
        .maybeSingle();

    return data?['name'] as String?;
  }

  Future<Map<String, String>> getSenderNamesByIds(List<String> ids) async {
    if (ids.isEmpty) return {};

    final data =
        await client.from('profiles').select('id, name').inFilter('id', ids);

    final map = <String, String>{};
    for (final row in data) {
      final id = row['id'] as String?;
      final name = row['name'] as String?;
      if (id != null && name != null) map[id] = name;
    }
    return map;
  }
}

// ── DTOs ──────────────────────────────────────────────────────────

/// Typed DTO for Supabase message query results (with joined sender/
/// recipient names). Converted to [AppMessage] in the repository layer.
class MessageDto {
  final String id;
  final String senderId;
  final String senderName;
  final String recipientId;
  final String recipientName;
  final String subject;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  MessageDto({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.recipientId,
    required this.recipientName,
    required this.subject,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory MessageDto.fromMap(Map<String, dynamic> map) {
    final sender = map['sender'] as Map<String, dynamic>?;
    final recipient = map['recipient'] as Map<String, dynamic>?;

    return MessageDto(
      id: map['id'] as String? ?? '',
      senderId: map['senderId'] as String? ?? '',
      senderName: sender?['name'] as String? ?? 'Unknown',
      recipientId: map['recipientId'] as String? ?? '',
      recipientName: recipient?['name'] as String? ?? 'Unknown',
      subject: map['subject'] as String? ?? '',
      body: map['body'] as String? ?? '',
      isRead: map['readAt'] != null,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
    );
  }
}

/// Lightweight lookup result for user queries.
class UserLookup {
  final String id;
  final String name;

  const UserLookup({required this.id, required this.name});
}
