import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/icon_util.dart';
import '../../providers/app_providers.dart';

class FilterBottomSheet extends ConsumerStatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  ConsumerState<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends ConsumerState<FilterBottomSheet> {
  String? _selectedStatus;
  String? _selectedPrioritas;
  int? _selectedCategory;
  dynamic _selectedAssignedTo; // null, 'unassigned', 'me', atau int
  String? _selectedAssignedLabel;
  String _sortBy = 'created_at';
  String _order = 'desc';
  bool? _isOverdue;
  bool? _isArchived;
  String? _fromDate;
  String? _toDate;

  final List<String> _statuses = ['baru', 'sedang_diproses', 'menunggu_informasi', 'selesai', 'ditolak'];
  final List<String> _prioritasList = ['rendah', 'sedang', 'tinggi', 'kritis'];

  static const List<Map<String, String>> _sortPresets = [
    {'key': 'terbaru', 'label': 'Terbaru', 'sortBy': 'created_at', 'order': 'desc'},
    {'key': 'terlama', 'label': 'Terlama', 'sortBy': 'created_at', 'order': 'asc'},
    {'key': 'tenggat', 'label': 'Tenggat terdekat', 'sortBy': 'tenggat_at', 'order': 'asc'},
    {'key': 'prioritas', 'label': 'Prioritas tertinggi', 'sortBy': 'prioritas', 'order': 'desc'},
    {'key': 'status', 'label': 'Status', 'sortBy': 'status', 'order': 'asc'},
  ];

  String get _currentSortPresetKey {
    if (_sortBy == 'created_at' && _order == 'asc') return 'terlama';
    if (_sortBy == 'tenggat_at') return 'tenggat';
    if (_sortBy == 'prioritas') return 'prioritas';
    if (_sortBy == 'status') return 'status';
    return 'terbaru';
  }

  @override
  void initState() {
    super.initState();
    final filter = ref.read(issueFilterProvider);
    _selectedStatus = filter.status;
    _selectedPrioritas = filter.prioritas;
    _selectedCategory = filter.categoryId;
    _selectedAssignedTo = filter.assignedTo;
    _selectedAssignedLabel = filter.assignedToLabel;
    _sortBy = filter.sortBy;
    _order = filter.order;
    _isOverdue = filter.isOverdue;
    _isArchived = filter.isArchived;
    _fromDate = filter.from;
    _toDate = filter.to;
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final initialStart = _fromDate != null ? DateTime.tryParse(_fromDate!) : null;
    final initialEnd = _toDate != null ? DateTime.tryParse(_toDate!) : null;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initialDateRange: initialStart != null && initialEnd != null
          ? DateTimeRange(start: initialStart, end: initialEnd)
          : null,
    );
    if (picked != null && mounted) {
      setState(() {
        _fromDate = DateFormat('yyyy-MM-dd').format(picked.start);
        _toDate = DateFormat('yyyy-MM-dd').format(picked.end);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final usersAsync = ref.watch(activeUsersListProvider);
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brand(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle Bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF475569) : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Filter Kendala Pesanan',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.getTextMain(context)),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedStatus = null;
                      _selectedPrioritas = null;
                      _selectedCategory = null;
                      _selectedAssignedTo = null;
                      _selectedAssignedLabel = null;
                      _sortBy = 'created_at';
                      _order = 'desc';
                      _isOverdue = null;
                      _isArchived = null;
                      _fromDate = null;
                      _toDate = null;
                    });
                  },
                  child: const Text('Reset', style: TextStyle(color: AppColors.statusRejected)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Status Filter Chips
            Text('Status', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.getTextMuted(context))),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _statuses.map((st) {
                final isSelected = _selectedStatus == st;
                final color = AppColors.getStatusColor(st);
                return ChoiceChip(
                  label: Text(IconUtil.getStatusLabel(st)),
                  selected: isSelected,
                  selectedColor: color.withValues(alpha: isDark ? 0.35 : 0.2),
                  backgroundColor: AppColors.getCardColor(context),
                  labelStyle: TextStyle(
                    color: isSelected ? (isDark ? Colors.white : color) : AppColors.getTextMain(context),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                  onSelected: (val) {
                    setState(() => _selectedStatus = val ? st : null);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Prioritas Filter Chips
            Text('Prioritas', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.getTextMuted(context))),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _prioritasList.map((pr) {
                final isSelected = _selectedPrioritas == pr;
                final color = AppColors.getPriorityColor(pr);
                return ChoiceChip(
                  label: Text(IconUtil.getPriorityLabel(pr)),
                  selected: isSelected,
                  selectedColor: color.withValues(alpha: isDark ? 0.35 : 0.2),
                  backgroundColor: AppColors.getCardColor(context),
                  labelStyle: TextStyle(
                    color: isSelected ? (isDark ? Colors.white : color) : AppColors.getTextMain(context),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                  onSelected: (val) {
                    setState(() => _selectedPrioritas = val ? pr : null);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Overdue Toggle Switch
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.alarm_on_rounded, size: 18, color: AppColors.statusRejected),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Hanya yang Melewati Tenggat (Overdue)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.getTextMain(context)),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _isOverdue ?? false,
                  activeThumbColor: AppColors.statusRejected,
                  onChanged: (val) {
                    setState(() => _isOverdue = val ? true : null);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Tampilkan Arsip Toggle Switch
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(Icons.archive_outlined, size: 18, color: AppColors.getTextMuted(context)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Tampilkan arsip',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.getTextMain(context)),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _isArchived ?? false,
                  activeThumbColor: AppColors.getPrimary(context),
                  onChanged: (val) {
                    setState(() => _isArchived = val ? true : null);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Rentang Tanggal (from / to)
            Text('Rentang Tanggal', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.getTextMuted(context))),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDateRange,
                    icon: const Icon(Icons.date_range_rounded, size: 18),
                    label: Text(
                      _fromDate != null && _toDate != null
                          ? '$_fromDate s/d $_toDate'
                          : 'Pilih Rentang Tanggal',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (_fromDate != null || _toDate != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Hapus rentang tanggal',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() {
                      _fromDate = null;
                      _toDate = null;
                    }),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Kategori Dropdown
            Text('Kategori Masalah', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.getTextMuted(context))),
            const SizedBox(height: 8),
            categoriesAsync.when(
              data: (cats) => DropdownButtonFormField<int>(
                initialValue: _selectedCategory,
                dropdownColor: AppColors.getCardColor(context),
                decoration: InputDecoration(
                  hintText: 'Semua Kategori',
                  hintStyle: TextStyle(color: isDark ? Colors.white54 : AppColors.textMuted),
                ),
                items: [
                  DropdownMenuItem<int>(
                    value: null,
                    child: Text('Semua Kategori', style: TextStyle(color: AppColors.getTextMain(context))),
                  ),
                  ...cats.map((c) => DropdownMenuItem<int>(
                    value: c.id,
                    child: Text(c.nama, style: TextStyle(color: AppColors.getTextMain(context))),
                  )),
                ],
                onChanged: (val) => setState(() => _selectedCategory = val),
              ),
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const SizedBox(),
            ),
            const SizedBox(height: 16),

            // Petugas Dropdown
            Text('Petugas', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: brand.textMuted)),
            const SizedBox(height: 8),
            usersAsync.when(
              data: (users) {
                final validValues = <String>{'all', 'unassigned', ...users.map((u) => 'user:${u.id}')};
                String currentVal = 'all';
                if (_selectedAssignedTo == 'unassigned') {
                  currentVal = 'unassigned';
                } else if (_selectedAssignedTo is int && validValues.contains('user:$_selectedAssignedTo')) {
                  currentVal = 'user:$_selectedAssignedTo';
                }

                return DropdownButtonFormField<String>(
                  key: const Key('filter_assigned_dropdown'),
                  initialValue: currentVal,
                  isExpanded: true,
                  dropdownColor: brand.surface,
                  items: [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text('Semua Petugas', style: TextStyle(color: brand.textMain)),
                    ),
                    DropdownMenuItem(
                      value: 'unassigned',
                      child: Text('Belum Ditugaskan', style: TextStyle(color: brand.textMain)),
                    ),
                    ...users.map(
                      (u) => DropdownMenuItem(
                        value: 'user:${u.id}',
                        child: Text(
                          u.nama,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: brand.textMain),
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    setState(() {
                      if (val == null || val == 'all') {
                        _selectedAssignedTo = null;
                        _selectedAssignedLabel = null;
                      } else if (val == 'unassigned') {
                        _selectedAssignedTo = 'unassigned';
                        _selectedAssignedLabel = 'Belum Ditugaskan';
                      } else if (val.startsWith('user:')) {
                        final id = int.tryParse(val.substring(5));
                        _selectedAssignedTo = id;
                        _selectedAssignedLabel = users.where((u) => u.id == id).map((u) => u.nama).firstOrNull;
                      }
                    });
                  },
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => DropdownButtonFormField<String>(
                key: const Key('filter_assigned_dropdown'),
                initialValue: _selectedAssignedTo == 'unassigned' ? 'unassigned' : 'all',
                isExpanded: true,
                dropdownColor: brand.surface,
                items: [
                  DropdownMenuItem(value: 'all', child: Text('Semua Petugas', style: TextStyle(color: brand.textMain))),
                  DropdownMenuItem(value: 'unassigned', child: Text('Belum Ditugaskan', style: TextStyle(color: brand.textMain))),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedAssignedTo = val == 'unassigned' ? 'unassigned' : null;
                    _selectedAssignedLabel = val == 'unassigned' ? 'Belum Ditugaskan' : null;
                  });
                },
              ),
            ),
            const SizedBox(height: 16),

            // Urutkan Dropdown + Toggle Arah
            Text('Urutkan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: brand.textMuted)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: const Key('filter_sort_dropdown'),
                    initialValue: _currentSortPresetKey,
                    isExpanded: true,
                    dropdownColor: brand.surface,
                    items: _sortPresets
                        .map(
                          (preset) => DropdownMenuItem<String>(
                            value: preset['key'],
                            child: Text(
                              preset['label']!,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: brand.textMain),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      final match = _sortPresets.firstWhere((p) => p['key'] == val);
                      setState(() {
                        _sortBy = match['sortBy']!;
                        _order = match['order']!;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: _order == 'asc' ? 'Urutan Naik (ASC)' : 'Urutan Turun (DESC)',
                  child: OutlinedButton.icon(
                    key: const Key('filter_sort_order_toggle'),
                    onPressed: () {
                      setState(() {
                        _order = _order == 'asc' ? 'desc' : 'asc';
                      });
                    },
                    icon: Icon(
                      _order == 'asc' ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                      size: 16,
                    ),
                    label: Text(_order == 'asc' ? 'Naik' : 'Turun'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Terapkan Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  ref.read(issueFilterProvider.notifier).updateFilter((state) => state.copyWith(
                    status: _selectedStatus,
                    prioritas: _selectedPrioritas,
                    categoryId: _selectedCategory,
                    assignedTo: _selectedAssignedTo,
                    assignedToLabel: _selectedAssignedLabel,
                    sortBy: _sortBy,
                    order: _order,
                    isOverdue: _isOverdue,
                    isArchived: _isArchived,
                    from: _fromDate,
                    to: _toDate,
                    clearStatus: _selectedStatus == null,
                    clearPrioritas: _selectedPrioritas == null,
                    clearCategory: _selectedCategory == null,
                    clearAssigned: _selectedAssignedTo == null,
                    clearOverdue: _isOverdue == null,
                    clearArchived: _isArchived == null,
                    clearFrom: _fromDate == null,
                    clearTo: _toDate == null,
                  ));
                  Navigator.pop(context);
                },
                child: const Text('Terapkan Filter'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
