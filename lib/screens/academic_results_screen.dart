import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/student.dart';
import '../providers/student_provider.dart';
import '../theme/aurora_background.dart';
import '../widgets/responsive_content.dart';
import 'widgets/academic_results/score_banner.dart';
import 'widgets/academic_results/subject_result_card.dart';

class AcademicResultsScreen extends StatefulWidget {
  final Student student;

  const AcademicResultsScreen({super.key, required this.student});

  @override
  State<AcademicResultsScreen> createState() => _AcademicResultsScreenState();
}

class _AcademicResultsScreenState extends State<AcademicResultsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _selectedMonth;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentProvider>().loadStudentData(widget.student.id);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: ResponsiveContent(
            child: Column(
              children: [
                _buildHeader(theme, colorScheme),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: theme.brightness == Brightness.dark
                          ? const Color(0xFF141D3A).withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.6),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: ShapeDecoration(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        color: colorScheme.primary.withValues(alpha: 0.15),
                      ),
                      indicatorWeight: 0,
                      dividerColor: Colors.transparent,
                      labelColor: colorScheme.primary,
                      unselectedLabelColor: colorScheme.onSurfaceVariant,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      tabs: const [
                        Tab(text: 'Monthly'),
                        Tab(text: 'Midterm'),
                        Tab(text: 'Final'),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _MonthlyTab(
                        student: widget.student,
                        selectedMonth: _selectedMonth,
                        onMonthChanged: (m) =>
                            setState(() => _selectedMonth = m),
                      ),
                      _MidtermTab(student: widget.student),
                      _FinalTab(student: widget.student),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colorScheme.primary.withValues(alpha: 0.12),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: Center(
              child: Text(
                widget.student.name.isNotEmpty
                    ? widget.student.name[0].toUpperCase()
                    : '?',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.student.name,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  widget.student.className,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _MonthlyTab extends StatelessWidget {
  final Student student;
  final String? selectedMonth;
  final ValueChanged<String> onMonthChanged;

  const _MonthlyTab({
    required this.student,
    required this.selectedMonth,
    required this.onMonthChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Consumer<StudentProvider>(
      builder: (context, sp, _) {
        if (sp.loadingExams) return _loadingState(theme);
        if (sp.error != null) return _errorState(theme, colorScheme, sp.error!);

        final months = sp.availableMonths;
        if (months.isEmpty)
          return _emptyState(theme, colorScheme, 'No monthly data');

        final effectiveMonth = selectedMonth ?? months.first;
        final summaries = sp.getMonthlySummary(effectiveMonth);
        final avg = summaries.isEmpty
            ? 0.0
            : summaries.fold<double>(0, (sum, s) => sum + s.combinedPercent) /
                summaries.length;

        return RefreshIndicator(
          onRefresh: () => sp.loadStudentData(student.id),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: months.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final m = months[index];
                    final isSelected = m == effectiveMonth;
                    return FilterChip(
                      label: Text(m),
                      selected: isSelected,
                      onSelected: (_) => onMonthChanged(m),
                      showCheckmark: false,
                      selectedColor: colorScheme.primary,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? colorScheme.onPrimary
                            : colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              ScoreBanner(
                label: 'Monthly Average',
                avg: avg,
                icon: Icons.trending_up_rounded,
                color: _scoreColor(avg, colorScheme),
              ),
              const SizedBox(height: 16),
              ...summaries.map((s) => SubjectResultCard(
                    summary: s,
                    teacherComment: sp.teacherComments[s.subject],
                  )),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }
}

class _MidtermTab extends StatelessWidget {
  final Student student;

  const _MidtermTab({required this.student});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Consumer<StudentProvider>(
      builder: (context, sp, _) {
        if (sp.loadingExams) return _loadingState(theme);
        if (sp.error != null) return _errorState(theme, colorScheme, sp.error!);

        final summaries = sp.getMidtermSummary();
        if (summaries.isEmpty) {
          return _emptyState(theme, colorScheme, 'No midterm data');
        }

        final avg =
            summaries.fold<double>(0, (sum, s) => sum + s.combinedPercent) /
                summaries.length;

        return RefreshIndicator(
          onRefresh: () => sp.loadStudentData(student.id),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              ScoreBanner(
                label: 'Midterm Average',
                avg: avg,
                icon: Icons.assignment_turned_in,
                color: colorScheme.tertiary,
              ),
              const SizedBox(height: 12),
              ...summaries.map((s) => SubjectResultCard(
                    summary: s,
                    showPosition: true,
                  )),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }
}

class _FinalTab extends StatelessWidget {
  final Student student;

  const _FinalTab({required this.student});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Consumer<StudentProvider>(
      builder: (context, sp, _) {
        if (sp.loadingExams) return _loadingState(theme);
        if (sp.error != null) return _errorState(theme, colorScheme, sp.error!);

        final summaries = sp.getFinalSummary();
        if (summaries.isEmpty) {
          return _emptyState(theme, colorScheme, 'No final data');
        }

        final avg =
            summaries.fold<double>(0, (sum, s) => sum + s.combinedPercent) /
                summaries.length;
        final overallAvg =
            summaries.fold<double>(0, (sum, s) => sum + s.overallAverage) /
                summaries.length;

        return RefreshIndicator(
          onRefresh: () => sp.loadStudentData(student.id),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              ScoreBanner(
                label: 'Final Average',
                avg: avg,
                icon: Icons.emoji_events_rounded,
                color: Colors.amber.shade700,
              ),
              const SizedBox(height: 8),
              Text(
                'Overall: ${overallAvg.toStringAsFixed(1)}%',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              ...summaries.map((s) => SubjectResultCard(
                    summary: s,
                    showPosition: true,
                    isFinal: true,
                  )),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }
}

Color _scoreColor(double percent, ColorScheme colorScheme) {
  if (percent >= 70) return Colors.green;
  if (percent >= 50) return Colors.orange;
  return Colors.red;
}

Widget _loadingState(ThemeData theme) {
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Text('Loading results...',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    ),
  );
}

Widget _errorState(ThemeData theme, ColorScheme colorScheme, String error) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: colorScheme.error),
          const SizedBox(height: 16),
          Text(error, style: theme.textTheme.bodyLarge),
        ],
      ),
    ),
  );
}

Widget _emptyState(ThemeData theme, ColorScheme colorScheme, String message) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.assignment_outlined,
              size: 64, color: colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(message, style: theme.textTheme.bodyLarge),
        ],
      ),
    ),
  );
}
