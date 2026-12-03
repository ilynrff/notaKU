import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/demo_data.dart';
import '../../core/rupiah.dart';
import '../../core/theme.dart';
import '../../core/widgets/demo_mode_banner.dart';
import '../../core/widgets/empty_state_card.dart';

enum _HistoryTab { nota, laporan }

enum _DateScope { all, today, last7Days }

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  _HistoryTab _activeTab = _HistoryTab.nota;
  bool _isEmptyPreview = false;
  String _selectedStoreId = 'all';
  _DateScope _dateScope = _DateScope.all;

  void _resetFilters() {
    setState(() {
      _selectedStoreId = 'all';
      _dateScope = _DateScope.all;
    });
  }

  void _showReceiptDetail(DemoReceipt receipt) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        final scheme = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Detail Nota (Data Demo)',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _DetailRow(label: 'Toko', value: receipt.storeName),
                _DetailRow(
                  label: 'Tanggal',
                  value: formatHariTanggal(receipt.date),
                ),
                _DetailRow(label: 'Jam Catat', value: receipt.timeLabel),
                _DetailRow(
                  label: 'Nominal',
                  value: formatRupiah(receipt.amount),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Catatan: Ini adalah data demo Fase 1. Aksi ubah/hapus akan tersedia setelah integrasi database.',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showReportSnapshot(DemoSavedReport report) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        final scheme = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Snapshot Laporan (Demo)',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${report.storeLabel} • ${formatRentangTanggal(report.startDate, report.endDate)}',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: SelectableText(
                    report.snapshotText,
                    style: textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = tanggalSaja(now);
    final sevenDaysAgo = today.subtract(const Duration(days: 6));

    final allReceipts = _isEmptyPreview
        ? const <DemoReceipt>[]
        : buildDemoReceipts(now);
    final filteredReceipts = allReceipts.where((item) {
      final matchesStore =
          _selectedStoreId == 'all' || item.storeId == _selectedStoreId;
      final itemDate = tanggalSaja(item.date);
      final matchesDate = switch (_dateScope) {
        _DateScope.all => true,
        _DateScope.today => itemDate == today,
        _DateScope.last7Days => !itemDate.isBefore(sevenDaysAgo),
      };
      return matchesStore && matchesDate;
    }).toList();

    final allReports = _isEmptyPreview
        ? const <DemoSavedReport>[]
        : buildDemoSavedReports(now);
    final filteredReports = allReports.where((report) {
      if (_selectedStoreId == 'all') return true;
      final storeName = demoStores
          .firstWhere(
            (s) => s.id == _selectedStoreId,
            orElse: () => demoStores.first,
          )
          .name;
      return report.storeLabel == storeName ||
          report.storeLabel == 'Semua Toko';
    }).toList();

    final hasActiveFilter =
        _selectedStoreId != 'all' || _dateScope != _DateScope.all;

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            DemoModeBanner(
              message: _isEmptyPreview
                  ? 'Mode kosong aktif untuk memeriksa tampilan riwayat saat belum ada data.'
                  : 'Menampilkan riwayat nota & laporan demo sementara (Fase 1).',
              showEmptyToggle: true,
              isEmptyPreview: _isEmptyPreview,
              onToggleEmptyPreview: (value) {
                setState(() => _isEmptyPreview = value);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            SegmentedButton<_HistoryTab>(
              segments: const [
                ButtonSegment<_HistoryTab>(
                  value: _HistoryTab.nota,
                  icon: Icon(Icons.receipt_long_outlined),
                  label: Text('Riwayat Nota'),
                ),
                ButtonSegment<_HistoryTab>(
                  value: _HistoryTab.laporan,
                  icon: Icon(Icons.summarize_outlined),
                  label: Text('Riwayat Laporan'),
                ),
              ],
              selected: {_activeTab},
              onSelectionChanged: (selection) {
                setState(() => _activeTab = selection.first);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Semua Toko'),
                    selected: _selectedStoreId == 'all',
                    onSelected: (_) {
                      setState(() => _selectedStoreId = 'all');
                    },
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  for (final store in demoStores) ...[
                    FilterChip(
                      label: Text(store.name),
                      selected: _selectedStoreId == store.id,
                      onSelected: (_) {
                        setState(() => _selectedStoreId = store.id);
                      },
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                ],
              ),
            ),
            if (_activeTab == _HistoryTab.nota) ...[
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua Tanggal'),
                      selected: _dateScope == _DateScope.all,
                      onSelected: (_) {
                        setState(() => _dateScope = _DateScope.all);
                      },
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      label: const Text('Hari Ini'),
                      selected: _dateScope == _DateScope.today,
                      onSelected: (_) {
                        setState(() => _dateScope = _DateScope.today);
                      },
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      label: const Text('7 Hari Terakhir'),
                      selected: _dateScope == _DateScope.last7Days,
                      onSelected: (_) {
                        setState(() => _dateScope = _DateScope.last7Days);
                      },
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (_activeTab == _HistoryTab.nota) ...[
              if (filteredReceipts.isEmpty)
                EmptyStateCard(
                  icon: Icons.receipt_long_outlined,
                  title: _isEmptyPreview
                      ? 'Belum ada riwayat nota'
                      : 'Tidak ada nota yang cocok',
                  message: _isEmptyPreview
                      ? 'Nota yang Anda catat nantinya akan tersimpan berurutan di sini.'
                      : 'Ubah filter toko atau rentang tanggal untuk melihat catatan demo lainnya.',
                  actionLabel:
                      !_isEmptyPreview && hasActiveFilter ? 'Reset Filter' : null,
                  onAction:
                      !_isEmptyPreview && hasActiveFilter ? _resetFilters : null,
                )
              else
                for (var i = 0; i < filteredReceipts.length; i++) ...[
                  _ReceiptHistoryCard(
                    receipt: filteredReceipts[i],
                    onTap: () => _showReceiptDetail(filteredReceipts[i]),
                  ),
                  if (i < filteredReceipts.length - 1)
                    const SizedBox(height: AppSpacing.sm),
                ],
            ] else ...[
              if (filteredReports.isEmpty)
                EmptyStateCard(
                  icon: Icons.summarize_outlined,
                  title: 'Belum ada riwayat laporan',
                  message:
                      'Laporan yang disimpan nantinya mempertahankan snapshot teks asli meskipun data transaksi berubah.',
                  actionLabel:
                      !_isEmptyPreview && hasActiveFilter ? 'Reset Filter' : null,
                  onAction:
                      !_isEmptyPreview && hasActiveFilter ? _resetFilters : null,
                )
              else
                for (var i = 0; i < filteredReports.length; i++) ...[
                  _ReportHistoryCard(
                    report: filteredReports[i],
                    onTap: () => _showReportSnapshot(filteredReports[i]),
                  ),
                  if (i < filteredReports.length - 1)
                    const SizedBox(height: AppSpacing.sm),
                ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ReceiptHistoryCard extends StatelessWidget {
  const _ReceiptHistoryCard({
    required this.receipt,
    required this.onTap,
  });

  final DemoReceipt receipt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.receipt_outlined,
                  color: scheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      receipt.storeName,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatTanggalLengkap(receipt.date)} • ${receipt.timeLabel} • Demo',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatRupiah(receipt.amount),
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportHistoryCard extends StatelessWidget {
  const _ReportHistoryCard({
    required this.report,
    required this.onTap,
  });

  final DemoSavedReport report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      report.storeLabel,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Snapshot Demo',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Periode: ${formatRentangTanggal(report.startDate, report.endDate)}',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Dibuat ${formatTanggalSingkat(report.createdDate)}',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    formatRupiah(report.totalAmount),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
