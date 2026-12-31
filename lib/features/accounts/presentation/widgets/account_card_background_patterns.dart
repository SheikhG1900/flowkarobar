import 'package:flutter/material.dart';
import 'package:flowkarobar/features/accounts/domain/models/account_models.dart';

/// Large corner watermark. [offset] and [size] default to the
/// account/cashbook slider look; other callers (e.g. dashboard summary
/// cards) can pass a smaller offset (closer to center), a larger size,
/// and/or a stronger [opacity].
///
/// [mirrorInRtl] (default `true`) mirrors the corner to the top-start side
/// in RTL locales, matching the account/cashbook slider cards. Charts with
/// a fixed left-to-right date axis (same in every locale, per the
/// RTL-numeric-fields convention) should pass `false` so the watermark
/// always sits at the top-right, regardless of locale.
Widget accountCardDecorativeBackgroundIcon(
  IconData iconData, {
  double offset = -20,
  double size = 180,
  double opacity = 0.08,
  bool mirrorInRtl = true,
}) {
  final icon = Icon(
    iconData,
    size: size,
    color: Colors.white.withValues(alpha: opacity),
  );
  if (!mirrorInRtl) {
    return Positioned(right: offset, top: offset, child: icon);
  }
  return PositionedDirectional(end: offset, top: offset, child: icon);
}

/// Subtle background textures for account tiles (dashboard slider + accounts screen).
/// Credit: diagonal stripes (card plastic). Bank / savings: horizontal pinstripes.
/// Cash: light dot grid — all low-contrast on top of the gradient.
CustomPainter accountCardBackgroundPainter(AccountType type) {
  switch (type) {
    case AccountType.creditCard:
      return CreditCardDiagonalPatternPainter(
        color: Colors.white.withValues(alpha: 0.05),
      );
    case AccountType.bank:
      return HorizontalPinstripePatternPainter(
        color: Colors.white.withValues(alpha: 0.05),
        lineSpacing: 14,
      );
    case AccountType.savings:
      return HorizontalPinstripePatternPainter(
        color: Colors.white.withValues(alpha: 0.05),
        lineSpacing: 17,
      );
    case AccountType.cash:
      return DotGridPatternPainter(
        color: Colors.white.withValues(alpha: 0.055),
        cellSize: 18,
        dotRadius: 2.0,
      );
  }
}

/// Diagonal lines — reads as physical credit card.
class CreditCardDiagonalPatternPainter extends CustomPainter {
  CreditCardDiagonalPatternPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    for (var i = -size.height; i < size.width; i += 15) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CreditCardDiagonalPatternPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Ledger / statement feel for bank & savings.
class HorizontalPinstripePatternPainter extends CustomPainter {
  HorizontalPinstripePatternPainter({
    required this.color,
    required this.lineSpacing,
  });

  final Color color;
  final double lineSpacing;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (var y = 0.0; y <= size.height; y += lineSpacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant HorizontalPinstripePatternPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.lineSpacing != lineSpacing;
}

/// Soft dot grid for cash — distinct from stripes, still subtle.
class DotGridPatternPainter extends CustomPainter {
  DotGridPatternPainter({
    required this.color,
    required this.cellSize,
    required this.dotRadius,
  });

  final Color color;
  final double cellSize;
  final double dotRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final startX = cellSize * 0.5;
    final startY = cellSize * 0.5;
    for (var y = startY; y < size.height + cellSize; y += cellSize) {
      for (var x = startX; x < size.width + cellSize; x += cellSize) {
        canvas.drawCircle(Offset(x, y), dotRadius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DotGridPatternPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.cellSize != cellSize ||
      oldDelegate.dotRadius != dotRadius;
}
