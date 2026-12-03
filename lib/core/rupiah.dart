import 'package:flutter/services.dart';

/// Mengubah nominal integer rupiah menjadi teks, misalnya 325000 -> "Rp325.000".
String formatRupiah(int amount) {
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  final sign = amount < 0 ? '-' : '';
  return '${sign}Rp$buffer';
}

/// Membaca input pengguna menjadi integer rupiah.
/// Mengembalikan null jika kosong, bukan angka, atau tidak positif.
int? parseRupiahInput(String input) {
  final cleaned = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (cleaned.isEmpty) return null;
  final value = int.tryParse(cleaned);
  if (value == null || value <= 0) return null;
  return value;
}

/// Formatter input angka agar otomatis menampilkan pemisah ribuan (titik).
class RupiahTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue();
    }

    // Hilangkan nol di depan agar tampilan nominal tetap rapi.
    final normalized = digitsOnly.replaceFirst(RegExp(r'^0+'), '');
    if (normalized.isEmpty) {
      return const TextEditingValue(
        text: '0',
        selection: TextSelection.collapsed(offset: 1),
      );
    }

    final buffer = StringBuffer();
    for (var i = 0; i < normalized.length; i++) {
      if (i > 0 && (normalized.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(normalized[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
