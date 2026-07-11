import 'package:flutter/material.dart';
import '../../../models/subject_summary.dart';
import '../../../widgets/aurora_card.dart';

class SubjectResultCard extends StatelessWidget {
  final SubjectSummary summary;
  final String? teacherComment;
  final bool showPosition;
  final bool isFinal;

  const SubjectResultCard({
    super.key,
    required this.summary,
    this.teacherComment,
    this.showPosition = false,
    this.isFinal = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AuroraCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    summary.subject,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _GradeBadge(grade: summary.grade, colorScheme: colorScheme),
              ],
            ),
            const SizedBox(height: 14),
            _ScoreRow(
              label: 'CA',
              percent: summary.caPercent,
              detail: summary.caTotal > 0
                  ? '${summary.caScore.toStringAsFixed(0)} / ${summary.caTotal.toStringAsFixed(0)}'
                  : '-',
              color: colorScheme.primary,
            ),
            const SizedBox(height: 10),
            _ScoreRow(
              label: isFinal
                  ? 'Final Exam'
                  : showPosition
                      ? 'Midterm Exam'
                      : 'Monthly Exam',
              percent: summary.examPercent,
              detail: summary.examTotal > 0
                  ? '${summary.examScore.toStringAsFixed(0)} / ${summary.examTotal.toStringAsFixed(0)}'
                  : '-',
              color: isFinal ? Colors.amber.shade700 : colorScheme.tertiary,
            ),
            const SizedBox(height: 10),
            _TotalRow(summary: summary),
            if (summary.position != null && showPosition) ...[
              const SizedBox(height: 8),
              _PositionBadge(position: summary.position!),
            ],
            if (teacherComment != null && teacherComment!.isNotEmpty) ...[
              const SizedBox(height: 10),
              _CommentBox(comment: teacherComment!),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  final String label;
  final double percent;
  final String detail;
  final Color color;

  const _ScoreRow({
    required this.label,
    required this.percent,
    required this.detail,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              detail,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: percent / 100,
            minHeight: 8,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation(_scoreColor(percent)),
          ),
        ),
      ],
    );
  }

  Color _scoreColor(double percent) {
    if (percent >= 70) return Colors.green;
    if (percent >= 50) return Colors.orange;
    return Colors.red;
  }
}

class _TotalRow extends StatelessWidget {
  final SubjectSummary summary;

  const _TotalRow({required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final totalPercent = summary.combinedPercent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Total',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${totalPercent.toStringAsFixed(1)}%',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: _scoreColor(totalPercent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: totalPercent / 100,
            minHeight: 10,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation(_scoreColor(totalPercent)),
          ),
        ),
      ],
    );
  }

  Color _scoreColor(double percent) {
    if (percent >= 70) return Colors.green;
    if (percent >= 50) return Colors.orange;
    return Colors.red;
  }
}

class _PositionBadge extends StatelessWidget {
  final int position;

  const _PositionBadge({required this.position});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: position <= 3
            ? Colors.amber.withValues(alpha: 0.15)
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            position <= 3 ? Icons.emoji_events : Icons.sort,
            size: 14,
            color: position <= 3
                ? Colors.amber.shade700
                : colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            '$_ordinal(position)',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _ordinal(int n) {
    if (n >= 11 && n <= 13) return '${n}th';
    switch (n % 10) {
      case 1:
        return '${n}st';
      case 2:
        return '${n}nd';
      case 3:
        return '${n}rd';
      default:
        return '${n}th';
    }
  }
}

class _CommentBox extends StatelessWidget {
  final String comment;

  const _CommentBox({required this.comment});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.chat_bubble_outline,
              size: 14, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              comment,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradeBadge extends StatelessWidget {
  final String grade;
  final ColorScheme colorScheme;

  const _GradeBadge({required this.grade, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (grade) {
      case 'A+':
      case 'A':
        color = Colors.green;
      case 'B+':
      case 'B':
        color = Colors.blue;
      case 'C+':
      case 'C':
        color = Colors.orange;
      case 'D':
        color = Colors.deepOrange;
      default:
        color = Colors.red;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        grade,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}
