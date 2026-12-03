import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/demo_data.dart';
import '../../core/rupiah.dart';
import '../../core/theme.dart';
import '../../core/widgets/demo_mode_banner.dart';

class InputPage extends StatefulWidget {
  const InputPage({super.key});

  @override
  State<InputPage> createState() => _InputPageState();
}

class _InputPageState extends State<InputPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  DateTime _selectedDate = tanggalSaja(DateTime.now());
  String? _selectedStoreId;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = tanggalSaja(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: now,
      helpText: 'Pilih Tanggal Transaksi',
    );
    if (picked != null) {
      setState(() => _selectedDate = tanggalSaja(picked));
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _amountController.clear();
    setState(() {
      _selectedDate = tanggalSaja(DateTime.now());
      _selectedStoreId = null;
    });
  }

  void _handleSave() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final amount = parseRupiahInput(_amountController.text) ?? 0;
    final store = demoStores.firstWhere((s) => s.id == _selectedStoreId);

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Validasi Input Berhasil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tanggal: ${formatHariTanggal(_selectedDate)}'),
            const SizedBox(height: AppSpacing.xs),
            Text('Toko: ${store.name}'),
            const SizedBox(height: AppSpacing.xs),
            Text('Nominal: ${formatRupiah(amount)}'),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Catatan: Nota belum disimpan secara permanen karena penyimpanan database belum dihubungkan pada Fase 1.',
              style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                    color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _resetForm();
            },
            child: const Text('Reset Form'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = tanggalSaja(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Input Nota')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DemoModeBanner(
                  message:
                      'Daftar toko masih data demo sementara. Tombol simpan hanya menguji validasi form (belum menyimpan ke database).',
                ),
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tanggal Transaksi',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.calendar_today_outlined),
                              suffixIcon: Icon(Icons.arrow_drop_down_rounded),
                            ),
                            child: Text(
                              formatHariTanggal(_selectedDate),
                              style: textTheme.bodyLarge,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          children: [
                            ChoiceChip(
                              label: const Text('Hari Ini'),
                              selected: _selectedDate == today,
                              onSelected: (_) {
                                setState(() => _selectedDate = today);
                              },
                            ),
                            ChoiceChip(
                              label: const Text('Kemarin'),
                              selected: _selectedDate == yesterday,
                              onSelected: (_) {
                                setState(() => _selectedDate = yesterday);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Toko (Data Demo)',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedStoreId,
                          isExpanded: true,
                          hint: const Text('Pilih toko'),
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.storefront_outlined),
                          ),
                          items: demoStores
                              .map(
                                (store) => DropdownMenuItem<String>(
                                  value: store.id,
                                  child: Text('${store.name} (${store.category})'),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            setState(() => _selectedStoreId = value);
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Pilih toko terlebih dahulu';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Nominal Penjualan',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          inputFormatters: [RupiahTextInputFormatter()],
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: InputDecoration(
                            prefixText: 'Rp ',
                            prefixStyle: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant,
                            ),
                            hintText: '0',
                            helperText: 'Contoh: ketik 150000 menjadi 150.000',
                          ),
                          validator: (value) {
                            final parsed = parseRupiahInput(value ?? '');
                            if (value == null || value.trim().isEmpty) {
                              return 'Nominal penjualan wajib diisi';
                            }
                            if (parsed == null) {
                              return 'Masukkan nominal lebih dari Rp0';
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) => _handleSave(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  onPressed: _handleSave,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Simpan Nota'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Satu toko pada tanggal yang sama dapat memiliki beberapa nota terpisah.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
