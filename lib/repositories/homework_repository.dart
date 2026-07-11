import '../cache/cache_keys.dart';
import '../cache/hive_cache.dart';
import '../models/homework_item.dart';
import '../services/supabase_service.dart';
import '../utils/connectivity_manager.dart';

/// Abstract repository for homework operations.
abstract class HomeworkRepository {
  Future<List<HomeworkItem>> getHomeworkByStudentIds(
    List<String> studentIds, {
    int limit = 50,
  });
  Future<void> invalidateHomeworkCache(List<String> studentIds);
}

class HomeworkRepositoryImpl implements HomeworkRepository {
  final SupabaseService _supabase;
  final HiveCache _cache;
  final ConnectivityManager _connectivity;

  HomeworkRepositoryImpl({
    required SupabaseService supabaseService,
    required HiveCache cache,
    required ConnectivityManager connectivity,
  })  : _supabase = supabaseService,
        _cache = cache,
        _connectivity = connectivity;

  @override
  Future<List<HomeworkItem>> getHomeworkByStudentIds(
    List<String> studentIds, {
    int limit = 50,
  }) async {
    final idsHash = studentIds.join(',');
    final cacheKey = CacheKeys.homework(idsHash);

    final isOnline = await _connectivity.checkNow();
    if (!isOnline) {
      final cached = _cache.get(cacheKey);
      if (cached != null) {
        return (cached as List<dynamic>)
            .map(
                (e) => HomeworkItem.fromMap(e as Map<String, dynamic>))
            .toList();
      }
    }

    final items =
        await _supabase.getHomeworkByStudentIds(studentIds, limit: limit);
    await _cache.put(
      cacheKey,
      items.map((i) => i.toMap()).toList(),
      ttl: CacheKeys.homeworkTtl,
    );
    return items;
  }

  @override
  Future<void> invalidateHomeworkCache(List<String> studentIds) async {
    await _cache.invalidateMany(
      CacheKeys.homeworkKeysForStudents(studentIds),
    );
  }
}
