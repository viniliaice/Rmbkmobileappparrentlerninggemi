import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/message.dart';
import '../repositories/message_repository.dart';
import '../services/supabase_service.dart';

class MessageProvider extends ChangeNotifier {
  final MessageRepository _messageRepository;
  final SupabaseService _supabase;

  /// Constructor injection for testability.
  MessageProvider({
    required MessageRepository messageRepository,
    required SupabaseService supabaseService,
  })  : _messageRepository = messageRepository,
        _supabase = supabaseService;

  List<AppMessage> _inboxMessages = [];
  List<AppMessage> _sentMessages = [];
  bool _loadingInbox = false;
  bool _loadingSent = false;
  bool _sending = false;
  bool _hasMoreInbox = true;
  String? _error;

  Set<String> _inboxIds = {};

  final Map<String, String> _senderNameCache = {};

  final StreamController<AppMessage> _newMessageController =
      StreamController<AppMessage>.broadcast();

  RealtimeChannel? _channel;

  Stream<AppMessage> get newMessages => _newMessageController.stream;

  List<AppMessage> get inbox => _inboxMessages;
  List<AppMessage> get sent => _sentMessages;
  bool get loadingInbox => _loadingInbox;
  bool get loadingSent => _loadingSent;
  bool get sending => _sending;
  bool get hasMoreInbox => _hasMoreInbox;
  String? get error => _error;

  int get unreadCount => _inboxMessages.where((m) => !m.isRead).length;

  Future<void> loadInbox(
    String userId, {
    int rangeStart = 0,
    int rangeEnd = 29,
  }) async {
    _loadingInbox = true;
    notifyListeners();

    try {
      final fetched = await _messageRepository.getMessages(
        userId,
        inbox: true,
        rangeStart: rangeStart,
        rangeEnd: rangeEnd,
      );
      if (rangeStart == 0) {
        _inboxMessages = fetched;
        _inboxIds = fetched.map((m) => m.id).toSet();
        _preloadSenderNames(fetched);
      } else {
        for (final m in fetched) {
          if (_inboxIds.add(m.id)) {
            _inboxMessages.add(m);
          }
        }
        _preloadSenderNames(fetched);
      }
      _hasMoreInbox = fetched.length == (rangeEnd - rangeStart + 1);
      _error = null;
    } catch (e, stackTrace) {
      _error = 'Failed to load inbox.';
      debugPrint('LOAD_INBOX_ERROR: $e');
      debugPrint(stackTrace.toString());
    }

    _loadingInbox = false;
    notifyListeners();
  }

  Future<void> loadMoreInbox(String userId) async {
    if (_loadingInbox || !_hasMoreInbox) return;
    final nextStart = _inboxMessages.length;
    final nextEnd = nextStart + 29;
    await loadInbox(userId, rangeStart: nextStart, rangeEnd: nextEnd);
  }

  Future<void> loadSent(
    String userId, {
    int rangeStart = 0,
    int rangeEnd = 29,
  }) async {
    _loadingSent = true;
    notifyListeners();

    try {
      final fetched = await _messageRepository.getMessages(
        userId,
        inbox: false,
        rangeStart: rangeStart,
        rangeEnd: rangeEnd,
      );
      _sentMessages = fetched;
      _error = null;
    } catch (e, stackTrace) {
      _error = 'Failed to load sent messages.';
      debugPrint('LOAD_SENT_ERROR: $e');
      debugPrint(stackTrace.toString());
    }

    _loadingSent = false;
    notifyListeners();
  }

  Future<void> markRead(String messageId) async {
    final userId = _inboxMessages.isNotEmpty
        ? _inboxMessages.first.senderId // approximate — we'll invalidate anyway
        : null;

    final idx = _inboxMessages.indexWhere((m) => m.id == messageId);
    if (idx != -1 && !_inboxMessages[idx].isRead) {
      _inboxMessages[idx] = _inboxMessages[idx].copyWith(isRead: true);
      notifyListeners();
    }

    try {
      await _messageRepository.markMessageRead(messageId);
      // Invalidate message cache so next fetch reflects the read state.
      if (userId != null) {
        await _messageRepository.invalidateMessageCache(userId);
      }
    } catch (e) {
      // Roll back optimistic update on failure.
      if (idx != -1) {
        _inboxMessages[idx] = _inboxMessages[idx].copyWith(isRead: false);
        notifyListeners();
      }
    }
  }

  Future<bool> sendMessage({
    required String senderId,
    required String recipientId,
    required String subject,
    required String body,
  }) async {
    _sending = true;
    _error = null;
    notifyListeners();

    try {
      final ok = await _messageRepository.sendMessage(
        senderId: senderId,
        recipientId: recipientId,
        subject: subject,
        body: body,
      );

      if (ok) {
        // Invalidate cache so next fetch includes the new message.
        await _messageRepository.invalidateMessageCache(senderId);
      }

      _sending = false;
      notifyListeners();
      return ok;
    } catch (e, stackTrace) {
      _error = 'Failed to send message.';
      _sending = false;
      debugPrint('SEND_MESSAGE_ERROR: $e');
      debugPrint(stackTrace.toString());
      notifyListeners();
      return false;
    }
  }

  void subscribeToRealtime(String userId) {
    if (_channel != null) return;

    _channel = _supabase.client.channel('messages-$userId');
    _channel!
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'recipientId',
            value: userId,
          ),
          callback: (payload) {
            final newRecord = payload.newRecord;
            if (newRecord.isEmpty) return;
            _onRealtimeMessage(newRecord);
          },
        )
        .subscribe();
  }

  void unsubscribeFromRealtime() {
    _channel?.unsubscribe();
    _channel = null;
  }

  void _preloadSenderNames(List<AppMessage> messages) {
    final missing = <String>{};
    for (final m in messages) {
      if (m.senderId.isEmpty) continue;
      if (!_senderNameCache.containsKey(m.senderId)) {
        missing.add(m.senderId);
      } else if (_senderNameCache[m.senderId] != m.senderName) {
        _senderNameCache[m.senderId] = m.senderName;
      }
    }
    if (missing.isEmpty) return;
    unawaited(_seedSenderNames(missing.toList()));
  }

  Future<void> _seedSenderNames(List<String> ids) async {
    try {
      final names = await _messageRepository.getSenderNamesByIds(ids);
      for (final entry in names.entries) {
        _senderNameCache[entry.key] = entry.value;
      }
    } catch (_) {}
  }

  Future<String> _resolveSenderName(String senderId) async {
    if (senderId.isEmpty) return 'Unknown';
    final cached = _senderNameCache[senderId];
    if (cached != null) return cached;
    try {
      final name = await _messageRepository.getSenderName(senderId);
      _senderNameCache[senderId] = name ?? 'Unknown';
      return _senderNameCache[senderId]!;
    } catch (_) {
      return 'Unknown';
    }
  }

  Future<void> _onRealtimeMessage(
    Map<String, dynamic> newRecord,
  ) async {
    final messageId = newRecord['id'] as String? ?? '';
    if (messageId.isEmpty) return;
    final senderId = newRecord['senderId'] as String? ?? '';
    final senderName = await _resolveSenderName(senderId);

    final newMessage = AppMessage(
      id: messageId,
      senderId: senderId,
      senderName: senderName,
      recipientId: newRecord['recipientId'] as String? ?? '',
      recipientName: 'Me',
      subject: newRecord['subject'] as String? ?? '',
      body: newRecord['body'] as String? ?? '',
      isRead: newRecord['readAt'] != null,
      createdAt: newRecord['createdAt'] != null
          ? DateTime.parse(newRecord['createdAt'] as String)
          : DateTime.now(),
    );

    if (_inboxIds.contains(newMessage.id)) return;
    _inboxIds.add(newMessage.id);
    _inboxMessages.insert(0, newMessage);
    notifyListeners();
    _newMessageController.add(newMessage);
  }

  @override
  void dispose() {
    unsubscribeFromRealtime();
    _newMessageController.close();
    super.dispose();
  }
}

/// Helper to call [Future] without awaiting the result.
void unawaited(Future<void>? future) {
  // intentional fire-and-forget
}
