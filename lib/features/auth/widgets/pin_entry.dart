import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/config/app_config.dart';
import 'pin_dots.dart';

/// Saisie du PIN avec le clavier numérique du téléphone : un champ invisible reçoit les
/// chiffres, les pastilles les affichent. Toucher les pastilles rouvre le clavier.
/// Le PIN lui-même reste dans le view-model (jamais dans ce widget) : ici, le champ ne
/// contient que des zéros de remplissage, recalés sur le nombre de chiffres saisis.
class PinEntry extends StatefulWidget {
  const PinEntry({
    required this.filled,
    required this.onDigit,
    required this.onDelete,
    this.enabled = true,
    this.hasError = false,
    super.key,
  });

  final int filled;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final bool enabled;
  final bool hasError;

  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant PinEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  /// Recale le champ sur le view-model (PIN effacé après une erreur, par exemple).
  void _sync() {
    if (_controller.text.length == widget.filled) return;
    final text = '0' * widget.filled;
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _onChanged(String value) {
    if (!widget.enabled) return;
    final before = widget.filled;
    if (value.length > before) {
      for (final char in value.substring(before).split('')) {
        widget.onDigit(char);
      }
    } else {
      for (var i = value.length; i < before; i++) {
        widget.onDelete();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _focus.requestFocus,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PinDots(filled: widget.filled, hasError: widget.hasError),
          // Champ invisible : il garde le focus et le clavier du téléphone.
          Opacity(
            opacity: 0,
            child: SizedBox(
              width: 1,
              height: 1,
              child: TextField(
                key: const ValueKey('pin_input'),
                controller: _controller,
                focusNode: _focus,
                autofocus: true,
                readOnly: !widget.enabled,
                showCursor: false,
                enableInteractiveSelection: false,
                autocorrect: false,
                enableSuggestions: false,
                obscureText: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(AppConfig.pinLength),
                ],
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  counterText: '',
                ),
                onChanged: _onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
