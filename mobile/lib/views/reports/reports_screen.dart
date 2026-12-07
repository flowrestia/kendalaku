import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/utils/web_download.dart';
import '../../providers/app_providers.dart';
import '../widgets/design_system.dart';
import '../widgets/error_view.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  bool _isExporting = false;

  Future<void> _pickDateRange(BuildContext context) async {
    final rangeState = ref.read(reportDateRangeProvider);
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initialDateRange: rangeState.from != null && rangeState.to != null
          ? DateTimeRange(start: rangeState.from!, end: rangeState.to!)
          : null,
      builder: (context, child) {
        final brand = AppColors.brand(context);
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: brand.primary,
                  onPrimary: brand.onPrimary,
                  surface: brand.surface,
                  onSurface: brand.textMain,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      ref.read(reportDateRangeProvider.notifier).setRange(picked.start, picked.end);
    }
  }

  void _setPresetRange(String preset) {
    final now = DateTime.now();
    switch (preset) {
      case 'today':
        final start = DateTime(now.year, now.month, now.day);
        final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
        ref.read(reportDateRangeProvider.notifier).setRange(start, end);
        break;
      case '7d':
        final start = now.subtract(const Duration(days: 7));
        ref.read(reportDateRangeProvider.notifier).setRange(start, now);
        break;
      case 'month':
        final start = DateTime(now.year, now.month, 1);
        ref.read(reportDateRangeProvider.notifier).setRange(start, now);
        break;
      case 'all':
      default:
        ref.read(reportDateRangeProvider.notifier).clear();
        break;
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _isExporting = true);
    try {
      final range = ref.read(reportDateRangeProvider);
      final fromStr = range.from != null ? DateFormat('yyyy-MM-dd').format(range.from!) : null;
      final toStr = range.to != null ? DateFormat('yyyy-MM-dd').format(range.to!) : null;

      final repo = ref.read(repositoryProvider);
      final csvContent = await repo.exportReportCsv(from: fromStr, to: toStr);

      final fileName = (fromStr != null && toStr != null)
          ? 'laporan_kendala_${fromStr}_sd_$toStr.csv'
          : 'laporan_kendala.csv';

      if (kIsWeb) {
        downloadCsvWeb(csvContent, fileName);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Laporan CSV berhasil diunduh'),
              backgroundColor: AppColors.statusResolved,
            ),
          );
        }
      } else {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/$fileName');
        await file.writeAsString(csvContent);
        final shareResult = await Share.shareXFiles(
          [XFile(file.path, mimeType: 'text/csv')],
          subject: 'Laporan KendalaKu ($fileName)',
        );
        if (mounted && shareResult.status != ShareResultStatus.dismissed) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Laporan CSV siap dibagikan'),
              backgroundColor: AppColors.statusResolved,
            ),
          );
        }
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
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportAsync = ref.watch(reportRecapProvider);
    final rangeState = ref.watch(reportDateRangeProvider);
    final isDark = AppColors.isDark(context);

    final isAllActive = rangeState.from == null && rangeState.to == null;

    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(reportRecapProvider);
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Bar Learnova style
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isVeryNarrow = constraints.maxWidth < 360;
                    if (isVeryNarrow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rekap & Laporan',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.getTextMain(context),
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Analitik berkala dan performa operasional',
                            style: TextStyle(fontSize: 12, color: AppColors.getTextMuted(context)),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _isExporting ? null : _exportCsv,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.getPrimary(context),
                                foregroundColor: AppColors.getOnPrimary(context),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                shape: AppColors.brand(context).usePillButtons
                                    ? const StadiumBorder()
                                    : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: _isExporting
                                  ? SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(color: AppColors.getOnPrimary(context), strokeWidth: 2),
                                    )
                                  : const Icon(Icons.download_rounded, size: 18),
                              label: const Text('Ekspor CSV', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ),
                          ),
                        ],
                      );
                    }

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rekap & Laporan',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.getTextMain(context),
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Analitik berkala dan performa operasional',
                                style: TextStyle(fontSize: 12, color: AppColors.getTextMuted(context)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: _isExporting ? null : _exportCsv,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.getPrimary(context),
                            foregroundColor: AppColors.getOnPrimary(context),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            shape: AppColors.brand(context).usePillButtons
                                ? const StadiumBorder()
                                : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: _isExporting
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(color: AppColors.getOnPrimary(context), strokeWidth: 2),
                                )
                              : const Icon(Icons.download_rounded, size: 18),
                          label: const Text('Ekspor CSV', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Date Range Picker Card
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          PastelIconBox(
                            icon: Icons.date_range_rounded,
                            color: AppColors.getPrimary(context),
                            size: 38,
                            iconSize: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Rentang Waktu Laporan', style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context))),
                                const SizedBox(height: 2),
                                Text(
                                  rangeState.from != null && rangeState.to != null
                                      ? '${DateFormat('dd MMM yyyy').format(rangeState.from!)} - ${DateFormat('dd MMM yyyy').format(rangeState.to!)}'
                                      : 'Semua Periode (Keseluruhan Data)',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.getTextMain(context)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (rangeState.from != null)
                            IconButton(
                              icon: Icon(Icons.clear_rounded, size: 18, color: AppColors.getTextMuted(context)),
                              tooltip: 'Reset Periode',
                              onPressed: () {
                                ref.read(reportDateRangeProvider.notifier).clear();
                              },
                            ),
                          OutlinedButton(
                            onPressed: () => _pickDateRange(context),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              foregroundColor: AppColors.getPrimary(context),
                              side: BorderSide(color: AppColors.getPrimary(context)),
                              shape: AppColors.brand(context).usePillButtons
                                  ? const StadiumBorder()
                                  : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Ubah', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: AppColors.getCardBorder(context).withValues(alpha: 0.6)),
                      const SizedBox(height: 10),

                      // Quick Preset Chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildPresetChip('Semua', isAllActive, () => _setPresetRange('all')),
                            const SizedBox(width: 8),
                            _buildPresetChip('Hari Ini', false, () => _setPresetRange('today')),
                            const SizedBox(width: 8),
                            _buildPresetChip('7 Hari', false, () => _setPresetRange('7d')),
                            const SizedBox(width: 8),
                            _buildPresetChip('Bulan Ini', false, () => _setPresetRange('month')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                reportAsync.when(
                  data: (recap) {
                    final percentResolved = recap.totalKendala > 0
                        ? ((recap.rekapStatus.selesai / recap.totalKendala) * 100).toStringAsFixed(1)
                        : '0.0';

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Stat Cards Grid (Learnova LMS style)
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 600;
                            if (isWide) {
                              return Row(
                                children: [
                                  Expanded(
                                    child: StatCard(
                                      title: 'Total Kendala',
                                      value: recap.totalKendala.toString(),
                                      icon: Icons.assignment_outlined,
                                      iconColor: AppColors.pastelBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: StatCard(
                                      title: 'Terselesaikan',
                                      value: '$percentResolved%',
                                      icon: Icons.check_circle_outline_rounded,
                                      iconColor: AppColors.pastelGreen,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: StatCard(
                                      title: 'Sedang Proses',
                                      value: recap.rekapStatus.sedangDiproses.toString(),
                                      icon: Icons.sync_rounded,
                                      iconColor: AppColors.pastelOrange,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: StatCard(
                                      title: 'Ditolak',
                                      value: recap.rekapStatus.ditolak.toString(),
                                      icon: Icons.cancel_outlined,
                                      iconColor: AppColors.pastelPink,
                                    ),
                                  ),
                                ],
                              );
                            }

                            if (constraints.maxWidth < 360) {
                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                clipBehavior: Clip.none,
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 150,
                                      child: StatCard(
                                        title: 'Total Kendala',
                                        value: recap.totalKendala.toString(),
                                        icon: Icons.assignment_outlined,
                                        iconColor: AppColors.pastelBlue,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    SizedBox(
                                      width: 150,
                                      child: StatCard(
                                        title: 'Terselesaikan',
                                        value: '$percentResolved%',
                                        icon: Icons.check_circle_outline_rounded,
                                        iconColor: AppColors.pastelGreen,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    SizedBox(
                                      width: 150,
                                      child: StatCard(
                                        title: 'Sedang Proses',
                                        value: recap.rekapStatus.sedangDiproses.toString(),
                                        icon: Icons.sync_rounded,
                                        iconColor: AppColors.pastelOrange,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    SizedBox(
                                      width: 150,
                                      child: StatCard(
                                        title: 'Ditolak',
                                        value: recap.rekapStatus.ditolak.toString(),
                                        icon: Icons.cancel_outlined,
                                        iconColor: AppColors.pastelPink,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            // Mobile grid
                            return Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: StatCard(
                                        title: 'Total Kendala',
                                        value: recap.totalKendala.toString(),
                                        icon: Icons.assignment_outlined,
                                        iconColor: AppColors.pastelBlue,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: StatCard(
                                        title: 'Terselesaikan',
                                        value: '$percentResolved%',
                                        icon: Icons.check_circle_outline_rounded,
                                        iconColor: AppColors.pastelGreen,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: StatCard(
                                        title: 'Sedang Proses',
                                        value: recap.rekapStatus.sedangDiproses.toString(),
                                        icon: Icons.sync_rounded,
                                        iconColor: AppColors.pastelOrange,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: StatCard(
                                        title: 'Ditolak',
                                        value: recap.rekapStatus.ditolak.toString(),
                                        icon: Icons.cancel_outlined,
                                        iconColor: AppColors.pastelPink,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        // Highlight Card Kategori Paling Sering (Learnova LMS style)
                        AppCard(
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            children: [
                              PastelIconBox(
                                icon: Icons.trending_up_rounded,
                                color: AppColors.accentOrange,
                                size: 48,
                                iconSize: 26,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Kategori Masalah Paling Sering',
                                      style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 12),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      recap.kategoriPalingSering ?? 'Tidak Ada',
                                      style: TextStyle(
                                        color: AppColors.getTextMain(context),
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('Total Kasus', style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11)),
                                  Text(
                                    recap.totalKendala.toString(),
                                    style: TextStyle(
                                      color: AppColors.getPrimary(context),
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Rekap Status Global
                        SectionHeader(title: 'Ringkasan Status Penanganan'),
                        const SizedBox(height: 10),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isNarrow = constraints.maxWidth < 420;
                            if (isNarrow) {
                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    SizedBox(width: 76, child: _buildMiniStatusCard('Baru', recap.rekapStatus.baru, AppColors.statusNew, isDark ? AppColors.statusNew.withValues(alpha: 0.15) : AppColors.statusNewBg, isFixed: true)),
                                    const SizedBox(width: 8),
                                    SizedBox(width: 80, child: _buildMiniStatusCard('Proses', recap.rekapStatus.sedangDiproses, AppColors.statusProcessing, isDark ? AppColors.statusProcessing.withValues(alpha: 0.15) : AppColors.statusProcessingBg, isFixed: true)),
                                    const SizedBox(width: 8),
                                    SizedBox(width: 88, child: _buildMiniStatusCard('Menunggu', recap.rekapStatus.menungguInformasi, AppColors.statusWaiting, isDark ? AppColors.statusWaiting.withValues(alpha: 0.15) : AppColors.statusWaitingBg, isFixed: true)),
                                    const SizedBox(width: 8),
                                    SizedBox(width: 80, child: _buildMiniStatusCard('Selesai', recap.rekapStatus.selesai, AppColors.statusResolved, isDark ? AppColors.statusResolved.withValues(alpha: 0.15) : AppColors.statusResolvedBg, isFixed: true)),
                                    const SizedBox(width: 8),
                                    SizedBox(width: 80, child: _buildMiniStatusCard('Ditolak', recap.rekapStatus.ditolak, AppColors.statusRejected, isDark ? AppColors.statusRejected.withValues(alpha: 0.15) : AppColors.statusRejectedBg, isFixed: true)),
                                  ],
                                ),
                              );
                            }

                            return Row(
                              children: [
                                _buildMiniStatusCard('Baru', recap.rekapStatus.baru, AppColors.statusNew, isDark ? AppColors.statusNew.withValues(alpha: 0.15) : AppColors.statusNewBg),
                                const SizedBox(width: 6),
                                _buildMiniStatusCard('Proses', recap.rekapStatus.sedangDiproses, AppColors.statusProcessing, isDark ? AppColors.statusProcessing.withValues(alpha: 0.15) : AppColors.statusProcessingBg),
                                const SizedBox(width: 6),
                                _buildMiniStatusCard('Menunggu', recap.rekapStatus.menungguInformasi, AppColors.statusWaiting, isDark ? AppColors.statusWaiting.withValues(alpha: 0.15) : AppColors.statusWaitingBg),
                                const SizedBox(width: 6),
                                _buildMiniStatusCard('Selesai', recap.rekapStatus.selesai, AppColors.statusResolved, isDark ? AppColors.statusResolved.withValues(alpha: 0.15) : AppColors.statusResolvedBg),
                                const SizedBox(width: 6),
                                _buildMiniStatusCard('Ditolak', recap.rekapStatus.ditolak, AppColors.statusRejected, isDark ? AppColors.statusRejected.withValues(alpha: 0.15) : AppColors.statusRejectedBg),
                              ],
                            );
                          },
                        ),

                        const SizedBox(height: 24),

                        // Rincian per Kategori
                        SectionHeader(title: 'Rincian per Kategori Masalah'),
                        const SizedBox(height: 10),

                        if (recap.perKategori.isEmpty)
                          AppCard(
                            padding: const EdgeInsets.all(32),
                            child: Center(
                              child: Text('Tidak ada data pada periode ini', style: TextStyle(color: AppColors.getTextMuted(context))),
                            ),
                          )
                        else
                          ...recap.perKategori.map((kat) {
                            final color = AppColors.fromHex(kat.warnaHex);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AppCard(
                                padding: const EdgeInsets.all(16),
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
                                                width: 12,
                                                height: 12,
                                                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  kat.nama,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                    color: AppColors.getTextMain(context),
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: color.withValues(alpha: isDark ? 0.2 : 0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '${kat.total} Kasus',
                                            style: TextStyle(
                                              color: isDark ? Colors.white : color,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 4,
                                      children: [
                                        Text('Baru: ${kat.status.baru}', style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context))),
                                        Text('Diproses: ${kat.status.sedangDiproses}', style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context))),
                                        Text('Menunggu: ${kat.status.menungguInformasi}', style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context))),
                                        Text('Selesai: ${kat.status.selesai}', style: const TextStyle(fontSize: 11, color: AppColors.statusResolved, fontWeight: FontWeight.bold)),
                                        Text('Ditolak: ${kat.status.ditolak}', style: const TextStyle(fontSize: 11, color: AppColors.statusRejected)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (err, _) => ErrorView.fromException(
                    error: err,
                    onRetry: () => ref.invalidate(reportRecapProvider),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPresetChip(String label, bool isSelected, VoidCallback onTap) {
    final brand = AppColors.brand(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? brand.primary : AppColors.getCardBorder(context).withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? brand.onPrimary : AppColors.getTextMuted(context),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStatusCard(String label, int val, Color fg, Color bg, {bool isFixed = false}) {
    final card = Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: fg),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(val.toString(), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: fg)),
        ],
      ),
    );

    if (isFixed) return card;
    return Expanded(child: card);
  }
}
