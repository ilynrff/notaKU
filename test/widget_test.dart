import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:notaku/app.dart';

void main() {
  testWidgets('Navigasi 4 halaman utama dan verifikasi UI Fase 1 di layar HP', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const ProviderScope(child: NotaKuApp()));
    await tester.pumpAndSettle();

    // 1. Beranda: ringkasan hari ini, ringkasan per toko, dan mode kosong.
    expect(find.text('NotaKu'), findsOneWidget);
    expect(find.text('Total Penjualan Hari Ini'), findsOneWidget);
    expect(find.text('Ringkasan per Toko'), findsOneWidget);
    expect(find.text('Toko Maju Jaya'), findsWidgets);

    await tester.tap(find.text('Lihat Kosong'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada transaksi hari ini'), findsOneWidget);

    await tester.tap(find.text('Lihat Demo'));
    await tester.pumpAndSettle();
    expect(find.text('Toko Maju Jaya'), findsWidgets);

    // 2. Akses cepat dari Beranda ke Input Nota dan validasi form dasar.
    await tester.tap(find.text('Input Nota Baru'));
    await tester.pumpAndSettle();
    expect(find.text('Tanggal Transaksi'), findsOneWidget);
    expect(find.text('Nominal Penjualan'), findsOneWidget);

    await tester.ensureVisible(find.text('Simpan Nota'));
    await tester.tap(find.text('Simpan Nota'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih toko terlebih dahulu'), findsOneWidget);
    expect(find.text('Nominal penjualan wajib diisi'), findsOneWidget);

    // 3. Laporan: rentang tanggal, preview teks, dan dialog jujur tombol aksi.
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Laporan'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rentang Tanggal'), findsOneWidget);
    expect(find.text('Preview Teks WhatsApp'), findsOneWidget);

    await tester.ensureVisible(find.text('Salin'));
    await tester.tap(find.text('Salin'));
    await tester.pumpAndSettle();
    expect(find.text('Salin Laporan Belum Aktif'), findsOneWidget);

    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();

    // 4. Riwayat: segmen nota & laporan serta mode kosong.
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Riwayat'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Nota'), findsOneWidget);
    expect(find.text('Riwayat Laporan'), findsOneWidget);

    await tester.tap(find.text('Riwayat Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Snapshot Demo'), findsWidgets);
  });
}
