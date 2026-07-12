import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/announcement.dart';
import '../../../providers/announcement_provider.dart';
import '../../../widgets/aurora_card.dart';
import '../../announcements_screen.dart';

class AnnouncementsPreview extends StatelessWidget {
  final EdgeInsetsGeometry? padding;

  const AnnouncementsPreview({
    super.key,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Announcements',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const AnnouncementsScreen()),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Consumer<AnnouncementProvider>(
            builder: (context, ap, _) {
              if (ap.loading && ap.announcements.isEmpty) {
                return _buildShimmer(context);
              }
              if (ap.announcements.isEmpty) {
                return AuroraCard(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(Icons.campaign_outlined,
                          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                      const SizedBox(width: 12),
                      Text('No announcements yet',
                          style: TextStyle(
                              color: colorScheme.onSurfaceVariant)),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  for (int i = 0;
                      i < ap.announcements.length && i < 3;
                      i++)
                    _AnnouncementTile(
                        announcement: ap.announcements[i]),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildShimmer(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: List.generate(
        2,
        (_) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AuroraCard(
            height: 80,
            padding: EdgeInsets.zero,
            child: Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnnouncementTile extends StatelessWidget {
  final Announcement announcement;

  const _AnnouncementTile({required this.announcement});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AuroraCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.campaign_rounded,
                  size: 20, color: colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    announcement.className.isNotEmpty
                        ? 'Class ${announcement.className}'
                        : 'Announcement',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    announcement.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
