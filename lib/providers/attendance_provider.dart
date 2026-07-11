import 'package:flutter/material.dart';
import '../models/attendance_record.dart';
import '../repositories/attendance_repository.dart';

class AttendanceProvider extends ChangeNotifier {
  final AttendanceRepository _attendanceRepository;

  /// Constructor injection for testability.
  AttendanceProvider({required AttendanceRepository attendanceRepository})
      : _attendanceRepository = attendanceRepository;

  List<AttendanceRecord> _records = [];
  Map<String, int> _summary = {'present': 0, 'absent': 0, 'late': 0};
  bool _loading = false;
  String? _error;

  List<AttendanceRecord> get records => _records;
  Map<String, int> get summary => _summary;
  bool get loading => _loading;
  String? get error => _error;

  double get monthlyPercentage {
    final total = _summary.values.fold(0, (a, b) => a + b);
    if (total == 0) return 0;
    return (_summary['present']! / total) * 100;
  }

  AttendanceRecord? get todayRecord {
    final today = DateTime.now();
    try {
      return _records.firstWhere(
        (r) =>
            r.date.year == today.year &&
            r.date.month == today.month &&
            r.date.day == today.day,
      );
    } on StateError {
      // firstWhere throws StateError when no match — this is expected.
      return null;
    }
  }

  Future<void> loadAttendance(List<String> studentIds) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final dataFuture = _attendanceRepository
          .getAttendanceByStudentIds(studentIds);
      if (studentIds.length == 1) {
        final summaryFuture =
            _attendanceRepository.getAttendanceSummary(studentIds.first);
        final both = await Future.wait([dataFuture, summaryFuture]);
        _records = both[0] as List<AttendanceRecord>;
        _summary = both[1] as Map<String, int>;
      } else {
        _records = await dataFuture;
      }
    } catch (e, stackTrace) {
      _error = 'Failed to load attendance.';
      debugPrint('LOAD_ATTENDANCE_ERROR: $e');
      debugPrint(stackTrace.toString());
    }

    _loading = false;
    notifyListeners();
  }

  /// Forces a refresh by invalidating the cache first.
  Future<void> refreshAttendance(List<String> studentIds) async {
    await _attendanceRepository.invalidateAttendanceCache(studentIds);
    await loadAttendance(studentIds);
  }
}
