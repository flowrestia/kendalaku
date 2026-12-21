import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/utils/icon_util.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

class IssueEditModal extends ConsumerStatefulWidget {
  final OrderIssue issue;
  final VoidCallback? onSuccess;

  const IssueEditModal({
    super.key,
    required this.issue,
    this.onSuccess,
  });

  static Future<void> show(
    BuildContext context, {
    required OrderIssue issue,
    VoidCallback? onSuccess,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => IssueEditModal(issue: issue, onSuccess: onSuccess),
    );
  }

  @override
  ConsumerState<IssueEditModal> createState() => _IssueEditModalState();
}

class _IssueEditModalState extends ConsumerState<IssueEditModal> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulController;
  late final TextEditingController _deskripsiController;
  late String _prioritas;
  DateTime? _tenggatAt;
  bool _isSubmitting = false;

  final List<String> _prioritasList = ['rendah', 'sedang', 'tinggi', 'kritis'];

  @override
  void initState() {
    super.initState();
    _judulController = TextEditingController(text: widget.issue.judul);
    _deskripsiController = TextEditingController(text: widget.issue.deskripsi);
    _prioritas = _prioritasList.contains(widget.issue.prioritas.toLowerCase())
        ? widget.issue.prioritas.toLowerCase()
        : 'sedang';
    _tenggatAt = DateTime.tryParse(widget.issue.tenggatAt)?.toLocal();
  }

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pickTenggat() async {
    final initialDate = _tenggatAt ?? DateTime.now().add(const Duration(hours: 24));
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (!mounted) return;

    final time = pickedTime ?? TimeOfDay.fromDateTime(initialDate);
    setState(() {
      _tenggatAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final repo = ref.read(repositoryProvider);
      await repo.updateIssue(
        id: widget.issue.id,
        judul: _judulController.text.trim(),
        deskripsi: _deskripsiController.text.trim(),
        prioritas: _prioritas,
        assignedTo: widget.issue.assignedTo,
        tenggatAt: _tenggatAt,
      );

      invalidateAfterIssueMutation(ref, widget.issue.id);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data kendala berhasil diperbarui'),
            backgroundColor: AppColors.statusResolved,
          ),
        );
        widget.onSuccess?.call();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorMapper.getMessage(e)),
            backgroundColor: AppColors.statusRejected,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              Text(
                'Ubah Kendala ${widget.issue.kodeKendala}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.getTextMain(context),
                ),
              ),
              const SizedBox(height: 16),

              // Judul
              TextFormField(
                controller: _judulController,
                maxLength: 200,
                style: TextStyle(color: AppColors.getTextMain(context)),
                decoration: const InputDecoration(
                  labelText: 'Judul Kendala *',
                  hintText: 'Masukkan ringkasan kendala',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Judul kendala wajib diisi';
                  }
                  if (val.trim().length > 200) {
                    return 'Judul kendala maksimal 200 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Deskripsi
              TextFormField(
                controller: _deskripsiController,
                maxLines: 3,
                style: TextStyle(color: AppColors.getTextMain(context)),
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Detail *',
                  hintText: 'Jelaskan kronologi kendala...',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Deskripsi kendala wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Prioritas
              Text(
                'Prioritas',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.getTextMuted(context),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _prioritasList.map((pr) {
                  final isSel = _prioritas == pr;
                  final color = AppColors.getPriorityColor(pr);
                  return ChoiceChip(
                    label: Text(IconUtil.getPriorityLabel(pr)),
                    selected: isSel,
                    selectedColor: color.withValues(alpha: isDark ? 0.35 : 0.2),
                    backgroundColor: AppColors.getCardColor(context),
                    labelStyle: TextStyle(
                      color: isSel ? (isDark ? Colors.white : color) : AppColors.getTextMain(context),
                      fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _prioritas = pr),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Tenggat SLA
              InkWell(
                onTap: _pickTenggat,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tenggat Waktu SLA',
                    suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                  ),
                  child: Text(
                    _tenggatAt != null
                        ? DateFormat('dd MMM yyyy, HH:mm').format(_tenggatAt!)
                        : 'Pilih tanggal & jam tenggat',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.getTextMain(context),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Simpan Perubahan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class IssueActionDialogs {
  static Future<void> confirmArchive(
    BuildContext context,
    WidgetRef ref,
    OrderIssue issue, {
    VoidCallback? onSuccess,
  }) async {
    final targetArchived = !issue.isArchived;
    final actionLabel = targetArchived ? 'Arsipkan' : 'Pulihkan';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('$actionLabel Kendala?'),
        content: Text(
          targetArchived
              ? 'Kendala ${issue.kodeKendala} akan dipindahkan ke arsip dan disembunyikan dari daftar aktif.'
              : 'Kendala ${issue.kodeKendala} akan dikembalikan ke daftar aktif.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.getPrimary(context),
              foregroundColor: AppColors.getOnPrimary(context),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      final repo = ref.read(repositoryProvider);
      await repo.archiveIssue(issue.id, isArchived: targetArchived);
      invalidateAfterIssueMutation(ref, issue.id);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              targetArchived
                  ? 'Kendala ${issue.kodeKendala} berhasil diarsipkan'
                  : 'Kendala ${issue.kodeKendala} berhasil dipulihkan',
            ),
            backgroundColor: AppColors.statusResolved,
          ),
        );
        onSuccess?.call();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorMapper.getMessage(e)),
            backgroundColor: AppColors.statusRejected,
          ),
        );
      }
    }
  }

  static Future<void> confirmDelete(
    BuildContext context,
    WidgetRef ref,
    OrderIssue issue, {
    VoidCallback? onSuccess,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Permanen Kendala?'),
        content: Text(
          'Kendala ${issue.kodeKendala} ("${issue.judul}") akan dihapus secara permanen dan tidak dapat dipulihkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.statusRejected),
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      final repo = ref.read(repositoryProvider);
      await repo.deleteIssue(issue.id);
      invalidateAfterIssueMutation(ref, issue.id);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kendala ${issue.kodeKendala} berhasil dihapus secara permanen'),
            backgroundColor: AppColors.statusResolved,
          ),
        );
        onSuccess?.call();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorMapper.getMessage(e)),
            backgroundColor: AppColors.statusRejected,
          ),
        );
      }
    }
  }
}
