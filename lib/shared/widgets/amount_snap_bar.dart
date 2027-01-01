import 'package:flutter/material.dart';
import 'package:flowkarobar/core/utils/compact_amount_hint.dart';

/// A lightweight, beautifully animated inline snap bar (badge/pill)
/// that displays a compact and word representation of the entered amount
/// when the absolute amount is at least 1000.
class AmountSnapBar extends StatefulWidget {
  final TextEditingController controller;
  final String currencySymbol;

  const AmountSnapBar({
    super.key,
    required this.controller,
    required this.currencySymbol,
  });

  @override
  State<AmountSnapBar> createState() => _AmountSnapBarState();
}

class _AmountSnapBarState extends State<AmountSnapBar> {
  double _amount = 0.0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    _parseAmount();
  }

  @override
  void didUpdateWidget(covariant AmountSnapBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
      _parseAmount();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() {
        _parseAmount();
      });
    }
  }

  void _parseAmount() {
    _amount = CompactAmountHint.parseAmount(widget.controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final displayText = CompactAmountHint.label(_amount, locale);

    if (displayText == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hintStyle = (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
    );

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: Center(
        child: Container(
          margin: const EdgeInsets.only(top: 8, bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary
                .withValues(alpha: isDark ? 0.15 : 0.08),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: theme.colorScheme.primary
                  .withValues(alpha: isDark ? 0.3 : 0.15),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.info_outline,
                size: 14,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: CompactAmountHint.spans(displayText, hintStyle),
                  ),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
