import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/student_provider.dart';
import '../providers/announcement_provider.dart';
import '../providers/message_provider.dart';
import '../models/message.dart';
import '../theme/aurora_background.dart';
import 'widgets/dashboard/welcome_section.dart';
import 'widgets/dashboard/student_cards.dart';
import 'widgets/dashboard/quick_actions.dart';
import 'widgets/dashboard/announcements_preview.dart';
import '../widgets/responsive.dart';
import '../widgets/responsive_content.dart';
import 'messages_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  StreamSubscription<AppMessage>? _newMessageSub;
  late AnimationController _fadeController;
  late AnimationController _staggerController;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeController.forward();
    _staggerController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final sp = context.read<StudentProvider>();
      final ap = context.read<AnnouncementProvider>();
      if (auth.user != null) {
        sp.loadChildren(auth.user!.id).then((_) {
          final classes = sp.children.map((c) => c.className).toSet().toList();
          if (classes.isNotEmpty) ap.loadAnnouncements(classes);
        });
        _setupRealtime(auth.user!.id);
      }
    });
  }

  void _setupRealtime(String userId) {
    final mp = context.read<MessageProvider>();
    mp.subscribeToRealtime(userId);
    _newMessageSub = mp.newMessages.listen((message) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'New message from ${message.senderName}: ${message.subject}'),
          action: SnackBarAction(
            label: 'View',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const MessagesScreen()),
              );
            },
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.all(16),
        ),
      );
    });
  }

  @override
  void dispose() {
    _newMessageSub?.cancel();
    _fadeController.dispose();
    _staggerController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final auth = context.read<AuthProvider>();
    if (auth.user != null) {
      final sp = context.read<StudentProvider>();
      final ap = context.read<AnnouncementProvider>();
      await sp.loadChildren(auth.user!.id);
      final classes = sp.children.map((c) => c.className).toSet().toList();
      if (classes.isNotEmpty) ap.loadAnnouncements(classes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final wide = !isMobile(context);

    return Scaffold(
      body: AuroraBackground(
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          child: ResponsiveContent(
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: FadeTransition(
                    opacity: _fadeController,
                    child: WelcomeSection(userName: auth.user?.name),
                  ),
                ),
                if (wide)
                  SliverToBoxAdapter(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FadeTransition(
                                opacity: CurvedAnimation(
                                  parent: _staggerController,
                                  curve: const Interval(0.0, 0.5),
                                ),
                                child: Consumer<StudentProvider>(
                                  builder: (_, sp, __) => StudentCards(
                                    students: sp.children,
                                    padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                                  ),
                                ),
                              ),
                              FadeTransition(
                                opacity: CurvedAnimation(
                                  parent: _staggerController,
                                  curve: const Interval(0.2, 0.7),
                                ),
                                child: const QuickActions(
                                  padding: EdgeInsets.fromLTRB(20, 8, 12, 8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FadeTransition(
                                opacity: CurvedAnimation(
                                  parent: _staggerController,
                                  curve: const Interval(0.4, 1.0),
                                ),
                                child: const AnnouncementsPreview(
                                  padding: EdgeInsets.fromLTRB(12, 8, 20, 8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _staggerController,
                        curve: const Interval(0.0, 0.5),
                      ),
                      child: Consumer<StudentProvider>(
                        builder: (_, sp, __) => StudentCards(
                          students: sp.children,
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _staggerController,
                        curve: const Interval(0.2, 0.7),
                      ),
                      child: const QuickActions(),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _staggerController,
                        curve: const Interval(0.4, 1.0),
                      ),
                      child: const AnnouncementsPreview(),
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
