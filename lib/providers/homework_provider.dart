import 'package:flutter/material.dart';
import '../models/homework_item.dart';
import '../repositories/homework_repository.dart';

class HomeworkProvider extends ChangeNotifier {
  final HomeworkRepository _homeworkRepository;

  /// Constructor injection for testability.
  HomeworkProvider({required HomeworkRepository homeworkRepository})
      : _homeworkRepository = homeworkRepository;

  List<HomeworkItem> _items = [];
  bool _loading = false;
  String? _error;

  List<HomeworkItem> get items => _items;
  bool get loading => _loading;
  String? get error => _error;

  List<HomeworkItem> get overdueItems =>
      _items.where((h) => h.isOverdue).toList();

  List<HomeworkItem> get pendingItems =>
      _items.where((h) => !h.isCompleted).toList();

  Map<String, List<HomeworkItem>> get groupedByStudent {
    final map = <String, List<HomeworkItem>>{};
    for (final item in _items) {
      map.putIfAbsent(item.studentName, () => []).add(item);
    }
    return map;
  }

  int get overdueCount => overdueItems.length;

  Future<void> loadHomework(List<String> studentIds) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _items =
          await _homeworkRepository.getHomeworkByStudentIds(studentIds);
    } catch (e, stackTrace) {
      _error = 'Failed to load homework.';
      debugPrint('LOAD_HOMEWORK_ERROR: $e');
      debugPrint(stackTrace.toString());
    }

    _loading = false;
    notifyListeners();
  }

  /// Forces a refresh by invalidating the cache first.
  Future<void> refreshHomework(List<String> studentIds) async {
    await _homeworkRepository.invalidateHomeworkCache(studentIds);
    await loadHomework(studentIds);
  }
}
