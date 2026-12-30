import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_util.dart';
import '../../core/utils/icon_util.dart';
import '../../core/utils/error_mapper.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';
import '../widgets/badges.dart';
import '../widgets/design_system.dart';
import '../widgets/error_view.dart';
import '../widgets/issue_actions_helper.dart';
import '../widgets/reassign_modal.dart';
import '../widgets/status_transition_modal.dart';
import '../widgets/whatsapp_preview_sheet.dart';

class IssueDetailScreen extends ConsumerWidget {
  final int issueId;

  const IssueDetailScreen({super.key, required this.issueId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Detail Kendala'),
        actions: [
          _IssueDetailAppBarActions(issueId: issueId),
          const SizedBox(width: 8),
        ],
      ),
      body: IssueDetailPane(issueId: issueId, isEmbedded: false),
    );
  }
}

class _IssueDetailAppBarActions extends ConsumerWidget {
  final int issueId;

  const _IssueDetailAppBarActions({required this.issueId});

  void _openTransitionModal(BuildContext context, WidgetRef ref, OrderIssue issue) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatusTransitionModal(
        currentStatus: issue.status,
        onSubmit: (nextStatus, tindakan, penyelesaian) async {
          final repo = ref.read(repositoryProvider);
          try {
            await repo.transitionStatus(
              id: issue.id,
              statusBaru: nextStatus,
              catatanTindakan: tindakan,
              catatanPenyelesaian: penyelesaian,
            );
            invalidateAfterIssueMutation(ref, issueId);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Status berhasil diubah menjadi: $nextStatus'),
                  backgroundColor: AppColors.statusResolved,
                ),
              );
            }
          } catch (err) {
            final msg = ErrorMapper.getMessage(err);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(msg),
                  backgroundColor: AppColors.statusRejected,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _openReassignModal(BuildContext context, WidgetRef ref, OrderIssue issue) {
    ReassignModal.show(
      context,
      issue: issue,
      onSuccess: () {
        invalidateAfterIssueMutation(ref, issueId);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kendala berhasil dialihkan ke petugas lain'),
            backgroundColor: AppColors.statusResolved,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final issueAsync = ref.watch(issueDetailProvider(issueId));
    final authState = ref.watch(authProvider);
    final currentUser = authState.user;
    final isAdmin = currentUser?.role == 'admin';

    return issueAsync.when(
      data: (issue) {
        final isAssignedToMe = currentUser != null && issue.assignedTo == currentUser.id;
        final canModify = isAdmin || isAssignedToMe;
        final isDone = issue.status == 'selesai' || issue.status == 'ditolak';

        final isNarrow = MediaQuery.of(context).size.width < 400;
        final isBaru = issue.status == 'baru';

        final moreMenu = PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded),
          tooltip: 'Menu Lainnya',
          onSelected: (val) {
            if (val == 'share') WhatsAppPreviewSheet.show(context, singleIssue: issue);
            if (val == 'reassign') _openReassignModal(context, ref, issue);
            if (val == 'edit') IssueEditModal.show(context, issue: issue);
            if (val == 'archive') IssueActionDialogs.confirmArchive(context, ref, issue);
            if (val == 'delete') {
              IssueActionDialogs.confirmDelete(
                context,
                ref,
                issue,
                onSuccess: () {
                  if (context.mounted) Navigator.of(context).pop();
                },
              );
            }
          },
          itemBuilder: (context) => [
            if (isNarrow)
              const PopupMenuItem(
                value: 'share',
                child: Row(
                  children: [
                    Icon(Icons.share_rounded, size: 18, color: Color(0xFF1EBE5D)),
                    SizedBox(width: 8),
                    Text('Kirim ke WA'),
                  ],
                ),
              ),
            if (isNarrow && isAdmin && !isDone)
              PopupMenuItem(
                value: 'reassign',
                child: Row(
                  children: [
                    Icon(Icons.person_add_alt_1_rounded, size: 18, color: AppColors.getPrimary(context)),
                    const SizedBox(width: 8),
                    const Text('Alihkan Petugas'),
                  ],
                ),
              ),
            if (!isDone && canModify)
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Edit Kendala'),
                  ],
                ),
              ),
            if (isAdmin)
              PopupMenuItem(
                value: 'archive',
                child: Row(
                  children: [
                    Icon(
                      issue.isArchived ? Icons.unarchive_outlined : Icons.archive_outlined,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(issue.isArchived ? 'Pulihkan dari Arsip' : 'Arsipkan'),
                  ],
                ),
              ),
            if (isAdmin && isBaru)
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.statusRejected),
                    SizedBox(width: 8),
                    Text('Hapus Permanen', style: TextStyle(color: AppColors.statusRejected)),
                  ],
                ),
              ),
          ],
        );

        if (isNarrow) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isDone && canModify)
                IconButton(
                  icon: Icon(Icons.swap_horiz_rounded, color: AppColors.getPrimary(context)),
                  tooltip: 'Ubah Status',
                  onPressed: () => _openTransitionModal(context, ref, issue),
                ),
              moreMenu,
            ],
          );
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tombol WhatsApp
            IconButton(
              icon: const Icon(Icons.share_rounded, color: Color(0xFF1EBE5D)),
              tooltip: 'Bagikan ke WhatsApp',
              onPressed: () => WhatsAppPreviewSheet.show(
                context,
                singleIssue: issue,
              ),
            ),
            // Tombol Pindahkan ke Petugas Lain (Khusus Admin)
            if (isAdmin && !isDone)
              IconButton(
                icon: Icon(Icons.person_add_alt_1_rounded, color: AppColors.getPrimary(context)),
                tooltip: 'Pindahkan ke Petugas Lain',
                onPressed: () => _openReassignModal(context, ref, issue),
              ),
            // Tombol Ubah Status
            if (!isDone && canModify)
              TextButton.icon(
                icon: Icon(Icons.swap_horiz_rounded, size: 20, color: AppColors.getPrimary(context)),
                label: Text('Ubah Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.getPrimary(context))),
                onPressed: () => _openTransitionModal(context, ref, issue),
              ),
            if (canModify || isAdmin) moreMenu,
          ],
        );
      },
      loading: () => const SizedBox(),
      error: (_, _) => const SizedBox(),
    );
  }
}

class IssueDetailPane extends ConsumerStatefulWidget {
  final int issueId;
  final bool isEmbedded;
  final VoidCallback? onClose;

  const IssueDetailPane({
    super.key,
    required this.issueId,
    this.isEmbedded = false,
    this.onClose,
  });

  @override
  ConsumerState<IssueDetailPane> createState() => _IssueDetailPaneState();
}

class _IssueDetailPaneState extends ConsumerState<IssueDetailPane> {
  final _commentController = TextEditingController();
  bool _isSendingComment = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _openTransitionModal(OrderIssue issue) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatusTransitionModal(
        currentStatus: issue.status,
        onSubmit: (nextStatus, tindakan, penyelesaian) async {
          final repo = ref.read(repositoryProvider);
          try {
            await repo.transitionStatus(
              id: issue.id,
              statusBaru: nextStatus,
              catatanTindakan: tindakan,
              catatanPenyelesaian: penyelesaian,
            );
            invalidateAfterIssueMutation(ref, widget.issueId);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Status berhasil diubah menjadi: $nextStatus'),
                  backgroundColor: AppColors.statusResolved,
                ),
              );
            }
          } catch (err) {
            final msg = ErrorMapper.getMessage(err);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(msg),
                  backgroundColor: AppColors.statusRejected,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _openReassignModal(OrderIssue issue) {
    ReassignModal.show(
      context,
      issue: issue,
      onSuccess: () {
        invalidateAfterIssueMutation(ref, widget.issueId);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kendala berhasil dialihkan ke petugas lain'),
            backgroundColor: AppColors.statusResolved,
          ),
        );
      },
    );
  }

  Future<void> _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSendingComment = true);
    try {
      final repo = ref.read(repositoryProvider);
      await repo.addComment(widget.issueId, text);
      _commentController.clear();
      invalidateAfterIssueMutation(ref, widget.issueId);
      if (mounted) {
        FocusScope.of(context).unfocus();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Komentar berhasil ditambahkan'),
            backgroundColor: AppColors.statusResolved,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorMapper.getMessage(e)),
            backgroundColor: AppColors.statusRejected,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSendingComment = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final issueAsync = ref.watch(issueDetailProvider(widget.issueId));
    final transitionsAsync = ref.watch(issueTransitionsProvider(widget.issueId));
    final commentsAsync = ref.watch(issueCommentsProvider(widget.issueId));
    final attachmentsAsync = ref.watch(issueAttachmentsProvider(widget.issueId));
    final authState = ref.watch(authProvider);
    final currentUser = authState.user;
    final isAdmin = currentUser?.role == 'admin';
    final isDark = AppColors.isDark(context);

    return issueAsync.when(
      data: (issue) {
        final isDone = issue.status == 'selesai' || issue.status == 'ditolak';
        final isAssignedToMe = currentUser != null && issue.assignedTo == currentUser.id;
        final canModify = isAdmin || isAssignedToMe;

        return Column(
          children: [
            // Embedded top bar jika ditampilkan di master-detail panel
            if (widget.isEmbedded)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.getCardColor(context),
                  border: Border(bottom: BorderSide(color: AppColors.getCardBorder(context))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Detail ${issue.kodeKendala}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.getTextMain(context),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.share_rounded, color: Color(0xFF1EBE5D), size: 20),
                      tooltip: 'Bagikan ke WhatsApp',
                      onPressed: () => WhatsAppPreviewSheet.show(context, singleIssue: issue),
                    ),
                    if (isAdmin && !isDone)
                      IconButton(
                        icon: Icon(Icons.person_add_alt_1_rounded, color: AppColors.getPrimary(context), size: 20),
                        tooltip: 'Pindahkan ke Petugas Lain',
                        onPressed: () => _openReassignModal(issue),
                      ),
                    if (!isDone && canModify)
                      FilledButton.icon(
                        icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                        label: const Text('Ubah Status', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.getPrimary(context),
                          foregroundColor: AppColors.getOnPrimary(context),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          minimumSize: const Size(0, 36),
                        ),
                        onPressed: () => _openTransitionModal(issue),
                      ),
                    if (canModify || isAdmin)
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert_rounded, size: 20),
                        tooltip: 'Menu Aksi',
                        onSelected: (val) {
                          if (val == 'edit') IssueEditModal.show(context, issue: issue);
                          if (val == 'archive') IssueActionDialogs.confirmArchive(context, ref, issue);
                          if (val == 'delete') {
                            IssueActionDialogs.confirmDelete(
                              context,
                              ref,
                              issue,
                              onSuccess: widget.onClose,
                            );
                          }
                        },
                        itemBuilder: (context) => [
                          if (!isDone && canModify)
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text('Edit Kendala'),
                                ],
                              ),
                            ),
                          if (isAdmin)
                            PopupMenuItem(
                              value: 'archive',
                              child: Row(
                                children: [
                                  Icon(
                                    issue.isArchived ? Icons.unarchive_outlined : Icons.archive_outlined,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(issue.isArchived ? 'Pulihkan dari Arsip' : 'Arsipkan'),
                                ],
                              ),
                            ),
                          if (isAdmin && issue.status == 'baru')
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.statusRejected),
                                  SizedBox(width: 8),
                                  Text('Hapus Permanen', style: TextStyle(color: AppColors.statusRejected)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    if (widget.onClose != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: widget.onClose,
                      ),
                    ],
                  ],
                ),
              ),

            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(issueDetailProvider(widget.issueId));
                  ref.invalidate(issueTransitionsProvider(widget.issueId));
                  ref.invalidate(issueCommentsProvider(widget.issueId));
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Banner Peringatan Hak Akses Petugas jika kendala bukan miliknya
                      if (!canModify && !isDone) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF451A03) : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isDark ? const Color(0xFF78350F) : const Color(0xFFFDE68A)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.lock_outline_rounded, color: Color(0xFFF59E0B), size: 18),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Anda sedang melihat kendala petugas lain. Aksi ubah status dinonaktifkan.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Header Status & Judul (Learnova LMS AppCard)
                      AppCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    issue.kodeKendala,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: AppColors.getPrimary(context),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(child: StatusBadge(status: issue.status)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              issue.judul,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.getTextMain(context),
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              issue.deskripsi,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.getTextMuted(context),
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Divider(color: AppColors.getCardBorder(context)),
                            const SizedBox(height: 12),

                            // Badges Row
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                PriorityBadge(prioritas: issue.prioritas),
                                Container(
                                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 80),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.fromHex(issue.categoryWarnaHex).withValues(alpha: isDark ? 0.22 : 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        IconUtil.getIcon(issue.categoryIkon),
                                        size: 13,
                                        color: AppColors.fromHex(issue.categoryWarnaHex),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          issue.categoryNama,
                                          style: TextStyle(
                                            color: AppColors.fromHex(issue.categoryWarnaHex),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // SLA & Assigned Petugas Card
                      AppCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Pelaporan & Penugasan',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: AppColors.getTextMain(context),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isAdmin && !isDone)
                                  InkWell(
                                    onTap: () => _openReassignModal(issue),
                                    borderRadius: BorderRadius.circular(6),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      child: Text(
                                        'Pindahkan',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.getPrimary(context)),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _buildDetailRow(
                              Icons.person_outline_rounded,
                              'Petugas Ditugaskan',
                              issue.assignedNama,
                            ),
                            const SizedBox(height: 10),
                            _buildDetailRow(
                              Icons.account_circle_outlined,
                              'Dilaporkan Oleh',
                              issue.createdByNama,
                            ),
                            const SizedBox(height: 10),
                            _buildDetailRow(
                              Icons.schedule_rounded,
                              'Waktu Pelaporan',
                              DateUtil.formatFull(issue.createdAt),
                            ),
                            const SizedBox(height: 10),
                            _buildDetailRow(
                              Icons.alarm_rounded,
                              'Tenggat SLA',
                              DateUtil.formatFull(issue.tenggatAt),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: issue.isOverdue
                                      ? AppColors.statusRejected.withValues(alpha: 0.15)
                                      : AppColors.accentTeal.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  DateUtil.formatRelativeSLA(issue.tenggatAt, isCompleted: isDone),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: issue.isOverdue ? AppColors.statusRejected : AppColors.accentTeal,
                                  ),
                                ),
                              ),
                            ),
                            if (issue.resolvedAt != null) ...[
                              const SizedBox(height: 10),
                              _buildDetailRow(
                                Icons.check_circle_outline_rounded,
                                'Waktu Selesai',
                                DateUtil.formatFull(issue.resolvedAt),
                              ),
                            ],
                            const SizedBox(height: 14),
                            Divider(height: 1, color: AppColors.getCardBorder(context)),
                            const SizedBox(height: 12),
                            Text(
                              'Informasi Pesanan Terkait',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                                color: AppColors.getTextMain(context),
                              ),
                            ),
                            const SizedBox(height: 10),
                            _buildDetailRow(Icons.local_shipping_outlined, 'No. Resi / Pesanan', issue.kodePesanan),
                            const SizedBox(height: 10),
                            _buildDetailRow(Icons.badge_outlined, 'Nama Pelanggan', issue.namaPelanggan),
                            if (issue.produkPesanan != null && issue.produkPesanan!.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _buildDetailRow(Icons.inventory_2_outlined, 'Produk Pakan', issue.produkPesanan!),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Catatan Penyelesaian (Jika ada)
                      if (issue.catatanPenyelesaian != null && issue.catatanPenyelesaian!.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF064E3B).withValues(alpha: 0.3) : AppColors.statusResolvedBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.statusResolved.withValues(alpha: isDark ? 0.4 : 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.assignment_turned_in_rounded, size: 18, color: AppColors.statusResolved),
                                  SizedBox(width: 8),
                                  Text(
                                    'Catatan Penyelesaian Akhir',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: AppColors.statusResolved,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                issue.catatanPenyelesaian!,
                                style: TextStyle(fontSize: 13, color: AppColors.getTextMain(context), height: 1.4),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      const SizedBox(height: 6),

                      // Lampiran Foto / PDF
                      _buildAttachmentsSection(
                        context,
                        issue,
                        attachmentsAsync,
                        canUploadOrDelete: canModify || (currentUser != null && issue.createdBy == currentUser.id),
                      ),
                      const SizedBox(height: 20),

                      // Riwayat & Diskusi (Gabungan Transisi Status & Komentar)
                      Text(
                        'Riwayat & Diskusi Tim',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.getTextMain(context),
                        ),
                      ),
                      const SizedBox(height: 12),

                      _buildCombinedTimeline(transitionsAsync, commentsAsync),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),

            // Sticky Bottom Comment Bar (Kolom Tulis Komentar)
            _buildBottomCommentBar(),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => ErrorView.fromException(
        error: err,
        onRetry: () => ref.invalidate(issueDetailProvider(widget.issueId)),
        onHome: () => context.go('/issues'),
      ),
    );
  }

  // Gabungan Timeline Transisi Status & Komentar
  Widget _buildCombinedTimeline(
    AsyncValue<List<IssueTransaction>> transitionsAsync,
    AsyncValue<List<IssueComment>> commentsAsync,
  ) {
    if (transitionsAsync.isLoading || commentsAsync.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final transitions = transitionsAsync.value ?? [];
    final comments = commentsAsync.value ?? [];

    // Gabungkan ke model item timeline bersatu
    final items = <_TimelineItem>[];

    for (final t in transitions) {
      items.add(_TimelineItem(
        id: 't_${t.id}',
        time: DateTime.tryParse(t.createdAt) ?? DateTime(2000),
        rawTimeStr: t.createdAt,
        type: _TimelineItemType.transition,
        title: 'Status: ${IconUtil.getStatusLabel(t.statusBaru)}',
        content: t.catatanTindakan,
        author: t.namaUser,
        statusBaru: t.statusBaru,
      ));
    }

    for (final c in comments) {
      items.add(_TimelineItem(
        id: 'c_${c.id}',
        time: DateTime.tryParse(c.createdAt) ?? DateTime(2000),
        rawTimeStr: c.createdAt,
        type: c.isSistem ? _TimelineItemType.systemComment : _TimelineItemType.userComment,
        title: c.isSistem ? 'Aktivitas Sistem' : c.userNama,
        content: c.isi,
        author: c.userNama,
      ));
    }

    // Urutkan kronologis naik (waktu lama ke baru)
    items.sort((a, b) => a.time.compareTo(b.time));

    if (items.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Text('Belum ada riwayat aktivitas atau komentar.', style: TextStyle(color: AppColors.getTextMuted(context))),
        ),
      );
    }

    final isDark = AppColors.isDark(context);

    return Column(
      children: items.asMap().entries.map((entry) {
        final idx = entry.key;
        final item = entry.value;
        final isLast = idx == items.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                _buildTimelineIcon(item),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 52,
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildTimelineContent(item),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildTimelineIcon(_TimelineItem item) {
    switch (item.type) {
      case _TimelineItemType.transition:
        return Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.getStatusColor(item.statusBaru ?? ''),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.getCardColor(context), width: 2),
            boxShadow: [
              BoxShadow(
                color: AppColors.getStatusColor(item.statusBaru ?? '').withValues(alpha: 0.3),
                blurRadius: 4,
              ),
            ],
          ),
        );
      case _TimelineItemType.systemComment:
        return Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.getPrimary(context),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.getCardColor(context), width: 2),
          ),
          child: Icon(Icons.sync_alt_rounded, color: AppColors.getOnPrimary(context), size: 10),
        );
      case _TimelineItemType.userComment:
        return Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.getPrimary(context),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.getCardColor(context), width: 2),
          ),
          child: Icon(Icons.chat_bubble_outline_rounded, color: AppColors.getOnPrimary(context), size: 10),
        );
    }
  }

  Widget _buildTimelineContent(_TimelineItem item) {
    final isDark = AppColors.isDark(context);

    if (item.type == _TimelineItemType.systemComment) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1B4B) : const Color(0xFFEEF2FF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? const Color(0xFF3730A3) : const Color(0xFFC7D2FE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 14, color: Color(0xFF818CF8)),
                    const SizedBox(width: 6),
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4338CA),
                      ),
                    ),
                  ],
                ),
                Text(
                  DateUtil.formatShort(item.rawTimeStr),
                  style: TextStyle(fontSize: 10, color: isDark ? const Color(0xFF818CF8) : const Color(0xFF6366F1)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              item.content,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? const Color(0xFFE0E7FF) : const Color(0xFF312E81),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    if (item.type == _TimelineItemType.userComment) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.getCardColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.getCardBorder(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    item.author,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.getPrimary(context)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  DateUtil.formatShort(item.rawTimeStr),
                  style: TextStyle(fontSize: 10, color: AppColors.getTextMuted(context)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              item.content,
              style: TextStyle(fontSize: 13, color: AppColors.getTextMain(context)),
            ),
          ],
        ),
      );
    }

    // Status transition (Learnova "Recent Classes" style)
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.getCardBorder(context)),
        boxShadow: AppColors.cardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: StatusBadge(status: item.statusBaru ?? '', fontSize: 10)),
              const SizedBox(width: 8),
              Text(
                DateUtil.formatShort(item.rawTimeStr),
                style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.content,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.getTextMain(context)),
          ),
          const SizedBox(height: 2),
          Text(
            'Oleh: ${item.author}',
            style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context)),
          ),
        ],
      ),
    );
  }

  // Kolom Tulis Komentar Menempel di Bawah (Sticky Comment Bar)
  Widget _buildAttachmentsSection(
    BuildContext context,
    OrderIssue issue,
    AsyncValue<List<IssueAttachment>> attachmentsAsync, {
    required bool canUploadOrDelete,
  }) {
    final primary = AppColors.getPrimary(context);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.attach_file_rounded, size: 18, color: primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Lampiran',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.getTextMain(context),
                  ),
                ),
              ),
              if (canUploadOrDelete)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => _pickAndUploadAttachment(issue.id),
                  icon: const Icon(Icons.photo_library_outlined, size: 16),
                  label: const Text('Lampirkan', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          attachmentsAsync.when(
            data: (items) {
              if (items.isEmpty) {
                return Text(
                  'Belum ada lampiran foto.',
                  style: TextStyle(fontSize: 12, color: AppColors.getTextMuted(context)),
                );
              }
              return Column(
                children: items.map((att) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.getSubtleSurfaceColor(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.getCardBorder(context)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          att.isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
                          size: 20,
                          color: primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                att.namaFile,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.getTextMain(context),
                                ),
                              ),
                              if (att.createdAt.isNotEmpty)
                                Text(
                                  DateUtil.formatShort(att.createdAt),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 10.5, color: AppColors.getTextMuted(context)),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          tooltip: 'Lihat / Bagikan',
                          constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _openAttachmentPreview(issue.id, att),
                        ),
                        if (canUploadOrDelete)
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.statusRejected),
                            tooltip: 'Hapus Lampiran',
                            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _confirmDeleteAttachment(issue.id, att),
                          ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => Text(
              'Memuat lampiran...',
              style: TextStyle(fontSize: 12, color: AppColors.getTextMuted(context)),
            ),
            error: (e, _) => Text(
              ErrorMapper.getMessage(e),
              style: const TextStyle(fontSize: 12, color: AppColors.statusRejected),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadAttachment(int issueId) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null) return;

      final Uint8List bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File kosong atau gagal dibaca.'), backgroundColor: AppColors.statusRejected),
        );
        return;
      }
      if (bytes.length > 5 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ukuran file maksimal 5 MB.'), backgroundColor: AppColors.statusRejected),
        );
        return;
      }

      await ref.read(repositoryProvider).uploadAttachment(issueId, picked.name, bytes);
      invalidateAfterIssueMutation(ref, issueId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lampiran ${picked.name} berhasil diunggah'), backgroundColor: AppColors.statusResolved),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorMapper.getMessage(e)), backgroundColor: AppColors.statusRejected),
        );
      }
    }
  }

  Future<void> _openAttachmentPreview(int issueId, IssueAttachment att) async {
    try {
      final bytes = await ref.read(repositoryProvider).downloadAttachmentBytes(issueId, att.id);
      if (!mounted) return;
      if (att.isImage) {
        await showDialog(
          context: context,
          builder: (ctx) => Dialog(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(att.namaFile, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.share_outlined),
                        onPressed: () => Share.shareXFiles([XFile.fromData(bytes, name: att.namaFile)]),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 420),
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      } else {
        await Share.shareXFiles([
          XFile.fromData(bytes, name: att.namaFile, mimeType: att.isPdf ? 'application/pdf' : null),
        ]);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorMapper.getMessage(e)), backgroundColor: AppColors.statusRejected),
        );
      }
    }
  }

  Future<void> _confirmDeleteAttachment(int issueId, IssueAttachment att) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Lampiran?'),
        content: Text('Hapus "${att.namaFile}" secara permanen?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.statusRejected),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(repositoryProvider).deleteAttachment(issueId, att.id);
      invalidateAfterIssueMutation(ref, issueId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lampiran berhasil dihapus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorMapper.getMessage(e)), backgroundColor: AppColors.statusRejected),
        );
      }
    }
  }

  // Kolom Tulis Komentar Menempel di Bawah (Sticky Comment Bar)
  Widget _buildBottomCommentBar() {
    final isDark = AppColors.isDark(context);

    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 10,
        bottom: MediaQuery.of(context).viewInsets.bottom > 0
            ? MediaQuery.of(context).viewInsets.bottom + 10
            : MediaQuery.of(context).padding.bottom + 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(context),
        border: Border(top: BorderSide(color: AppColors.getCardBorder(context))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.getSubtleSurfaceColor(context),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.getCardBorder(context)),
                ),
                child: TextField(
                  controller: _commentController,
                  maxLines: 3,
                  minLines: 1,
                  maxLength: 1000,
                  style: TextStyle(fontSize: 13, color: AppColors.getTextMain(context)),
                  buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                  decoration: InputDecoration(
                    hintText: 'Tulis komentar atau update...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: AppColors.getTextMuted(context),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.getPrimary(context),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: _isSendingComment
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.getOnPrimary(context)),
                      )
                    : Icon(Icons.send_rounded, color: AppColors.getOnPrimary(context), size: 18),
                tooltip: 'Kirim Komentar',
                onPressed: _isSendingComment ? null : _submitComment,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {Widget? trailing}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: AppColors.getTextMuted(context)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context)),
              ),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.getTextMain(context)),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 4),
          Flexible(child: trailing),
        ],
      ],
    );
  }
}

enum _TimelineItemType {
  transition,
  systemComment,
  userComment,
}

class _TimelineItem {
  final String id;
  final DateTime time;
  final String rawTimeStr;
  final _TimelineItemType type;
  final String title;
  final String content;
  final String author;
  final String? statusBaru;

  _TimelineItem({
    required this.id,
    required this.time,
    required this.rawTimeStr,
    required this.type,
    required this.title,
    required this.content,
    required this.author,
    this.statusBaru,
  });
}
