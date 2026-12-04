/// Thrown when damaged qty cannot be adjusted (missing lot / locked line).
class ReturnDamagedLockedException implements Exception {
  final String message;

  const ReturnDamagedLockedException(this.message);

  @override
  String toString() => message;
}
