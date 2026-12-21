import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_util.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';
import 'design_system.dart';
import 'error_view.dart';

class NotificationBellSheet extends ConsumerWidget {
  const NotificationBellSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => const NotificationBellSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = AppColors.brand(context);
    final overdueAsync = ref.watch(overdueIssuesProvider);
    final dueSoonAsync = ref.watch(dueSoonIssuesProvider);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      decoration: BoxDecoration(
        color: brand.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(brand.cardRadius)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: brand.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                children: [
                  PastelIconBox(
                    icon: Icons.notifications_active_outlined,
                    color: brand.primary,
                    size: 38,
                    iconSize: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifikasi Kendala',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: brand.textMain,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Kendala terlambat dan segera jatuh tempo',
                          style: TextStyle(fontSize: 12, color: brand.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: brand.textMuted),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: brand.cardBorder),
            Flexible(
              child: overdueAsync.when(
                data: (overdueItems) => dueSoonAsync.when(
                  data: (dueSoonItems) {
                    if (overdueItems.isEmpty && dueSoonItems.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: EmptyState(
                          icon: Icons.notifications_none_rounded,
                          title: 'Semua Aman!',
                          message: 'Tidak ada kendala terlambat atau yang akan jatuh tempo dalam 24 jam ke depan.',
                        ),
                      );
                    }

                    final overdueList = overdueItems.take(10).toList();
                    final dueSoonList = dueSoonItems.take(10).toList();

                    return ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      children: [
                        _buildSectionHeader(
                          context: context,
                          title: 'Terlambat (${overdueItems.length})',
                          accent: AppColors.statusRejected,
                          onViewAll: () {
                            ref.read(issueFilterProvider.notifier).updateFilter(
                                  (s) => s.copyWith(isOverdue: true),
                                );
                            Navigator.pop(context);
                            context.go('/issues');
                          },
                        ),
                        if (overdueList.isEmpty)
                          _buildEmptySectionNote(context, 'Tidak ada kendala yang melewati tenggat.')
                        else
                          ...overdueList.map((item) => _buildNotificationItem(
                                context: context,
                                issue: item,
                                isOverdue: true,
                              )),
                        const SizedBox(height: 14),
                        _buildSectionHeader(
                          context: context,
                          title: 'Segera jatuh tempo (24 jam) (${dueSoonItems.length})',
                          accent: AppColors.statusProcessing,
                          onViewAll: () {
                            ref.read(issueFilterProvider.notifier).updateFilter(
                                  (s) => s.copyWith(
                                    clearOverdue: true,
                                    sortBy: 'tenggat_at',
                                    order: 'asc',
                                  ),
                                );
                            Navigator.pop(context);
                            context.go('/issues');
                          },
                        ),
                        if (dueSoonList.isEmpty)
                          _buildEmptySectionNote(context, 'Tidak ada kendala yang jatuh tempo dalam 24 jam.')
                        else
                          ...dueSoonList.map((item) => _buildNotificationItem(
                                context: context,
                                issue: item,
                                isOverdue: false,
                              )),
                      ],
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => ErrorView.fromException(
                    error: err,
                    isCompact: true,
                    onRetry: () => ref.invalidate(dueSoonIssuesProvider),
                  ),
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => ErrorView.fromException(
                  error: err,
                  isCompact: true,
                  onRetry: () => ref.invalidate(overdueIssuesProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required BuildContext context,
    required String title,
    required Color accent,
    required VoidCallback onViewAll,
  }) {
    final brand = AppColors.brand(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: brand.textMain,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: onViewAll,
            style: TextButton.styleFrom(
              foregroundColor: brand.primary,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Lihat semua', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySectionNote(BuildContext context, String text) {
    final brand = AppColors.brand(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: brand.subtleSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, color: brand.textMuted),
      ),
    );
  }

  Widget _buildNotificationItem({
    required BuildContext context,
    required OrderIssue issue,
    required bool isOverdue,
  }) {
    final brand = AppColors.brand(context);
    final accent = isOverdue ? AppColors.statusRejected : AppColors.statusProcessing;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: brand.subtleSurface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Navigator.pop(context);
            context.push('/issues/${issue.id}');
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                PastelIconBox(
                  icon: isOverdue ? Icons.warning_amber_rounded : Icons.access_time_rounded,
                  color: accent,
                  size: 34,
                  iconSize: 18,
                  radius: 10,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        issue.judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: brand.textMain,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${issue.kodeKendala} • ${DateUtil.formatShort(issue.tenggatAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: brand.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                StatusPill(status: issue.status, showIcon: false, fontSize: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
