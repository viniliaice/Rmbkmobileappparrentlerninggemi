/// Centralized cache key definitions to prevent collisions.
///
/// Each key factory is paired with a recommended TTL so that
/// repositories can use appropriate expiration per data type.
class CacheKeys {
  CacheKeys._();

  // ── Per-type TTL recommendations ────────────────────────────────

  /// Children list rarely changes — cache for 1 hour.
  static const Duration childrenTtl = Duration(hours: 1);

  /// Exam results update per-term — cache for 30 minutes.
  static const Duration examsTtl = Duration(minutes: 30);

  /// Teacher comments change rarely — cache for 1 hour.
  static const Duration teacherCommentsTtl = Duration(hours: 1);

  /// Announcements change daily — cache for 15 minutes.
  static const Duration announcementsTtl = Duration(minutes: 15);

  /// Messages change frequently — cache for 5 minutes.
  static const Duration messagesTtl = Duration(minutes: 5);

  /// Attendance updates daily — cache for 15 minutes.
  static const Duration attendanceTtl = Duration(minutes: 15);

  /// Attendance summary — cache for 15 minutes.
  static const Duration attendanceSummaryTtl = Duration(minutes: 15);

  /// Homework updates daily — cache for 15 minutes.
  static const Duration homeworkTtl = Duration(minutes: 15);

  // ── Key factories ───────────────────────────────────────────────

  static String children(String parentId) => 'children_$parentId';
  static String exams(String studentId, int page) => 'exams_${studentId}_$page';
  static String teacherComments(String studentId) =>
      'comments_$studentId';
  static String announcements(String classesHash) => 'ann_$classesHash';
  static String inbox(String userId, int page) => 'inbox_${userId}_$page';
  static String sent(String userId, int page) => 'sent_${userId}_$page';
  static String attendance(String idsHash) => 'att_$idsHash';
  static String attendanceSummary(String studentId) =>
      'att_sum_$studentId';
  static String homework(String idsHash) => 'hw_$idsHash';

  // ── Invalidation helpers ────────────────────────────────────────

  /// Returns all cache keys that should be invalidated when messages
  /// for [userId] are mutated (sent, received, marked read).
  static List<String> messageKeysForUser(String userId) => [
        inbox(userId, 0),
        sent(userId, 0),
      ];

  /// Returns all cache keys that should be invalidated when attendance
  /// for the given [studentIds] changes.
  static List<String> attendanceKeysForStudents(
    List<String> studentIds,
  ) =>
      [
        attendance(studentIds.join(',')),
        ...studentIds.map((id) => attendanceSummary(id)),
      ];

  /// Returns all cache keys that should be invalidated when homework
  /// for the given [studentIds] changes.
  static List<String> homeworkKeysForStudents(List<String> studentIds) =>
      [homework(studentIds.join(','))];

  /// Returns all cache keys that should be invalidated when exam
  /// results for [studentId] change.
  static List<String> examKeysForStudent(String studentId) => [
        exams(studentId, 0),
        teacherComments(studentId),
      ];
}
