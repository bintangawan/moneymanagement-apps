import 'package:flutter/services.dart';
import 'package:kelola_uang/core/formatting.dart';

class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  static final _nonDigits = RegExp(r'[^0-9]');

  static int? parse(String text) => int.tryParse(text.replaceAll('.', ''));

  static String format(int value) => rupiah(value).substring(2);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;
    final digits = newValue.text.replaceAll(_nonDigits, '');
    if (digits.isEmpty) return TextEditingValue.empty;
    if (digits.length > 12) return oldValue;
    final formatted = format(int.parse(digits));
    final caret = newValue.selection.extentOffset.clamp(
      0,
      newValue.text.length,
    );
    final digitsAfterCaret = newValue.text
        .substring(caret)
        .replaceAll(_nonDigits, '')
        .length;
    var position = formatted.length;
    for (var remaining = digitsAfterCaret; position > 0 && remaining > 0;) {
      position--;
      if (formatted[position] != '.') remaining--;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: position),
    );
  }
}
