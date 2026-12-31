package io.replixa.flutter

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.animate
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import io.replixa.android.Replixa
import io.replixa.android.ReplixaChat
import java.lang.ref.WeakReference
import kotlin.math.max

/**
 * Hosts the SDK's `ReplixaChat` composable as a bottom sheet or as a page that
 * slides in from the trailing side. `fullScreen` uses the SDK's own activity.
 */
class ReplixaPresentationActivity : ComponentActivity() {
  private val closing = mutableStateOf(false)

  override fun onCreate(savedInstanceState: Bundle?) {
    enableEdgeToEdge()
    super.onCreate(savedInstanceState)
    if (!isReplixaConfigured()) {
      // Restored after process death, before Dart configured the SDK.
      finish()
      return
    }
    current = WeakReference(this)
    val sheet = intent.getBooleanExtra(EXTRA_SHEET, true)
    val rtl = intent.getBooleanExtra(EXTRA_RTL, false)
    val restored = savedInstanceState != null
    setContent {
      Presentation(sheet, rtl, restored, closing.value, ::requestClose, ::finish)
    }
  }

  // The same as the SDK's own activity, so the unread count and events match.
  override fun onStart() {
    super.onStart()
    if (isReplixaConfigured()) Replixa.client.openChat()
  }

  override fun onStop() {
    if (isReplixaConfigured()) Replixa.client.closeChat()
    super.onStop()
  }

  override fun onDestroy() {
    if (current?.get() === this) current = null
    super.onDestroy()
  }

  override fun finish() {
    super.finish()
    @Suppress("DEPRECATION")
    overridePendingTransition(0, 0)
  }

  /** Animates out when visible; finishes at once otherwise. */
  private fun requestClose() {
    if (lifecycle.currentState.isAtLeast(Lifecycle.State.STARTED)) {
      closing.value = true
    } else {
      finish()
    }
  }

  companion object {
    internal const val EXTRA_SHEET = "io.replixa.flutter.SHEET"
    internal const val EXTRA_RTL = "io.replixa.flutter.RTL"

    private var current: WeakReference<ReplixaPresentationActivity>? = null

    internal val isShowing: Boolean
      get() = current?.get()?.let { !it.isFinishing && !it.isDestroyed } == true

    internal fun close() {
      current?.get()?.requestClose()
    }
  }
}

@Composable
private fun Presentation(
  sheet: Boolean,
  rtl: Boolean,
  restored: Boolean,
  closing: Boolean,
  onCloseRequest: () -> Unit,
  onClosed: () -> Unit
) {
  // Compose animations follow the system "Remove animations" setting.
  val progress = remember { Animatable(if (restored) 1f else 0f) }
  LaunchedEffect(closing) {
    progress.animateTo(if (closing) 0f else 1f, tween(durationMillis = 280))
    if (closing) onClosed()
  }
  // Registered before the chat, so the chat's own back handlers come first.
  BackHandler(onBack = onCloseRequest)

  val surface = if (isSystemInDarkTheme()) Color(0xFF1C1C1E) else Color.White

  Box(Modifier.fillMaxSize()) {
    Box(
      Modifier
        .fillMaxSize()
        .graphicsLayer { alpha = progress.value }
        .background(Color.Black.copy(alpha = 0.4f))
        .pointerInput(Unit) { detectTapGestures { onCloseRequest() } }
    )
    if (sheet) {
      Sheet(surface, { progress.value }, onCloseRequest)
    } else {
      Box(
        Modifier
          .fillMaxSize()
          .graphicsLayer {
            val direction = if (rtl) -1f else 1f
            translationX = (1f - progress.value) * size.width * direction
          }
          .background(surface)
      ) {
        ReplixaChat(onClose = onCloseRequest)
      }
    }
  }
}

@Composable
private fun Sheet(surface: Color, progress: () -> Float, onCloseRequest: () -> Unit) {
  var height by remember { mutableIntStateOf(0) }
  var drag by remember { mutableFloatStateOf(0f) }

  Column(
    Modifier
      .fillMaxSize()
      // Consumes the status bar inset, so the chat header does not add it again.
      .windowInsetsPadding(WindowInsets.statusBars)
      .padding(top = 12.dp)
      .onSizeChanged { height = it.height }
      .graphicsLayer { translationY = (1f - progress()) * size.height + drag }
      .clip(RoundedCornerShape(topStart = 16.dp, topEnd = 16.dp))
      .background(surface)
      // Keeps taps on empty areas from reaching the backdrop.
      .pointerInput(Unit) { detectTapGestures {} }
  ) {
    // Swipe down on the handle; the rest of the sheet scrolls the conversation.
    Box(
      Modifier
        .fillMaxWidth()
        .height(24.dp)
        .draggable(
          state = rememberDraggableState { delta -> drag = max(0f, drag + delta) },
          orientation = Orientation.Vertical,
          onDragStopped = { velocity ->
            if (drag > height * 0.25f || velocity > 1500f) {
              onCloseRequest()
            } else {
              animate(drag, 0f) { value, _ -> drag = value }
            }
          }
        ),
      contentAlignment = Alignment.Center
    ) {
      Box(
        Modifier
          .size(width = 36.dp, height = 4.dp)
          .clip(RoundedCornerShape(2.dp))
          .background(Color.Gray.copy(alpha = 0.5f))
      )
    }
    Box(Modifier.weight(1f)) {
      ReplixaChat(onClose = onCloseRequest)
    }
  }
}
