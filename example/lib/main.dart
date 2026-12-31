import 'dart:async';

import 'package:flutter/material.dart';
import 'package:replixa_flutter/replixa_flutter.dart';

// flutter run --dart-define=REPLIXA_WEBSITE_ID=wk_...
const websiteId = String.fromEnvironment('REPLIXA_WEBSITE_ID');
const apiUrl = String.fromEnvironment('REPLIXA_API_URL');

void main() => runApp(const MaterialApp(home: ExamplePage()));

class ExamplePage extends StatefulWidget {
  const ExamplePage({super.key});

  @override
  State<ExamplePage> createState() => _ExamplePageState();
}

class _ExamplePageState extends State<ExamplePage> {
  final _log = <String>[];
  StreamSubscription<ReplixaEvent>? _events;
  StreamSubscription<int>? _unread;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    // Listen first: events are not replayed.
    _events = Replixa.events.listen((event) => _add('${event.runtimeType}'));
    _unread = Replixa.unreadCount.listen((count) => setState(() => _count = count));
    await _run(
      'configure',
      () => Replixa.configure(
        websiteId,
        const ReplixaOptions(apiUrl: apiUrl == '' ? null : apiUrl),
      ),
    );
  }

  Future<void> _run(String name, Future<void> Function() action) async {
    try {
      await action();
      _add('$name: ok');
    } on ReplixaException catch (error) {
      _add('$name: $error');
    }
  }

  void _add(String line) {
    if (mounted) setState(() => _log.insert(0, line));
  }

  @override
  void dispose() {
    _events?.cancel();
    _unread?.cancel();
    super.dispose();
  }

  Widget _button(String label, Future<void> Function() action) =>
      FilledButton(onPressed: () => _run(label, action), child: Text(label));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Replixa ($_count unread)')),
      body: Column(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final presentation in ReplixaPresentation.values)
                _button(presentation.name, () => Replixa.openChat(presentation: presentation)),
              _button(
                'identify',
                () => Replixa.identify(
                  const ReplixaUser(userId: 'flutter-test', email: 'test@example.com', name: 'Flutter Test'),
                ),
              ),
              _button('custom data', () => Replixa.setCustomData({'plan': 'pro', 'seats': 3})),
              _button('reset', Replixa.reset),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [for (final line in _log) Text(line)],
            ),
          ),
        ],
      ),
    );
  }
}
