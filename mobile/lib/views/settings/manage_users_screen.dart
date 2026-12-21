import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/error_mapper.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';
import '../widgets/design_system.dart';
import '../widgets/error_view.dart';

class ManageUsersScreen extends ConsumerWidget {
  const ManageUsersScreen({super.key});

  void _openUserFormSheet(BuildContext context, WidgetRef ref, {User? existing}) {
    final formKey = GlobalKey<FormState>();
    final namaCtrl = TextEditingController(text: existing?.nama ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final passwordCtrl = TextEditingController();
    String selectedRole = existing?.role ?? 'petugas';
    bool obscurePassword = true;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setState) {
            final brand = AppColors.brand(context);
            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: brand.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(brand.cardRadius)),
              ),
              child: SafeArea(
                top: false,
                child: Form(
                  key: formKey,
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
                              color: brand.cardBorder,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          existing == null ? 'Tambah Petugas Baru' : 'Ubah Data Pengguna',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: brand.textMain,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('user_form_nama'),
                          controller: namaCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap *',
                            hintText: 'Contoh: Rina Wijaya',
                          ),
                          validator: (val) {
                            if (val == null || val.trim().length < 2) {
                              return 'Nama minimal 2 karakter';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        if (existing == null) ...[
                          TextFormField(
                            key: const Key('user_form_email'),
                            controller: emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email *',
                              hintText: 'nama@kendalaku.com',
                            ),
                            validator: (val) {
                              final v = val?.trim() ?? '';
                              if (v.isEmpty || !v.contains('@') || !v.contains('.')) {
                                return 'Masukkan format email yang valid';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                        DropdownButtonFormField<String>(
                          key: const Key('user_form_role'),
                          initialValue: selectedRole,
                          dropdownColor: brand.surface,
                          decoration: const InputDecoration(labelText: 'Role *'),
                          items: [
                            DropdownMenuItem(
                              value: 'petugas',
                              child: Text('Petugas', style: TextStyle(color: brand.textMain)),
                            ),
                            DropdownMenuItem(
                              value: 'admin',
                              child: Text('Admin', style: TextStyle(color: brand.textMain)),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => selectedRole = val);
                          },
                        ),
                        if (existing == null) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('user_form_password'),
                            controller: passwordCtrl,
                            obscureText: obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Kata Sandi Awal *',
                              hintText: 'Minimal 8 karakter',
                              suffixIcon: IconButton(
                                icon: Icon(
                                  obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                                  size: 20,
                                ),
                                onPressed: () => setState(() => obscurePassword = !obscurePassword),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.length < 8) {
                                return 'Kata sandi minimal 8 karakter';
                              }
                              return null;
                            },
                          ),
                        ],
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isSubmitting ? null : () => Navigator.pop(sheetCtx),
                                child: const Text('Batal'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton(
                                key: const Key('user_form_submit'),
                                onPressed: isSubmitting
                                    ? null
                                    : () async {
                                        if (!formKey.currentState!.validate()) return;
                                        setState(() => isSubmitting = true);
                                        try {
                                          final repo = ref.read(repositoryProvider);
                                          if (existing == null) {
                                            await repo.createUser(
                                              nama: namaCtrl.text.trim(),
                                              email: emailCtrl.text.trim(),
                                              role: selectedRole,
                                              password: passwordCtrl.text,
                                            );
                                          } else {
                                            await repo.updateUser(
                                              id: existing.id,
                                              nama: namaCtrl.text.trim(),
                                              role: selectedRole,
                                            );
                                          }
                                          ref.invalidate(usersListProvider);
                                          if (context.mounted) {
                                            Navigator.pop(sheetCtx);
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text(existing == null
                                                    ? 'Pengguna baru berhasil ditambahkan'
                                                    : 'Data pengguna berhasil diperbarui'),
                                                backgroundColor: AppColors.statusResolved,
                                              ),
                                            );
                                          }
                                        } catch (err) {
                                          setState(() => isSubmitting = false);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text(ErrorMapper.getMessage(err)),
                                                backgroundColor: AppColors.statusRejected,
                                              ),
                                            );
                                          }
                                        }
                                      },
                                child: isSubmitting
                                    ? SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: brand.onPrimary,
                                        ),
                                      )
                                    : Text(existing == null ? 'Simpan' : 'Perbarui'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmToggleActive(BuildContext context, WidgetRef ref, User user) async {
    final targetAktif = !user.aktif;
    final actionLabel = targetAktif ? 'Aktifkan' : 'Nonaktifkan';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$actionLabel Pengguna?'),
        content: Text(
          targetAktif
              ? '${user.nama} akan dapat login dan ditugaskan kendala kembali.'
              : '${user.nama} akan dinonaktifkan dan tidak dapat login maupun menerima penugasan baru.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm_toggle_active_button'),
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: targetAktif ? AppColors.statusResolved : AppColors.statusRejected,
              foregroundColor: Colors.white,
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(repositoryProvider).setUserActive(id: user.id, aktif: targetAktif);
      ref.invalidate(usersListProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.nama} berhasil di${targetAktif ? 'aktifkan' : 'nonaktifkan'}'),
            backgroundColor: AppColors.statusResolved,
          ),
        );
      }
    } catch (err) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorMapper.getMessage(err)),
            backgroundColor: AppColors.statusRejected,
          ),
        );
      }
    }
  }

  void _openResetPasswordDialog(BuildContext context, WidgetRef ref, User user) {
    final formKey = GlobalKey<FormState>();
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Reset Kata Sandi ${user.nama}'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const Key('reset_pw_field'),
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Kata Sandi Baru *',
                      hintText: 'Minimal 8 karakter',
                    ),
                    validator: (val) {
                      if (val == null || val.length < 8) {
                        return 'Kata sandi minimal 8 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('reset_pw_confirm_field'),
                    controller: confirmCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Konfirmasi Kata Sandi *',
                    ),
                    validator: (val) {
                      if (val != passCtrl.text) {
                        return 'Konfirmasi kata sandi tidak cocok';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('reset_pw_submit'),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setState(() => isSubmitting = true);
                      try {
                        await ref.read(repositoryProvider).resetUserPassword(
                              id: user.id,
                              passwordBaru: passCtrl.text,
                            );
                        ref.invalidate(usersListProvider);
                        if (context.mounted) {
                          Navigator.pop(dialogCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Kata sandi ${user.nama} berhasil direset'),
                              backgroundColor: AppColors.statusResolved,
                            ),
                          );
                        }
                      } catch (err) {
                        setState(() => isSubmitting = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(ErrorMapper.getMessage(err)),
                              backgroundColor: AppColors.statusRejected,
                            ),
                          );
                        }
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Reset'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersListProvider);
    final currentUserId = ref.watch(authProvider).user?.id;
    final brand = AppColors.brand(context);

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('Kelola Petugas'),
        flexibleSpace: brand.useCourtsideIllustrations
            ? const Align(
                alignment: Alignment.bottomCenter,
                child: CourtsideHeaderStripes(height: 4),
              )
            : null,
      ),
      body: usersAsync.when(
        data: (users) {
          if (users.isEmpty) {
            return const EmptyState(
              icon: Icons.people_outline_rounded,
              title: 'Belum Ada Petugas',
              message: 'Tambahkan akun admin atau petugas lapangan melalui tombol Tambah.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final u = users[index];
              final isSelf = currentUserId == u.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      AppAvatar(
                        initial: u.nama.isNotEmpty ? u.nama[0].toUpperCase() : '?',
                        size: 42,
                        fontSize: 16,
                        backgroundColor: u.aktif
                            ? brand.primary.withValues(alpha: 0.15)
                            : brand.cardBorder.withValues(alpha: 0.4),
                        foregroundColor: u.aktif ? brand.primary : brand.textMuted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: brand.textMain,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              u.email ?? '-',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: brand.textMuted),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _buildBadge(
                                  label: u.role.toUpperCase(),
                                  color: u.isAdmin ? brand.primary : AppColors.accentTeal,
                                ),
                                _buildBadge(
                                  label: u.aktif ? 'AKTIF' : 'NONAKTIF',
                                  color: u.aktif ? AppColors.statusResolved : AppColors.statusRejected,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        key: Key('user_menu_${u.id}'),
                        icon: Icon(Icons.more_vert_rounded, color: brand.textMuted),
                        onSelected: (val) {
                          if (val == 'edit') {
                            _openUserFormSheet(context, ref, existing: u);
                          } else if (val == 'toggle') {
                            _confirmToggleActive(context, ref, u);
                          } else if (val == 'reset_pw') {
                            _openResetPasswordDialog(context, ref, u);
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('Ubah Data'),
                              ],
                            ),
                          ),
                          if (!isSelf)
                            PopupMenuItem(
                              value: 'toggle',
                              child: Row(
                                children: [
                                  Icon(
                                    u.aktif ? Icons.person_off_outlined : Icons.person_add_alt_1_outlined,
                                    size: 18,
                                    color: u.aktif ? AppColors.statusRejected : AppColors.statusResolved,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(u.aktif ? 'Nonaktifkan' : 'Aktifkan'),
                                ],
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'reset_pw',
                            child: Row(
                              children: [
                                Icon(Icons.lock_reset_rounded, size: 18),
                                SizedBox(width: 8),
                                Text('Reset Kata Sandi'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ErrorView.fromException(
          error: err,
          onRetry: () => ref.invalidate(usersListProvider),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_user_fab'),
        backgroundColor: brand.primary,
        foregroundColor: brand.onPrimary,
        onPressed: () => _openUserFormSheet(context, ref),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Tambah Petugas', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildBadge({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
