import '../cache/cache_keys.dart';
import '../cache/hive_cache.dart';
import '../models/announcement.dart';
import '../services/supabase_service.dart';
import '../utils/connectivity_manager.dart';

/// Abstract repository for announcement operations.
abstract class AnnouncementRepository {
  Future<List<Announcement>> getAnnouncements(
    List<String> classNames, {
    int rangeStart = 0,
    int rangeEnd = 29,
  });
  Future<void> invalidateAnnouncementCache(List<String> classNames);
}

class AnnouncementRepositoryImpl implements AnnouncementRepository {
  final SupabaseService _supabase;
  final HiveCache _cache;
  final ConnectivityManager _connectivity;

  AnnouncementRepositoryImpl({
    required SupabaseService supabaseService,
    required HiveCache cache,
    required ConnectivityManager connectivity,
  })  : _supabase = supabaseService,
        _cache = cache,
        _connectivity = connectivity;

  @override
  Future<List<Announcement>> getAnnouncements(
    List<String> classNames, {
    int rangeStart = 0,
    int rangeEnd = 29,
  }) async {
    final classesHash = classNames.join(',');
    final cacheKey = CacheKeys.announcements(classesHash);

    final isOnline = await _connectivity.checkNow();
    if (!isOnline) {
      final cached = _cache.get(cacheKey);
      if (cached != null) {
        return (cached as List<dynamic>)
            .map((e) =>
                Announcement.fromMap(e as Map<String, dynamic>))
            .toList();
      }
    }

    final announcements = await _supabase.getAnnouncements(
      classNames,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
    );
    await _cache.put(
      cacheKey,
      announcements.map((a) => a.toMap()).toList(),
      ttl: CacheKeys.announcementsTtl,
    );
    return announcements;
  }

  @override
  Future<void> invalidateAnnouncementCache(List<String> classNames) async {
    final classesHash = classNames.join(',');
    await _cache.invalidate(CacheKeys.announcements(classesHash));
  }
}
