import 'package:flutter/material.dart';

import 'ltr_number_field.dart';

/// Compact quantity field for +/- steppers.
///
/// The current value is selected on tap so typing replaces the default
/// (often the full open quantity). Values above the allowed range stay
/// visible while the field is focused; [onClamp] runs when focus leaves
/// so the stepper can snap back.
///
/// Owns a [FocusNode] so parent rebuilds (for example enabling + after the
/// first typed digit) do not drop keyboard input.
class StepperQtyInput extends StatefulWidget {
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClamp;
  final double width;

  const StepperQtyInput({
    super.key,
    required this.controller,
    this.enabled = true,
    this.onChanged,
    this.onClamp,
    this.width = 64,
  });

  @override
  State<StepperQtyInput> createState() => _StepperQtyInputState();
}

class _StepperQtyInputState extends State<StepperQtyInput> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus) widget.onClamp?.call();
  }

  void _selectAll() {
    widget.controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.controller.text.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: 40,
      child: Align(
        alignment: Alignment.center,
        child: LtrNumberField(
          controller: widget.controller,
          focusNode: _focusNode,
          enabled: widget.enabled,
          textAlign: TextAlign.center,
          textAlignVertical: TextAlignVertical.center,
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: EdgeInsets.symmetric(vertical: 8),
            hintText: '0',
          ),
          onTap: _selectAll,
          onChanged: widget.onChanged,
        ),
      ),
    );
  }
}

/// +/- control that does not take keyboard focus.
///
/// Desktop IconButtons become focusable when enabled. Receive/deliver qty
/// starts at the open max, so the first typed digit enables + and would
/// otherwise steal focus from the quantity field.
class StepperQtyIconButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;

  const StepperQtyIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      child: IconButton(
        onPressed: onPressed,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(
          minWidth: 36,
          minHeight: 40,
        ),
        icon: Icon(icon, size: 18),
      ),
    );
  }
}
