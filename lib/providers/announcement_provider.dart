import 'package:flutter/material.dart';
import '../models/announcement.dart';
import '../repositories/announcement_repository.dart';

class AnnouncementProvider extends ChangeNotifier {
  final AnnouncementRepository _announcementRepository;

  /// Constructor injection for testability.
  AnnouncementProvider({required AnnouncementRepository announcementRepository})
      : _announcementRepository = announcementRepository;

  List<Announcement> _announcements = [];
  bool _loading = false;
  bool _hasMore = true;
  String? _error;
  List<String>? _lastClassNames;

  List<Announcement> get announcements => _announcements;
  bool get loading => _loading;
  bool get hasMore => _hasMore;
  String? get error => _error;

  Future<void> loadAnnouncements(List<String> classNames) async {
    _loading = true;
    _error = null;
    _lastClassNames = classNames;
    notifyListeners();

    try {
      final data = await _announcementRepository.getAnnouncements(
        classNames,
        rangeStart: 0,
        rangeEnd: 29,
      );
      _announcements = data;
      _hasMore = data.length == 30;
    } catch (e, stackTrace) {
      _error = 'Failed to load announcements.';
      debugPrint('LOAD_ANNOUNCEMENTS_ERROR: $e');
      debugPrint(stackTrace.toString());
    }

    _loading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loading || !_hasMore || _lastClassNames == null) return;
    _loading = true;
    notifyListeners();

    try {
      final start = _announcements.length;
      final end = start + 29;
      final data = await _announcementRepository.getAnnouncements(
        _lastClassNames!,
        rangeStart: start,
        rangeEnd: end,
      );
      _announcements.addAll(data);
      _hasMore = data.length == 30;
    } catch (e, stackTrace) {
      _error = 'Failed to load more announcements.';
      debugPrint('LOAD_MORE_ANNOUNCEMENTS_ERROR: $e');
      debugPrint(stackTrace.toString());
    }

    _loading = false;
    notifyListeners();
  }

  /// Forces a refresh by invalidating the cache first.
  Future<void> refreshAnnouncements(List<String> classNames) async {
    await _announcementRepository.invalidateAnnouncementCache(classNames);
    await loadAnnouncements(classNames);
  }
}
