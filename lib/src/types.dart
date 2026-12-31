/// Colour mode of the chat. [workspace] follows your widget settings.
enum ReplixaColorScheme { workspace, system, light, dark }

/// Android has no warning level and treats [warning] as [error].
enum ReplixaLogLevel { none, error, warning, info, debug }

/// How [Replixa.openChat] shows the chat.
enum ReplixaPresentation { fullScreen, sheet, push }

class ReplixaOptions {
  const ReplixaOptions({
    this.apiUrl,
    this.colorScheme,
    this.locale,
    this.logLevel,
    this.welcomeMessage,
  });

  /// Replixa API base URL, HTTPS, including `/v1`. Leave it out normally.
  final String? apiUrl;
  final ReplixaColorScheme? colorScheme;

  /// BCP 47 tag such as `en` or `ar`. Default: the device language.
  final String? locale;
  final ReplixaLogLevel? logLevel;

  /// Used only when your workspace has no welcome message of its own.
  final String? welcomeMessage;

  Map<String, Object?> toMap() => {
        if (apiUrl != null) 'apiUrl': apiUrl,
        if (colorScheme != null) 'colorScheme': colorScheme!.name,
        if (locale != null) 'locale': locale,
        if (logLevel != null) 'logLevel': logLevel!.name,
        if (welcomeMessage != null) 'welcomeMessage': welcomeMessage,
      };
}

class ReplixaUser {
  const ReplixaUser({
    this.userId,
    this.email,
    this.name,
    this.phone,
    this.avatarUrl,
    this.signature,
    this.signatureTs,
  });

  final String? userId;
  final String? email;
  final String? name;
  final String? phone;
  final String? avatarUrl;

  /// HMAC-SHA256 computed by YOUR SERVER. Never ship the identity secret.
  final String? signature;

  /// Unix time in SECONDS at which your server signed.
  final int? signatureTs;

  Map<String, Object?> toMap() => {
        if (userId != null) 'userId': userId,
        if (email != null) 'email': email,
        if (name != null) 'name': name,
        if (phone != null) 'phone': phone,
        if (avatarUrl != null) 'avatarUrl': avatarUrl,
        if (signature != null) 'signature': signature,
        if (signatureTs != null) 'signatureTs': signatureTs,
      };
}

class ReplixaIdentifyResult {
  const ReplixaIdentifyResult({
    required this.verified,
    this.ignoredFields = const [],
  });

  /// True only when the server accepted the signature.
  final bool verified;

  /// iOS only: fields that were invalid and therefore not sent.
  final List<String> ignoredFields;
}

class ReplixaMessagePreview {
  const ReplixaMessagePreview({
    required this.text,
    required this.hasAttachments,
    required this.createdAt,
    this.senderName,
  });

  final String? senderName;
  final String text;
  final bool hasAttachments;

  /// ISO 8601.
  final String createdAt;
}
