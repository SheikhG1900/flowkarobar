import 'dart:async';

import 'package:flowkarobar/features/businesses/domain/models/business.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/businesses/presentation/providers/business_provider.dart';

class ToastUtils {
  static OverlayEntry? _currentEntry;
  static Timer? _hideTimer;

  static void showSuccessToast(
      BuildContext context, WidgetRef ref, String message,
      {String? actionLabel,
      void Function(BuildContext)? onActionPressed,
      Color? color}) {
    final activeCahbook = ref.read(activeBusinessProvider);
    final toastColor = color ?? activeCahbook.color;

    _showToast(
      context,
      message,
      icon: Icons.check_circle_outline_rounded,
      toastColor: toastColor,
      activeBusiness: activeCahbook,
      actionLabel: actionLabel,
      onActionPressed: onActionPressed,
    );
  }

  static void showErrorToast(
      BuildContext context, WidgetRef ref, String message,
      {String? actionLabel,
      void Function(BuildContext)? onActionPressed,
      Color? color}) {
    final activeCahbook = ref.read(activeBusinessProvider);
    final toastColor = color ?? activeCahbook.color;

    _showToast(
      context,
      message,
      icon: Icons.error_outline_rounded,
      toastColor: toastColor,
      activeBusiness: activeCahbook,
      actionLabel: actionLabel,
      onActionPressed: onActionPressed,
    );
  }

  static void showInfoToast(BuildContext context, WidgetRef ref, String message,
      {String? actionLabel,
      void Function(BuildContext)? onActionPressed,
      Color? color}) {
    final activeCahbook = ref.read(activeBusinessProvider);
    final toastColor = color ?? activeCahbook.color;

    _showToast(
      context,
      message,
      icon: Icons.info_outline_rounded,
      toastColor: toastColor,
      activeBusiness: activeCahbook,
      actionLabel: actionLabel,
      onActionPressed: onActionPressed,
    );
  }

  static void showWarningToast(
      BuildContext context, WidgetRef ref, String message,
      {String? actionLabel,
      void Function(BuildContext)? onActionPressed,
      Color? color}) {
    final activeCahbook = ref.read(activeBusinessProvider);
    final toastColor = color ?? activeCahbook.color;
    _showToast(
      context,
      message,
      icon: Icons.warning_amber_rounded,
      toastColor: toastColor,
      activeBusiness: activeCahbook,
      actionLabel: actionLabel,
      onActionPressed: onActionPressed,
    );
  }

  static void hideCurrentToast() {
    _hideTimer?.cancel();
    _hideTimer = null;
    _currentEntry?.remove();
    _currentEntry = null;
  }

  static void _showToast(
    BuildContext context,
    String message, {
    required IconData icon,
    required Color toastColor,
    required Business activeBusiness,
    String? actionLabel,
    void Function(BuildContext)? onActionPressed,
  }) {
    // Prefer the root overlay so toasts sit above modal bottom sheets / drawers.
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      _showSnackBarFallback(
        context,
        message,
        icon: icon,
        toastColor: toastColor,
        activeBusiness: activeBusiness,
        actionLabel: actionLabel,
        onActionPressed: onActionPressed,
      );
      return;
    }

    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final backgroundColor = theme.scaffoldBackgroundColor;
    final activeForeColor = activeBusiness.foreColor(context);
    final activeBackColor = activeBusiness.backColor(context);
    final duration = actionLabel != null
        ? const Duration(seconds: 6)
        : const Duration(seconds: 3);

    hideCurrentToast();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) {
        final bottomInset = MediaQuery.viewInsetsOf(overlayContext).bottom;
        return Positioned(
          left: 0,
          right: 0,
          bottom: bottomInset,
          child: Material(
            color: Colors.transparent,
            child: SafeArea(
              top: false,
              child: Dismissible(
                key: ValueKey(entry),
                direction: DismissDirection.horizontal,
                onDismissed: (_) => hideCurrentToast(),
                child: TweenAnimationBuilder<Offset>(
                  tween: Tween(begin: const Offset(0.2, 0), end: Offset.zero),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutBack,
                  builder: (context, offset, child) {
                    return FractionalTranslation(
                      translation: offset,
                      child: Opacity(
                        opacity: (1.0 - (offset.dx * 5)).clamp(0.0, 1.0),
                        child: child,
                      ),
                    );
                  },
                  child: _ToastCard(
                    message: message,
                    icon: icon,
                    toastColor: toastColor,
                    textColor: textColor,
                    backgroundColor: backgroundColor,
                    activeForeColor: activeForeColor,
                    activeBackColor: activeBackColor,
                    actionLabel: actionLabel,
                    onActionPressed: onActionPressed == null
                        ? null
                        : () {
                            onActionPressed(overlayContext);
                            hideCurrentToast();
                          },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    _currentEntry = entry;
    overlay.insert(entry);
    _hideTimer = Timer(duration, hideCurrentToast);
  }

  /// Fallback when no overlay is available (rare).
  static void _showSnackBarFallback(
    BuildContext context,
    String message, {
    required IconData icon,
    required Color toastColor,
    required Business activeBusiness,
    String? actionLabel,
    void Function(BuildContext)? onActionPressed,
  }) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final backgroundColor = theme.scaffoldBackgroundColor;
    final activeForeColor = activeBusiness.foreColor(context);
    final activeBackColor = activeBusiness.backColor(context);

    scaffoldMessenger.hideCurrentSnackBar();
    scaffoldMessenger.showSnackBar(
      SnackBar(
        dismissDirection: DismissDirection.horizontal,
        content: _ToastCard(
          message: message,
          icon: icon,
          toastColor: toastColor,
          textColor: textColor,
          backgroundColor: backgroundColor,
          activeForeColor: activeForeColor,
          activeBackColor: activeBackColor,
          actionLabel: actionLabel,
          onActionPressed: onActionPressed == null
              ? null
              : () => onActionPressed(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.fixed,
        padding: EdgeInsets.zero,
        duration: actionLabel != null
            ? const Duration(seconds: 6)
            : const Duration(seconds: 3),
      ),
    );
  }
}

class _ToastCard extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color toastColor;
  final Color textColor;
  final Color backgroundColor;
  final Color activeForeColor;
  final Color activeBackColor;
  final String? actionLabel;
  final VoidCallback? onActionPressed;

  const _ToastCard({
    required this.message,
    required this.icon,
    required this.toastColor,
    required this.textColor,
    required this.backgroundColor,
    required this.activeForeColor,
    required this.activeBackColor,
    this.actionLabel,
    this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24, left: 16, right: 16, top: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.zero,
        boxShadow: [
          BoxShadow(
            color: toastColor.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 10),
            spreadRadius: -4,
          ),
          BoxShadow(
            color: toastColor.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: -2,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.zero,
          border: Border.all(
            color: activeForeColor.withValues(alpha: 1),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.zero,
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        toastColor.withValues(alpha: 0.4),
                        toastColor.withValues(alpha: 0.1),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.elasticOut,
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Icon(icon, color: textColor, size: 24),
                        );
                      },
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (actionLabel != null && onActionPressed != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: TextButton(
                          onPressed: onActionPressed,
                          style: TextButton.styleFrom(
                            backgroundColor:
                                activeBackColor.withValues(alpha: 0.7),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            minimumSize: Size.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.zero,
                              side: BorderSide(
                                color: activeForeColor.withValues(alpha: 9),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Text(
                            actionLabel!,
                            style: TextStyle(
                              color: activeForeColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
