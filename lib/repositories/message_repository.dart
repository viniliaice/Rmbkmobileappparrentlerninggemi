import '../cache/cache_keys.dart';
import '../cache/hive_cache.dart';
import '../models/message.dart';
import '../services/supabase_service.dart';
import '../utils/connectivity_manager.dart';

/// Abstract repository for messaging operations.
abstract class MessageRepository {
  Future<List<AppMessage>> getMessages(
    String userId, {
    bool inbox = true,
    int rangeStart = 0,
    int rangeEnd = 29,
  });
  Future<void> markMessageRead(String messageId);
  Future<bool> sendMessage({
    required String senderId,
    required String recipientId,
    required String subject,
    required String body,
  });
  Future<Map<String, String>> getSenderNamesByIds(List<String> ids);
  Future<String?> getSenderName(String senderId);
  Future<void> invalidateMessageCache(String userId);
}

class MessageRepositoryImpl implements MessageRepository {
  final SupabaseService _supabase;
  final HiveCache _cache;
  final ConnectivityManager _connectivity;

  MessageRepositoryImpl({
    required SupabaseService supabaseService,
    required HiveCache cache,
    required ConnectivityManager connectivity,
  })  : _supabase = supabaseService,
        _cache = cache,
        _connectivity = connectivity;

  @override
  Future<List<AppMessage>> getMessages(
    String userId, {
    bool inbox = true,
    int rangeStart = 0,
    int rangeEnd = 29,
  }) async {
    final cacheKey = inbox
        ? CacheKeys.inbox(userId, rangeStart)
        : CacheKeys.sent(userId, rangeStart);

    final isOnline = await _connectivity.checkNow();
    if (!isOnline) {
      final cached = _cache.get(cacheKey);
      if (cached != null) {
        return (cached as List<dynamic>)
            .map((e) => AppMessage.fromDto(e as Map<String, dynamic>))
            .toList();
      }
    }

    final dtos = await _supabase.getMessages(
      userId,
      inbox: inbox,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
    );

    final messages = dtos
        .map((dto) => AppMessage(
              id: dto.id,
              senderId: dto.senderId,
              senderName: dto.senderName,
              recipientId: dto.recipientId,
              recipientName: dto.recipientName,
              subject: dto.subject,
              body: dto.body,
              isRead: dto.isRead,
              createdAt: dto.createdAt,
            ))
        .toList();

    // Cache the raw DTO maps for offline deserialization.
    await _cache.put(
      cacheKey,
      dtos
          .map((d) => {
                'id': d.id,
                'senderId': d.senderId,
                'senderName': d.senderName,
                'recipientId': d.recipientId,
                'recipientName': d.recipientName,
                'subject': d.subject,
                'body': d.body,
                'readAt': d.isRead ? DateTime.now().toIso8601String() : null,
                'createdAt': d.createdAt.toIso8601String(),
              })
          .toList(),
      ttl: CacheKeys.messagesTtl,
    );

    return messages;
  }

  @override
  Future<void> markMessageRead(String messageId) async {
    await _supabase.markMessageRead(messageId);
    // Caller (provider) is responsible for invalidating per-user cache.
  }

  @override
  Future<bool> sendMessage({
    required String senderId,
    required String recipientId,
    required String subject,
    required String body,
  }) async {
    try {
      await _supabase.sendMessage({
        'senderId': senderId,
        'recipientId': recipientId,
        'subject': subject,
        'body': body,
        'createdAt': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, String>> getSenderNamesByIds(List<String> ids) =>
      _supabase.getSenderNamesByIds(ids);

  @override
  Future<String?> getSenderName(String senderId) =>
      _supabase.getSenderName(senderId);

  @override
  Future<void> invalidateMessageCache(String userId) async {
    await _cache.invalidateMany(CacheKeys.messageKeysForUser(userId));
  }
}
