import '../cache/cache_keys.dart';
import '../cache/hive_cache.dart';
import '../models/exam_result.dart';
import '../models/student.dart';
import '../services/supabase_service.dart';
import '../utils/connectivity_manager.dart';

/// Abstract repository for student & academic data.
abstract class StudentRepository {
  Future<List<Student>> getChildrenByParentId(String parentId);
  Future<List<ExamResult>> getExamResults(
    String studentId, {
    int rangeStart,
    int rangeEnd,
  });
  Future<Map<String, String>> getTeacherComments(String studentId);
  Future<void> invalidateStudentCache(String studentId);
  Future<void> invalidateChildrenCache(String parentId);
}

class StudentRepositoryImpl implements StudentRepository {
  final SupabaseService _supabase;
  final HiveCache _cache;
  final ConnectivityManager _connectivity;

  StudentRepositoryImpl({
    required SupabaseService supabaseService,
    required HiveCache cache,
    required ConnectivityManager connectivity,
  })  : _supabase = supabaseService,
        _cache = cache,
        _connectivity = connectivity;

  @override
  Future<List<Student>> getChildrenByParentId(String parentId) async {
    final cacheKey = CacheKeys.children(parentId);

    // Consistent cache contract: serve from cache only when offline.
    final isOnline = await _connectivity.checkNow();
    if (!isOnline) {
      final cached = _cache.get(cacheKey);
      if (cached != null) {
        return (cached as List<dynamic>).map((e) {
          final map = e as Map<String, dynamic>;
          return Student.fromMap(map, map['id'] as String? ?? '');
        }).toList();
      }
    }

    final students = await _supabase.getChildrenByParentId(parentId);
    // Cache as raw maps for offline use.
    await _cache.put(
      cacheKey,
      students.map((s) => s.toMap()).toList(),
      ttl: CacheKeys.childrenTtl,
    );
    return students;
  }

  @override
  Future<List<ExamResult>> getExamResults(
    String studentId, {
    int rangeStart = 0,
    int rangeEnd = 49,
  }) async {
    final cacheKey = CacheKeys.exams(studentId, rangeStart);

    final isOnline = await _connectivity.checkNow();
    if (!isOnline) {
      final cached = _cache.get(cacheKey);
      if (cached != null) {
        return (cached as List<dynamic>).map((e) {
          final map = e as Map<String, dynamic>;
          return ExamResult.fromMap(map, map['id'] as String? ?? '');
        }).toList();
      }
    }

    final results = await _supabase.getExamResults(
      studentId,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
    );
    await _cache.put(
      cacheKey,
      results.map((r) => r.toMap()).toList(),
      ttl: CacheKeys.examsTtl,
    );
    return results;
  }

  @override
  Future<Map<String, String>> getTeacherComments(String studentId) async {
    final cacheKey = CacheKeys.teacherComments(studentId);

    final isOnline = await _connectivity.checkNow();
    if (!isOnline) {
      final cached = _cache.get(cacheKey);
      if (cached != null) {
        return (cached as Map<String, dynamic>).cast<String, String>();
      }
    }

    final comments = await _supabase.getTeacherComments(studentId);
    await _cache.put(cacheKey, comments, ttl: CacheKeys.teacherCommentsTtl);
    return comments;
  }

  @override
  Future<void> invalidateStudentCache(String studentId) async {
    await _cache.invalidateMany(CacheKeys.examKeysForStudent(studentId));
  }

  @override
  Future<void> invalidateChildrenCache(String parentId) async {
    await _cache.invalidate(CacheKeys.children(parentId));
  }
}
