import 'package:flowpaisa/features/transactions/domain/transaction_related_context.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';

/// Localized label for a settled split share, based on cash direction.
String splitShareSettledStatusLabel(
  AppLocalizations l10n,
  String type,
) {
  return transactionIsCashOutflow(type) ? l10n.paid : l10n.receivedLabel;
}
