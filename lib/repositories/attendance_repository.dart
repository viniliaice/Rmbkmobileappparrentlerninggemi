import '../cache/cache_keys.dart';
import '../cache/hive_cache.dart';
import '../models/attendance_record.dart';
import '../services/supabase_service.dart';
import '../utils/connectivity_manager.dart';

/// Abstract repository for attendance operations.
abstract class AttendanceRepository {
  Future<List<AttendanceRecord>> getAttendanceByStudentIds(
    List<String> studentIds, {
    int limit = 60,
  });
  Future<Map<String, int>> getAttendanceSummary(String studentId);
  Future<void> invalidateAttendanceCache(List<String> studentIds);
}

class AttendanceRepositoryImpl implements AttendanceRepository {
  final SupabaseService _supabase;
  final HiveCache _cache;
  final ConnectivityManager _connectivity;

  AttendanceRepositoryImpl({
    required SupabaseService supabaseService,
    required HiveCache cache,
    required ConnectivityManager connectivity,
  })  : _supabase = supabaseService,
        _cache = cache,
        _connectivity = connectivity;

  @override
  Future<List<AttendanceRecord>> getAttendanceByStudentIds(
    List<String> studentIds, {
    int limit = 60,
  }) async {
    final idsHash = studentIds.join(',');
    final cacheKey = CacheKeys.attendance(idsHash);

    final isOnline = await _connectivity.checkNow();
    if (!isOnline) {
      final cached = _cache.get(cacheKey);
      if (cached != null) {
        return (cached as List<dynamic>)
            .map((e) =>
                AttendanceRecord.fromMap(e as Map<String, dynamic>))
            .toList();
      }
    }

    final records =
        await _supabase.getAttendanceByStudentIds(studentIds, limit: limit);
    await _cache.put(
      cacheKey,
      records.map((r) => r.toMap()).toList(),
      ttl: CacheKeys.attendanceTtl,
    );
    return records;
  }

  @override
  Future<Map<String, int>> getAttendanceSummary(String studentId) async {
    final cacheKey = CacheKeys.attendanceSummary(studentId);

    final isOnline = await _connectivity.checkNow();
    if (!isOnline) {
      final cached = _cache.get(cacheKey);
      if (cached != null) {
        return (cached as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as int),
        );
      }
    }

    final summary = await _supabase.getAttendanceSummary(studentId);
    await _cache.put(cacheKey, summary, ttl: CacheKeys.attendanceSummaryTtl);
    return summary;
  }

  @override
  Future<void> invalidateAttendanceCache(List<String> studentIds) async {
    await _cache.invalidateMany(
      CacheKeys.attendanceKeysForStudents(studentIds),
    );
  }
}
