import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_util.dart';
import '../../core/utils/icon_util.dart';
import '../../data/models/models.dart';
import 'badges.dart';

class IssueCard extends StatefulWidget {
  final OrderIssue issue;
  final VoidCallback onTap;
  final VoidCallback? onQuickAction;
  final bool isSelectionMode;
  final bool isSelected;
  final ValueChanged<bool?>? onToggleSelect;
  final bool canModify;
  final bool isAdmin;
  final VoidCallback? onOpenTransitionModal;
  final VoidCallback? onEdit;
  final VoidCallback? onArchive;
  final VoidCallback? onDelete;
  final VoidCallback? onViewOrder;
  final VoidCallback? onShareWhatsApp;
  final bool isMasterDetailActive;

  const IssueCard({
    super.key,
    required this.issue,
    required this.onTap,
    this.onQuickAction,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onToggleSelect,
    this.canModify = true,
    this.isAdmin = false,
    this.onOpenTransitionModal,
    this.onEdit,
    this.onArchive,
    this.onDelete,
    this.onViewOrder,
    this.onShareWhatsApp,
    this.isMasterDetailActive = false,
  });

  @override
  State<IssueCard> createState() => _IssueCardState();
}

class _IssueCardState extends State<IssueCard> {
  bool _isHovered = false;
  Offset? _lastTapPosition;

  bool get _isWebOrDesktop =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux;

  List<PopupMenuEntry<String>> _buildMenuItems(BuildContext context) {
    final isDone = widget.issue.status == 'selesai' || widget.issue.status == 'ditolak';
    final isBaru = widget.issue.status == 'baru';

    return [
      if (widget.canModify && !isDone)
        const PopupMenuItem<String>(
          value: 'ubah_status',
          child: Row(
            children: [
              Icon(Icons.swap_horiz_rounded, size: 18),
              SizedBox(width: 8),
              Text('Ubah status'),
            ],
          ),
        ),
      if (widget.canModify && !isDone && widget.onEdit != null)
        const PopupMenuItem<String>(
          value: 'edit_kendala',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 18),
              SizedBox(width: 8),
              Text('Edit kendala'),
            ],
          ),
        ),
      const PopupMenuItem<String>(
        value: 'pilih',
        child: Row(
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 18),
            SizedBox(width: 8),
            Text('Pilih'),
          ],
        ),
      ),
      const PopupMenuItem<String>(
        value: 'lihat_pesanan',
        child: Row(
          children: [
            Icon(Icons.receipt_long_rounded, size: 18),
            SizedBox(width: 8),
            Text('Lihat pesanan'),
          ],
        ),
      ),
      const PopupMenuItem<String>(
        value: 'whatsapp',
        child: Row(
          children: [
            Icon(Icons.share_rounded, size: 18, color: Color(0xFF1EBE5D)),
            SizedBox(width: 8),
            Text('Bagikan ke WhatsApp'),
          ],
        ),
      ),
      if (widget.isAdmin && widget.onArchive != null)
        PopupMenuItem<String>(
          value: 'arsip',
          child: Row(
            children: [
              Icon(
                widget.issue.isArchived ? Icons.unarchive_outlined : Icons.archive_outlined,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(widget.issue.isArchived ? 'Pulihkan dari arsip' : 'Arsipkan'),
            ],
          ),
        ),
      if (widget.isAdmin && isBaru && widget.onDelete != null)
        const PopupMenuItem<String>(
          value: 'hapus',
          child: Row(
            children: [
              Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.statusRejected),
              SizedBox(width: 8),
              Text('Hapus permanen', style: TextStyle(color: AppColors.statusRejected)),
            ],
          ),
        ),
    ];
  }

  void _handleMenuAction(BuildContext context, String value) {
    switch (value) {
      case 'ubah_status':
        widget.onOpenTransitionModal?.call();
        break;
      case 'edit_kendala':
        widget.onEdit?.call();
        break;
      case 'pilih':
        widget.onToggleSelect?.call(true);
        break;
      case 'lihat_pesanan':
        widget.onViewOrder?.call();
        break;
      case 'whatsapp':
        widget.onShareWhatsApp?.call();
        break;
      case 'arsip':
        widget.onArchive?.call();
        break;
      case 'hapus':
        widget.onDelete?.call();
        break;
    }
  }

  void _showContextMenu(BuildContext context, Offset position) {
    final RenderBox? overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;

    showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: _buildMenuItems(context),
    ).then((value) {
      if (value != null && context.mounted) {
        _handleMenuAction(context, value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final priorityColor = AppColors.getPriorityColor(widget.issue.prioritas);
    final isDone = widget.issue.status == 'selesai' || widget.issue.status == 'ditolak';
    final showCheckbox = widget.isSelectionMode || (_isWebOrDesktop && _isHovered);

    final brand = AppColors.brand(context);
    final cardRadius = brand.cardRadius;
    return Dismissible(
      key: Key('issue_${widget.issue.id}'),
      direction: (isDone || !widget.canModify) ? DismissDirection.none : DismissDirection.startToEnd,
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: brand.primary,
          borderRadius: BorderRadius.circular(cardRadius),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Icon(Icons.swap_horiz_rounded, color: brand.onPrimary, size: 28),
            const SizedBox(width: 8),
            Text(
              'Ubah Status',
              style: TextStyle(color: brand.onPrimary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (widget.onQuickAction != null) {
          widget.onQuickAction!();
        }
        return false; // Jangan hapus kartu dari list, hanya trigger action
      },
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: widget.isMasterDetailActive
                ? brand.primaryContainer
                : AppColors.getCardColor(context),
            borderRadius: BorderRadius.circular(cardRadius),
            boxShadow: AppColors.cardShadow(context),
            border: Border.all(
              color: widget.isMasterDetailActive
                  ? brand.primary
                  : (widget.issue.isOverdue
                      ? AppColors.statusRejected.withValues(alpha: 0.5)
                      : AppColors.getCardBorder(context).withValues(alpha: 0.8)),
              width: widget.isMasterDetailActive ? 1.5 : (widget.issue.isOverdue ? 1.5 : 1),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(cardRadius),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Strip Prioritas Vertikal 5px di tepi kiri
                  Container(
                    width: 5,
                    color: priorityColor,
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: widget.onTap,
                      onLongPress: widget.onQuickAction,
                      onSecondaryTapDown: (details) {
                        _lastTapPosition = details.globalPosition;
                      },
                      onSecondaryTap: () {
                        if (_lastTapPosition != null) {
                          _showContextMenu(context, _lastTapPosition!);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Band 1: Kode Kendala + Status + Menu
                            Row(
                              children: [
                                if (showCheckbox) ...[
                                  SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: Checkbox(
                                      value: widget.isSelectionMode ? widget.isSelected : false,
                                      activeColor: brand.primary,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                      onChanged: (val) {
                                        widget.onToggleSelect?.call(val ?? false);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Expanded(
                                  child: Text(
                                    widget.issue.kodeKendala,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                      color: brand.primary,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                StatusBadge(status: widget.issue.status),
                                PopupMenuButton<String>(
                                  icon: Icon(
                                    Icons.more_vert_rounded,
                                    size: 19,
                                    color: AppColors.getTextMuted(context),
                                  ),
                                  tooltip: 'Menu Cepat',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onSelected: (val) => _handleMenuAction(context, val),
                                  itemBuilder: (context) => _buildMenuItems(context),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Band 2: Judul Kendala
                            Text(
                              widget.issue.judul,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.getTextMain(context),
                                height: 1.35,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),

                            // Resi Shopee/TikTok, Prioritas & Kategori
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                PriorityBadge(prioritas: widget.issue.prioritas),
                                Container(
                                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 80),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: brand.subtleSurface,
                                    border: Border.all(color: brand.cardBorder),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.local_shipping_outlined, size: 12, color: brand.textMuted),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          widget.issue.kodePesanan,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.getTextMain(context),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 80),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.fromHex(widget.issue.categoryWarnaHex).withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        IconUtil.getIcon(widget.issue.categoryIkon),
                                        size: 12,
                                        color: AppColors.fromHex(widget.issue.categoryWarnaHex),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          widget.issue.categoryNama,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.fromHex(widget.issue.categoryWarnaHex),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Band 3: Footer Strip (Petugas + Tenggat SLA)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                color: brand.subtleSurface,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.person_outline_rounded, size: 14, color: brand.textMuted),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      widget.issue.assignedNama,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: brand.textMain,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: widget.issue.isOverdue
                                            ? AppColors.statusRejected.withValues(alpha: 0.14)
                                            : brand.surface,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            widget.issue.isOverdue
                                                ? Icons.error_outline_rounded
                                                : Icons.schedule_rounded,
                                            size: 12,
                                            color: widget.issue.isOverdue
                                                ? AppColors.statusRejected
                                                : brand.textMuted,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              DateUtil.formatRelativeSLA(widget.issue.tenggatAt, isCompleted: isDone),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: widget.issue.isOverdue ? FontWeight.w700 : FontWeight.w600,
                                                color: widget.issue.isOverdue
                                                    ? AppColors.statusRejected
                                                    : brand.textMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
