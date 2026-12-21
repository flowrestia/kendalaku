import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';
import '../widgets/design_system.dart';
import '../widgets/filter_bottom_sheet.dart';
import '../widgets/issue_actions_helper.dart';
import '../widgets/issue_card.dart';
import '../widgets/status_transition_modal.dart';
import '../widgets/whatsapp_preview_sheet.dart';
import '../widgets/error_view.dart';
import 'issue_detail_screen.dart';

class IssuesListScreen extends ConsumerStatefulWidget {
  const IssuesListScreen({super.key});

  @override
  ConsumerState<IssuesListScreen> createState() => _IssuesListScreenState();
}

class _IssuesListScreenState extends ConsumerState<IssuesListScreen> {
  final _searchController = TextEditingController();
  bool _isSelectionMode = false;
  final Set<int> _selectedIds = {};
  int? _lastSelectedIndex;
  int? _selectedDetailIssueId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openWhatsAppShare() {
    final activeFilter = ref.read(issueFilterProvider);
    WhatsAppPreviewSheet.show(
      context,
      selectedIds: _isSelectionMode && _selectedIds.isNotEmpty ? _selectedIds.toList() : null,
      activeFilter: activeFilter,
    );
  }

  void _toggleSelectAll(List<OrderIssue> items) {
    setState(() {
      if (_selectedIds.length == items.length) {
        _selectedIds.clear();
      } else {
        _selectedIds.addAll(items.map((e) => e.id));
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
      _lastSelectedIndex = null;
    });
  }

  void _openFilter() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FilterBottomSheet(),
    );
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
          await repo.transitionStatus(
            id: issue.id,
            statusBaru: nextStatus,
            catatanTindakan: tindakan,
            catatanPenyelesaian: penyelesaian,
          );
          invalidateAfterIssueMutation(ref, issue.id);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Status kendala ${issue.kodeKendala} berhasil diubah ke $nextStatus'),
                backgroundColor: AppColors.statusResolved,
              ),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final issuesAsync = ref.watch(issuesListProvider);
    final filter = ref.watch(issueFilterProvider);
    final authState = ref.watch(authProvider);

    final isDefaultSort = filter.sortBy == 'created_at' && filter.order == 'desc';
    final hasActiveFilters = filter.status != null ||
        filter.prioritas != null ||
        filter.categoryId != null ||
        filter.assignedTo != null ||
        filter.from != null ||
        filter.to != null ||
        (filter.isArchived ?? false) ||
        (filter.isOverdue ?? false) ||
        !isDefaultSort;

    final userId = authState.user?.id;
    final isSemuaActive = filter.status == null &&
        filter.prioritas == null &&
        (filter.isOverdue == null || filter.isOverdue == false) &&
        filter.assignedTo == null &&
        isDefaultSort;
    final isOverdueActive = filter.isOverdue == true;
    final isHighPriorityActive = filter.prioritas == 'tinggi,kritis';
    final isMyIssuesActive = filter.assignedTo == 'me' || (userId != null && filter.assignedTo == userId);

    final isDark = AppColors.isDark(context);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      body: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
            if (_isSelectionMode) {
              _exitSelectionMode();
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: AppColors.getBackgroundGradient(context),
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(issuesListProvider);
              },
              child: isWide
                  ? _buildWideMasterDetailLayout(
                      issuesAsync: issuesAsync,
                      hasActiveFilters: hasActiveFilters,
                      isSemuaActive: isSemuaActive,
                      isOverdueActive: isOverdueActive,
                      isHighPriorityActive: isHighPriorityActive,
                      isMyIssuesActive: isMyIssuesActive,
                      filter: filter,
                    )
                  : _buildMobileLayout(
                      issuesAsync: issuesAsync,
                      hasActiveFilters: hasActiveFilters,
                      isSemuaActive: isSemuaActive,
                      isOverdueActive: isOverdueActive,
                      isHighPriorityActive: isHighPriorityActive,
                      isMyIssuesActive: isMyIssuesActive,
                      filter: filter,
                      authState: authState,
                      isDark: isDark,
                    ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _isSelectionMode
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.getCardColor(context),
                border: Border(
                  top: BorderSide(
                    color: AppColors.getCardBorder(context).withValues(alpha: 0.8),
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _openWhatsAppShare,
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: Text(
                          _selectedIds.isNotEmpty
                              ? 'Kirim ${_selectedIds.length} terpilih'
                              : 'Kirim hasil filter',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1EBE5D),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      floatingActionButton: (_isSelectionMode || isWide)
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.getPrimary(context),
              foregroundColor: AppColors.getOnPrimary(context),
              elevation: 4,
              icon: const Icon(Icons.add_task_rounded),
              label: const Text('+ Lapor Kendala', style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: () {
                context.push('/issues/create');
              },
            ),
    );
  }

  // Layout Mobile (< 900px): 1 Kolom Vertikal Penuh
  Widget _buildMobileLayout({
    required AsyncValue<Map<String, dynamic>> issuesAsync,
    required bool hasActiveFilters,
    required bool isSemuaActive,
    required bool isOverdueActive,
    required bool isHighPriorityActive,
    required bool isMyIssuesActive,
    required IssueFilterState filter,
    required AuthState authState,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header Card Learnova style
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.getCardColor(context),
            borderRadius: BorderRadius.circular(AppColors.getCardRadius(context)),
            border: Border.all(color: AppColors.getCardBorder(context).withValues(alpha: 0.7)),
            boxShadow: AppColors.cardShadow(context),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: AppColors.getHeroGradient(context),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.getPrimary(context).withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.assignment_late_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KendalaKu',
                                style: AppTheme.brandScriptStyle(
                                  context,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  color: AppColors.getTextMain(context),
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                authState.user != null ? 'Halo, ${authState.user!.nama}' : 'Daftar Kendala Pesanan',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.getTextMuted(context),
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    children: [
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366).withValues(alpha: 0.15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.share_rounded, size: 20, color: Color(0xFF1EBE5D)),
                        tooltip: 'Kirim ke WhatsApp',
                        onPressed: _openWhatsAppShare,
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: hasActiveFilters
                              ? AppColors.getPrimaryContainer(context)
                              : AppColors.getCardBorder(context).withValues(alpha: 0.2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              Icons.tune_rounded,
                              size: 20,
                              color: hasActiveFilters ? AppColors.getPrimary(context) : AppColors.getTextMain(context),
                            ),
                            if (hasActiveFilters)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.accentAmber,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        tooltip: 'Filter Detail',
                        onPressed: _openFilter,
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: isDark ? AppColors.surfaceDark : AppColors.getCardBorder(context).withValues(alpha: 0.2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: Icon(Icons.logout_rounded, size: 20, color: AppColors.getTextMuted(context)),
                        tooltip: 'Keluar',
                        onPressed: () async {
                          await ref.read(authProvider.notifier).logout();
                          if (mounted) context.go('/login');
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Search Bar
              TextField(
                controller: _searchController,
                style: TextStyle(color: AppColors.getTextMain(context)),
                decoration: InputDecoration(
                  hintText: 'Cari kode, judul, atau invoice...',
                  hintStyle: TextStyle(
                    color: isDark ? Colors.white54 : AppColors.textMuted,
                    fontSize: 13,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: isDark ? Colors.white70 : AppColors.textMuted,
                  ),
                  fillColor: isDark ? const Color(0xFF131D31) : AppColors.backgroundLight,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear_rounded,
                            size: 18,
                            color: isDark ? Colors.white70 : AppColors.textMuted,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(search: ''));
                          },
                        )
                      : null,
                ),
                onSubmitted: (val) {
                  ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(search: val.trim()));
                },
              ),
            ],
          ),
        ),

        // Quick Filter Chips
        _buildFilterChipsRow(
          isSemuaActive: isSemuaActive,
          isOverdueActive: isOverdueActive,
          isHighPriorityActive: isHighPriorityActive,
          isMyIssuesActive: isMyIssuesActive,
        ),

        // Active filter badge bar
        if (hasActiveFilters) _buildActiveFilterBar(filter),

        const SizedBox(height: 6),

        // Issues List Content
        Expanded(
          child: issuesAsync.when(
            data: (res) {
              final items = (res['items'] as List<OrderIssue>?) ?? const [];
              final total = res['total'] as int? ?? items.length;

              if (items.isEmpty) {
                return _buildEmptyState(isMyIssuesActive);
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildListControlBar(items, total),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 88),
                      itemCount: items.length + (items.length < total ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= items.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Center(
                              child: OutlinedButton.icon(
                                onPressed: () => ref.read(issueLimitProvider.notifier).loadMore(),
                                icon: const Icon(Icons.expand_more_rounded),
                                label: Text('Muat lebih banyak (${items.length} / $total)'),
                              ),
                            ),
                          );
                        }
                        final issue = items[index];
                        final delayMs = (index * 30).clamp(0, 300);
                        final isSelected = _selectedIds.contains(issue.id);
                        final currentUser = authState.user;
                        final isAdmin = currentUser?.role == 'admin';
                        final isAssignedToMe = currentUser != null && issue.assignedTo == currentUser.id;
                        final canModify = isAdmin || isAssignedToMe;

                        return TweenAnimationBuilder<double>(
                          duration: Duration(milliseconds: 250 + delayMs),
                          tween: Tween(begin: 0.0, end: 1.0),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, child) {
                            return Opacity(
                              opacity: value,
                              child: Transform.translate(
                                offset: Offset(0, 14 * (1 - value)),
                                child: child,
                              ),
                            );
                          },
                          child: IssueCard(
                            issue: issue,
                            isSelectionMode: _isSelectionMode,
                            isSelected: isSelected,
                            canModify: canModify,
                            isAdmin: isAdmin,
                            onToggleSelect: (val) {
                              setState(() {
                                if (val == true) {
                                  _isSelectionMode = true;
                                  _selectedIds.add(issue.id);
                                } else {
                                  _selectedIds.remove(issue.id);
                                }
                              });
                            },
                            onTap: () {
                              if (_isSelectionMode) {
                                final isShiftPressed = HardwareKeyboard.instance.isShiftPressed;
                                setState(() {
                                  if (isShiftPressed && _lastSelectedIndex != null) {
                                    final start = _lastSelectedIndex! < index ? _lastSelectedIndex! : index;
                                    final end = _lastSelectedIndex! > index ? _lastSelectedIndex! : index;
                                    for (int i = start; i <= end; i++) {
                                      _selectedIds.add(items[i].id);
                                    }
                                  } else {
                                    if (isSelected) {
                                      _selectedIds.remove(issue.id);
                                    } else {
                                      _selectedIds.add(issue.id);
                                    }
                                  }
                                  _lastSelectedIndex = index;
                                });
                              } else {
                                context.push('/issues/${issue.id}');
                              }
                            },
                            onQuickAction: () {
                              if (!_isSelectionMode) {
                                setState(() {
                                  _isSelectionMode = true;
                                  _selectedIds.add(issue.id);
                                });
                              } else {
                                _openTransitionModal(issue);
                              }
                            },
                            onOpenTransitionModal: () => _openTransitionModal(issue),
                            onEdit: () => IssueEditModal.show(context, issue: issue),
                            onArchive: () => IssueActionDialogs.confirmArchive(context, ref, issue),
                            onDelete: () => IssueActionDialogs.confirmDelete(context, ref, issue),
                            onViewOrder: () => context.push('/issues/${issue.id}'),
                            onShareWhatsApp: () => WhatsAppPreviewSheet.show(
                              context,
                              singleIssue: issue,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => ErrorView.fromException(
              error: err,
              onRetry: () => ref.invalidate(issuesListProvider),
            ),
          ),
        ),
      ],
    );
  }

  // Layout Wide (>= 900px): Master-Detail 2 Panel
  Widget _buildWideMasterDetailLayout({
    required AsyncValue<Map<String, dynamic>> issuesAsync,
    required bool hasActiveFilters,
    required bool isSemuaActive,
    required bool isOverdueActive,
    required bool isHighPriorityActive,
    required bool isMyIssuesActive,
    required IssueFilterState filter,
  }) {
    final isDark = AppColors.isDark(context);
    final authState = ref.watch(authProvider);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Panel Kiri (~400px): Search, Filter Chips, dan Daftar Kartu Kendala
        SizedBox(
          width: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search & Filter header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        style: TextStyle(color: AppColors.getTextMain(context), fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Cari kendala...',
                          hintStyle: TextStyle(
                            color: isDark ? Colors.white54 : AppColors.textMuted,
                            fontSize: 13,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: isDark ? Colors.white70 : AppColors.textMuted,
                          ),
                          fillColor: isDark ? const Color(0xFF131D31) : AppColors.getCardColor(context),
                          filled: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 16),
                                  onPressed: () {
                                    _searchController.clear();
                                    ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(search: ''));
                                  },
                                )
                              : null,
                        ),
                        onSubmitted: (val) {
                          ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(search: val.trim()));
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: hasActiveFilters ? AppColors.getPrimaryContainer(context) : AppColors.getCardColor(context),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: AppColors.getCardBorder(context)),
                        ),
                      ),
                      icon: Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: hasActiveFilters ? AppColors.getPrimary(context) : AppColors.getTextMain(context),
                      ),
                      tooltip: 'Filter Detail',
                      onPressed: _openFilter,
                    ),
                  ],
                ),
              ),

              // Filter Chips
              _buildFilterChipsRow(
                isSemuaActive: isSemuaActive,
                isOverdueActive: isOverdueActive,
                isHighPriorityActive: isHighPriorityActive,
                isMyIssuesActive: isMyIssuesActive,
              ),

              if (hasActiveFilters) _buildActiveFilterBar(filter),

              const SizedBox(height: 4),

              // List of Issues
              Expanded(
                child: issuesAsync.when(
                  data: (res) {
                    final items = (res['items'] as List<OrderIssue>?) ?? const [];
                    final total = res['total'] as int? ?? items.length;

                    if (items.isEmpty) {
                      return _buildEmptyState(isMyIssuesActive);
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildListControlBar(items, total),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                            itemCount: items.length + (items.length < total ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= items.length) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  child: Center(
                                    child: OutlinedButton.icon(
                                      onPressed: () => ref.read(issueLimitProvider.notifier).loadMore(),
                                      icon: const Icon(Icons.expand_more_rounded),
                                      label: Text('Muat lebih banyak (${items.length} / $total)'),
                                    ),
                                  ),
                                );
                              }
                              final issue = items[index];
                              final isSelected = _selectedIds.contains(issue.id);
                              final currentUser = authState.user;
                              final isAdmin = currentUser?.role == 'admin';
                              final isAssignedToMe = currentUser != null && issue.assignedTo == currentUser.id;
                              final canModify = isAdmin || isAssignedToMe;
                              final isCurrentMasterDetail = _selectedDetailIssueId == issue.id;

                              return IssueCard(
                                issue: issue,
                                isSelectionMode: _isSelectionMode,
                                isSelected: isSelected,
                                isMasterDetailActive: isCurrentMasterDetail,
                                canModify: canModify,
                                isAdmin: isAdmin,
                                onToggleSelect: (val) {
                                  setState(() {
                                    if (val == true) {
                                      _isSelectionMode = true;
                                      _selectedIds.add(issue.id);
                                    } else {
                                      _selectedIds.remove(issue.id);
                                    }
                                  });
                                },
                                onTap: () {
                                  if (_isSelectionMode) {
                                    final isShiftPressed = HardwareKeyboard.instance.isShiftPressed;
                                    setState(() {
                                      if (isShiftPressed && _lastSelectedIndex != null) {
                                        final start = _lastSelectedIndex! < index ? _lastSelectedIndex! : index;
                                        final end = _lastSelectedIndex! > index ? _lastSelectedIndex! : index;
                                        for (int i = start; i <= end; i++) {
                                          _selectedIds.add(items[i].id);
                                        }
                                      } else {
                                        if (isSelected) {
                                          _selectedIds.remove(issue.id);
                                        } else {
                                          _selectedIds.add(issue.id);
                                        }
                                      }
                                      _lastSelectedIndex = index;
                                    });
                                  } else {
                                    setState(() {
                                      _selectedDetailIssueId = issue.id;
                                    });
                                  }
                                },
                                onQuickAction: () {
                                  if (!_isSelectionMode) {
                                    setState(() {
                                      _isSelectionMode = true;
                                      _selectedIds.add(issue.id);
                                    });
                                  } else {
                                    _openTransitionModal(issue);
                                  }
                                },
                                onOpenTransitionModal: () => _openTransitionModal(issue),
                                onEdit: () => IssueEditModal.show(context, issue: issue),
                                onArchive: () => IssueActionDialogs.confirmArchive(context, ref, issue),
                                onDelete: () => IssueActionDialogs.confirmDelete(
                                  context,
                                  ref,
                                  issue,
                                  onSuccess: () {
                                    if (_selectedDetailIssueId == issue.id) {
                                      setState(() => _selectedDetailIssueId = null);
                                    }
                                  },
                                ),
                                onViewOrder: () => setState(() => _selectedDetailIssueId = issue.id),
                                onShareWhatsApp: () => WhatsAppPreviewSheet.show(
                                  context,
                                  singleIssue: issue,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, _) => ErrorView.fromException(
                    error: err,
                    onRetry: () => ref.invalidate(issuesListProvider),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Garis Pembatas Vertikal
        Container(
          width: 1,
          color: AppColors.getCardBorder(context).withValues(alpha: 0.6),
        ),

        // Panel Kanan: Detail Kendala Terpilih
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            decoration: BoxDecoration(
              color: AppColors.getCardColor(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.getCardBorder(context).withValues(alpha: 0.8)),
              boxShadow: AppColors.cardShadow(context),
            ),
            clipBehavior: Clip.antiAlias,
            child: _selectedDetailIssueId != null
                ? IssueDetailPane(
                    key: ValueKey(_selectedDetailIssueId),
                    issueId: _selectedDetailIssueId!,
                    isEmbedded: true,
                    onClose: () => setState(() => _selectedDetailIssueId = null),
                  )
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PastelIconBox(
                            icon: Icons.description_outlined,
                            color: AppColors.getPrimary(context),
                            size: 68,
                            iconSize: 34,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Pilih kendala dari daftar untuk melihat detail lengkap',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.getTextMuted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChipsRow({
    required bool isSemuaActive,
    required bool isOverdueActive,
    required bool isHighPriorityActive,
    required bool isMyIssuesActive,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          _buildQuickFilterChip(
            label: 'Semua',
            icon: Icons.grid_view_rounded,
            isSelected: isSemuaActive,
            onTap: () {
              ref.read(issueFilterProvider.notifier).reset();
            },
          ),
          const SizedBox(width: 8),
          _buildQuickFilterChip(
            label: 'Terlambat',
            icon: Icons.alarm_rounded,
            accentColor: AppColors.statusRejected,
            isSelected: isOverdueActive,
            onTap: () {
              if (isOverdueActive) {
                ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(clearOverdue: true));
              } else {
                ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(isOverdue: true));
              }
            },
          ),
          const SizedBox(width: 8),
          _buildQuickFilterChip(
            label: 'Prioritas Tinggi/Kritis',
            icon: Icons.local_fire_department_rounded,
            accentColor: AppColors.priorityCritical,
            isSelected: isHighPriorityActive,
            onTap: () {
              if (isHighPriorityActive) {
                ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(clearPrioritas: true));
              } else {
                ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(prioritas: 'tinggi,kritis'));
              }
            },
          ),
          const SizedBox(width: 8),
          _buildQuickFilterChip(
            label: 'Milik Saya',
            icon: Icons.person_rounded,
            accentColor: AppColors.accentTeal,
            isSelected: isMyIssuesActive,
            onTap: () {
              if (isMyIssuesActive) {
                ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(clearAssigned: true));
              } else {
                ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(assignedTo: 'me'));
              }
            },
          ),
        ],
      ),
    );
  }

  String _formatSortChipLabel(String sortBy, String order) {
    final dirLabel = order == 'asc' ? 'Naik' : 'Turun';
    switch (sortBy) {
      case 'tenggat_at':
        return 'Urutkan: Tenggat ($dirLabel)';
      case 'prioritas':
        return 'Urutkan: Prioritas ($dirLabel)';
      case 'status':
        return 'Urutkan: Status ($dirLabel)';
      case 'kode_kendala':
        return 'Urutkan: Kode ($dirLabel)';
      default:
        return order == 'asc' ? 'Urutkan: Terlama' : 'Urutkan: Terbaru';
    }
  }

  Widget _buildActiveFilterBar(IssueFilterState filter) {
    final isCustomSort = filter.sortBy != 'created_at' || filter.order != 'desc';
    final assignedText = filter.assignedTo == 'unassigned'
        ? 'Petugas: Belum Ditugaskan'
        : (filter.assignedTo == 'me'
            ? 'Petugas: Saya'
            : (filter.assignedToLabel != null
                ? 'Petugas: ${filter.assignedToLabel}'
                : 'Petugas: #${filter.assignedTo}'));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Wrap(
        spacing: 4,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (filter.status != null)
            _buildFilterChip('Status: ${filter.status}', () {
              ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(clearStatus: true));
            }),
          if (filter.prioritas != null && filter.prioritas != 'tinggi,kritis')
            _buildFilterChip('Prioritas: ${filter.prioritas}', () {
              ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(clearPrioritas: true));
            }),
          if (filter.categoryId != null)
            _buildFilterChip('Kategori Terpilih', () {
              ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(clearCategory: true));
            }),
          if (filter.assignedTo != null)
            _buildFilterChip(assignedText, () {
              ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(clearAssigned: true));
            }),
          if (isCustomSort)
            _buildFilterChip(_formatSortChipLabel(filter.sortBy, filter.order), () {
              ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(resetSort: true));
            }),
          if (filter.isArchived == true)
            _buildFilterChip('Arsip', () {
              ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(clearArchived: true));
            }),
          if (filter.from != null && filter.to != null)
            _buildFilterChip('${filter.from} s/d ${filter.to}', () {
              ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(clearFrom: true, clearTo: true));
            }),
          ActionChip(
            key: const Key('active_filter_reset_chip'),
            label: const Text('Reset', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.statusRejected)),
            visualDensity: VisualDensity.compact,
            side: BorderSide(color: AppColors.statusRejected.withValues(alpha: 0.4)),
            onPressed: () {
              _searchController.clear();
              ref.read(issueFilterProvider.notifier).reset();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildListControlBar(List<OrderIssue> items, int total) {
    final isDark = AppColors.isDark(context);
    final isWebOrDesktop = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;

    final tooltipText = isWebOrDesktop
        ? "Klik 'Pilih' untuk memilih beberapa kendala"
        : "Tekan lama untuk mode pilih";

    final pilihButton = Tooltip(
      message: tooltipText,
      child: TextButton.icon(
        onPressed: () {
          setState(() {
            _isSelectionMode = true;
          });
        },
        icon: const Icon(Icons.checklist_rounded, size: 16),
        label: const Text('Pilih'),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.getPrimary(context),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 460;

          if (isNarrow && !_isSelectionMode) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Menampilkan $total Kendala',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    pilihButton,
                  ],
                ),
                if (!isWebOrDesktop)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      tooltipText,
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
              ],
            );
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (_isSelectionMode)
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => _toggleSelectAll(items),
                      icon: Icon(
                        _selectedIds.length == items.length && items.isNotEmpty
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: 18,
                        color: AppColors.getPrimary(context),
                      ),
                      label: Text(
                        _selectedIds.length == items.length && items.isNotEmpty
                            ? 'Batal Pilih Semua'
                            : 'Pilih Semua',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      '(${_selectedIds.length} dipilih)',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Menampilkan $total Kendala',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(width: 8),
                    pilihButton,
                  ],
                ),
              if (_isSelectionMode)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: _exitSelectionMode,
                      child: const Text('Batal', style: TextStyle(fontSize: 12, color: AppColors.statusRejected)),
                    ),
                    const SizedBox(width: 4),
                    FilledButton.icon(
                      onPressed: _exitSelectionMode,
                      icon: const Icon(Icons.check_rounded, size: 14),
                      label: const Text('Selesai'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.getPrimary(context),
                        foregroundColor: AppColors.getOnPrimary(context),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                )
              else if (!isWebOrDesktop)
                Flexible(
                  child: Text(
                    tooltipText,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(bool isMyIssuesActive) {
    final emptyText = isMyIssuesActive
        ? 'Belum ada kendala yang ditugaskan kepadamu.'
        : 'Belum ada kendala yang cocok dengan filter ini';

    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (AppColors.brand(context).useCourtsideIllustrations)
              const CourtsideBotanicalIllustration(useHeart: false, size: 84)
            else
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.getPrimaryContainer(context),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.getPrimary(context).withValues(alpha: 0.1),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(Icons.inbox_rounded, size: 40, color: AppColors.getPrimary(context)),
              ),
            const SizedBox(height: 16),
            Text(
              emptyText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppColors.getTextMain(context),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                _searchController.clear();
                ref.read(issueFilterProvider.notifier).reset();
              },
              icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
              label: const Text('Reset Filter'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.getPrimary(context),
                side: BorderSide(color: AppColors.getPrimary(context)),
                shape: AppColors.brand(context).usePillButtons
                    ? const StadiumBorder()
                    : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickFilterChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    Color? accentColor,
  }) {
    final brand = AppColors.brand(context);
    final isDark = AppColors.isDark(context);
    final effectiveAccent = accentColor ?? brand.primary;
    final bgActive = effectiveAccent;
    final fgActive = accentColor == null ? brand.onPrimary : Colors.white;
    final bgInactive = AppColors.getCardColor(context);
    final fgInactive = AppColors.getTextMain(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? bgActive : bgInactive,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? effectiveAccent : AppColors.getCardBorder(context).withValues(alpha: 0.8),
              width: 1.2,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: effectiveAccent.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : AppColors.cardShadow(context),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected ? fgActive : (isDark ? Colors.white70 : effectiveAccent),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? fgActive : fgInactive,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, VoidCallback onRemove) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: Chip(
        label: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        deleteIcon: const Icon(Icons.close, size: 14),
        onDeleted: onRemove,
        backgroundColor: AppColors.getCardColor(context),
        side: BorderSide(color: AppColors.getCardBorder(context)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
    );
  }
}
