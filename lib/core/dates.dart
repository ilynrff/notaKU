const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

const _bulanPanjang = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

const _hari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// Format singkat untuk daftar, misalnya "23 Nov".
String formatTanggalSingkat(DateTime d) => '${d.day} ${_bulan[d.month - 1]}';

/// Format lengkap, misalnya "23 November 2026".
String formatTanggalLengkap(DateTime d) =>
    '${d.day} ${_bulanPanjang[d.month - 1]} ${d.year}';

/// Format dengan nama hari, misalnya "Rabu, 2 Desember 2026".
String formatHariTanggal(DateTime d) =>
    '${_hari[d.weekday - 1]}, ${formatTanggalLengkap(d)}';

/// Format rentang tanggal ringkas, misalnya "1–2 Des 2026".
String formatRentangTanggal(DateTime start, DateTime end) {
  final s = tanggalSaja(start);
  final e = tanggalSaja(end);
  if (s == e) return formatTanggalLengkap(s);
  if (s.year == e.year && s.month == e.month) {
    return '${s.day}–${e.day} ${_bulan[e.month - 1]} ${e.year}';
  }
  if (s.year == e.year) {
    return '${formatTanggalSingkat(s)} – ${formatTanggalSingkat(e)} ${e.year}';
  }
  return '${formatTanggalSingkat(s)} ${s.year} – ${formatTanggalSingkat(e)} ${e.year}';
}

/// Hanya tanggal (tanpa jam), untuk membandingkan hari.
DateTime tanggalSaja(DateTime d) => DateTime(d.year, d.month, d.day);
