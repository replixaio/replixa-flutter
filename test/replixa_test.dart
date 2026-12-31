import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:replixa_flutter/replixa_flutter.dart';
import 'package:replixa_flutter/src/events.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('replixa_flutter');
  final calls = <MethodCall>[];
  Object? Function(MethodCall call)? answer;

  setUp(() {
    calls.clear();
    answer = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return answer?.call(call);
    });
  });

  test('configure sends only the options that were set', () async {
    await Replixa.configure('wk_0123abcd', const ReplixaOptions(colorScheme: ReplixaColorScheme.system));
    expect(calls.single.arguments, {
      'websiteId': 'wk_0123abcd',
      'options': {'colorScheme': 'system'},
    });
  });

  test('openChat sends the presentation and direction', () async {
    await Replixa.openChat(presentation: ReplixaPresentation.sheet, textDirection: TextDirection.rtl);
    expect(calls.single.arguments, {'presentation': 'sheet', 'rtl': true});
  });

  test('setCustomData drops other value types', () async {
    await Replixa.setCustomData({'plan': 'pro', 'seats': 3, 'bad': <int>[], 'nan': double.nan});
    expect(calls.single.arguments, {'plan': 'pro', 'seats': 3});
  });

  test('identify reads the result', () async {
    answer = (_) => {'verified': true, 'ignoredFields': <Object?>['phone']};
    final result = await Replixa.identify(const ReplixaUser(userId: '1'));
    expect(result.verified, isTrue);
    expect(result.ignoredFields, ['phone']);
  });

  test('a native error becomes a ReplixaException', () async {
    answer = (_) => throw PlatformException(code: 'SERVER', message: 'no', details: {'status': 429});
    await expectLater(
      Replixa.reset(),
      throwsA(isA<ReplixaException>()
          .having((e) => e.code, 'code', ReplixaErrorCode.server)
          .having((e) => e.status, 'status', 429)),
    );
  });

  test('malformed events are ignored', () {
    expect(parseReplixaEvent('x'), isNull);
    expect(parseReplixaEvent({'type': 'unreadChanged'}), isNull);
    expect(parseReplixaEvent({'type': 'unreadChanged', 'count': 2}), isA<ReplixaUnreadChanged>());
  });
}
