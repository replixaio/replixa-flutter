import 'package:flutter/services.dart';

enum ReplixaErrorCode {
  /// The native plugin is not in the app binary: rebuild the app.
  notLinked('NOT_LINKED'),
  notConfigured('NOT_CONFIGURED'),
  invalidWebsiteId('INVALID_WEBSITE_ID'),
  invalidApiUrl('INVALID_API_URL'),
  invalidArgument('INVALID_ARGUMENT'),
  network('NETWORK'),
  server('SERVER'),
  verificationRequired('VERIFICATION_REQUIRED'),
  messageFailed('MESSAGE_FAILED'),
  sessionEnded('SESSION_ENDED'),
  presentationFailed('PRESENTATION_FAILED'),
  unknown('UNKNOWN');

  const ReplixaErrorCode(this.wire);

  /// The name used by the native side.
  final String wire;

  static ReplixaErrorCode fromWire(Object? value) =>
      values.firstWhere((c) => c.wire == value, orElse: () => unknown);
}

class ReplixaException implements Exception {
  const ReplixaException(
    this.code,
    this.message, {
    this.status,
    this.apiCode,
    this.requestId,
    this.reason,
  });

  factory ReplixaException.fromPlatform(PlatformException error) =>
      ReplixaException._from(error.code, error.message, error.details);

  /// An `error` event, which carries the code and details inline.
  factory ReplixaException.fromMap(Object? value) {
    final map = value is Map ? value : const {};
    return ReplixaException._from(map['code'], map['message'], map);
  }

  factory ReplixaException._from(Object? code, Object? message, Object? details) {
    final map = details is Map ? details : const {};
    T? read<T>(String key) => map[key] is T ? map[key] as T : null;
    return ReplixaException(
      ReplixaErrorCode.fromWire(code),
      message is String ? message : 'Replixa error',
      status: read<int>('status'),
      apiCode: read<String>('apiCode'),
      requestId: read<String>('requestId'),
      reason: read<String>('reason'),
    );
  }

  final ReplixaErrorCode code;
  final String message;

  /// HTTP status of a [ReplixaErrorCode.server] error.
  final int? status;

  /// Replixa API error code, for example `RATE_LIMITED`.
  final String? apiCode;

  /// Android only: quote it to support.
  final String? requestId;

  /// Why a session ended or a bot check failed.
  final String? reason;

  @override
  String toString() => 'ReplixaException(${code.wire}): $message';
}
