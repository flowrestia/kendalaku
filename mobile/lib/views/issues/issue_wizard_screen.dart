import 'dart:async';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/utils/icon_util.dart';
import '../../core/utils/issue_draft_storage.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

class IssueWizardScreen extends ConsumerStatefulWidget {
  const IssueWizardScreen({super.key});

  @override
  ConsumerState<IssueWizardScreen> createState() => _IssueWizardScreenState();
}

class _IssueWizardScreenState extends ConsumerState<IssueWizardScreen> {
  int _currentStep = 0;

  // Form State Step 1: Pesanan
  Order? _selectedOrder;
  String _orderSearchQuery = '';

  // Form State Step 2: Kategori & Deskripsi
  ProblemCategory? _selectedCategory;
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();

  // Form State Step 3: Prioritas & Petugas
  String _selectedPrioritas = 'sedang';
  User? _selectedPetugas;
  bool _isSaving = false;
  final List<({String name, Uint8List bytes})> _pendingAttachments = [];

  // Draft Persistence State
  Timer? _draftTimer;
  Map<String, dynamic>? _pendingDraft;
  bool _showDraftBanner = false;
  int? _pendingOrderId;
  int? _pendingCategoryId;
  int? _pendingAssignedToId;
  bool _draftClearedOnSubmit = false;

  int get _currentUserId => ref.read(authProvider).user?.id ?? 0;

  @override
  void initState() {
    super.initState();
    _judulController.addListener(_scheduleDraftSave);
    _deskripsiController.addListener(_scheduleDraftSave);
    _loadDraft();
  }

  Future<void> _loadDraft() async {
    final uid = _currentUserId;
    if (uid <= 0) return;
    final draft = await IssueDraftStorage.load(uid);
    if (draft != null && mounted) {
      setState(() {
        _pendingDraft = draft;
        _showDraftBanner = true;
      });
    }
  }

  void _scheduleDraftSave() {
    if (_draftClearedOnSubmit) return;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 350), _saveDraftNow);
  }

  Future<void> _saveDraftNow() async {
    final uid = _currentUserId;
    if (uid <= 0 || _draftClearedOnSubmit) return;
    final hasAnyData = _selectedOrder != null ||
        _selectedCategory != null ||
        _judulController.text.trim().isNotEmpty ||
        _deskripsiController.text.trim().isNotEmpty ||
        _selectedPetugas != null ||
        _selectedPrioritas != 'sedang';
    if (!hasAnyData) return;

    await IssueDraftStorage.save(uid, {
      'order_id': _selectedOrder?.id ?? _pendingOrderId,
      'category_id': _selectedCategory?.id ?? _pendingCategoryId,
      'judul': _judulController.text,
      'deskripsi': _deskripsiController.text,
      'prioritas': _selectedPrioritas,
      'assigned_to': _selectedPetugas?.id ?? _pendingAssignedToId,
    });
  }

  void _applyPendingDraft() {
    final draft = _pendingDraft;
    if (draft == null) return;
    setState(() {
      _pendingOrderId = draft['order_id'] as int?;
      _pendingCategoryId = draft['category_id'] as int?;
      _pendingAssignedToId = draft['assigned_to'] as int?;
      _judulController.text = (draft['judul'] as String?) ?? '';
      _deskripsiController.text = (draft['deskripsi'] as String?) ?? '';
      final pr = draft['prioritas'] as String?;
      if (pr != null && ['rendah', 'sedang', 'tinggi', 'kritis'].contains(pr)) {
        _selectedPrioritas = pr;
      }
      _showDraftBanner = false;
      _pendingDraft = null;
    });
    _resolvePendingSelections();
  }

  void _resolvePendingSelections() {
    if (_pendingOrderId != null && _selectedOrder == null) {
      final orders = ref.read(ordersProvider).asData?.value;
      final match = orders?.where((o) => o.id == _pendingOrderId).firstOrNull;
      if (match != null) {
        _selectedOrder = match;
        _pendingOrderId = null;
      }
    }
    if (_pendingCategoryId != null && _selectedCategory == null) {
      final cats = ref.read(categoriesProvider).asData?.value;
      final match = cats?.where((c) => c.id == _pendingCategoryId).firstOrNull;
      if (match != null) {
        _selectedCategory = match;
        _pendingCategoryId = null;
      }
    }
    if (_pendingAssignedToId != null && _selectedPetugas == null) {
      final users = ref.read(activeUsersListProvider).asData?.value;
      final match = users?.where((u) => u.id == _pendingAssignedToId).firstOrNull;
      if (match != null) {
        _selectedPetugas = match;
        _pendingAssignedToId = null;
      }
    }
  }

  Future<void> _discardDraft() async {
    _draftTimer?.cancel();
    final uid = _currentUserId;
    if (uid > 0) {
      await IssueDraftStorage.clear(uid);
    }
    if (mounted) {
      setState(() {
        _showDraftBanner = false;
        _pendingDraft = null;
        _pendingOrderId = null;
        _pendingCategoryId = null;
        _pendingAssignedToId = null;
      });
    }
  }

  @override
  void dispose() {
    if (_draftTimer?.isActive ?? false) {
      _draftTimer?.cancel();
      _saveDraftNow();
    } else {
      _draftTimer?.cancel();
    }
    _judulController.removeListener(_scheduleDraftSave);
    _deskripsiController.removeListener(_scheduleDraftSave);
    _judulController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  void _submitIssue() async {
    if (_selectedOrder == null || _selectedCategory == null) return;
    if (_judulController.text.trim().isEmpty || _deskripsiController.text.trim().isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(repositoryProvider);
      final newIssue = await repo.createIssue(
        orderId: _selectedOrder!.id,
        categoryId: _selectedCategory!.id,
        judul: _judulController.text.trim(),
        deskripsi: _deskripsiController.text.trim(),
        prioritas: _selectedPrioritas,
        assignedTo: _selectedPetugas?.id,
      );

      for (final att in _pendingAttachments) {
        await repo.uploadAttachment(newIssue.id, att.name, att.bytes);
      }

      _draftClearedOnSubmit = true;
      _draftTimer?.cancel();
      await IssueDraftStorage.clear(_currentUserId);
      invalidateAfterIssueMutation(ref, newIssue.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kendala ${newIssue.kodeKendala} berhasil dilaporkan!'),
            backgroundColor: AppColors.statusResolved,
          ),
        );
        context.go('/issues');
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
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final usersAsync = ref.watch(activeUsersListProvider);
    _resolvePendingSelections();

    final isDark = AppColors.isDark(context);
    final brand = AppColors.brand(context);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Lapor Kendala Baru'),
      ),
      body: Column(
        children: [
          if (_showDraftBanner)
            Container(
              key: const Key('wizard_draft_banner'),
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: brand.primaryContainer,
                borderRadius: BorderRadius.circular(brand.cardRadius > 20 ? 16 : 12),
                border: Border.all(color: brand.primary.withValues(alpha: 0.35)),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxWidth < 360;
                  final actions = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        key: const Key('draft_discard_button'),
                        onPressed: _discardDraft,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.statusRejected,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: const Size(0, 36),
                        ),
                        child: const Text('Buang'),
                      ),
                      const SizedBox(width: 6),
                      FilledButton(
                        key: const Key('draft_continue_button'),
                        onPressed: _applyPendingDraft,
                        style: FilledButton.styleFrom(
                          backgroundColor: brand.primary,
                          foregroundColor: brand.onPrimary,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          minimumSize: const Size(0, 36),
                        ),
                        child: const Text('Lanjutkan'),
                      ),
                    ],
                  );
                  final info = Row(
                    children: [
                      Icon(Icons.restore_rounded, size: 20, color: brand.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lanjutkan draft?',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: brand.textMain,
                              ),
                            ),
                            Text(
                              'Ada isian laporan yang tersimpan sebelumnya.',
                              style: TextStyle(fontSize: 11, color: brand.textMuted),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                  if (isCompact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        info,
                        const SizedBox(height: 8),
                        Align(alignment: Alignment.centerRight, child: actions),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: info),
                      const SizedBox(width: 8),
                      actions,
                    ],
                  );
                },
              ),
            ),
          Expanded(
            child: Stepper(
        type: MediaQuery.of(context).size.width < 520
            ? StepperType.vertical
            : StepperType.horizontal,
        currentStep: _currentStep,
        elevation: 0,
        onStepContinue: () {
          if (_currentStep == 0) {
            if (_selectedOrder == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Pilih salah satu pesanan terlebih dahulu')),
              );
              return;
            }
            setState(() => _currentStep = 1);
          } else if (_currentStep == 1) {
            if (_selectedCategory == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Pilih salah satu kategori masalah')),
              );
              return;
            }
            if (_judulController.text.trim().isEmpty || _deskripsiController.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Judul dan deskripsi kendala wajib diisi')),
              );
              return;
            }
            setState(() => _currentStep = 2);
          } else if (_currentStep == 2) {
            _submitIssue();
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) {
            setState(() => _currentStep -= 1);
          } else {
            Navigator.pop(context);
          }
        },
        controlsBuilder: (context, details) {
          return Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : details.onStepContinue,
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Text(_currentStep == 2 ? 'Kirim Laporan Kendala' : 'Lanjutkan'),
                  ),
                ),
                if (_currentStep > 0) ...[
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: _isSaving ? null : details.onStepCancel,
                    child: const Text('Kembali'),
                  ),
                ],
              ],
            ),
          );
        },
        steps: [
          // Step 1: Pilih Pesanan
          Step(
            title: const Text('Pesanan'),
            isActive: _currentStep >= 0,
            state: _currentStep > 0 ? StepState.complete : StepState.indexed,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Langkah 1: Pilih Pesanan Terkait',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.getTextMain(context)),
                ),
                const SizedBox(height: 6),
                Text(
                  'Cari invoice pesanan simulasi pelanggan yang mengalami kendala operasional.',
                  style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 13),
                ),
                const SizedBox(height: 16),

                // Search Box
                TextField(
                  style: TextStyle(color: AppColors.getTextMain(context)),
                  decoration: InputDecoration(
                    hintText: 'Cari invoice atau nama pelanggan...',
                    hintStyle: TextStyle(color: AppColors.getTextMuted(context)),
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: AppColors.getCardColor(context),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.getCardBorder(context)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.getCardBorder(context)),
                    ),
                  ),
                  onChanged: (val) => setState(() => _orderSearchQuery = val.toLowerCase()),
                ),
                const SizedBox(height: 12),

                ordersAsync.when(
                  data: (orders) {
                    final filtered = orders.where((o) {
                      return o.kodePesanan.toLowerCase().contains(_orderSearchQuery) ||
                          o.namaPelanggan.toLowerCase().contains(_orderSearchQuery) ||
                          o.produk.toLowerCase().contains(_orderSearchQuery);
                    }).toList();

                    if (filtered.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(child: Text('Tidak ada pesanan yang sesuai', style: TextStyle(color: AppColors.getTextMuted(context)))),
                      );
                    }

                    return SizedBox(
                      height: 280,
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final o = filtered[index];
                          final isSelected = _selectedOrder?.id == o.id;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.getPrimaryContainer(context)
                                  : AppColors.getCardColor(context),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? AppColors.getPrimary(context) : AppColors.getCardBorder(context),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              child: ListTile(
                                title: Text(
                                  o.kodePesanan,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isSelected ? AppColors.getPrimary(context) : AppColors.getTextMain(context),
                                  ),
                                ),
                                subtitle: Text(
                                  '${o.namaPelanggan} • ${o.produk} (${o.jumlah} item)',
                                  style: TextStyle(color: AppColors.getTextMuted(context)),
                                ),
                                trailing: isSelected
                                    ? Icon(Icons.check_circle_rounded, color: AppColors.getPrimary(context))
                                    : null,
                                onTap: () {
                                  setState(() => _selectedOrder = o);
                                  _scheduleDraftSave();
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Text(ErrorMapper.getMessage(err), style: const TextStyle(color: AppColors.statusRejected)),
                ),
              ],
            ),
          ),

          // Step 2: Kategori & Deskripsi
          Step(
            title: const Text('Kendala'),
            isActive: _currentStep >= 1,
            state: _currentStep > 1 ? StepState.complete : StepState.indexed,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Langkah 2: Pilih Kategori Masalah & Deskripsi',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.getTextMain(context)),
                ),
                const SizedBox(height: 12),

                // Category Chips Selection
                Text('Kategori Masalah *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.getTextMain(context))),
                const SizedBox(height: 8),
                categoriesAsync.when(
                  data: (cats) => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: cats.map((cat) {
                      final isSelected = _selectedCategory?.id == cat.id;
                      final catColor = AppColors.fromHex(cat.warnaHex);

                      return InkWell(
                        onTap: () {
                          setState(() => _selectedCategory = cat);
                          _scheduleDraftSave();
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? catColor : catColor.withValues(alpha: isDark ? 0.2 : 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected ? catColor : catColor.withValues(alpha: isDark ? 0.4 : 0.25),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                IconUtil.getIcon(cat.ikon),
                                size: 14,
                                color: isSelected ? Colors.white : (isDark ? catColor : catColor),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                cat.nama,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected ? Colors.white : (isDark ? Colors.white : catColor),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const SizedBox(),
                ),
                const SizedBox(height: 16),

                // SLA Preview Box
                if (_selectedCategory != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.getPrimaryContainer(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.getPrimary(context).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.timer_outlined, color: AppColors.getPrimary(context), size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'SLA Standar Kategori: ${_selectedCategory!.tenggatJam} jam penyelesaian',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.getPrimary(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Judul
                TextFormField(
                  controller: _judulController,
                  style: TextStyle(color: AppColors.getTextMain(context)),
                  decoration: const InputDecoration(
                    labelText: 'Judul Ringkas Kendala *',
                    hintText: 'Misal: Barang pecah saat packing gudang',
                  ),
                ),
                const SizedBox(height: 12),

                // Deskripsi
                TextFormField(
                  controller: _deskripsiController,
                  maxLines: 3,
                  style: TextStyle(color: AppColors.getTextMain(context)),
                  decoration: const InputDecoration(
                    labelText: 'Rincian & Deskripsi Lengkap *',
                    hintText: 'Jelaskan kondisi fisik barang, lokasi gudang, atau kronologi kendala...',
                  ),
                ),
              ],
            ),
          ),

          // Step 3: Prioritas & Delegasi Petugas
          Step(
            title: const Text('Penugasan'),
            isActive: _currentStep >= 2,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Langkah 3: Atur Prioritas & Penugasan Petugas',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.getTextMain(context)),
                ),
                const SizedBox(height: 16),

                // Prioritas
                Text('Tingkat Prioritas', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.getTextMain(context))),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['rendah', 'sedang', 'tinggi', 'kritis'].map((pr) {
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
                      ),
                      onSelected: (val) {
                        if (val) {
                          setState(() => _selectedPrioritas = pr);
                          _scheduleDraftSave();
                        }
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Petugas Penanggung Jawab
                Text('Tugaskan ke Petugas (Opsional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.getTextMain(context))),
                const SizedBox(height: 8),
                usersAsync.when(
                  data: (users) => DropdownButtonFormField<User>(
                    initialValue: _selectedPetugas,
                    dropdownColor: AppColors.getCardColor(context),
                    decoration: InputDecoration(
                      hintText: 'Pilih Petugas Lapangan',
                      hintStyle: TextStyle(color: AppColors.getTextMuted(context)),
                    ),
                    items: [
                      DropdownMenuItem<User>(
                        value: null,
                        child: Text('Belum Ditugaskan (-)', style: TextStyle(color: AppColors.getTextMain(context))),
                      ),
                      ...users.map((u) => DropdownMenuItem<User>(
                        value: u,
                        child: Text('${u.nama} (${u.role})', style: TextStyle(color: AppColors.getTextMain(context))),
                      )),
                    ],
                    onChanged: (val) {
                      setState(() => _selectedPetugas = val);
                      _scheduleDraftSave();
                    },
                  ),
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const SizedBox(),
                ),
                const SizedBox(height: 16),

                // Lampiran Opsional
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Lampiran Foto (Opsional, maks 5 MB)',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.getTextMain(context)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () async {
                        final picked = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 85,
                        );
                        if (picked == null) return;
                        final bytes = await picked.readAsBytes();
                        if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('File kosong atau melebihi batas 5 MB.'),
                              backgroundColor: AppColors.statusRejected,
                            ),
                          );
                          return;
                        }
                        setState(() => _pendingAttachments.add((name: picked.name, bytes: bytes)));
                      },
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: const Text('Pilih Foto', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                if (_pendingAttachments.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _pendingAttachments.asMap().entries.map((entry) {
                      return Chip(
                        label: Text(
                          entry.value.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                        onDeleted: () => setState(() => _pendingAttachments.removeAt(entry.key)),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 16),

                // Ringkasan Konfirmasi
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.getSubtleSurfaceColor(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.getCardBorder(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ringkasan Laporan:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.getTextMain(context))),
                      const SizedBox(height: 6),
                      Text(
                        '• Pesanan: ${_selectedOrder?.kodePesanan ?? '-'} (${_selectedOrder?.namaPelanggan ?? '-'})',
                        style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 13),
                      ),
                      Text(
                        '• Kategori: ${_selectedCategory?.nama ?? '-'}',
                        style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 13),
                      ),
                      Text(
                        '• Judul: ${_judulController.text.isNotEmpty ? _judulController.text : '-'}',
                        style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 13),
                      ),
                      Text(
                        '• Prioritas: ${IconUtil.getPriorityLabel(_selectedPrioritas)}',
                        style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
            ),
          ),
        ],
      ),
    );
  }
}
