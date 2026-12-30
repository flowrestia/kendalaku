import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_util.dart';
import '../../core/utils/error_mapper.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';
import 'design_system.dart';

class JeejakIntegrationCard extends ConsumerStatefulWidget {
  const JeejakIntegrationCard({super.key});

  @override
  ConsumerState<JeejakIntegrationCard> createState() => _JeejakIntegrationCardState();
}

class _JeejakIntegrationCardState extends ConsumerState<JeejakIntegrationCard> {
  final _baseUrlController = TextEditingController();
  final _apiKeyController = TextEditingController();
  bool _isActive = false;
  bool _obscureApiKey = true;
  bool _initializedFromRemote = false;

  bool _isSaving = false;
  bool _isTesting = false;
  bool _isSyncing = false;
  bool? _lastConnected;
  String? _statusNote;

  @override
  void dispose() {
    _baseUrlController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  void _syncControllersIfNeeded(JeejakSettings s) {
    if (_initializedFromRemote) return;
    _baseUrlController.text = s.baseUrl;
    _apiKeyController.text = s.apiKey;
    _isActive = s.isActive;
    _initializedFromRemote = true;
  }

  Future<void> _saveSettings() async {
    final baseUrl = _baseUrlController.text.trim();
    final apiKey = _apiKeyController.text.trim();

    if (baseUrl.isEmpty || apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Base URL dan API Key wajib diisi'),
          backgroundColor: AppColors.statusRejected,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final saved = await ref.read(repositoryProvider).updateJeejakSettings(
            baseUrl: baseUrl,
            apiKey: apiKey,
            isActive: _isActive,
          );
      _initializedFromRemote = false;
      _syncControllersIfNeeded(saved);
      ref.invalidate(jeejakSettingsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pengaturan integrasi Jeejak berhasil disimpan'),
            backgroundColor: AppColors.statusResolved,
          ),
        );
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorMapper.getMessage(err)),
            backgroundColor: AppColors.statusRejected,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _statusNote = null;
      _lastConnected = null;
    });
    try {
      final res = await ref.read(repositoryProvider).testJeejakConnection();
      if (!mounted) return;
      setState(() {
        _lastConnected = res.connected;
        _statusNote = res.message;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: res.connected ? AppColors.statusResolved : AppColors.statusRejected,
        ),
      );
    } catch (err) {
      if (!mounted) return;
      final msg = ErrorMapper.getMessage(err);
      setState(() {
        _lastConnected = false;
        _statusNote = msg;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.statusRejected),
      );
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
  }

  Future<void> _syncNow() async {
    setState(() => _isSyncing = true);
    try {
      final res = await ref.read(repositoryProvider).syncJeejakResi();
      ref.invalidate(jeejakSettingsProvider);
      ref.invalidate(ordersProvider);
      if (!mounted) return;
      setState(() {
        _lastConnected = true;
        _statusNote = '${res.syncedCount} resi berhasil disinkronkan';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${res.syncedCount} data resi masuk ke daftar pesanan'),
          backgroundColor: AppColors.statusResolved,
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorMapper.getMessage(err)),
          backgroundColor: AppColors.statusRejected,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(jeejakSettingsProvider);
    final brand = AppColors.brand(context);

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: settingsAsync.when(
        data: (setting) {
          _syncControllersIfNeeded(setting);
          final lastSyncText = setting.lastSyncedAt != null && setting.lastSyncedAt!.isNotEmpty
              ? DateUtil.formatFull(setting.lastSyncedAt)
              : 'Belum pernah disinkronkan';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PastelIconBox(
                    icon: Icons.sync_rounded,
                    color: brand.primary,
                    size: 40,
                    iconSize: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Integrasi API Jeejak',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: brand.textMain,
                          ),
                        ),
                        Text(
                          'Sinkronisasi data resi otomatis ke daftar pesanan',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: brand.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _baseUrlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Base URL API Jeejak',
                  hintText: 'http://localhost:8080/api/v1/mock/jeejak/resi',
                  prefixIcon: Icon(Icons.link_rounded, size: 19),
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _apiKeyController,
                obscureText: _obscureApiKey,
                decoration: InputDecoration(
                  labelText: 'API Key',
                  hintText: 'Masukkan API Key Jeejak',
                  prefixIcon: const Icon(Icons.vpn_key_outlined, size: 19),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureApiKey ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 19,
                    ),
                    onPressed: () => setState(() => _obscureApiKey = !_obscureApiKey),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Aktifkan Integrasi',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: brand.textMain,
                  ),
                ),
                subtitle: Text(
                  'Wajib aktif untuk menarik resi dari API Jeejak',
                  style: TextStyle(fontSize: 11.5, color: brand.textMuted),
                ),
                value: _isActive,
                activeTrackColor: brand.primary,
                onChanged: (val) => setState(() => _isActive = val),
              ),

              if (_statusNote != null) ...[
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: (_lastConnected == true
                            ? AppColors.statusResolved
                            : AppColors.statusRejected)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _lastConnected == true ? Icons.check_circle_rounded : Icons.error_rounded,
                        size: 16,
                        color: _lastConnected == true
                            ? AppColors.statusResolved
                            : AppColors.statusRejected,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _statusNote!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: brand.textMain,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 10),
              Text(
                'Terakhir sinkronisasi: $lastSyncText',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: brand.textMuted),
              ),
              const SizedBox(height: 14),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _saveSettings,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.save_outlined, size: 16),
                    label: const Text('Simpan Pengaturan'),
                    style: FilledButton.styleFrom(
                      backgroundColor: brand.primary,
                      foregroundColor: brand.onPrimary,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isTesting ? null : _testConnection,
                    icon: _isTesting
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: brand.primary),
                          )
                        : Icon(Icons.podcasts_rounded, size: 16, color: brand.primary),
                    label: const Text('Tes Koneksi'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: (!_isActive || _isSyncing) ? null : _syncNow,
                    icon: _isSyncing
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: brand.primary),
                          )
                        : const Icon(Icons.cloud_download_outlined, size: 16),
                    label: const Text('Sinkronisasi Resi Sekarang'),
                  ),
                ],
              ),
            ],
          );
        },
        loading: () => Row(
          children: [
            PastelIconBox(
              icon: Icons.sync_rounded,
              color: brand.primary,
              size: 40,
              iconSize: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Integrasi API Jeejak',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: brand.textMain,
                    ),
                  ),
                  Text(
                    'Memuat konfigurasi integrasi...',
                    style: TextStyle(fontSize: 12, color: brand.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
        error: (err, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Integrasi API Jeejak',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: brand.textMain),
            ),
            const SizedBox(height: 6),
            Text(
              ErrorMapper.getMessage(err),
              style: const TextStyle(fontSize: 12, color: AppColors.statusRejected),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => ref.invalidate(jeejakSettingsProvider),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Muat Ulang'),
            ),
          ],
        ),
      ),
    );
  }
}
