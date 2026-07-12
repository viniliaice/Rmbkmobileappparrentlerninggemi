import 'package:flutter/material.dart';
import '../../announcements_screen.dart';
import '../../messages_screen.dart';
import '../../../learning/screens/hub_screen.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/message_provider.dart';
import '../../login_screen.dart';
import 'package:provider/provider.dart';
class QuickActions extends StatelessWidget {
  final EdgeInsetsGeometry? padding;

  const QuickActions({
    super.key,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Quick Actions',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _QuickActionCard(
                  icon: Icons.auto_stories_rounded,
                  label: 'Learning Hub',
                  gradient: const [Color(0xFF448AFF), Color(0xFF00BCD4)],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const LearningHubScreen()),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionCard(
                  icon: Icons.mail_outline_rounded,
                  label: 'Messages',
                  gradient: const [Color(0xFF9B59B6), Color(0xFFB39DDB)],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const MessagesScreen()),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickActionCard(
                  icon: Icons.campaign_rounded,
                  label: 'Announcements',
                  gradient: const [Color(0xFF00BCD4), Color(0xFF2ECC71)],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const AnnouncementsScreen()),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionCard(
                  icon: Icons.logout_rounded,
                  label: 'Sign Out',
                  gradient: const [Color(0xFFE74C3C), Color(0xFF9B59B6)],
                  onTap: () async {
                    final mp = context.read<MessageProvider>();
                    final auth = context.read<AuthProvider>();
                    final navigator = Navigator.of(context);
                    await auth.logout();
                    mp.unsubscribeFromRealtime();
                    if (!context.mounted) return;
                    navigator.pushReplacement(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final List<Color> gradient;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
