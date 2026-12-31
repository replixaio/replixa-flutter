package io.replixa.flutter

import android.app.Activity
import android.app.Application
import android.os.Bundle
import io.replixa.android.Replixa
import io.replixa.android.ReplixaChatActivity

/** The SDK creates its client, and starts counting, on the first `configure` call. */
internal fun hasReplixaClient(): Boolean = runCatching { Replixa.client }.isSuccess

/** True once a `configure` call has passed the SDK's validation. */
internal fun isReplixaConfigured(): Boolean =
  runCatching { Replixa.client.state.value.websiteId != null }.getOrDefault(false)

/**
 * Makes a late `configure` safe.
 *
 * The SDK expects `configure` in `Application.onCreate`: it starts counting
 * started activities only then, and pauses the realtime connection when its
 * count reaches zero. From Dart, `configure` runs when Flutter's
 * activity is already started, so the SDK's count is too low by that number and
 * it would pause while the chat is on screen. This object counts from process
 * start and corrects the SDK through its public `pause` and `resume`.
 */
internal object ReplixaForeground : Application.ActivityLifecycleCallbacks {
  private var started = 0

  /** Call on the main thread, right after the SDK created its client. */
  fun correctLateConfigure(application: Application) {
    val missed = started
    if (missed > 0) {
      // Registered after the SDK's callbacks, so it runs after them.
      application.registerActivityLifecycleCallbacks(Correction(missed))
    }
  }

  override fun onActivityStarted(activity: Activity) {
    started++
  }

  override fun onActivityStopped(activity: Activity) {
    started--
  }

  override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {
    // Android restores the chat after process death, before Dart has
    // configured the SDK. The SDK activity would throw on start.
    if (activity is ReplixaChatActivity && !isReplixaConfigured()) {
      activity.finish()
    }
  }

  override fun onActivityResumed(activity: Activity) = Unit

  override fun onActivityPaused(activity: Activity) = Unit

  override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit

  override fun onActivityDestroyed(activity: Activity) = Unit

  private class Correction(private val missed: Int) : Application.ActivityLifecycleCallbacks {
    override fun onActivityStarted(activity: Activity) {
      if (started == 1) Replixa.client.resume()
    }

    override fun onActivityStopped(activity: Activity) {
      when (started) {
        0 -> Replixa.client.pause()
        // The SDK has just reached its own zero although the app is visible.
        missed -> Replixa.client.resume()
      }
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit

    override fun onActivityResumed(activity: Activity) = Unit

    override fun onActivityPaused(activity: Activity) = Unit

    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit

    override fun onActivityDestroyed(activity: Activity) = Unit
  }
}
