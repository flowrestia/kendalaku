import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../core/config/api_config.dart';
import '../../core/theme/app_colors.dart';

typedef ServerHealthCheck = Future<bool> Function(String healthUrl);

class ServerSettingsDialog extends StatefulWidget {
  final ServerHealthCheck? healthCheckOverride;

  const ServerSettingsDialog({super.key, this.healthCheckOverride});

  static Future<bool?> show(
    BuildContext context, {
    ServerHealthCheck? healthCheckOverride,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ServerSettingsDialog(
        healthCheckOverride: healthCheckOverride,
      ),
    );
  }

  @override
  State<ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends State<ServerSettingsDialog> {
  late final TextEditingController _controller;
  bool _isTesting = false;
  bool? _isConnected;
  String? _statusMessage;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ApiConfig.displayHostUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _defaultHealthCheck(String healthUrl) async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
      ),
    );
    final res = await dio.get(healthUrl);
    return res.statusCode != null &&
        res.statusCode! >= 200 &&
        res.statusCode! < 300;
  }

  Future<void> _testConnection() async {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _validationError = 'Alamat server tidak boleh kosong';
      });
      return;
    }

    final normalized = ApiConfig.normalizeServerBase(raw);
    final healthUrl = '$normalized/health';

    setState(() {
      _validationError = null;
      _isTesting = true;
      _isConnected = null;
      _statusMessage = null;
    });

    try {
      final checker = widget.healthCheckOverride ?? _defaultHealthCheck;
      final ok = await checker(healthUrl);
      if (!mounted) return;
      setState(() {
        _isTesting = false;
        _isConnected = ok;
        _statusMessage = ok
            ? 'Server terhubung dan siap digunakan!'
            : 'Server merespons tidak normal. Periksa backend.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isTesting = false;
        _isConnected = false;
        _statusMessage =
            'Tidak dapat terhubung ke server. Periksa IP & pastikan backend aktif.';
      });
    }
  }

  Future<void> _resetDefault() async {
    await ApiConfig.setCustomUrl(null);
    if (!mounted) return;
    setState(() {
      _controller.text = ApiConfig.defaultHostUrl;
      _validationError = null;
      _isConnected = null;
      _statusMessage = 'Alamat dikembalikan ke bawaan.';
    });
  }

  Future<void> _save() async {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _validationError = 'Alamat server tidak boleh kosong';
      });
      return;
    }

    final normalized = ApiConfig.normalizeServerBase(raw);
    if (normalized == ApiConfig.defaultHostUrl && !ApiConfig.hasCustomUrl) {
      await ApiConfig.setCustomUrl(null);
    } else {
      await ApiConfig.setCustomUrl(normalized);
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brand(context);
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(brand.cardRadius),
      ),
      backgroundColor: brand.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: brand.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.dns_rounded,
                      color: brand.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Pengaturan IP Server',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: brand.textMain,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Sesuaikan alamat IP jika laptop dan HP terhubung ke Wi-Fi atau jaringan lain:',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: brand.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.url,
                autocorrect: false,
                onChanged: (_) {
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Alamat / IP Server',
                  hintText: 'http://192.168.1.10:8080',
                  errorText: _validationError,
                  prefixIcon: Icon(Icons.link_rounded, color: brand.primary),
                  filled: true,
                  fillColor: brand.subtleSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: brand.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: brand.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: brand.primary, width: 1.6),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _isTesting ? null : _testConnection,
                icon: _isTesting
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: brand.primary,
                        ),
                      )
                    : Icon(Icons.podcasts_rounded, size: 18, color: brand.primary),
                label: Text(
                  _isTesting ? 'Menguji Koneksi...' : 'Uji Koneksi Server',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: brand.textMain,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  side: BorderSide(color: brand.cardBorder, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _isConnected == true
                        ? const Color(0xFF16A34A).withValues(alpha: 0.12)
                        : _isConnected == false
                            ? const Color(0xFFDC2626).withValues(alpha: 0.12)
                            : brand.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isConnected == true
                          ? const Color(0xFF16A34A).withValues(alpha: 0.35)
                          : _isConnected == false
                              ? const Color(0xFFDC2626).withValues(alpha: 0.35)
                              : brand.cardBorder,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _isConnected == true
                            ? Icons.check_circle_rounded
                            : _isConnected == false
                                ? Icons.error_rounded
                                : Icons.info_rounded,
                        size: 18,
                        color: _isConnected == true
                            ? const Color(0xFF16A34A)
                            : _isConnected == false
                                ? const Color(0xFFDC2626)
                                : brand.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: brand.textMain,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: brand.subtleSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: brand.cardBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: brand.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cek IP laptop lewat perintah "ipconfig" di CMD.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: brand.textMuted,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: _resetDefault,
                    child: Text(
                      'Reset Bawaan',
                      style: TextStyle(color: brand.textMuted),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(
                      'Batal',
                      style: TextStyle(color: brand.textMuted),
                    ),
                  ),
                  FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: brand.primary,
                      foregroundColor: brand.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                    child: const Text('Simpan'),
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
