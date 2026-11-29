import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/app_lock_policy.dart';

/// Hidden-digit PIN field. Accepts Urdu digits (۰–۹) and stores them as 0–9. Always left to
/// right, so the dots don't jump around in Urdu.
class PinField extends StatelessWidget {
  const PinField({
    super.key,
    required this.controller,
    required this.label,
    this.errorText,
    this.enabled = true,
    this.autofocus = true,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? errorText;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      autofocus: autofocus,
      obscureText: true,
      obscuringCharacter: '●',
      enableSuggestions: false,
      autocorrect: false,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      inputFormatters: [_PinFormatter()],
      textDirection: TextDirection.ltr,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(letterSpacing: 8),
      decoration: InputDecoration(labelText: label, errorText: errorText, errorMaxLines: 3),
      onSubmitted: onSubmitted,
    );
  }
}

class _PinFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = AppLockPolicy.normalizePin(newValue.text);
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
