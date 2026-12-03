import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/demo_data.dart';
import '../../core/rupiah.dart';
import '../../core/theme.dart';
import '../../core/widgets/demo_mode_banner.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.onGoToInput,
  });

  final VoidCallback? onGoToInput;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _isEmptyPreview = false;

  String _greetingForHour(int hour) {
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = tanggalSaja(now);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final allDemoReceipts = _isEmptyPreview
        ? const <DemoReceipt>[]
        : buildDemoReceipts(now);
    final todayReceipts = allDemoReceipts
        .where((item) => tanggalSaja(item.date) == today)
        .toList();

    final todayTotal = todayReceipts.fold<int>(
      0,
      (sum, item) => sum + item.amount,
    );
    final todayCount = todayReceipts.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NotaKu'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: Chip(
              visualDensity: VisualDensity.compact,
              side: BorderSide.none,
              backgroundColor: scheme.primaryContainer.withValues(alpha: 0.7),
              label: Text(
                'UI Preview',
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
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
              Text(
                _greetingForHour(now.hour),
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                formatHariTanggal(now),
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              DemoModeBanner(
                message: _isEmptyPreview
                    ? 'Mode kosong aktif untuk memeriksa tampilan saat belum ada transaksi.'
                    : 'Menampilkan data demo sementara. Belum terhubung ke penyimpanan permanen.',
                showEmptyToggle: true,
                isEmptyPreview: _isEmptyPreview,
                onToggleEmptyPreview: (value) {
                  setState(() => _isEmptyPreview = value);
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              _TodaySummaryCard(
                totalAmount: todayTotal,
                receiptCount: todayCount,
                storeCount: _isEmptyPreview
                    ? 0
                    : todayReceipts.map((e) => e.storeId).toSet().length,
                isDemo: !_isEmptyPreview,
                onGoToInput: widget.onGoToInput,
              ),
              const SizedBox(height: AppSpacing.xl),
              SectionHeader(
                title: 'Ringkasan per Toko',
                trailing: Text(
                  _isEmptyPreview ? '0 toko' : 'Hari ini • Demo',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (todayReceipts.isEmpty)
                EmptyStateCard(
                  icon: Icons.receipt_long_outlined,
                  title: 'Belum ada transaksi hari ini',
                  message:
                      'Catat nota penjualan pertama Anda untuk melihat ringkasan per toko hari ini.',
                  actionLabel: 'Catat Nota Pertama',
                  onAction: widget.onGoToInput,
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < demoStores.length; i++) ...[
                      _StoreSummaryTile(
                        store: demoStores[i],
                        receipts: todayReceipts
                            .where((r) => r.storeId == demoStores[i].id)
                            .toList(),
                      ),
                      if (i < demoStores.length - 1)
                        const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodaySummaryCard extends StatelessWidget {
  const _TodaySummaryCard({
    required this.totalAmount,
    required this.receiptCount,
    required this.storeCount,
    required this.isDemo,
    this.onGoToInput,
  });

  final int totalAmount;
  final int receiptCount;
  final int storeCount;
  final bool isDemo;
  final VoidCallback? onGoToInput;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg + 4),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Penjualan Hari Ini',
                  style: textTheme.labelLarge?.copyWith(
                    color: scheme.onPrimary.withValues(alpha: 0.88),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: scheme.onPrimary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isDemo ? 'Data Demo' : 'Kosong',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            formatRupiah(totalAmount),
            style: textTheme.headlineMedium?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [
              _HeroStatItem(
                icon: Icons.receipt_outlined,
                label: '$receiptCount nota tercatat',
                color: scheme.onPrimary,
              ),
              _HeroStatItem(
                icon: Icons.storefront_outlined,
                label: '$storeCount toko aktif hari ini',
                color: scheme.onPrimary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onGoToInput,
              style: FilledButton.styleFrom(
                backgroundColor: scheme.onPrimary,
                foregroundColor: scheme.primary,
              ),
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('Input Nota Baru'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStatItem extends StatelessWidget {
  const _HeroStatItem({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color.withValues(alpha: 0.9)),
        const SizedBox(width: AppSpacing.xs + 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: color.withValues(alpha: 0.92),
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }
}

class _StoreSummaryTile extends StatelessWidget {
  const _StoreSummaryTile({
    required this.store,
    required this.receipts,
  });

  final DemoStore store;
  final List<DemoReceipt> receipts;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final storeTotal = receipts.fold<int>(0, (sum, r) => sum + r.amount);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.store_mall_directory_outlined,
                color: scheme.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.name,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${receipts.length} nota • ${store.category}',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              formatRupiah(storeTotal),
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
