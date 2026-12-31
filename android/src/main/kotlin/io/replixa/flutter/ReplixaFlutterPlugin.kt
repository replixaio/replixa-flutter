package io.replixa.flutter

import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.replixa.android.Replixa
import io.replixa.core.ReplixaSubscription
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

private val WEBSITE_ID = Regex("wk_[0-9a-f]{8,32}")

/** Flutter calls every method of this class on the main thread. */
class ReplixaFlutterPlugin :
  FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
  private lateinit var context: Context
  private lateinit var methods: MethodChannel
  private lateinit var events: EventChannel
  private var activity: Activity? = null
  private var sink: EventChannel.EventSink? = null
  private var subscription: ReplixaSubscription? = null
  private var lastOpenAt = 0L
  private val main = Handler(Looper.getMainLooper())
  private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    context = binding.applicationContext
    methods = MethodChannel(binding.binaryMessenger, "replixa_flutter")
    methods.setMethodCallHandler(this)
    events = EventChannel(binding.binaryMessenger, "replixa_flutter/events")
    events.setStreamHandler(this)
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    methods.setMethodCallHandler(null)
    events.setStreamHandler(null)
    subscription?.cancel()
    subscription = null
    sink = null
    scope.cancel()
  }

  override fun onAttachedToActivity(binding: ActivityPluginBinding) {
    activity = binding.activity
  }

  override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
    activity = binding.activity
  }

  override fun onDetachedFromActivityForConfigChanges() {
    activity = null
  }

  override fun onDetachedFromActivity() {
    activity = null
  }

  override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
    sink = events
  }

  override fun onCancel(arguments: Any?) {
    sink = null
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    try {
      handle(call, result)
    } catch (e: Exception) {
      fail(result, e)
    }
  }

  private fun handle(call: MethodCall, result: MethodChannel.Result) {
    val args = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
    when (call.method) {
      "configure" -> configure(args, result)
      "openChat" -> ifConfigured(result) { openChat(args, result) }
      "closeChat" -> {
        lastOpenAt = 0L
        Replixa.closeChat()
        ReplixaPresentationActivity.close()
        result.success(null)
      }
      "identify" -> ifConfigured(result) { identify(args, result) }
      "setCustomData" -> ifConfigured(result) {
        Replixa.setCustomData(args.toCustomData())
        result.success(null)
      }
      "reset" -> ifConfigured(result) {
        Replixa.reset()
        result.success(null)
      }
      "getUnreadCount" ->
        result.success(if (isReplixaConfigured()) Replixa.unreadCount.value else 0)
      else -> result.notImplemented()
    }
  }

  private fun configure(args: Map<*, *>, result: MethodChannel.Result) {
    val websiteId = args["websiteId"] as? String ?: ""
    val options = (args["options"] as? Map<*, *> ?: emptyMap<Any, Any>()).toOptions()
    val first = !hasReplixaClient()
    try {
      Replixa.configure(context, websiteId, options)
    } catch (e: IllegalArgumentException) {
      val code = if (WEBSITE_ID.matches(websiteId)) "INVALID_API_URL" else "INVALID_WEBSITE_ID"
      result.error(code, e.message ?: code, null)
      return
    } finally {
      // The client exists even when validation failed, so this cannot wait for a
      // successful call.
      if (first && hasReplixaClient()) {
        (context as? Application)?.let(ReplixaForeground::correctLateConfigure)
      }
    }
    if (subscription == null) {
      // SDK listeners run on a background thread.
      subscription = Replixa.addListener { event ->
        val map = event.toMap()
        main.post { sink?.success(map) }
      }
    }
    result.success(null)
  }

  private fun openChat(args: Map<*, *>, result: MethodChannel.Result) {
    val presentation = args["presentation"] as? String ?: "fullScreen"
    val now = SystemClock.elapsedRealtime()
    val alreadyOpen =
      Replixa.client.state.value.chatOpen || ReplixaPresentationActivity.isShowing ||
        now - lastOpenAt < 600
    if (!alreadyOpen) {
      lastOpenAt = now
      val from = activity ?: context
      if (presentation == "fullScreen") {
        Replixa.openChat(from)
      } else {
        val intent = Intent(from, ReplixaPresentationActivity::class.java)
          .putExtra(ReplixaPresentationActivity.EXTRA_SHEET, presentation == "sheet")
          .putExtra(ReplixaPresentationActivity.EXTRA_RTL, args["rtl"] == true)
        if (from !is Activity) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        from.startActivity(intent)
      }
    }
    result.success(null)
  }

  private fun identify(args: Map<*, *>, result: MethodChannel.Result) {
    val user = args.toUser()
    scope.launch {
      try {
        val identified = Replixa.identify(user)
        result.success(mapOf("verified" to identified.verified))
      } catch (e: CancellationException) {
        throw e
      } catch (e: Exception) {
        fail(result, e)
      }
    }
  }

  private fun ifConfigured(result: MethodChannel.Result, block: () -> Unit) {
    if (isReplixaConfigured()) {
      block()
    } else {
      result.error("NOT_CONFIGURED", "Call configure(websiteId) first.", null)
    }
  }

  private fun fail(result: MethodChannel.Result, error: Throwable) {
    val mapped = error.toMappedError()
    result.error(mapped.code, mapped.message, mapped.details)
  }
}
