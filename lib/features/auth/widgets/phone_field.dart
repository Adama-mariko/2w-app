import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/phone_utils.dart';

/// Champ « Numéro de téléphone » : +228 fixe, 8 chiffres groupés par deux.
class PhoneField extends StatelessWidget {
  const PhoneField({
    required this.onChanged,
    this.controller,
    this.focusNode,
    this.textInputAction,
    this.onSubmitted,
    super.key,
  });

  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: TextInputType.phone,
      textInputAction: textInputAction,
      autofillHints: const [AutofillHints.telephoneNumberNational],
      inputFormatters: [_LocalPhoneFormatter()],
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: const InputDecoration(
        hintText: '90 12 34 56',
        // `prefixIcon` reste visible même champ vide et non sélectionné (`prefixText` non).
        prefixIcon: Padding(
          padding: EdgeInsets.only(left: 16, right: 10),
          child: Text(
            '🇹🇬 ${AppConfig.countryPrefix}',
            style: TextStyle(fontSize: 16, color: AppColors.ink),
          ),
        ),
        prefixIconConstraints: BoxConstraints(minWidth: 0, minHeight: 0),
      ),
    );
  }
}

/// Garde 8 chiffres au plus et les range par deux (« 90 12 34 56 »).
class _LocalPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = digitsOnly(newValue.text);
    final limited = digits.length > AppConfig.phoneLength
        ? digits.substring(0, AppConfig.phoneLength)
        : digits;
    final text = formatLocalPhone(limited);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
