import 'dart:convert';
import 'package:flutter/services.dart';
import '../../../../cache/hive_cache.dart';
import '../../../../learning/models/topic.dart';

abstract class LearningLocalDataSource {
  Future<List<LearningTopic>> getMathTopics();
  Future<List<LearningTopic>> getEnglishTopics();
  Future<void> cacheTopics(String key, List<LearningTopic> topics);
}

class LearningLocalDataSourceImpl implements LearningLocalDataSource {
  final HiveCache cache;
  static const _mathCacheKey = 'learning_math_v1';
  static const _englishCacheKey = 'learning_english_v1';
  static const _ttl = Duration(days: 7);

  LearningLocalDataSourceImpl({required this.cache});

  @override
  Future<List<LearningTopic>> getMathTopics() => _loadTopics(
        assetPath: 'assets/data/learning_math.json',
        cacheKey: _mathCacheKey,
      );

  @override
  Future<List<LearningTopic>> getEnglishTopics() => _loadTopics(
        assetPath: 'assets/data/learning_english.json',
        cacheKey: _englishCacheKey,
      );

  Future<List<LearningTopic>> _loadTopics({
    required String assetPath,
    required String cacheKey,
  }) async {
    // 1. Try Hive cache first (offline-first)
    final cached = cache.get(cacheKey);
    if (cached != null) {
      try {
        final list = (cached as List).cast<Map<String, dynamic>>();
        return list.map((e) => LearningTopic.fromJson(e)).toList();
      } catch (_) {
        // corrupt cache, fall through
        await cache.invalidate(cacheKey);
      }
    }

    // 2. Load from bundled JSON assets (lazy)
    try {
      final jsonStr = await rootBundle.loadString(assetPath);
      final List decoded = json.decode(jsonStr) as List;
      final topics = decoded
          .map((e) => LearningTopic.fromJson(e as Map<String, dynamic>))
          .toList();

      // 3. Cache for offline use
      await cacheTopics(cacheKey, topics);
      return topics;
    } catch (e) {
      // 4. Fallback to legacy inline content.dart if JSON missing
      // ignore: avoid_dynamic_calls
      return [];
    }
  }

  @override
  Future<void> cacheTopics(String key, List<LearningTopic> topics) async {
    final jsonList = topics.map((e) => e.toJson()).toList();
    await cache.put(key, jsonList, ttl: _ttl);
  }
}
