import 'dart:async';
import 'dart:ui' show PlatformDispatcher, TextDirection;

import 'package:flutter/services.dart';

import 'errors.dart';
import 'events.dart';
import 'types.dart';

const _methods = MethodChannel('replixa_flutter');
const _events = EventChannel('replixa_flutter/events');
const _rtlLanguages = {'ar', 'fa', 'he', 'ur'};

/// The entry point. Call [configure] once before anything else.
abstract final class Replixa {
  static Stream<ReplixaEvent>? _eventStream;

  static Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _methods.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      throw ReplixaException.fromPlatform(error);
    } on MissingPluginException {
      throw const ReplixaException(
        ReplixaErrorCode.notLinked,
        'replixa_flutter is not part of this app binary. Rebuild the app.',
      );
    }
  }

  /// Call once, as early as possible.
  static Future<void> configure(
    String websiteId, [
    ReplixaOptions options = const ReplixaOptions(),
  ]) =>
      _call<void>('configure', {'websiteId': websiteId, 'options': options.toMap()});

  /// Shows the chat natively, above the Flutter UI. It is not a `Navigator`
  /// route. Does nothing when the chat is already open.
  ///
  /// [textDirection] sets the side [ReplixaPresentation.push] slides from.
  /// Default: from the device language.
  static Future<void> openChat({
    ReplixaPresentation presentation = ReplixaPresentation.fullScreen,
    TextDirection? textDirection,
  }) {
    final rtl = textDirection != null
        ? textDirection == TextDirection.rtl
        : _rtlLanguages.contains(PlatformDispatcher.instance.locale.languageCode);
    return _call<void>('openChat', {'presentation': presentation.name, 'rtl': rtl});
  }

  static Future<void> closeChat() => _call<void>('closeChat');

  /// Links the chat to your signed-in user.
  static Future<ReplixaIdentifyResult> identify(ReplixaUser user) async {
    final result = await _call<Map<Object?, Object?>>('identify', user.toMap());
    final ignored = result?['ignoredFields'];
    return ReplixaIdentifyResult(
      verified: result?['verified'] == true,
      ignoredFields: ignored is List ? ignored.whereType<String>().toList() : const [],
    );
  }

  /// Strings, numbers and booleans, merged with earlier calls. Other values
  /// are dropped.
  static Future<void> setCustomData(Map<String, Object> data) => _call<void>('setCustomData', {
        for (final MapEntry(:key, :value) in data.entries)
          if (value is String || value is bool || (value is num && value.isFinite)) key: value,
      });

  /// Call when your user signs out.
  static Future<void> reset() => _call<void>('reset');

  /// Messages that arrived while the chat was not on screen.
  static Future<int> getUnreadCount() async => await _call<int>('getUnreadCount') ?? 0;

  /// SDK events. Past events are not replayed, so listen before [configure] to
  /// receive [ReplixaReady].
  static Stream<ReplixaEvent> get events => _eventStream ??= _events
      .receiveBroadcastStream()
      .map(parseReplixaEvent)
      .where((event) => event != null)
      .cast<ReplixaEvent>();

  /// The current unread count, then every change.
  static Stream<int> get unreadCount {
    late final StreamController<int> controller;
    StreamSubscription<ReplixaEvent>? subscription;
    int? last;
    var generation = 0;

    void publish(int count) {
      if (!controller.isClosed && count != last) {
        last = count;
        controller.add(count);
      }
    }

    // A read that finishes after a newer event must not overwrite it.
    Future<void> refresh() async {
      final started = ++generation;
      try {
        final count = await getUnreadCount();
        if (started == generation) publish(count);
      } on ReplixaException {
        // Not available yet: the next event brings the count.
      }
    }

    controller = StreamController<int>(
      onListen: () {
        subscription = events.listen((event) {
          if (event is ReplixaUnreadChanged) {
            generation++;
            publish(event.count);
          } else if (event is ReplixaReady) {
            // The stored count is restored while the SDK loads.
            refresh();
          }
        });
        refresh();
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }
}
