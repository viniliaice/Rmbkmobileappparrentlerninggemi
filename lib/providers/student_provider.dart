import 'package:flutter/material.dart';
import '../models/student.dart';
import '../models/exam_result.dart';
import '../models/subject_summary.dart';
import '../repositories/student_repository.dart';

class StudentProvider extends ChangeNotifier {
  final StudentRepository _studentRepository;

  /// Constructor injection for testability.
  StudentProvider({required StudentRepository studentRepository})
      : _studentRepository = studentRepository;

  List<Student> _children = [];
  List<ExamResult> _allExams = [];
  List<String> _availableMonths = [];
  Map<String, String> _teacherComments = {};
  bool _loadingChildren = false;
  bool _loadingExams = false;
  String? _error;

  List<Student> get children => _children;
  List<ExamResult> get allExams => _allExams;
  List<String> get availableMonths => _availableMonths;
  Map<String, String> get teacherComments => _teacherComments;
  bool get loadingChildren => _loadingChildren;
  bool get loadingExams => _loadingExams;
  String? get error => _error;

  List<ExamResult> get examsForCurrentStudent => _allExams;

  Future<void> loadChildren(String parentId) async {
    _loadingChildren = true;
    _error = null;
    notifyListeners();

    try {
      _children =
          await _studentRepository.getChildrenByParentId(parentId);
    } catch (e, stackTrace) {
      _error = 'Failed to load children.';
      debugPrint('LOAD_CHILDREN_ERROR: $e');
      debugPrint(stackTrace.toString());
    }

    _loadingChildren = false;
    notifyListeners();
  }

  Future<void> loadStudentData(String studentId) async {
    _loadingExams = true;
    _error = null;
    notifyListeners();

    try {
      final results =
          _studentRepository.getExamResults(studentId);
      final comments =
          _studentRepository.getTeacherComments(studentId);
      final both = await Future.wait([results, comments]);
      _allExams = both[0] as List<ExamResult>;
      _teacherComments = both[1] as Map<String, String>;
      final monthSet = <String>{};
      for (final exam in _allExams) {
        if (exam.month.isNotEmpty) monthSet.add(exam.month);
      }
      _availableMonths = monthSet.toList()..sort();
    } catch (e, stackTrace) {
      _error = 'Failed to load results.';
      debugPrint('LOAD_STUDENT_DATA_ERROR: $e');
      debugPrint(stackTrace.toString());
    }

    _loadingExams = false;
    notifyListeners();
  }

  /// Forces a refresh by invalidating the cache first.
  Future<void> refreshStudentData(String studentId, String parentId) async {
    await _studentRepository.invalidateStudentCache(studentId);
    await _studentRepository.invalidateChildrenCache(parentId);
    await loadChildren(parentId);
    await loadStudentData(studentId);
  }

  List<SubjectSummary> getMonthlySummary(String month) {
    final monthExams = _allExams.where((e) => e.month == month).toList();
    return SubjectSummary.fromMonthlyExams(monthExams);
  }

  List<SubjectSummary> getMidtermSummary() {
    final midtermExams = _allExams
        .where((e) => e.examType == 'Midterm' || e.examType == 'CA')
        .toList();
    if (midtermExams.isEmpty) return [];
    return SubjectSummary.fromMidtermExams(midtermExams);
  }

  List<SubjectSummary> getFinalSummary() {
    final finalExams = _allExams
        .where((e) => e.examType == 'Final' || e.examType == 'CA')
        .toList();
    if (finalExams.isEmpty) return [];
    return SubjectSummary.fromFinalExams(finalExams);
  }

  void clearAll() {
    _allExams = [];
    _availableMonths = [];
    _teacherComments = {};
    notifyListeners();
  }
}
