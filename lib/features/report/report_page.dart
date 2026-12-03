import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/demo_data.dart';
import '../../core/theme.dart';
import '../../core/widgets/demo_mode_banner.dart';
import '../../core/widgets/section_header.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  static const _allStoresValue = 'all';

  late DateTime _startDate;
  late DateTime _endDate;
  String _selectedStoreId = _allStoresValue;

  @override
  void initState() {
    super.initState();
    final today = tanggalSaja(DateTime.now());
    _endDate = today;
    _startDate = today.subtract(const Duration(days: 2));
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: tanggalSaja(DateTime.now()),
      helpText: 'Pilih Tanggal Mulai',
    );
    if (picked == null) return;

    final normalized = tanggalSaja(picked);
    setState(() {
      _startDate = normalized;
      if (_endDate.isBefore(_startDate)) {
        _endDate = _startDate;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate,
      lastDate: tanggalSaja(DateTime.now()),
      helpText: 'Pilih Tanggal Akhir',
    );
    if (picked == null) return;

    setState(() => _endDate = tanggalSaja(picked));
  }

  String get _selectedStoreLabel {
    if (_selectedStoreId == _allStoresValue) return 'Semua Toko';
    return demoStores
        .firstWhere(
          (s) => s.id == _selectedStoreId,
          orElse: () => demoStores.first,
        )
        .name;
  }

  void _showPhaseOneNotice(String actionName) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$actionName Belum Aktif'),
        content: Text(
          'Tombol "$actionName" saat ini masih berupa elemen tampilan Fase 1. '
          'Fungsi salin teks dan penyimpanan snapshot laporan akan diaktifkan pada fase integrasi berikutnya.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final previewText = buildDemoReportPreviewText(
      startDate: _startDate,
      endDate: _endDate,
      storeFilterLabel: _selectedStoreLabel,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Laporan')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DemoModeBanner(
                message:
                    'Area preview menampilkan contoh format WhatsApp dengan data demo sementara. Tombol aksi belum aktif di Fase 1.',
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rentang Tanggal',
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: _DatePickerTile(
                              label: 'Tanggal Mulai',
                              value: formatTanggalSingkat(_startDate),
                              yearLabel: '${_startDate.year}',
                              onTap: _pickStartDate,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: _DatePickerTile(
                              label: 'Tanggal Akhir',
                              value: formatTanggalSingkat(_endDate),
                              yearLabel: '${_endDate.year}',
                              onTap: _pickEndDate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Filter Toko (Data Demo)',
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedStoreId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.storefront_outlined),
                        ),
                        items: [
                          const DropdownMenuItem<String>(
                            value: _allStoresValue,
                            child: Text('Semua Toko'),
                          ),
                          ...demoStores.map(
                            (store) => DropdownMenuItem<String>(
                              value: store.id,
                              child: Text(store.name),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _selectedStoreId = value);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              SectionHeader(
                title: 'Preview Teks WhatsApp',
                trailing: Text(
                  'Contoh UI',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                color: scheme.surfaceContainerLow,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: SelectableText(
                    previewText,
                    style: textTheme.bodyMedium?.copyWith(
                      fontFamily: 'monospace',
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showPhaseOneNotice('Salin Laporan'),
                      icon: const Icon(Icons.copy_outlined),
                      label: const Text('Salin'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _showPhaseOneNotice('Simpan Laporan'),
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: const Text('Simpan'),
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

class _DatePickerTile extends StatelessWidget {
  const _DatePickerTile({
    required this.label,
    required this.value,
    required this.yearLabel,
    required this.onTap,
  });

  final String label;
  final String value;
  final String yearLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: scheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: Text(
                    '$value $yearLabel',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
