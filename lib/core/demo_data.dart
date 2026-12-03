import 'dates.dart';
import 'rupiah.dart';

/// Data demo sementara khusus untuk keperluan tampilan UI Fase 1.
/// Belum terhubung ke database atau penyimpanan permanen.

class DemoStore {
  const DemoStore({
    required this.id,
    required this.name,
    required this.category,
  });

  final String id;
  final String name;
  final String category;
}

class DemoReceipt {
  const DemoReceipt({
    required this.id,
    required this.storeId,
    required this.storeName,
    required this.date,
    required this.amount,
    required this.timeLabel,
  });

  final String id;
  final String storeId;
  final String storeName;
  final DateTime date;
  final int amount;
  final String timeLabel;
}

class DemoSavedReport {
  const DemoSavedReport({
    required this.id,
    required this.storeLabel,
    required this.startDate,
    required this.endDate,
    required this.createdDate,
    required this.totalAmount,
    required this.snapshotText,
  });

  final String id;
  final String storeLabel;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdDate;
  final int totalAmount;
  final String snapshotText;
}

const List<DemoStore> demoStores = [
  DemoStore(id: 'store-1', name: 'Toko Maju Jaya', category: 'Sembako'),
  DemoStore(id: 'store-2', name: 'Warung Berkah', category: 'Harian'),
  DemoStore(id: 'store-3', name: 'Kios Harapan', category: 'Minuman'),
];

List<DemoReceipt> buildDemoReceipts(DateTime now) {
  final today = tanggalSaja(now);
  final yesterday = today.subtract(const Duration(days: 1));
  final twoDaysAgo = today.subtract(const Duration(days: 2));

  return [
    DemoReceipt(
      id: 'nota-1',
      storeId: 'store-1',
      storeName: 'Toko Maju Jaya',
      date: today,
      amount: 450000,
      timeLabel: '09:15',
    ),
    DemoReceipt(
      id: 'nota-2',
      storeId: 'store-1',
      storeName: 'Toko Maju Jaya',
      date: today,
      amount: 275000,
      timeLabel: '13:40',
    ),
    DemoReceipt(
      id: 'nota-3',
      storeId: 'store-2',
      storeName: 'Warung Berkah',
      date: today,
      amount: 320000,
      timeLabel: '11:05',
    ),
    DemoReceipt(
      id: 'nota-4',
      storeId: 'store-3',
      storeName: 'Kios Harapan',
      date: today,
      amount: 185000,
      timeLabel: '16:20',
    ),
    DemoReceipt(
      id: 'nota-5',
      storeId: 'store-1',
      storeName: 'Toko Maju Jaya',
      date: yesterday,
      amount: 610000,
      timeLabel: '17:00',
    ),
    DemoReceipt(
      id: 'nota-6',
      storeId: 'store-2',
      storeName: 'Warung Berkah',
      date: yesterday,
      amount: 290000,
      timeLabel: '15:10',
    ),
    DemoReceipt(
      id: 'nota-7',
      storeId: 'store-3',
      storeName: 'Kios Harapan',
      date: twoDaysAgo,
      amount: 215000,
      timeLabel: '14:30',
    ),
  ];
}

List<DemoSavedReport> buildDemoSavedReports(DateTime now) {
  final today = tanggalSaja(now);
  final threeDaysAgo = today.subtract(const Duration(days: 2));
  final lastWeekStart = today.subtract(const Duration(days: 7));
  final lastWeekEnd = today.subtract(const Duration(days: 3));

  return [
    DemoSavedReport(
      id: 'rep-1',
      storeLabel: 'Semua Toko',
      startDate: threeDaysAgo,
      endDate: today,
      createdDate: today,
      totalAmount: 2345000,
      snapshotText: buildDemoReportPreviewText(
        startDate: threeDaysAgo,
        endDate: today,
        storeFilterLabel: 'Semua Toko',
      ),
    ),
    DemoSavedReport(
      id: 'rep-2',
      storeLabel: 'Toko Maju Jaya',
      startDate: lastWeekStart,
      endDate: lastWeekEnd,
      createdDate: lastWeekEnd,
      totalAmount: 1920000,
      snapshotText: buildDemoReportPreviewText(
        startDate: lastWeekStart,
        endDate: lastWeekEnd,
        storeFilterLabel: 'Toko Maju Jaya',
      ),
    ),
  ];
}

/// Menghasilkan contoh teks laporan untuk kebutuhan preview UI Fase 1.
/// Bukan hasil agregasi database final.
String buildDemoReportPreviewText({
  required DateTime startDate,
  required DateTime endDate,
  required String storeFilterLabel,
}) {
  final start = tanggalSaja(startDate);
  final end = tanggalSaja(endDate);
  final buffer = StringBuffer()
    ..writeln('*LAPORAN PENJUALAN NOTAKU*')
    ..writeln('Toko: $storeFilterLabel')
    ..writeln('Periode: ${formatRentangTanggal(start, end)}')
    ..writeln('--------------------------------')
    ..writeln('${formatTanggalLengkap(start)}: ${formatRupiah(610000)}');

  if (end.isAfter(start)) {
    final middle = start.add(const Duration(days: 1));
    if (middle.isBefore(end)) {
      buffer.writeln('${formatTanggalLengkap(middle)}: Libur (contoh status)');
    }
    buffer.writeln('${formatTanggalLengkap(end)}: ${formatRupiah(1230000)}');
  }

  buffer
    ..writeln('--------------------------------')
    ..writeln('*Total (Data Demo):* ${formatRupiah(1840000)}')
    ..writeln('_Catatan: Preview UI sementara (Fase 1)_');

  return buffer.toString().trim();
}
