import 'errors.dart';
import 'types.dart';

sealed class ReplixaEvent {
  const ReplixaEvent();
}

class ReplixaReady extends ReplixaEvent {
  const ReplixaReady();
}

class ReplixaChatOpened extends ReplixaEvent {
  const ReplixaChatOpened();
}

class ReplixaChatClosed extends ReplixaEvent {
  const ReplixaChatClosed();
}

class ReplixaMessageReceived extends ReplixaEvent {
  const ReplixaMessageReceived(this.message);
  final ReplixaMessagePreview message;
}

class ReplixaUnreadChanged extends ReplixaEvent {
  const ReplixaUnreadChanged(this.count);
  final int count;
}

class ReplixaErrorEvent extends ReplixaEvent {
  const ReplixaErrorEvent(this.error);
  final ReplixaException error;
}

/// Unknown or malformed events become `null`.
ReplixaEvent? parseReplixaEvent(Object? raw) {
  if (raw is! Map) return null;
  switch (raw['type']) {
    case 'ready':
      return const ReplixaReady();
    case 'chatOpened':
      return const ReplixaChatOpened();
    case 'chatClosed':
      return const ReplixaChatClosed();
    case 'messageReceived':
      final message = raw['message'];
      if (message is! Map || message['text'] is! String) return null;
      final senderName = message['senderName'];
      return ReplixaMessageReceived(ReplixaMessagePreview(
        senderName: senderName is String ? senderName : null,
        text: message['text'] as String,
        hasAttachments: message['hasAttachments'] == true,
        createdAt: '${message['createdAt'] ?? ''}',
      ));
    case 'unreadChanged':
      final count = raw['count'];
      return count is int ? ReplixaUnreadChanged(count) : null;
    case 'error':
      return ReplixaErrorEvent(ReplixaException.fromMap(raw['error']));
    default:
      return null;
  }
}
