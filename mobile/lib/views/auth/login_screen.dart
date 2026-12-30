import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/api_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_providers.dart';
import '../widgets/server_settings_dialog.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final bool? showDemoAccountsOverride;

  const LoginScreen({super.key, this.showDemoAccountsOverride});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static const bool _isDemoMode = bool.fromEnvironment('DEMO_MODE', defaultValue: false);

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  bool get _shouldShowDemoAccounts =>
      widget.showDemoAccountsOverride ?? (kDebugMode || _isDemoMode);

  @override
  void initState() {
    super.initState();
    ApiConfig.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _openServerSettings() async {
    final saved = await ServerSettingsDialog.show(context);
    if (saved == true && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email dan kata sandi wajib diisi')),
      );
      return;
    }

    final success = await ref.read(authProvider.notifier).login(email, password);
    if (success && mounted) {
      context.go('/issues');
    }
  }

  void _fillAccount(String email, String role) {
    setState(() {
      _emailController.text = email;
      _passwordController.text = 'password123';
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App Logo & Greeting
                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        gradient: AppColors.getHeroGradient(context),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.getPrimary(context).withValues(alpha: 0.28),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.assignment_late_rounded,
                        color: AppColors.getOnPrimary(context),
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'KendalaKu',
                    textAlign: TextAlign.center,
                    style: AppTheme.brandScriptStyle(
                      context,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.getTextMain(context),
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Manajemen Kendala Toko Pakan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.getTextMuted(context),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Modern Card Container untuk Form Login
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.getCardColor(context),
                      borderRadius: AppColors.getCardBorderRadius(context),
                      border: Border.all(color: AppColors.getCardBorder(context)),
                      boxShadow: AppColors.getCardShadow(context),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Error Message Banner
                        if (authState.errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.statusRejectedBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.statusRejected.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline_rounded, color: AppColors.statusRejected, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    authState.errorMessage!,
                                    style: const TextStyle(color: AppColors.statusRejected, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Email Form
                        const Text('Email Kerja', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            hintText: 'nama@kendalaku.com',
                            prefixIcon: Icon(Icons.email_outlined, size: 20),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Password Form
                        const Text('Kata Sandi', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            hintText: 'Minimal 6 karakter',
                            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Submit Button
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: authState.isLoading ? null : _handleLogin,
                      child: authState.isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : const Text('Masuk ke Dashboard', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  if (_shouldShowDemoAccounts) ...[
                    const SizedBox(height: 28),

                    // Demo Quick Switcher Chips (Hanya Debug / DEMO_MODE=true)
                    const Divider(color: AppColors.cardBorder),
                    const SizedBox(height: 12),
                    const Text(
                      'Akun Demo Cepat (Klik untuk Mengisi):',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        ActionChip(
                          avatar: Icon(Icons.admin_panel_settings, size: 14, color: AppColors.getPrimary(context)),
                          label: const Text('Admin (Sonny)', style: TextStyle(fontSize: 11)),
                          onPressed: () => _fillAccount('admin@kendalaku.com', 'Admin'),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.support_agent_rounded, size: 14, color: AppColors.accentTeal),
                          label: const Text('Petugas 1 (Rina)', style: TextStyle(fontSize: 11)),
                          onPressed: () => _fillAccount('petugas1@kendalaku.com', 'Petugas'),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.support_agent_rounded, size: 14, color: AppColors.accentTeal),
                          label: const Text('Petugas 2 (Budi)', style: TextStyle(fontSize: 11)),
                          onPressed: () => _fillAccount('petugas2@kendalaku.com', 'Petugas'),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  Center(
                    child: InkWell(
                      key: const Key('login_server_pill'),
                      onTap: _openServerSettings,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brand(context).subtleSurface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.brand(context).cardBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: AppColors.getPrimary(context),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Server: ${ApiConfig.displayHostUrl}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.getTextMuted(context),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.edit_outlined,
                              size: 14,
                              color: AppColors.getTextMuted(context),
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
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                key: const Key('login_server_settings_button'),
                tooltip: 'Pengaturan IP Server',
                onPressed: _openServerSettings,
                icon: Icon(
                  Icons.settings_outlined,
                  color: AppColors.getTextMuted(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
