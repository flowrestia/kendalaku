import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/api_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_util.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/utils/icon_util.dart';
import '../../providers/app_providers.dart';
import '../widgets/design_system.dart';
import '../widgets/error_view.dart';
import '../widgets/jeejak_integration_card.dart';
import '../widgets/server_settings_dialog.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _showChangePasswordDialog(BuildContext context, WidgetRef ref) {
    final formKey = GlobalKey<FormState>();
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool isSubmitting = false;
    bool obscureOld = true;
    bool obscureNew = true;
    bool obscureConfirm = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setState) {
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
                            color: Colors.grey.shade400,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Ubah Kata Sandi Akun',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.getTextMain(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pastikan kata sandi baru minimal 8 karakter dan berbeda dari kata sandi lama.',
                        style: TextStyle(fontSize: 12, color: AppColors.getTextMuted(context)),
                      ),
                      const SizedBox(height: 16),

                      // Password Lama
                      TextFormField(
                        controller: oldPasswordController,
                        obscureText: obscureOld,
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi Lama *',
                          hintText: 'Masukkan kata sandi saat ini',
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureOld ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                              size: 20,
                            ),
                            onPressed: () => setState(() => obscureOld = !obscureOld),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Kata sandi lama wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Password Baru
                      TextFormField(
                        controller: newPasswordController,
                        obscureText: obscureNew,
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi Baru *',
                          hintText: 'Minimal 8 karakter',
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureNew ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                              size: 20,
                            ),
                            onPressed: () => setState(() => obscureNew = !obscureNew),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Kata sandi baru wajib diisi';
                          }
                          if (val.length < 8) {
                            return 'Kata sandi baru minimal 8 karakter';
                          }
                          if (val == oldPasswordController.text) {
                            return 'Kata sandi baru harus berbeda dari kata sandi lama';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Konfirmasi Password Baru
                      TextFormField(
                        controller: confirmPasswordController,
                        obscureText: obscureConfirm,
                        decoration: InputDecoration(
                          labelText: 'Konfirmasi Kata Sandi Baru *',
                          hintText: 'Ulangi kata sandi baru',
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureConfirm ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                              size: 20,
                            ),
                            onPressed: () => setState(() => obscureConfirm = !obscureConfirm),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Konfirmasi kata sandi wajib diisi';
                          }
                          if (val != newPasswordController.text) {
                            return 'Konfirmasi kata sandi tidak cocok';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // Actions
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSubmitting ? null : () => Navigator.pop(sheetContext),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      if (!formKey.currentState!.validate()) return;
                                      setState(() => isSubmitting = true);
                                      try {
                                        final repo = ref.read(repositoryProvider);
                                        await repo.changePassword(
                                          oldPasswordController.text,
                                          newPasswordController.text,
                                        );
                                        if (context.mounted) {
                                          Navigator.pop(sheetContext);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Kata sandi berhasil diperbarui'),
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
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('Simpan Kata Sandi'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showUsersDialog(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Consumer(
          builder: (context, ref, child) {
            final usersAsync = ref.watch(usersListProvider);
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.getCardColor(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Daftar Petugas Lapangan & Admin',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.getTextMain(context)),
                  ),
                  const SizedBox(height: 12),
                  usersAsync.when(
                    data: (users) {
                      if (users.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text('Belum ada data petugas'),
                          ),
                        );
                      }
                      return SizedBox(
                        height: 320,
                        child: ListView.builder(
                          itemCount: users.length,
                          itemBuilder: (context, index) {
                            final u = users[index];
                            final emailDisplay = (u.email != null && u.email!.isNotEmpty) ? u.email! : 'Tidak ada email';
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: AppColors.getBackgroundColor(context),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(color: AppColors.getCardBorder(context)),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: u.isAdmin ? AppColors.getPrimary(context) : AppColors.accentTeal,
                                    child: Text(
                                      u.nama.isNotEmpty ? u.nama[0].toUpperCase() : '?',
                                      style: TextStyle(
                                        color: u.isAdmin ? AppColors.getOnPrimary(context) : Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  title: Text(u.nama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                  subtitle: Text('$emailDisplay • Role: ${u.role.toUpperCase()}'),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: (u.isAdmin ? AppColors.getPrimary(context) : AppColors.accentTeal).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      u.role.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: u.isAdmin ? AppColors.getPrimary(context) : AppColors.accentTeal,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (err, _) => ErrorView.fromException(
                      error: err,
                      title: 'Gagal memuat petugas',
                      useOutlinedRetry: true,
                      onRetry: () => ref.invalidate(usersListProvider),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showActivitiesDialog(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Consumer(
          builder: (context, ref, child) {
            final activitiesAsync = ref.watch(activitiesListProvider);
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.getCardColor(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Riwayat Aktivitas & Audit Trail Tim',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.getTextMain(context)),
                  ),
                  const SizedBox(height: 12),
                  activitiesAsync.when(
                    data: (activities) {
                      if (activities.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text('Belum ada riwayat aktivitas tim'),
                          ),
                        );
                      }
                      return SizedBox(
                        height: 380,
                        child: ListView.builder(
                          itemCount: activities.length,
                          itemBuilder: (context, index) {
                            final act = activities[index];
                            final statusSebelumnyaDisplay = act.statusSebelumnya.isEmpty
                                ? 'Laporan Dibuat'
                                : IconUtil.getStatusLabel(act.statusSebelumnya);
                            final statusBaruDisplay = IconUtil.getStatusLabel(act.statusBaru);

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.getBackgroundColor(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.getCardBorder(context)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        act.kodeKendala,
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.getPrimary(context)),
                                      ),
                                      Text(
                                        DateUtil.formatShort(act.createdAt),
                                        style: TextStyle(fontSize: 10, color: AppColors.getTextMuted(context)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    act.judulKendala,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.getStatusBgColor(act.statusSebelumnya),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              statusSebelumnyaDisplay,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.getStatusColor(act.statusSebelumnya),
                                              ),
                                            ),
                                          ),
                                          const Padding(
                                            padding: EdgeInsets.symmetric(horizontal: 4),
                                            child: Icon(Icons.arrow_forward_rounded, size: 12, color: AppColors.textMuted),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.getStatusBgColor(act.statusBaru),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              statusBaruDisplay,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.getStatusColor(act.statusBaru),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          '• Oleh: ${act.olehUserNama}',
                                          style: TextStyle(fontSize: 10, color: AppColors.getTextMuted(context)),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (act.catatanTindakan.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.getCardColor(context),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: AppColors.getCardBorder(context).withValues(alpha: 0.5)),
                                      ),
                                      child: Text(
                                        '"${act.catatanTindakan}"',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.getTextMuted(context),
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      );
                    },
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (err, _) => ErrorView.fromException(
                      error: err,
                      title: 'Gagal memuat riwayat aktivitas',
                      useOutlinedRetry: true,
                      onRetry: () => ref.invalidate(activitiesListProvider),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brand(context);

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      appBar: AppBar(
        title: Text(
          'Pengaturan & Profil',
          style: TextStyle(
            color: brand.appBarForeground,
            fontWeight: FontWeight.bold,
          ),
        ),
        flexibleSpace: brand.useCourtsideIllustrations
            ? const Align(
                alignment: Alignment.bottomCenter,
                child: CourtsideHeaderStripes(height: 4),
              )
            : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Card
            AppCard(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  AppAvatar(
                    initial: user != null && user.nama.isNotEmpty ? user.nama[0].toUpperCase() : 'U',
                    size: 64,
                    fontSize: 26,
                    gradient: brand.heroGradient,
                    foregroundColor: Colors.white,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.nama ?? 'Pengguna',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.getTextMain(context)),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          user?.email ?? '-',
                          style: TextStyle(fontSize: 13, color: AppColors.getTextMuted(context)),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: brand.useCourtsideIllustrations
                                ? brand.lightPink
                                : (isDark ? brand.primary.withValues(alpha: 0.25) : brand.primaryContainer),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            user?.role.toUpperCase() ?? 'PETUGAS',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: brand.useCourtsideIllustrations
                                  ? brand.sidebarActiveFg
                                  : brand.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Kelola Menu Card Group
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: AppColors.cardShadow(context),
              ),
              child: Material(
                color: AppColors.getCardColor(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: AppColors.getCardBorder(context)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    // Ubah Kata Sandi Akun
                    ListTile(
                      key: const Key('settings_change_password_tile'),
                      leading: PastelIconBox(
                        icon: Icons.lock_reset_rounded,
                        color: AppColors.getPrimary(context),
                        size: 38,
                        iconSize: 20,
                      ),
                      title: const Text('Ubah Kata Sandi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: const Text('Perbarui kata sandi akun untuk keamanan'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showChangePasswordDialog(context, ref),
                    ),
                    Divider(height: 1, indent: 68, color: AppColors.getCardBorder(context).withValues(alpha: 0.6)),

                    if (user?.isAdmin ?? false) ...[
                      ListTile(
                        leading: PastelIconBox(
                          icon: Icons.category_rounded,
                          color: AppColors.getPrimary(context),
                          size: 38,
                          iconSize: 20,
                        ),
                        title: const Text('Kelola Kategori Kendala', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: const Text('Atur SLA, warna, ikon, dan status aktif kategori'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push('/categories'),
                      ),
                      Divider(height: 1, indent: 68, color: AppColors.getCardBorder(context).withValues(alpha: 0.6)),
                      ListTile(
                        key: const Key('settings_manage_users_tile'),
                        leading: PastelIconBox(
                          icon: Icons.manage_accounts_rounded,
                          color: AppColors.getPrimary(context),
                          size: 38,
                          iconSize: 20,
                        ),
                        title: const Text('Kelola Petugas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: const Text('Tambah, ubah role, aktifkan/nonaktifkan, dan reset sandi'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push('/users'),
                      ),
                      Divider(height: 1, indent: 68, color: AppColors.getCardBorder(context).withValues(alpha: 0.6)),
                    ],
                    ListTile(
                      leading: PastelIconBox(
                        icon: Icons.people_outline_rounded,
                        color: AppColors.accentTeal,
                        size: 38,
                        iconSize: 20,
                      ),
                      title: const Text('Daftar Petugas Lapangan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: const Text('Lihat seluruh staf dan admin aktif'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showUsersDialog(context, ref),
                    ),
                    Divider(height: 1, indent: 68, color: AppColors.getCardBorder(context).withValues(alpha: 0.6)),
                    ListTile(
                      leading: PastelIconBox(
                        icon: Icons.history_rounded,
                        color: AppColors.accentOrange,
                        size: 38,
                        iconSize: 20,
                      ),
                      title: const Text('Riwayat Aktivitas Tim', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: const Text('Audit trail transisi dan tindakan operasional'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showActivitiesDialog(context, ref),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            if (user?.isAdmin ?? false) ...[
              const JeejakIntegrationCard(),
              const SizedBox(height: 16),
            ],

            // Mode Tema (Learnova LMS style)
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PastelIconBox(
                        icon: Icons.palette_outlined,
                        color: AppColors.getPrimary(context),
                        size: 38,
                        iconSize: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mode Tampilan Tema',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pilih tema terang, gelap, atau setelan sistem',
                              style: TextStyle(fontSize: 12, color: AppColors.getTextMuted(context)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Consumer(
                    builder: (context, ref, child) {
                      final currentTheme = ref.watch(themeModeProvider);
                      return SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          key: const Key('theme_mode_segmented_button'),
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_outlined, size: 16),
                              label: Text('Terang'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_outlined, size: 16),
                              label: Text('Gelap'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_outlined, size: 16),
                              label: Text('Sistem'),
                            ),
                          ],
                          selected: {currentTheme},
                          onSelectionChanged: (newSelection) {
                            ref.read(themeModeProvider.notifier).setThemeMode(newSelection.first);
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  Divider(height: 1, color: AppColors.getCardBorder(context).withValues(alpha: 0.6)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      PastelIconBox(
                        icon: Icons.style_outlined,
                        color: AppColors.getPrimary(context),
                        size: 38,
                        iconSize: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Gaya Warna',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppColors.getTextMain(context),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pilih palet Indigo, Courtside, atau Neuro modern',
                              style: TextStyle(fontSize: 12, color: AppColors.getTextMuted(context)),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Consumer(
                    builder: (context, ref, child) {
                      final currentStyle = ref.watch(themeStyleProvider);
                      return SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<AppThemeStyle>(
                          key: const Key('theme_style_segmented_button'),
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: AppThemeStyle.indigo,
                              icon: Icon(Icons.auto_awesome_outlined, size: 16),
                              label: Text('Indigo', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                            ButtonSegment(
                              value: AppThemeStyle.courtside,
                              icon: Icon(Icons.local_florist_outlined, size: 16),
                              label: Text('Courtside', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                            ButtonSegment(
                              value: AppThemeStyle.neuro,
                              icon: Icon(Icons.layers_outlined, size: 16),
                              label: Text('Neuro', maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ],
                          selected: {currentStyle},
                          onSelectionChanged: (newSelection) {
                            ref.read(themeStyleProvider.notifier).setThemeStyle(newSelection.first);
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Server API Settings
            StatefulBuilder(
              builder: (context, setLocalState) {
                return AppCard(
                  padding: EdgeInsets.zero,
                  child: InkWell(
                    key: const Key('settings_server_ip_tile'),
                    borderRadius: BorderRadius.circular(AppColors.brand(context).cardRadius),
                    onTap: () async {
                      final saved = await ServerSettingsDialog.show(context);
                      if (saved == true && context.mounted) {
                        setLocalState(() {});
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          PastelIconBox(
                            icon: Icons.dns_rounded,
                            color: AppColors.getPrimary(context),
                            size: 40,
                            iconSize: 20,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Alamat Server API',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.getTextMain(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ApiConfig.displayHostUrl,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.getTextMuted(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.getTextMuted(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Logout Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.statusRejected,
                  side: const BorderSide(color: AppColors.statusRejected),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Keluar dari Akun', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () async {
                  await ref.read(authProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
