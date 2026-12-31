import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Offline tester / cross-platform premium license (HMAC-signed JSON).
///
/// Compatible with the Drive `premium_verification.json` shape so the same
/// file can later be uploaded when Google Drive is enabled.
class PremiumLicense {
  PremiumLicense._();

  /// Shared with Drive verification — keep in sync with [PremiumNotifier].
  static const signingSecret = 'flowkarobar_premium_secret_2026';

  /// Payload deviceId that means “any device” (tester licenses).
  static const anyDeviceId = '*';

  static String _signPayload(Map<String, dynamic> payload) {
    final payloadString = json.encode(payload);
    final hmac = Hmac(sha256, utf8.encode(signingSecret));
    return hmac.convert(utf8.encode(payloadString)).toString();
  }

  /// Build a signed license map (JSON-serializable).
  static Map<String, dynamic> createLicenseMap({
    required DateTime expiry,
    String deviceId = anyDeviceId,
    String kind = 'tester',
    DateTime? issuedAt,
  }) {
    final payload = <String, dynamic>{
      'deviceId': deviceId,
      'expiry': expiry.toUtc().toIso8601String(),
      'issuedAt': (issuedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'version': 1,
      'kind': kind,
    };
    return {
      'payload': payload,
      'signature': _signPayload(payload),
    };
  }

  /// Compact redeemable code (base64url of the signed JSON).
  static String encodeCode(Map<String, dynamic> licenseMap) =>
      base64Url.encode(utf8.encode(json.encode(licenseMap)));

  static Map<String, dynamic> decodeCode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('empty');
    }
    // Accept raw JSON paste as well as base64url code.
    if (trimmed.startsWith('{')) {
      final decoded = json.decode(trimmed);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('invalid_json');
      }
      return decoded;
    }
    final normalized = trimmed.replaceAll(RegExp(r'\s+'), '');
    final bytes = base64Url.decode(normalized);
    final decoded = json.decode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('invalid_code');
    }
    return decoded;
  }

  /// Returns expiry when valid; throws [PremiumLicenseException] otherwise.
  static DateTime validate(
    Map<String, dynamic> tokenData, {
    String? currentDeviceId,
  }) {
    final payloadRaw = tokenData['payload'];
    final signature = tokenData['signature'];
    if (payloadRaw is! Map || signature is! String) {
      throw PremiumLicenseException.invalid;
    }
    final payload = Map<String, dynamic>.from(payloadRaw);

    final expected = _signPayload(payload);
    if (signature != expected) {
      throw PremiumLicenseException.invalidSignature;
    }

    final expiryStr = payload['expiry'];
    if (expiryStr is! String) {
      throw PremiumLicenseException.invalid;
    }
    final expiry = DateTime.tryParse(expiryStr);
    if (expiry == null) {
      throw PremiumLicenseException.invalid;
    }
    if (expiry.isBefore(DateTime.now())) {
      throw PremiumLicenseException.expired;
    }

    final deviceId = payload['deviceId'] as String? ?? anyDeviceId;
    if (deviceId != anyDeviceId &&
        currentDeviceId != null &&
        deviceId.isNotEmpty &&
        deviceId != currentDeviceId) {
      throw PremiumLicenseException.wrongDevice;
    }

    return expiry.toLocal();
  }

  /// Convenience: validate a pasted code or JSON string.
  static DateTime validateCode(
    String raw, {
    String? currentDeviceId,
  }) {
    return validate(decodeCode(raw), currentDeviceId: currentDeviceId);
  }

  /// Default tester license: any device, [validFor] from now.
  static ({String code, String json, DateTime expiry}) createTesterLicense({
    Duration validFor = const Duration(days: 30),
  }) {
    final expiry = DateTime.now().add(validFor);
    final map = createLicenseMap(expiry: expiry);
    return (
      code: encodeCode(map),
      json: const JsonEncoder.withIndent('  ').convert(map),
      expiry: expiry,
    );
  }
}

enum PremiumLicenseError {
  invalid,
  invalidSignature,
  expired,
  wrongDevice,
}

class PremiumLicenseException implements Exception {
  final PremiumLicenseError error;

  const PremiumLicenseException(this.error);

  static const invalid = PremiumLicenseException(PremiumLicenseError.invalid);
  static const invalidSignature =
      PremiumLicenseException(PremiumLicenseError.invalidSignature);
  static const expired = PremiumLicenseException(PremiumLicenseError.expired);
  static const wrongDevice =
      PremiumLicenseException(PremiumLicenseError.wrongDevice);
}
