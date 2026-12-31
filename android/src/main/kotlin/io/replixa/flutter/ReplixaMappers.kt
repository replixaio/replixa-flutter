package io.replixa.flutter

import io.replixa.core.ColorScheme
import io.replixa.core.LogLevel
import io.replixa.core.ReplixaApiException
import io.replixa.core.ReplixaBotCheckException
import io.replixa.core.ReplixaEvent
import io.replixa.core.ReplixaNetworkException
import io.replixa.core.ReplixaNotConfiguredException
import io.replixa.core.ReplixaOptions
import io.replixa.core.ReplixaUser

private fun Map<*, *>.string(key: String): String? = this[key] as? String

internal fun Map<*, *>.toOptions(): ReplixaOptions {
  var options = ReplixaOptions()
  string("apiUrl")?.let { options = options.copy(apiUrl = it) }
  string("locale")?.let { options = options.copy(locale = it) }
  string("welcomeMessage")?.let { options = options.copy(welcomeMessage = it) }
  when (string("colorScheme")) {
    "workspace" -> options = options.copy(colorScheme = ColorScheme.WORKSPACE)
    "system" -> options = options.copy(colorScheme = ColorScheme.SYSTEM)
    "light" -> options = options.copy(colorScheme = ColorScheme.LIGHT)
    "dark" -> options = options.copy(colorScheme = ColorScheme.DARK)
  }
  when (string("logLevel")) {
    "none" -> options = options.copy(logLevel = LogLevel.NONE)
    // Android has no warning level.
    "error", "warning" -> options = options.copy(logLevel = LogLevel.ERROR)
    "info" -> options = options.copy(logLevel = LogLevel.INFO)
    "debug" -> options = options.copy(logLevel = LogLevel.DEBUG)
  }
  return options
}

internal fun Map<*, *>.toUser(): ReplixaUser =
  ReplixaUser(
    userId = string("userId"),
    email = string("email"),
    name = string("name"),
    phone = string("phone"),
    avatarUrl = string("avatarUrl"),
    signature = string("signature"),
    signatureTs = (this["signatureTs"] as? Number)?.toLong()
  )

internal fun Map<*, *>.toCustomData(): Map<String, Any> =
  entries
    .mapNotNull { (key, value) ->
      if (key is String && (value is String || value is Boolean || value is Number)) key to value else null
    }
    .toMap()

internal class MappedError(
  val code: String,
  val message: String,
  val details: Map<String, Any>
)

internal fun Throwable.toMappedError(): MappedError {
  val details = mutableMapOf<String, Any>()
  val code = when (this) {
    is ReplixaNetworkException -> "NETWORK"
    is ReplixaApiException -> {
      details["status"] = httpStatus
      details["apiCode"] = this.code
      requestId?.let { details["requestId"] = it }
      reason?.let { details["reason"] = it }
      "SERVER"
    }
    is ReplixaBotCheckException -> {
      details["reason"] = reason
      "VERIFICATION_REQUIRED"
    }
    // The facade throws IllegalStateException before configure.
    is ReplixaNotConfiguredException, is IllegalStateException -> "NOT_CONFIGURED"
    else -> "UNKNOWN"
  }
  return MappedError(code, message ?: code, details)
}

internal fun ReplixaEvent.toMap(): Map<String, Any> =
  when (this) {
    is ReplixaEvent.Ready -> mapOf("type" to "ready")
    is ReplixaEvent.ChatOpened -> mapOf("type" to "chatOpened")
    is ReplixaEvent.ChatClosed -> mapOf("type" to "chatClosed")
    is ReplixaEvent.MessageReceived -> {
      val body = mutableMapOf<String, Any>(
        "text" to preview,
        "hasAttachments" to message.attachments.isNotEmpty(),
        "createdAt" to message.createdAt
      )
      message.senderName?.let { body["senderName"] = it }
      mapOf("type" to "messageReceived", "message" to body)
    }
    is ReplixaEvent.UnreadChanged -> mapOf("type" to "unreadChanged", "count" to count)
    is ReplixaEvent.Error -> {
      val mapped = error.toMappedError()
      mapOf("type" to "error", "error" to mapped.details + ("code" to mapped.code) + ("message" to mapped.message))
    }
  }
