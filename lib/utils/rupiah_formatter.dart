import 'package:flutter/services.dart';

class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return newValue.copyWith(text: '');
    }
    final formatted = formatDigits(digitsOnly);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  // Ubah "1000000" jadi "1.000.000"
  static String formatDigits(String digitsOnly) {
    final reversed = digitsOnly.split('').reversed.join();
    final chunks = <String>[];
    for (int i = 0; i < reversed.length; i += 3) {
      final end = (i + 3 > reversed.length) ? reversed.length : i + 3;
      chunks.add(reversed.substring(i, end));
    }
    return chunks.join('.').split('').reversed.join();
  }

  // Ubah "1.000.000" jadi 1000000.0 (untuk disimpan ke database)
  static double parse(String formatted) {
    final digitsOnly = formatted.replaceAll('.', '');
    return double.tryParse(digitsOnly) ?? 0;
  }
}
